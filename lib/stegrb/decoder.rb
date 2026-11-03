# frozen_string_literal: true

module Stegrb
  # Orchestrates the full decoding pipeline. This includes locating chunk,
  # extracting key, unwrap, decrypt, and reconstruction.
  module Decoder
    module_function

    # Decodes the hidden payload from a PNG
    # Returns { text: "..." } or { extension: "...", payload: "..." }
    def decode(image_path, password: '')
      png_bytes = File.binread(image_path)
      image = ChunkyPNG::Image.from_file(image_path)

      found = Chunk.find_custom_chunk(png_bytes)
      raise ArgumentError, 'no hidden data found in this image' if found.nil?

      chunk_info = Chunk.parse(found[:chunk_name], found[:data])

      wrapped_key = LSB.extract(image, Crypto::SECRET_KEY_BYTES * 8, chunk_info[:lsb_method])

      password_lock = Crypto.derive_password_lock(password, chunk_info[:salt])
      secret_key = Crypto.unwrap_secret_key(wrapped_key, password_lock)

      buffer = Crypto.decrypt_payload(chunk_info[:ciphertext], secret_key, chunk_info[:iv])

      PayloadBuffer.unpack(buffer)
    end
  end
end
