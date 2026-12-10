# Rotation-Aware QR Code Decoder RTL

A Verilog decoder for Version 2-L Byte-mode QR symbols in a 64 × 64 binary image. It reads the image through a one-bit SRAM interface, identifies the position and orientation of each supported symbol, removes the QR mask, and emits payload bytes and coordinates.

```text
Image SRAM -> finder and orientation -> symbol capture -> unmask and decode -> byte output
```

## Original implementation

| RTL | Responsibility |
| --- | --- |
| [`qrcode_image_decoder.v`](rtl/qrcode_image_decoder.v) | Original student controller and datapath, with a portable public top-level interface |
| [`find_location.v`](rtl/find_location.v) | Finder scan, orientation checks, and discovery of subsequent symbols |
| [`store.v`](rtl/store.v) | Orientation-aware image reads and 25 × 25 symbol capture |
| [`read_text.v`](rtl/read_text.v) | Text-length handling and byte extraction |
| [`qr_v2l_payload.sv`](rtl/qr_v2l_payload.sv) | Standalone masked-payload path for isolated testing |

Pulse `start` for one rising edge after releasing active-low synchronous reset. The memory model supplies the pixel at `sram_raddr` combinationally, with one meaning a dark module. The controller samples the input internally. Sample `decode_text` and `loc_x/loc_y` when `valid` is high. The reported location follows the symbol orientation and names the corner corresponding to its unrotated top-left corner. `finish` marks the end of the image scan.

The design expects intact QR modules. Error correction and other QR versions or encoding modes are outside the implementation scope.

## Run the verification

With Python 3, Icarus Verilog, and GNU Make, run from the repo root:

```sh
python -m pip install -r tb/requirements.txt
make test PYTHON=python
```

| Bench | Checks |
| --- | --- |
| [`image_decoder_tb`](tb/image_decoder_tb.sv) | Independently encoded SRAM images covering four orientations, two separate symbols in one image, empty input, ordered payload bytes, coordinates, and completion |
| [`payload_tb`](tb/payload_tb.sv) | All eight masks on aligned symbols, the largest Version 2-L Byte-mode payload, and rejection of numeric mode |

The generators create every simulation input under `build/`. The tests use a Python QR encoder as the independent stimulus source.

## Archived results

The original project record documents a pass in its highest-difficulty test group, which includes multiple symbols, rotation, variable position, and noisy backgrounds. The archived total was **2,978,474 cycles across that group**. The synthesis constraint was **3 ns**, and the recorded synthesized cell area was **16,700.89** in the synthesis report's area units. The public synthetic regressions above are a separate set of reproducible checks.

Academic digital IC design project. The public files contain the student-written decoder implementation and a separately written interface. Course handouts, the teaching header, original test data, and technology-specific synthesis outputs are excluded.
