# Verification plan and evidence

| Requirement | Method | Evidence |
|---|---|---|
| Packet format and crypto | Predict all bytes using the SV model. Compare the first packet to a separately generated fixture. | `reports/xcelium_excerpt.log`, `reports/regression.log` |
| Signed input and recovery | Negative, zero and positive readings with valid traffic after rejections | 9 of 9 sign-by-outcome combinations |
| CRC rejection | Change byte 29 of a captured copy. Check that the host skips authentication. | Directed sample 3 |
| Authentication rejection | Keep the frame intact and switch the host test key. Check CRC passes and no temperature is released. | Directed sample 5 |
| Assertions | Acceptance, pulse width, idle at completion, busy state, outstanding request and authenticated release | `reports/coverage.rpt` |
| Reset and backpressure | Abort encryption, then abort a start bit. Hold a second request across the first completed packet. | Port-only RTL and gate logs |
| Interoperability | Independent Python AESGCM and CRC fixtures, nominal UART sampling and host decoder | `dv/vectors.py`, `host/demo.py` |

The original Xcelium bench is preserved in `dv/tb_xcelium.sv`. Its console excerpt came from the project owner. The coverage version adds six witness statements. Each run has 11 directed cases and 9 constrained-random cases. The first ten directed cases cover all nine combinations, so a full cross alone says little about random exploration. Simulators can choose different random transactions. The scoreboard checks all 79 bytes before each host-side fault. The two host rejection cases exercise the software-equivalent verification model. They do not establish the presence of an RTL receiver.

## Coverage review

The local Verilator run hit 406 of 412 RTL line instrumentation points. Multiple branches can share one line. The denominator excludes testbench sources. No uncovered points were removed. The raw data and per-module breakdown are included. The assertion witnesses count qualifying clock samples, so a result held high for many clocks can increment the same witness many times.

| Unhit point | Review |
|---|---|
| 114 | S-box default after all 256 binary cases. Two-state simulation cannot exercise an X/Z value. |
| 286, 559, 649, 794 | Defensive FSM default branches. No illegal state was forced. |
| 779 | TX request while UART busy. The controller normally waits for busy to drop before issuing another request. |

The six misses remain visible. This run does not prove unreachability or provide toggle, MC/DC or exhaustive state coverage. The mapped tests use zero-delay Liberty-derived functional models with Verilator. They exercise reset, backpressure and two complete known-answer packets. Static timing analysis checks delays separately. There is no SDF simulation or formal equivalence claim.

## Independent RTL rerun

The same boundary bench passed under four-state Icarus Verilog 12.0. No unknown bits were observed at the sampled outputs after reset or during byte comparisons. Icarus printed three notices that its sensitivity analysis includes all bits for constant selects in `always_*` processes. This additional run is optional and slower than the default Verilator run.

```bash
mkdir -p build
iverilog -g2012 -s tb_boundary -o build/rtl.vvp rtl/telemetry_100mhz.sv dv/tb_boundary.sv
vvp build/rtl.vvp
```

## Replay a simulated UART link

The separate `tb_capture` wrapper records the input fields at each ready/valid handshake. It samples the serial output at the nominal 115,200 baud bit period. Its capture is independent of the SystemVerilog packet predictor. Each CSV row includes the expected signed reading, the selected host test mode and all 79 raw bytes. Host mode 0 is clean, mode 1 injects a CRC fault into a copy, and mode 2 changes the host key. Mode is a test label outside the actual UART frame.

Run `python3 host/replay.py` with the project dependencies installed. The program verifies every unmodified frame using a standard Python AESGCM library and compares each decoded field with the value accepted by the DUT. The second pass for that row reproduces the selected host fault and checks whether the receiver accepts or rejects the frame. For fresh captures, run `bash run.sh capture`. The raw packet check and the fault decision serve different purposes. A clean raw frame can correctly lead to a rejection when the verification environment applies the selected fault.

The published bench and Verilator log express the random seed in hexadecimal. Its numeric value is unchanged.
