"""Generate original simulation symbols using an independent QR encoder."""
from pathlib import Path
import qrcode
from qrcode.util import MODE_8BIT_BYTE, MODE_NUMBER, QRData

out = Path("build")
out.mkdir(exist_ok=True)

def write_symbol(name, mask, payload, mode):
    qr = qrcode.QRCode(version=2, error_correction=qrcode.constants.ERROR_CORRECT_L,
                       box_size=1, border=0, mask_pattern=mask)
    qr.add_data(QRData(payload, mode=mode))
    qr.make(fit=False)
    bits = [int(bit) for row in qr.get_matrix() for bit in row]
    assert len(bits) == 625
    (out / name).write_text("".join(map(str, reversed(bits))) + "\n", encoding="ascii")

for mask in range(8):
    write_symbol(f"qr_mask_{mask}.mem", mask, "QR RTL!", MODE_8BIT_BYTE)
write_symbol("qr_invalid.mem", 0, "12345", MODE_NUMBER)
write_symbol("qr_long.mem", 0, "0123456789ABCDEFGHIJKLMNOPQRSTUV", MODE_8BIT_BYTE)
