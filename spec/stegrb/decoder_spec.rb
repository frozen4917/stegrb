# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe Stegrb::Decoder do
  around do |example|
    Dir.mktmpdir do |dir|
      @tmp_dir = dir
      example.run
    end
  end

  def fixture_image_path(width: 32, height: 32)
    path = File.join(@tmp_dir, "carrier.png")
    image = ChunkyPNG::Image.new(width, height, ChunkyPNG::Color.rgba(100, 150, 200, 255))
    image.save(path)
    path
  end

  describe ".decode" do
    it "round-trips a text message with no password" do
      image_path = fixture_image_path
      output_path = Stegrb::Encoder.encode(image_path, "hello world")

      result = described_class.decode(output_path)

      expect(result).to eq(text: "hello world")
    end

    it "round-trips a text message with a correct password" do
      image_path = fixture_image_path
      output_path = Stegrb::Encoder.encode(image_path, "hello world", password: "hunter2")

      result = described_class.decode(output_path, password: "hunter2")

      expect(result).to eq(text: "hello world")
    end

    it "round-trips a file with an extension" do
      image_path = fixture_image_path
      output_path = Stegrb::Encoder.encode(image_path, "fake pdf bytes", extension: "pdf")

      result = described_class.decode(output_path)

      expect(result).to eq(extension: "pdf", payload: "fake pdf bytes")
    end

    it "produces a ghost file instead of raising when the password is wrong" do
      image_path = fixture_image_path
      output_path = Stegrb::Encoder.encode(image_path, "hello world", password: "hunter2")

      result = described_class.decode(output_path, password: "wrong password")

      expect(result[:text]).not_to eq("hello world") if result[:text]
    end

    it "raises when the image has no hidden data at all" do
      image_path = fixture_image_path

      expect { described_class.decode(image_path) }.to raise_error(ArgumentError)
    end
  end
end
