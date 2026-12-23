# Secure UART telemetry ASIC

**SystemVerilog · AES-128-GCM · CRC-16 · 100 MHz · RTL to GDSII**

A temperature sensor reports a signed reading, timestamp, sequence number and status to a host. The transmitter captures one sample, encrypts the payload, authenticates the sensor metadata and sends a 79-byte UART frame at 115,200 baud. The host checks the CRC and authentication tag before releasing the reading.

[Project brief](Secure_UART_Final.pdf) · [Open in Colab](https://colab.research.google.com/github/chinmayee1a/SECURE-UART-FOR-TELEMETRY-ASIC-FLOW/blob/main/Secure_UART_ASIC.ipynb) · [Run the demo](docs/demo.md) · [Wire format](docs/interface.md) · [Verification plan](docs/verification.md) · [Reproduce the flow](docs/reproduce.md)

<p align="center">
  <img src="artifacts/layout.png" alt="Routed metal layers of the temperature telemetry transmitter in KLayout" width="465">
  <br>
  <em>Final GDSII readback in KLayout · 302.365 µm square · Nangate45</em>
</p>

## Results

| Check | Result | Evidence |
|---|---|---|
| UART latency | 6.861195 ms per packet against a 100 ms reporting budget | [Xcelium log](reports/xcelium_excerpt.log) |
| Packet scoreboard | 20/20 scenarios passed and 1,580 bytes checked | [Captured traffic](reports/wire.csv) · [Host replay](reports/replay.log) |
| Coverage | 9/9 temperature-sign × host-outcome bins and 406/412 RTL line points (98.54%) | [Coverage breakdown](reports/coverage.rpt) |
| Gate-level simulation | Reset during encryption and serial transmission, then two complete frames under backpressure | [Routed gate test](reports/routed_boundary.log) |
| Yosys mapping | 18,062 cells including 1,884 D flip-flops before hold repair | [Cell report](reports/prelayout/mapping.rpt) |
| Extracted STA at 100 MHz | +7.3698 ns setup and +0.0541 ns hold, zero total negative slack | [Setup](final_sta/setup.rpt) · [Hold](final_sta/hold.rpt) · [Constraints](final_sta/telemetry_opensta.sdc) |
| Routing and layout | Zero reported OpenROAD route violations and zero items in the final FreePDK45 KLayout run | [OpenROAD](reports/physical/eco_drc.log) · [KLayout](reports/physical/klayout.log) |

## Run the receiver in two minutes

Use Python 3.12 in a virtual environment. The receiver reads recorded UART bytes, so this demo requires no hardware or synthesis tools.

```bash
python3 -m pip install cryptography==50.0.0
python3 host/demo.py
python3 host/replay.py
```

The replay decodes each unmodified frame and checks the reading against the accepted sensor input. It then checks the expected host decision for a clean frame, a damaged copy, or a mismatched test key. Look for `WIRE REPLAY PASS` and all nine coverage bins.

For a browser-only walkthrough, open the [Colab notebook](Secure_UART_ASIC.ipynb) and run the first three code cells. They review saved results and execute the receiver. The later sections rebuild the design. The quick review was tested locally. The full Colab rebuild remains unverified.

## Simulate on EDA Playground

1. Select SystemVerilog and Cadence Xcelium in [EDA Playground](https://www.edaplayground.com/).
2. Put [telemetry_100mhz.sv](rtl/telemetry_100mhz.sv) in Design and [tb_xcelium.sv](dv/tb_xcelium.sv) in Testbench.
3. Use `-top tb_asic_telemetry -access +rw -timescale 1ns/1ps` and run the simulation.

In the [recorded Xcelium run](reports/xcelium_excerpt.log), seven frames were delivered, four were rejected on CRC and nine failed authentication as expected. The regression includes 11 directed and nine constrained-random transactions. Counts can differ between simulators. The scoreboard checks the transmitted bytes before host-side fault injection.

For the pin-level stress test, switch the testbench to [tb_boundary.sv](dv/tb_boundary.sv) and set the top to `tb_boundary`. The test aborts two transfers and checks two complete packets after reset. It runs against both the RTL and the zero-delay gate models.

## Architecture

```mermaid
flowchart TD
  A["Sample, key and IV"] --> B["Ready/valid capture"]
  B --> C["Payload and sensor metadata"]
  C --> D["AES-128-GCM"]
  D --> E["Frame sequencer"]
  E --> F["CRC-16 accumulator"]
  F --> E
  E --> G["UART transmitter · 8N1"]
  G --> H["Serial monitor"]
  H --> I["Byte scoreboard"]
  H --> J["Host CRC and authentication checks"]
```

The [RTL](rtl/telemetry_100mhz.sv) implements the transmitter. The SystemVerilog testbench and [Python receiver](host/receiver.py) model the receiving end. The AES engine splits each round across two cycles. The extra 40 clocks per packet cost 400 ns at 100 MHz. UART serialization accounts for most of the packet time. GHASH processes eight bits per step.

## Two implementation decisions

**Hold repair.** The earliest `packet_done` transition arrived 159 ps too early in the initial mapping. The pre-layout experiment added 8,154 buffers. A separate physical run started from the original mapping, built the clock tree and inserted 12,486 hold buffers. Cell area increased by about 34.8% during physical repair. See the [timing analysis](docs/timing.md) for the path calculations and tradeoffs.

**Clock antenna repair.** KLayout caught a metal-5 antenna ratio of 466.40 against a limit of 300. Moving three clock-wire sections to metal 6 reduced the ratios to 245.45 on metal 5 and 223.80 on metal 6. The revised design passed the repeated gate simulation, extraction, STA and layout checks. See the [before-and-after evidence](docs/postroute.md) and [geometry report](reports/physical/clock_geometry.rpt).

## Final implementation files

These files come from the same post-repair run as the timing and layout reports. The GDS includes the corrected clock route. Download and decompress the layout, then open `telemetry.gds` in KLayout and select `secure_uart_telemetry_tx`.

| File | Use |
|---|---|
| [GDSII](artifacts/telemetry.gds.gz) | Inspect the final 302.365 µm square layout |
| [DEF](artifacts/filled.def.gz) | Review placement, fillers and routed interconnect |
| [SPEF](artifacts/routed.spef.gz) | Inspect the extracted resistances and capacitances |
| [Gate netlist](artifacts/routed.v.gz) | Follow the paths from the timing reports back to cell instances |

Run `sha256sum -c artifacts/SHA256SUMS` from the repository root to check the four compressed files.

## Rebuild and scope

The [reproduction guide](docs/reproduce.md) covers Verilator, Yosys, OpenSTA, OpenROAD, OpenRCX and KLayout. The [machine-readable summary](reports/results.json) distinguishes the final results from the [pre-repair evidence](reports/before_eco/). The scripts generate the GDS, DEF, SPEF and gate netlists under `artifacts/`. Local tool installations and restart databases stay out of version control.

The results cover one educational Nangate45 typical corner at 1.10 V and 25 °C. The project does not establish foundry signoff, LVS, multi-corner timing or board performance. The surrounding system supplies samples, manages keys and unique IVs, and handles replay protection. All example keys are public simulation fixtures.

Developed by **Chinmayee Narayan**. [MIT license](LICENSE) · [Nangate45 technology notice](docs/Nangate45-source.md)
