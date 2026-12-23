"""Independent UART frame fixtures for the port-only RTL and gate test."""
import binascii
import struct
from pathlib import Path
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

def vector(seq, temperature, source, status, k):
    key = bytes.fromhex(k)
    iv = seq.to_bytes(12, 'big')
    aad = struct.pack('>BBHIQ', 1, 1, 0, source, 0)
    payload = struct.pack('>IIh6xQH6x', seq, 1000 + seq * 100, temperature, 0, status)
    enc = AESGCM(key).encrypt(iv, payload, aad)
    assert AESGCM(key).decrypt(iv, enc, aad) == payload
    data = b'\xa5' + iv + aad + enc
    frame = data + binascii.crc_hqx(data, 0xffff).to_bytes(2, 'big')
    assert len(frame) == 79
    return frame.hex()

if __name__ == '__main__':
    cases = [(103, -4000, 2, 1, '000102030405060708090a0b0c0d0e0f'),
             (104, 12500, 15, 3, 'ffeeddccbbaa99887766554433221100')]
    p = Path(__file__).with_name('tb_boundary.sv')
    s = p.read_text()
    for i, case in enumerate(cases):
        frame = vector(*case)
        assert f"FRAME_{i+1} = 632'h{frame};" in s, f'frame {i+1} differs'
    print('Two independent 79-byte packet fixtures verified')
