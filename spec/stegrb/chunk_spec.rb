# frozen_string_literal: true

require "spec_helper"

RSpec.describe Stegrb::Chunk do
  describe ".build and .parse" do
    it "round-trips iv, salt, ciphertext, and lsb_method" do
      iv = "a" * 16
      salt = "b" * 16
      ciphertext = "SCARY CIPHERtext Probably"

      built = described_class.build(iv, salt, ciphertext, :inverted)

      chunk_name = built.byteslice(4, 4)
      data_length = built.byteslice(0, 4).unpack1("N")
      data = built.byteslice(8, data_length)

      result = described_class.parse(chunk_name, data)

      expect(result[:iv]).to eq(iv)
      expect(result[:salt]).to eq(salt)
      expect(result[:ciphertext]).to eq(ciphertext)
      expect(result[:lsb_method]).to eq(:inverted)
    end

    it "produces a chunk name following PNG naming rules" do
      built = described_class.build("a" * 16, "b" * 16, "ciphertext", :standard)
      chunk_name = built.byteslice(4, 4)

      expect(chunk_name[0]).to match(/[a-z]/)
      expect(chunk_name[1]).to match(/[a-z]/)
      expect(chunk_name[2]).to match(/[A-Z]/)
    end

    it "produces a valid CRC32 over the chunk name and data" do
      built = described_class.build("a" * 16, "b" * 16, "ciphertext", :even_byte)

      chunk_name = built.byteslice(4, 4)
      data_length = built.byteslice(0, 4).unpack1("N")
      data = built.byteslice(8, data_length)
      crc = built.byteslice(8 + data_length, 4).unpack1("N")

      expect(crc).to eq(Zlib.crc32(chunk_name + data))
    end
  end

  describe ".letter_for_method and .lsb_method_for" do
    it "round-trips each method through its letter range" do
      %i[standard inverted odd_byte even_byte].each do |method|
        letter = described_class.letter_for_method(method)
        chunk_name = "abX#{letter}"

        expect(described_class.lsb_method_for(chunk_name)).to eq(method)
      end
    end

    it "raises for an unknown method" do
      expect { described_class.letter_for_method(:bogus) }.to raise_error(ArgumentError)
    end

    it "raises for an unrecognized chunk name letter" do
      expect { described_class.lsb_method_for("ab-1") }.to raise_error(ArgumentError)
    end
  end
end
