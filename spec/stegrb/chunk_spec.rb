# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Stegrb::Chunk do
  describe '.build and .parse' do
    it 'round-trips iv, salt, ciphertext, and lsb_method' do
      iv = 'a' * 16
      salt = 'b' * 16
      ciphertext = 'SCARY CIPHERtext Probably'

      built = described_class.build(iv, salt, ciphertext, :inverted)

      chunk_name = built.byteslice(4, 4)
      data_length = built.byteslice(0, 4).unpack1('N')
      data = built.byteslice(8, data_length)

      result = described_class.parse(chunk_name, data)

      expect(result[:iv]).to eq(iv)
      expect(result[:salt]).to eq(salt)
      expect(result[:ciphertext]).to eq(ciphertext)
      expect(result[:lsb_method]).to eq(:inverted)
    end

    it 'produces a chunk name following PNG naming rules' do
      built = described_class.build('a' * 16, 'b' * 16, 'ciphertext', :standard)
      chunk_name = built.byteslice(4, 4)

      expect(chunk_name[0]).to match(/[a-z]/)
      expect(chunk_name[1]).to match(/[a-z]/)
      expect(chunk_name[2]).to match(/[A-Z]/)
    end

    it 'produces a valid CRC32 over the chunk name and data' do
      built = described_class.build('a' * 16, 'b' * 16, 'ciphertext', :even_byte)

      chunk_name = built.byteslice(4, 4)
      data_length = built.byteslice(0, 4).unpack1('N')
      data = built.byteslice(8, data_length)
      crc = built.byteslice(8 + data_length, 4).unpack1('N')

      expect(crc).to eq(Zlib.crc32(chunk_name + data))
    end
  end

  describe '.letter_for_method and .lsb_method_for' do
    it 'round-trips each method through its letter range' do
      %i[standard inverted odd_byte even_byte].each do |method|
        letter = described_class.letter_for_method(method)
        chunk_name = "abX#{letter}"

        expect(described_class.lsb_method_for(chunk_name)).to eq(method)
      end
    end

    it 'raises for an unknown method' do
      expect { described_class.letter_for_method(:bogus) }.to raise_error(ArgumentError)
    end

    it 'raises for an unrecognized chunk name letter' do
      expect { described_class.lsb_method_for('ab-1') }.to raise_error(ArgumentError)
    end
  end

  describe '.find_custom_chunk and .custom_chunk_name?' do
    it 'finds a custom chunk built by .build, ignoring standard PNG chunks' do
      chunk = described_class.build('a' * 16, 'b' * 16, 'ciphertext', :standard)

      signature = "\x89PNG\r\n\x1A\n".b
      fake_ihdr = [13].pack('N') + 'IHDR' + ('x' * 13) + [0].pack('N')
      fake_iend = [0].pack('N') + 'IEND' + [0].pack('N')

      png_bytes = signature + fake_ihdr + chunk + fake_iend

      found = described_class.find_custom_chunk(png_bytes)

      expect(found[:chunk_name]).to eq(chunk.byteslice(4, 4))
      expect(found[:data]).to eq(chunk.byteslice(8, chunk.bytesize - 12))
    end

    it 'returns nil when no custom chunk is present' do
      signature = "\x89PNG\r\n\x1A\n".b
      fake_ihdr = [13].pack('N') + 'IHDR' + ('x' * 13) + [0].pack('N')
      fake_iend = [0].pack('N') + 'IEND' + [0].pack('N')

      png_bytes = signature + fake_ihdr + fake_iend

      expect(described_class.find_custom_chunk(png_bytes)).to be_nil
    end

    it 'identifies ancillary, private-use chunk names as custom' do
      expect(described_class.custom_chunk_name?('abXy')).to be(true)
    end

    it 'does not identify standard public chunk names as custom' do
      expect(described_class.custom_chunk_name?('tEXt')).to be(false)
      expect(described_class.custom_chunk_name?('gAMA')).to be(false)
    end
  end
end
