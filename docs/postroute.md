# Reading the routed results

The hardware block is `secure_uart_telemetry_tx`. It runs on a 10 ns clock with a nominal 115,200-baud UART. OpenROAD loaded the retained post-repair placement and clock tree, generated global guides and completed detailed routing. OpenRCX extracted the signal and clock wires. OpenROAD then inserted fillers and opened the filled database in a separate process. That timing run used propagated clocks and reloaded the SPEF. The maximum and minimum slack matched the first extracted run to four decimal places.

## Closing the clock antenna violation

The first detailed route passed the router's own spacing and connectivity checks, but the independent KLayout run produced [one METAL5_ANTENNA marker](../reports/before_eco/klayout.lyrdb). The affected net runs from the external clock pin to the input of `clkbuf_0_clk`. The rule compares the metal surface connected to a gate with the gate area. Here the metal-5 area was 19.2388 µm² and the gate area was 0.04125 µm², giving 466.40 against a limit of 300.

Only this wire changed. Three sections totaling 65.52 µm moved from metal 5 to metal 6 through six additional via-5 cuts. This uses short stretches in the nonpreferred direction on metal 6. It adds via resistance and consumes an extra layer. No gate, clock endpoint, placement, RTL, clock period or I/O constraint changed. The new route must be re-extracted because the interconnect changed. The [clock DEF](../physical/clock_patch.def) applies only to the recorded floorplan. The script checks the original DEF checksum before using it.

| Geometry | Area | Area divided by gate area |
|---|---:|---:|
| Original metal 5 | 19.2388 µm² | 466.3952 |
| Revised metal 5 | 10.1248 µm² | 245.4497 |
| Revised metal 6 | 9.2316 µm² | 223.7964 |

[Geometry inspection](../reports/physical/clock_geometry.rpt) confirmed both ratios and via overlap. The [final KLayout log](../reports/physical/klayout.log) records zero rule violations after the repair. OpenROAD also produced an empty [final route report](../reports/physical/route_drc.rpt) when it rechecked the revised geometry. The physical database was rebuilt from the modified DEF, then exported again. The re-export matched the input patch byte for byte. The prior and revised Verilog files differ only in the order of internal wire declarations. Both the extracted and reloaded timing checks were repeated on the revised design.

## First path in each report

| Check | Path | Calculation | Result |
|---|---|---|---:|
| [Overall setup](../reports/physical/reload_setup.rpt) | `reset` to `sample_ready` | 8.8000 ns required − 1.4302 ns arrival | +7.3698 ns |
| [Internal setup](../reports/physical/register_max.rpt) | `byte_index[0]` to `tx_crc[13]` | Data arrives at 1.9096 ns on the selected byte and CRC update path | +8.0786 ns |
| [Hold](../reports/physical/reload_hold.rpt) | `encryption.iv[82]` to its own D input | 0.4701 ns arrival − 0.4160 ns required | +0.0541 ns |

The setup path with the least margin is at the interface. The design masks ready during reset, so this combinational path exists even when no sensor transfer is pending. The internal setup report starts at DFF `_34655_` and ends at `_34900_`. This path includes byte selection and the CRC update. The saved Verilog names link those instances to the byte counter and the CRC register.

The shortest path, at `_34873_`, passes through a multiplexer and four hold buffers before returning to the same register. A register can feed back its current value when no update is requested. Such a short feedback path can determine a hold limit. The reported hold margin is 54.1 ps, 1.7 ps below the global routing estimate. Total negative slack is 0.0000 ns on both checks. This is a typical-corner result.

## Extraction coverage

The [raw annotation report](../reports/physical/annotation.rpt) lists 1,991 unannotated drivers. [A separate check](../flow/annotation_check.py) matched all **31,799 loaded signal and clock nets** in the filled DEF to SPEF records. The 1,991 exceptions comprise 1,769 single-pin nets on unused outputs and 222 unwired dummy clock-load cell outputs. The raw report lists zero partially unannotated drivers. See [the classification](../reports/physical/annotation_check.rpt).

## Physical checks

| Item | Result |
|---|---|
| Block outline | 302.365 µm × 302.365 µm |
| Placed area before fillers | 38,634 µm² at approximately 45% core utilization |
| Functional and physical instances | 31,551 before fillers plus 25,516 fillers |
| Detailed signal routing | 422,272 µm total wire length at initial routing. The revised path adds six via cuts to the original 212,004. |
| Initial router violations across passes | 19,183 → 10,171 → 9,378 → 870 → 123 → 2 → 0 |
| Grid connectivity | Both VDD and VSS connected after fill |
| Reopened GDS | One top cell and 65 cell definitions. No missing or orphaned cell masters |
| Power | About 16.3 mW using the tool's vectorless assumptions. No measured workload or silicon power is claimed |

OpenROAD reported zero net and pin antenna violations. Its LEF technology file provides no antenna ratios, limiting the significance of that check. Review the separate [KLayout report](../reports/physical/klayout.lyrdb) and [its log](../reports/physical/klayout.log). The educational rule deck is preserved by URL and hash. Its off-grid section contains commented-out checks. An empty rule report alone cannot establish manufacturing readiness.

KLayout warns that the DEF unit is 0.5 nm and the GDS reader uses 0.1 nm. The stream script compares the reloaded physical dimensions to the DEF die outline. Both measured 302.365 µm per side. The [stream log](../reports/physical/stream.log) records this validation. OpenRCX also warns that its extraction model option is deprecated. The pinned version accepted the option and produced the checked SPEF.

The [routed functional simulation](../reports/routed_boundary.log) ran from a new Verilator build of the final physical netlist. The [comparison](../reports/netlist_comparison.log) records both SHA-256 digests and checks the interface and connections after sorting only the internal wire declarations. These checks exercise functional behavior at zero delay and do not establish formal equivalence or delay-annotated behavior.

## What an implementation team would do next

Verify the real clock and I/O budgets with the system owner, then check min and max process, voltage, temperature and interconnect corners. Examine the hold margin and area cost of the 12,486 delay buffers across those corners. Run equivalence, DFT checks, activity-based power analysis, rail analysis, LVS and foundry-qualified physical verification with a manufacturable technology. The supplied platform is for education.
