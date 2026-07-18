# frozen_string_literal: true

module Stegrb
  # Hides and extracts the wrapped Secret Key in Blue channel of LSBs of pixels
  module LSB
    module_function

    # Hide data (bytes) into image's pixel LSBs using the given method.
    # Returns ChunkyPNG::Image.
    def hide(image, data, method)
      bits = bytes_to_bits(data)
      pixel_indices = indices_for(method, bits.length)

      pixel_indices.each_with_index do |pixel_index, bit_index|
        x, y = coordinates_for(image, pixel_index)
        write_bit(image, x, y, bits[bit_index], method)
      end

      image
    end

    # Extracts bit_count bits from image's pixel LSBs using the given method and then repacks them into bytes
    def extract(image, bit_count, method)
      pixel_indices = indices_for(method, bit_count)

      bits = pixel_indices.map do |pixel_index|
        x, y = coordinates_for(image, pixel_index)
        read_bit(image, x, y, method)
      end

      bits_to_bytes(bits)
    end

    # Converts binary string into an array of bit integers. MSB first.
    def bytes_to_bits(data)
      data.bytes.flat_map do |byte|
        (0..7).map { |i| (byte >> (7 - i)) & 1 }
      end
    end

    # Converts an array of bit integers back into a binary string
    def bits_to_bytes(bits)
      bits.each_slice(8).map do |byte_bits|
        byte_bits.reduce(0) { |acc, bit| (acc << 1) | bit }
      end.pack("C*")
    end

    # Returns the sequence of pixel indicess to use for a given method and bit count.
    def indices_for(method, bit_count)
      case method
      when :standard, :inverted
        (0...bit_count).to_a
      when :odd_byte
        (0...(bit_count * 2)).step(2).map { |i| i + 1 }
      when :even_byte
        (0...(bit_count * 2)).step(2).to_a
      else
        raise ArgumentError, "unknown LSB method: #{method}"
      end
    end

    def coordinates_for(image, pixel_index)
      [pixel_index % image.width, pixel_index / image.width]
    end

    def write_bit(image, x, y, bit, method)
      pixel = image[x, y]
      blue = ChunkyPNG::Color.b(pixel)

      new_bit = method == :inverted ? (1 - bit) : bit
      new_blue = (blue & 0xFE) | new_bit

      image[x, y] = ChunkyPNG::Color.rgba(ChunkyPNG::Color.r(pixel), ChunkyPNG::Color.g(pixel), new_blue, ChunkyPNG::Color.a(pixel))
    end

    def read_bit(image, x, y, method)
      pixel = image[x, y]
      blue = ChunkyPNG::Color.b(pixel)
      bit = blue & 1

      method == :inverted ? (1 - bit) : bit
    end
  end
end
