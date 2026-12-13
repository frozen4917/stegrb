# StegRB

StegRB is a command line tool that conceals encrypted text or files inside PNG images. It uses a two-stage process: the encrypted payload is stored in a custom chunk inside the PNG file structure, and the key needed to decrypt it is hidden separately in the pixel data. Neither stage is useful without the other, and the resulting image is identical to the original.

> [!NOTE]
> StegRB is a proof of concept built to explore steganography and applied cryptography. It has not been security audited, so avoid relying on it where a failure would have serious consequences, such as WW3 communications.

## What it does

- Hides a text message or any file (PDF, ZIP, another image, and so on) inside a PNG
- Encrypts the payload with AES-256 before it is embedded
- Supports an optional password that protects the encryption key
- Goes beyond plain LSB steganography: the pixels only ever carry a 32-byte wrapped key, never the payload itself, so there is no large block of altered pixels for LSB analysis tools to flag
- Varies the hiding technique per image: one of four pixel-level methods is chosen at random, and the choice is encoded in the custom chunk's name instead of being stored in a separate field
- Offers plausible deniability: a wrong password produces no error, only unusable output, so a failed guess cannot be told apart from a successful one

---

## Install

### Prerequisites

Ruby 4.0+

### From RubyGems

```
gem install stegrb
```

This provides a `stegrb` command that works from any folder.

### From source

```
git clone https://github.com/frozen4917/stegrb.git
cd stegrb
bundle install
gem build stegrb.gemspec
gem install ./stegrb-0.1.0.gem
```

---

## Quick start

```bash
# Hide a text message
$ stegrb encode -i photo.png -m "meet me at noon"
Encoded successfully: ./photo_20261130125356.png

# Read it back
$ stegrb decode -i photo_20261130125356.png
meet me at noon

# Hide a file behind a password
$ stegrb encode -i photo.png -f report.pdf -p "frozen"
Encoded successfully: ./photo_20261205143000.png

# Extract it
$ stegrb decode -i photo_20261205143000.png -p "frozen"
Decoded successfully: photo_20261205143000_output.pdf
```

Your original `photo.png` is never modified. The output is saved next to it with a timestamp added to the name.

## Commands

### `stegrb encode`

| Flag | Required | Description |
|------|----------|-------------|
| `-i`, `--image` | Yes | The PNG to hide the payload in |
| `-m`, `--message` | One of `-m` / `-f` | A text message to hide |
| `-f`, `--file` | One of `-m` / `-f` | Path to a file to hide |
| `-p`, `--password` | No | Password that protects the payload |

- Exactly one of `-m` or `-f` must be given.
- **Output:** A new PNG is written next to the original, named `<name>_<YYYYMMDDHHMMSS>.png`, and its path is printed to the terminal.

### `stegrb decode`

| Flag | Required | Description |
|------|----------|-------------|
| `-i`, `--image` | Yes | The PNG that contains hidden data |
| `-p`, `--password` | No | The password used during encoding |

- **Output:** Depends on the data encoded
  - **Text payload:** printed directly to the terminal.
  - **File payload:** saved to the current directory as `<image name>_output.<extension>`, and the saved path is printed.
  - **No StegRB data in the image:** the command stops with `no hidden data found in this image`.

## How it works

### Terms

| Term | Meaning |
|------|---------|
| Secret key | 32 random bytes generated fresh on every encode. Encrypts the payload. |
| Salt | 16 random bytes, new every encode. Mixed with the password so identical passwords never produce identical results. |
| IV | 16 random bytes the cipher needs to start. Unrelated to the password. |
| Password lock | The output of PBKDF2 run on the password and salt. Used to wrap the secret key. |
| Wrapped key | The secret key XORed with the password lock. This is what gets hidden in the pixels. |
| Framed payload | The payload with a small header in front of it (see Payload framing). This is what gets encrypted. Called the payload buffer in the code. |
| Custom chunk | An extra PNG chunk that holds the IV, salt and ciphertext. Image viewers ignore chunks they do not recognize. |

### Encoding

![Encode pipeline: the password and salt make a lock that wraps the secret key, which is hidden in the pixels; the framed payload is encrypted and stored in a custom chunk](docs/images/encode_pipeline.svg)

Every encode generates fresh random values, so nothing is reused between files. The payload is framed and encrypted with a random secret key, and the ciphertext is stored in a custom PNG chunk together with the IV and salt. The secret key is wrapped with a lock derived from the password and hidden in the pixels. If no password is given, an empty string is used, so every file follows exactly the same path.

### Decoding

![Decode pipeline: find the custom chunk, read the wrapped key from the pixels, unwrap it with the password lock, decrypt and unpack](docs/images/decode_pipeline.svg)

