"""Recheck serialized DUT traffic, then reproduce the testbench's host outcomes."""
import csv
from collections import Counter
from pathlib import Path
from cryptography.exceptions import InvalidTag
from receiver import Reading, decode

def replay(path):
    key = bytes(range(16))  # Published test fixture
    with open(path, newline="", encoding="ascii") as f:
        rows = list(csv.DictReader(f))
    if len(rows) != 20:
        raise ValueError(f"Expected 20 packets, got {len(rows)}")
    bins = Counter()
    for position, row in enumerate(rows, 1):
        seq, stamp, sensor, temp, status, mode = (int(row[field]) for field in
            ("sequence", "timestamp_ms", "sensor_id", "centi_c", "status", "mode"))
        wire = bytes.fromhex(row["wire_hex"])
        expected = Reading(sensor, seq, stamp, temp, status)
        if seq != position or mode not in (0, 1, 2) or wire[1:13] != seq.to_bytes(12, "big"):
            raise ValueError(f"Unexpected sequence, IV or test mode at row {position}")
        # Always check the unmodified UART output first, even in a rejection case.
        if decode(wire, key) != expected:
            raise ValueError(f"Decoded data differs from the accepted input at row {position}")
        copy = bytearray(wire)
        if mode == 1:
            copy[29] ^= 1
        try:
            reading = decode(bytes(copy), bytes(range(16,32)) if mode == 2 else key)
        except InvalidTag:
            outcome = "auth"
        except ValueError as e:
            if str(e) != "CRC mismatch":
                raise
            outcome = "crc"
        else:
            if reading != expected:
                raise ValueError(f"Delivered data mismatch at row {position}")
            outcome = "delivered"
        if outcome != ("delivered", "crc", "auth")[mode]:
            raise ValueError(f"Wrong decision at row {position}: {outcome}")
        bins[((temp>0)-(temp<0), outcome)] += 1
        result = f"delivered {reading.centi_c/100:+.2f} C, status=0x{reading.status:04x}" if outcome=="delivered" else f"{outcome.upper()} rejection"
        print(f"Packet {seq:02d}  sensor {sensor:02d}  {result}")
    if len(bins) != 9:
        raise ValueError("Missing sign by outcome bins")
    print("Host outcomes", {k:sum(bins[s,k] for s in (-1,0,1)) for k in ("delivered","crc","auth")})
    print("WIRE REPLAY PASS 20 authenticated raw packets, 1580 bytes, 20 expected host decisions, 9/9 bins")

if __name__ == "__main__":
    replay(Path(__file__).resolve().parents[1]/"reports"/"wire.csv")
