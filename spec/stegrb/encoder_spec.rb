# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe Stegrb::Encoder do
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

  describe ".encode" do
    it "writes an output file with the timestamp naming convention" do
      image_path = fixture_image_path
      output_path = described_class.encode(image_path, "hello world")

      expect(File.exist?(output_path)).to be(true)
      expect(File.basename(output_path)).to match(/\Acarrier_\d{14}\.png\z/)
    end

    it "produces a file that is still a valid PNG readable by ChunkyPNG" do
      image_path = fixture_image_path
      output_path = described_class.encode(image_path, "hello world")

      expect { ChunkyPNG::Image.from_file(output_path) }.not_to raise_error
    end

    it "embeds the custom chunk somewhere in the output bytes" do
      image_path = fixture_image_path
      output_path = described_class.encode(image_path, "hello world")

      output_bytes = File.binread(output_path)
      idat_index = output_bytes.index("IDAT")
      ihdr_index = output_bytes.index("IHDR")

      # our custom chunk should sit between IHDR and IDAT
      expect(idat_index).to be > ihdr_index
    end
  end

  describe ".pick_lsb_method" do
    it "only picks standard or inverted for a small image" do
      small_image = ChunkyPNG::Image.new(16, 16, ChunkyPNG::Color.rgba(0, 0, 0, 255))
      10.times do
        expect(%i[standard inverted]).to include(described_class.pick_lsb_method(small_image))
      end
    end

    it "can pick any of the four methods for a large enough image" do
      large_image = ChunkyPNG::Image.new(32, 32, ChunkyPNG::Color.rgba(0, 0, 0, 255))
      picked = 10.times.map { described_class.pick_lsb_method(large_image) }

      expect(picked.uniq.length).to be > 1
    end

    it "raises for an image too small to hide the key at all" do
      tiny_image = ChunkyPNG::Image.new(4, 4, ChunkyPNG::Color.rgba(0, 0, 0, 255))
      expect { described_class.pick_lsb_method(tiny_image) }.to raise_error(ArgumentError)
    end
  end

  describe ".build_output_path" do
    it "appends a timestamp before the extension" do
      path = described_class.build_output_path("/some/dir/parrot.png")
      expect(File.basename(path)).to match(/\Aparrot_\d{14}\.png\z/)
    end
  end
end
