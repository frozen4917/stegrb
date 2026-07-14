# frozen_string_literal: true

require "securerandom"

module Stegrb

  # Handles cryptographic primitives: key geb, encrypt, key derivation, etc.
  module Crypto
    SECRET_KEY_BYTES = 32
    RANDOM_BYTES = 16

    module_function

    # Generates a fresh 32 bytes Secret Key (AES-256)
    def generate_secret_key
      SecureRandom.random_bytes(SECRET_KEY_BYTES)
    end

    # Generates a random 16-byte value, for IV and salt.
    def generate_random_bytes
      SecureRandom.random_bytes(RANDOM_BYTES)
    end
  end 
end