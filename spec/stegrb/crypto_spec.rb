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

  describe ".derive_password_lock" do
    it "returns 32 bytes" do
      salt = described_class.generate_random_bytes
      lock = described_class.derive_password_lock("neptune_parrots", salt)
      expect(lock.bytesize).to eq(32)
    end

    it "returns the same lock for the same password and salt" do
      salt = described_class.generate_random_bytes
      first = described_class.derive_password_lock("frozeneon", salt)
      second = described_class.derive_password_lock("frozeneon", salt)
      expect(first).to eq(second)
    end

    it "returns different locks for different salts" do
      first = described_class.derive_password_lock("coldvibesofneptune", described_class.generate_random_bytes)
      second = described_class.derive_password_lock("coldvibesofneptune", described_class.generate_random_bytes)
      expect(first).not_to eq(second)
    end
  end

  describe ".wrap_secret_key and .unwrap_secret_key" do
    it "recovers the original secret key after wrap then unwrap" do
      secret_key = described_class.generate_secret_key
      password_lock = described_class.derive_password_lock("parrot2026!&#", described_class.generate_random_bytes)

      wrapped = described_class.wrap_secret_key(secret_key, password_lock)
      unwrapped = described_class.unwrap_secret_key(wrapped, password_lock)

      expect(unwrapped).to eq(secret_key)
    end

    it "produces a different value than the original key when wrapped" do
      secret_key = described_class.generate_secret_key
      password_lock = described_class.derive_password_lock("parrot2026!&#", described_class.generate_random_bytes)

      wrapped = described_class.wrap_secret_key(secret_key, password_lock)

      expect(wrapped).not_to eq(secret_key)
    end
  end
end
