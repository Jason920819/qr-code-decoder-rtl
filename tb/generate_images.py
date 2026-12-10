"""Generate 64x64 SRAM images with independent Version 2-L QR symbols."""
from pathlib import Path

import qrcode
from qrcode.util import MODE_8BIT_BYTE, QRData

OUT = Path("build")
OUT.mkdir(exist_ok=True)


def write_frame(filename, symbols):
    image = [[0] * 64 for _ in range(64)]
    for payload, x, y, turns, mask in symbols:
        qr = qrcode.QRCode(version=2, error_correction=qrcode.constants.ERROR_CORRECT_L,
                           box_size=1, border=0, mask_pattern=mask)
        qr.add_data(QRData(payload, mode=MODE_8BIT_BYTE))
        qr.make(fit=False)
        symbol = qr.get_matrix()
        for _ in range(turns):
            symbol = list(map(list, zip(*symbol[::-1])))
        for row, values in enumerate(symbol):
            for col, value in enumerate(values):
                image[y + row][x + col] = int(value)
    (OUT / filename).write_text("".join(f"{pixel}\n" for row in image for pixel in row),
                                encoding="ascii")


for rotation in range(4):
    write_frame(f"frame_{rotation}.mem", [("QR RTL!", 6, 8, rotation, rotation)])
write_frame("frame_multi.mem", [("ALPHA", 4, 5, 0, 3), ("BETA", 35, 33, 1, 5)])
write_frame("frame_blank.mem", [])
