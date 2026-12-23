"""Decode one complete 79-byte frame in software. Lab and interoperability use."""
import binascii
import struct
from dataclasses import dataclass
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

@dataclass(frozen=True)
class Reading:
    sensor_id: int
    sequence: int
    timestamp_ms: int
    centi_c: int
    status: int

    @property
    def sensor_valid(self):
        return bool(self.status & 1)

def decode(frame: bytes, key: bytes) -> Reading:
    """The caller supplies a framed packet and key. Enforce replay policy separately."""
    if len(key) != 16:
        raise ValueError('A 16-byte AES-128 key is required')
    if len(frame) != 79 or frame[0] != 0xa5:
        raise ValueError('Invalid packet length or marker')
    if binascii.crc_hqx(frame[:77], 0xffff) != int.from_bytes(frame[77:], 'big'):
        raise ValueError('CRC mismatch')
    aad = frame[13:29]
    # The library raises InvalidTag before the caller can see unauthenticated data.
    data = AESGCM(key).decrypt(frame[1:13], frame[29:77], aad)
    version, kind, reserved, sensor, tail = struct.unpack('>BBHIQ', aad)
    if (version, kind, reserved, tail) != (1, 1, 0, 0):
        raise ValueError('Unsupported format')
    if any(data[10:24]) or any(data[26:]):
        raise ValueError('Nonzero reserved payload')
    seq, ts, temp, status = struct.unpack('>IIh14xH6x', data)
    return Reading(sensor, seq, ts, temp, status)
