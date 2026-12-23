# Telemetry interface and wire contract

The transmitter is one synchronous IP block. A system controller supplies the clock, active-high synchronous reset, samples, keys, IVs and schedule. UART runs continuously once transmission starts. There is no receive port, external acknowledgement, clock-domain crossing circuit or analog sensor.

## Transaction timing

1. Assert `sample_valid` with the complete sample and cryptographic inputs. Keep them stable until a rising edge with `sample_ready` high.
2. Change the inputs after the acceptance edge if needed. The transmitter uses captured values. A second sample may be presented while busy and must be held.
3. `packet_done` pulses for one clock at the end of local transmission. It can coincide with acceptance of the next request. It says nothing about host reception.
4. Reset aborts any in-flight sample. The testbench discards the partial packet and starts capture again with the next request. Real hosts need a framing and timeout policy for a truncated stream.

The application target is one sample per 100 ms. The testbench drives requests consecutively and checks latency against this budget. There is no 100 ms scheduler in the RTL. The 100 MHz clock uses an integer divider of 868 clocks per bit for 115,200 baud. Each frame uses 790 nominal bit periods and includes additional cycles for encryption and byte handshakes. The port-only monitor samples with the ideal 115,200 bit period independently of the divider.

## Frame

Byte offsets are inclusive. Each UART character has one start bit, eight data bits sent least-significant bit first and one stop bit. The wire carries multibyte fields most-significant byte first.

| Bytes | Width | Meaning |
|---|---:|---|
| 0 | 1 | Marker 0xA5 |
| 1–12 | 12 | Externally supplied IV |
| 13–28 | 16 | Authenticated metadata, version 1, type 1, two zero bytes, 32-bit sensor ID and eight zero bytes |
| 29–60 | 32 | Two ciphertext blocks |
| 61–76 | 16 | AES-128-GCM tag |
| 77–78 | 2 | CRC-16/CCITT-FALSE of bytes 0–76, polynomial 0x1021, initial 0xFFFF, no reflection or final XOR |

The authenticated plaintext carries a 32-bit sequence number at offset 0, a 32-bit millisecond timestamp at offset 4, signed centi-degrees Celsius at offset 8, fourteen zero bytes, a 16-bit status at offset 24 and six zero bytes. Status bit 0 indicates sensor validity. A frame may authenticate while its sensor status says the sample is invalid. The SystemVerilog host's valid flag concerns packet delivery.

## Integration limits

The key and IV in the testbench are deterministic fixtures. A deployed design needs external key provisioning and an IV policy that prevents reuse for each key across reset and power loss. The demonstration checks the format and authentication of a single frame. Freshness and replay checks remain a host or system responsibility. No side-channel, tamper-resistance, environmental or hardware certification is claimed.
