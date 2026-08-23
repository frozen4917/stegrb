# frozen_string_literal: true

require "thor"

module Stegrb
  # Defines the stegrb encode and stegrb decode commands
  class CLI < Thor
    def self.exit_on_failure? # 🟢
      true
    end

    desc "encode", "Hide a message or file inside a PNG image"
    method_option :image, aliases: "-i", required: true, desc: "Path to the carrier PNG image"
    method_option :message, aliases: "-m", desc: "A raw text message to hide"
    method_option :file, aliases: "-f", desc: "Path to a file to hide"
    method_option :password, aliases: "-p", default: "", desc: "Optional master password"
    def encode
      validate_encode_options!

      if options[:file]
        payload = File.binread(options[:file])
        extension = File.extname(options[:file]).sub(/\A\./, "")
      else
        payload = options[:message]
        extension = nil
      end

      output_path = Encoder.encode(options[:image], payload, extension: extension, password: options[:password])
      puts "Encoded successfully: #{output_path}"
    rescue StandardError => e
      puts "Error: #{e.message}"
    end

    desc "decode", "Extract a hidden message or file from a steganographic PNG"
    method_option :image, aliases: "-i", required: true, desc: "Path to the steganographic PNG image"
    method_option :password, aliases: "-p", default: "", desc: "Optional master password"
    def decode
      result = Decoder.decode(options[:image], password: options[:password])

      if result[:text]
        puts result[:text]
      else
        write_decoded_file(result)
      end
    rescue StandardError => e
      puts "Error: #{e.message}"
    end

    private

    def validate_encode_options!
      raise ArgumentError, "use either --message or --file, not both" if options[:message] && options[:file]

      raise ArgumentError, "you must provide either --message or --file" if !options[:message] && !options[:file]

      raise ArgumentError, "image not found: #{options[:image]}" unless File.exist?(options[:image])

      raise ArgumentError, "file not found: #{options[:file]}" if options[:file] && !File.exist?(options[:file])
    end

    def write_decoded_file(result)
      base = File.basename(options[:image], File.extname(options[:image]))
      extension = result[:extension]
      filename = extension.empty? ? "#{base}_output" : "#{base}_output.#{extension}"

      File.binwrite(filename, result[:payload])
      puts "Decoded successfully: #{filename}"
    end
  end
end
