# frozen_string_literal: true

require 'chunky_png'

module Stegrb
  # Orchestrates the full encoding pipeline. This includes crypto, payload framing,
  # chunk building, pixel hiding, and final file assembly
  module Encoder
    MIN_PIXELS_SINGLE = 256
    MIN_PIXELS_DOUBLE = 512

    module_function

    # Encode the payload into carrier PNG (image_path).
    # It will hide it as text if extension: nil, or a file.
    # Returns the path to newly written output file
    def encode(image_path, payload, extension: nil, password: '')
      image = ChunkyPNG::Image.from_file(image_path)
      original_color_mode = ChunkyPNG::Datastream.from_file(image_path).header_chunk.color

      secret_key = Crypto.generate_secret_key
      iv = Crypto.generate_random_bytes
      salt = Crypto.generate_random_bytes

      password_lock = Crypto.derive_password_lock(password, salt)
      wrapped_key = Crypto.wrap_secret_key(secret_key, password_lock)

      buffer = PayloadBuffer.pack(payload, extension: extension)
      ciphertext = Crypto.encrypt_payload(buffer, secret_key, iv)

      lsb_method = pick_lsb_method(image)
      LSB.hide(image, wrapped_key, lsb_method)

      chunk = Chunk.build(iv, salt, ciphertext, lsb_method)
      final_bytes = splice_chunk(image.to_blob(color_mode: original_color_mode), chunk)
      output_path = build_output_path(image_path)
      File.binwrite(output_path, final_bytes)

      output_path
    end

    # Picks a random LSB method, restricted to ones the image has enough pixels for
    def pick_lsb_method(image)
      pixel_count = image.width * image.height
      methods = %i[standard inverted]
      methods += %i[odd_byte even_byte] if pixel_count >= MIN_PIXELS_DOUBLE

      raise ArgumentError, 'image too small to hide the key' if pixel_count < MIN_PIXELS_SINGLE

      methods.sample
    end

    # Inserts the custom chunk right after IHDR and before IDAT
    def splice_chunk(png_bytes, chunk)
      idat_index = png_bytes.index('IDAT') - 4 # back up to include IDAT's length bytes
      png_bytes.byteslice(0, idat_index) + chunk + png_bytes.byteslice(idat_index..)
    end

    # Builds the output filename by appending _[TIMESTAMP] before the extension
    def build_output_path(image_path)
      dir = File.dirname(image_path)
      ext = File.extname(image_path)
      base = File.basename(image_path, ext)
      timestamp = Time.now.strftime('%Y%m%d%H%M%S')

      File.join(dir, "#{base}_#{timestamp}#{ext}")
    end
  end
end
