# frozen_string_literal: true

require "zlib"
require "securerandom"

module Stegrb
  # Builds and parses the custom PNG chunk carrying IV, Salt, and Ciphertext
  # Chunk's 4th letter encodes LSB method used for hiding the secret key
  module Chunk
    IV_BYTES = 16
    SALT_BYTES = 16

    LSB_METHOD_RANGES = {
      ("a".."f") => :standard,
      ("g".."m") => :inverted,
      ("n".."s") => :odd_byte,
      ("t".."z") => :even_byte
    }.freeze

    module_function

    # Builds the full binary chunk (len + type + data + CRC)
    def build(iv, salt, ciphertext, lsb_method)
      chunk_name = generate_chunk_name(lsb_method)
      data = iv + salt + ciphertext

      length = [data.bytesize].pack("N")
      crc = [Zlib.crc32(chunk_name + data)].pack("N")

      length + chunk_name + data + crc
    end

    # Parses the chunk's name and data back into IV, Salt, Ciphertext, and LSB method
    def parse(chunk_name, data)
      {
        lsb_method: lsb_method_for(chunk_name),
        iv: data.byteslice(0, IV_BYTES),
        salt: data.byteslice(IV_BYTES, SALT_BYTES),
        ciphertext: data.byteslice((IV_BYTES + SALT_BYTES)..)
      }
    end

    def generate_chunk_name(lsb_method)
      first_two = Array.new(2) { ("a".."z").to_a.sample }.join
      third = ("A".."Z").to_a.sample
      fourth = letter_for_method(lsb_method)

      first_two + third + fourth
    end

    def letter_for_method(method)
      range = LSB_METHOD_RANGES.find { |_range, m| m == method }&.first
      raise ArgumentError, "unknown LSB method: #{method}" unless range

      range.to_a.sample
    end

    def lsb_method_for(chunk_name)
      fourth_letter = chunk_name[3]
      _range, method = LSB_METHOD_RANGES.find { |range, _m| range.cover?(fourth_letter) }
      raise ArgumentError, "unrecognized chunk type letter: #{fourth_letter}" unless method

      method
    end
  end
end
