# frozen_string_literal: true

module Stegrb
  # Handles lenght-prefix framing of payload before encryption and parses it after decryption
  module PayloadBuffer
    TEXT_MARKER = 255
    MAX_EXTENSION_LENGTH = 10

    module_function

    # Builds the raw buffer to be encrypted.
    # extension: nil means payload is a raw text message
    def pack(payload, extension: nil)
      if extension.nil?
        [TEXT_MARKER].pack("C") + payload
      else
        clean_extension = extension.sub(/\A\./, "")

        if clean_extension.bytesize > MAX_EXTENSION_LENGTH
          raise ArgumentError, "file eextension too long (max #{MAX_EXTENSION_LENGTH} characters): #{clean_extension}"
        end

        [clean_extension.bytesize].pack("C") + clean_extension + payload
      end
    end

    # Parses the decrypted buffer into its parts.
    # Returns either { text: "..." } or { extension: "...", payload: "..." }
    def unpack(buffer)
      marker = buffer.getbyte(0)

      return { text: buffer.byteslice(1..) } if marker == TEXT_MARKER

      extension_length = [marker, MAX_EXTENSION_LENGTH].min
      raw_extension = buffer.byteslice(1, extension_length)
      payload = buffer.byteslice((1 + extension_length)..)

      { extension: sanitize_extension(raw_extension), payload: payload }
    end

    def sanitize_extension(extension)
      extension.gsub(/[^a-zA-Z0-9]/, "x")
    end
  end
end
