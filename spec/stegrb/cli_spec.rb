# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe Stegrb::CLI do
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

  def run_cli(args)
    output = nil
    $stdout = StringIO.new

    Dir.chdir(@tmp_dir) { described_class.start(args) }

    output = $stdout.string
    $stdout = STDOUT
    output
  end

  describe "encode" do
    it "encodes a text message and reports the output path" do
      image_path = fixture_image_path
      output = run_cli(["encode", "-i", image_path, "-m", "hello world"])

      expect(output).to include("Encoded successfully:")
    end

    it "errors cleanly when both -m and -f are given" do
      image_path = fixture_image_path
      file_path = File.join(@tmp_dir, "secret.txt")
      File.write(file_path, "secret contents")

      output = run_cli(["encode", "-i", image_path, "-m", "hi", "-f", file_path])

      expect(output).to include("Error:")
      expect(output).to include("not both")
    end

    it "errors cleanly when neither -m nor -f is given" do
      image_path = fixture_image_path
      output = run_cli(["encode", "-i", image_path])

      expect(output).to include("Error:")
    end

    it "errors cleanly when the file to hide does not exist" do
      image_path = fixture_image_path
      output = run_cli(["encode", "-i", image_path, "-f", "does_not_exist.txt"])

      expect(output).to include("Error:")
      expect(output).to include("not found")
    end
  end

  describe "decode" do
    it "prints the hidden text message" do
      image_path = fixture_image_path
      encode_output = run_cli(["encode", "-i", image_path, "-m", "hello world"])
      output_filename = encode_output[/Encoded successfully: (.+)/, 1].strip

      decode_output = run_cli(["decode", "-i", output_filename])

      expect(decode_output).to include("hello world")
    end

    it "writes a decoded file with the correct extension" do
      image_path = fixture_image_path
      file_path = File.join(@tmp_dir, "secret.txt")
      File.write(file_path, "secret contents")

      encode_output = run_cli(["encode", "-i", image_path, "-f", file_path])
      output_filename = encode_output[/Encoded successfully: (.+)/, 1].strip

      decode_output = run_cli(["decode", "-i", output_filename])
      expected_output_name = File.basename(output_filename, ".png") + "_output.txt"

      expect(decode_output).to include("Decoded successfully:")
      expect(File.exist?(File.join(@tmp_dir, expected_output_name))).to be(true)
    end

    it "errors cleanly when there is no hidden data" do
      image_path = fixture_image_path
      output = run_cli(["decode", "-i", image_path])

      expect(output).to include("Error:")
      expect(output).to include("no hidden data")
    end
  end
end
