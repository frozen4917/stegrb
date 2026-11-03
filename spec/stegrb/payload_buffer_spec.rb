# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Stegrb::PayloadBuffer do
  describe '.pack and .unpack' do
    it 'round-trips a text message' do
      buffer = described_class.pack('I am undefeated, made for the game.')
      result = described_class.unpack(buffer)
      expect(result).to eq(text: 'I am undefeated, made for the game.')
    end

    it 'round-trips a file with an extension' do
      buffer = described_class.pack('fake pdf bytes', extension: 'pdf')
      result = described_class.unpack(buffer)

      expect(result).to eq(extension: 'pdf', payload: 'fake pdf bytes')
    end

    it 'strips a leading dot from the extension when packing' do
      buffer = described_class.pack('more fake pdf bytes', extension: '.pdf')
      result = described_class.unpack(buffer)

      expect(result[:extension]).to eq('pdf')
    end

    it 'handles a file with no extension' do
      buffer = described_class.pack('readme contents', extension: '')
      result = described_class.unpack(buffer)

      expect(result).to eq(extension: '', payload: 'readme contents')
    end
  end

  describe '.unpack with hostile input' do
    it 'caps extension length at 10 even if the marker byte claims more' do
      hostile_buffer = "#{[50].pack('C')}#{'a' * 50}trailing payload"
      result = described_class.unpack(hostile_buffer)

      expect(result[:extension].length).to eq(10)
    end

    it 'sanitizes non-alphanumeric characters in the extension to x' do
      buffer = "#{[4].pack('C')}jp?gpayload"
      result = described_class.unpack(buffer)

      expect(result[:extension]).to eq('jpxg')
    end
  end

  describe '.pack with an overlong extension' do
    it 'raises when the extension is longer than 10 characters' do
      expect { described_class.pack('data', extension: 'a' * 11) }
        .to raise_error(ArgumentError, /too long/)
    end

    it 'accepts an extension of exactly 10 characters' do
      expect { described_class.pack('data', extension: 'a' * 10) }
        .not_to raise_error
    end
  end
end