Decoding runs the same steps in reverse. If the image has no custom chunk, decoding stops with an error. A wrong password is not detected at any step, see [Passwords and ghost files](#passwords-and-ghost-files).

### Hiding methods

The wrapped key can be written into the pixels in four ways. One is chosen at random for each image, and the decoder learns which from the chunk name.

PNG chunk names are 4 letters. The first three follow fixed rules that keep the chunk valid and mark it as private: two lowercase letters, then one uppercase. The fourth letter is free, so StegRB uses its range to carry the method. In `zxTr`, for example, the last letter `r` falls in the `n` to `s` range, which means Odd.

| Method | Behavior | 4th letter of chunk name |
|--------|----------|--------------------------|
| Standard | Writes each bit as it is, one per pixel | `a` to `f` |
| Inverted | Writes the opposite of each bit | `g` to `m` |
| Odd | Uses every second pixel, starting from the second | `n` to `s` |
| Even | Uses every second pixel, starting from the first | `t` to `z` |

### Payload framing

Before encryption, the payload gets a small header. The first byte decides how the rest is read:

| First byte | Meaning |
|------------|---------|
| `255` | Plain text. No extension follows. |
| `0` to `10` | A file. The value is the length of the extension, and that many extension bytes follow. |
| `11` to `254` | Never produced by the encoder. Seen only when decoding garbage, and treated as length 10. |

For example:

```
report.pdf  ->  03 | pdf | file bytes
"hello"     ->  FF | hello
```

The remaining bytes are the payload itself. Because the length is stored up front, no separator is needed, so binary data can never be mistaken for one.

## Passwords and ghost files

> [!WARNING]
> Without a password, the payload is protected only by the fact that nobody knows to look for it. Anyone with StegRB can decode the image. Use `-p` for anything that matters.

StegRB deliberately uses AES in CTR mode with no authentication tag. The decoder therefore has no way to verify a password, and a wrong one is never reported. Decoding carries on and produces unusable output, known as a ghost file:

```
$ stegrb decode -i photo_20261205143000.png -p "wrong"
Decoded successfully: photo_20261205143000_output.xxxxxRxxxx
```

An observer cannot prove that a real secret exists in the image, and cannot distinguish a failed guess from a successful one. Garbage input is also handled safely: extension lengths above 10 are capped, and any non-alphanumeric character in an extension is replaced with `x`, which is why the example above ends in `xxxxxRxxxx`.

The same behavior applies to your own mistakes. If decoding returns garbage, check the password first.

## Limits and known issues

- Only PNG files are supported.
- Multi-part extensions are cut down, e.g. `.tar.gz` is restored as `..._output.gz` and `.d.ts` as `..._output.ts`. The file contents are unaffected, only the earlier part of the extension is lost.
- The image needs at least 256 pixels to hold the key. The odd and even methods need 512, so very small images are limited to the standard and inverted methods.
- Payload size does not depend on image dimensions, since the ciphertext lives in a chunk and not in the pixels. A large payload does grow the output file considerably, which can look suspicious next to the original.
- File extensions are limited to 10 characters.
- Recompression, which many messaging apps and social platforms apply to uploaded images, may destroy the hidden data. Share the image as a file rather than as a photo.
- There is no integrity check, so a damaged image decodes to garbage in the same way a wrong password does.
- The carrier image is re-encoded by [ChunkyPNG](https://github.com/wvanbergen/chunky_png) during encoding. The output file size can differ from the original, and ancillary metadata such as embedded color profiles may not be preserved. 

## Development

```
git clone https://github.com/frozen4917/stegrb.git
cd stegrb
bundle install
bundle exec rspec
bundle exec rubocop
```

For an interactive session with the gem loaded, run `ruby bin/console`.

### Project layout

| File | Role |
|------|------|
| `lib/stegrb/crypto.rb` | Key generation, PBKDF2, key wrapping, AES-256-CTR |
| `lib/stegrb/payload_buffer.rb` | Framing the payload before encryption and reading it back |
| `lib/stegrb/chunk.rb` | Building, finding and parsing the custom PNG chunk |
| `lib/stegrb/lsb.rb` | The four pixel hiding methods |
| `lib/stegrb/encoder.rb` | The full encode pipeline |
| `lib/stegrb/decoder.rb` | The full decode pipeline |
| `lib/stegrb/cli.rb` | The Thor commands |
| `docs/images/` | The pipeline diagrams used in this README |

The encoder and decoder only return data and write the carrier image. Printing text and saving decoded files is handled in `cli.rb`.

## License

MIT. See [LICENSE.md](LICENSE.md).