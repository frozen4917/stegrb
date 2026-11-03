# frozen_string_literal: true

require 'securerandom'
require 'openssl'

module Stegrb
  # Handles cryptographic primitives: key geb, encrypt, key derivation, etc.
  module Crypto
    SECRET_KEY_BYTES = 32
    RANDOM_BYTES = 16
    PBKDF2_ITERATIONS = 600_000

    module_function

    # Generates a fresh 32 bytes Secret Key (AES-256)
    def generate_secret_key
      SecureRandom.random_bytes(SECRET_KEY_BYTES)
    end

    # Generates a random 16-byte value, for IV and salt.
    def generate_random_bytes
      SecureRandom.random_bytes(RANDOM_BYTES)
    end

    # Derives a 32-byte Password lock from password (-p) or empty string and salt
    def derive_password_lock(password, salt)
      OpenSSL::PKCS5.pbkdf2_hmac(password, salt, PBKDF2_ITERATIONS, SECRET_KEY_BYTES, OpenSSL::Digest.new('SHA256'))
    end

    # Wraps (encrypts) the Secret Key by XORing it with password lock
    def wrap_secret_key(secret_key, password_lock)
      xor_bytes(secret_key, password_lock)
    end

    # Unwraps (decrypts) the Secret Key.
    def unwrap_secret_key(wrapped_key, password_lock)
      xor_bytes(wrapped_key, password_lock)
    end

    def xor_bytes(left, right)
      left.bytes.zip(right.bytes).map { |x, y| x ^ y }.pack('C*')
    end

    # Encrypts the payload buffer using AES-256-CTR with Secret Key and IV.
    def encrypt_payload(payload, secret_key, iv)
      cipher = OpenSSL::Cipher.new('aes-256-ctr')
      cipher.encrypt
      cipher.key = secret_key
      cipher.iv = iv
      cipher.update(payload) + cipher.final
    end

    # Decrypts the ciphertext buffer.
    def decrypt_payload(ciphertext, secret_key, iv)
      cipher = OpenSSL::Cipher.new('aes-256-ctr')
      cipher.decrypt
      cipher.key = secret_key
      cipher.iv = iv
      cipher.update(ciphertext) + cipher.final
    end
  end
end
