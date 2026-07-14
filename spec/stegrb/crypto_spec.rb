# frozen_string_literal: true

require "spec_helper"

RSpec.describe Stegrb::Crypto do
  describe ".generate_secret_key" do
    it "returns 32 bytes" do
      expect(described_class.generate_secret_key.bytesize).to eq(32)
    end

    it "returns different values on each call" do
      first = described_class.generate_secret_key
      second = described_class.generate_secret_key
      expect(first).not_to eq(second)
    end
  end

  describe ".generate_random_bytes" do
    it "returns 16 bytes" do
      expect(described_class.generate_random_bytes.bytesize).to eq(16)
    end

    it "returns different values on each call" do
      first = described_class.generate_random_bytes
      second = described_class.generate_random_bytes
      expect(first).not_to eq(second)
    end
  end
end
