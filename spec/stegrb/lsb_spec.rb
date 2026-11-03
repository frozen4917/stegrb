# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Stegrb::LSB do
  def blank_image(width, height)
    ChunkyPNG::Image.new(width, height, ChunkyPNG::Color.rgba(100, 150, 200, 255))
  end

  describe '.bytes_to_bits and .bits_to_bytes' do
    it 'round-trips bytes through bits' do
      data = 'AB'
      bits = described_class.bytes_to_bits(data)
      result = described_class.bits_to_bytes(bits)

      expect(result).to eq(data)
    end

    it 'produces 8 bits per byte' do
      bits = described_class.bytes_to_bits('A')
      expect(bits.length).to eq(8)
    end
  end

  describe '.hide and .extract' do
    %i[standard inverted odd_byte even_byte].each do |method|
      it "round-trips a 32-byte key using the #{method} method" do
        image = blank_image(32, 32)
        secret_key = SecureRandom.random_bytes(32)

        described_class.hide(image, secret_key, method)
        extracted = described_class.extract(image, secret_key.bytesize * 8, method)

        expect(extracted).to eq(secret_key)
      end
    end

    it 'only changes the blue channel of touched pixels' do
      image = blank_image(32, 32)
      original_pixel = image[0, 0]
      data = SecureRandom.random_bytes(32)

      described_class.hide(image, data, :standard)
      new_pixel = image[0, 0]

      expect(ChunkyPNG::Color.r(new_pixel)).to eq(ChunkyPNG::Color.r(original_pixel))
      expect(ChunkyPNG::Color.g(new_pixel)).to eq(ChunkyPNG::Color.g(original_pixel))
      expect(ChunkyPNG::Color.a(new_pixel)).to eq(ChunkyPNG::Color.a(original_pixel))
    end
  end

  describe '.indices_for' do
    it 'raises for an unknown method' do
      expect { described_class.indices_for(:bogus, 8) }.to raise_error(ArgumentError)
    end
  end
end
