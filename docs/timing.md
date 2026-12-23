# Why the 100 MHz timing results change

The target is one rising edge every 10 ns. The block has one clock. Both checks reserve 0.20 ns of uncertainty. The external timing assumptions are in [the SDC](../flow/telemetry_opensta.sdc). The same clock and external budgets apply across stages. Real interfaces need budgets from the surrounding SoC.

## Read the first violation

The first path in [before_hold.rpt](../reports/prelayout/before_hold.rpt) goes from the clocked output of DFF `_34654_` to `packet_done`. The earliest transition arrives at 0.1410 ns. The minimum output delay is −0.10 ns, so the external hold requirement is 0.10 ns. Adding 0.20 ns uncertainty gives a required arrival of 0.3000 ns. Hold slack is arrival minus required, or **−0.1590 ns**. The next path to `uart_tx_line` has the same issue.

A slower clock would leave this same-edge check unresolved. In the illustrative pre-layout experiment, the script added non-inverting buffers at the endpoints of short paths. It checked connectivity after inserting 8,154 buffers. The [worst hold slack](../reports/prelayout/hold.rpt) became **+0.0050 ns**. Five picoseconds of margin in one ideal-clock model is fragile.

## Why setup improved during placement

For setup, subtract arrival time from required time. The first [mapped setup path](../reports/prelayout/setup.rpt) runs from `_35455_` to `_35897_`. Data arrives at 8.1755 ns, against 9.7534 ns required, giving **+1.5779 ns**. Three gates on this path account for about 7.22 ns. The table counts direct load pins on their outputs in the mapped and global-routing netlists.

| Instance | Mapped gate | Mapped loads | After physical repair | Direct loads |
|---|---|---:|---|---:|
| `_30811_` | NOR2_X1 | 101 | NOR2_X1 | 3 |
| `_30855_` | NOR2_X1 | 134 | NOR2_X2 | 11 |
| `_27416_` | AOI21_X1 | 58 | AOI21_X1 | 1 |

OpenROAD rebuilt parts of the fanout trees and resized cells. The first [global setup path](../reports/physical/global_setup.rpt) is then the combinational path from `reset` to `sample_ready`. The ready signal is explicitly masked during reset. The path has 8.8000 ns required and 1.4282 ns arrival. This makes the **+7.3718 ns** figure an I/O timing result. Subtracting it from the period to estimate an internal maximum clock frequency would be misleading.

## Why there are two buffer counts

The physical experiment starts with the original 18,062-cell mapping. It builds the clock tree before its own timing repair. After CTS the hold slack was −0.1966 ns. The layout run used a 0.060 ns hold repair target and inserted 12,486 hold buffers. The estimated area grew from about 28,668 to 38,634 µm², roughly 34.8%. The pre-layout buffers and physical buffers belong to **alternative experiments**. Their counts cannot be added.

At global routing the worst [hold path](../reports/physical/global_hold.rpt) is from `_35315_` to `_35885_`. The arrival is about 0.4833 ns. The required time is about 0.4275 ns with clock-tree delay, hold uncertainty and the capture register's library hold time. The resulting slack is **+0.0558 ns**.

The large buffer cost makes the next engineering step a review of the assumed clock uncertainty, min/max libraries, actual IO timing, short paths and clock skew. Preserve justified margins. Compare area, power, worst slack and total negative slack after extraction for each candidate. Do not relax an interface budget simply to make a timing report green.

## What the tests establish

The system sends one 79-byte frame in 6.861195 ms. At 115,200 baud with ten bits per character, the ideal serial time is about 6.858 ms. The added 40 encryption clocks cost 0.0004 ms. The UART dominates the latency. A 100 ms interval comes from the external sampling specification. It is not an on-chip timer.

The delay-free gate test checks the same pin behavior as the RTL stress test. STA calculates timing against the constraints separately. Neither establishes multi-corner, extracted signoff, clock-domain crossing safety or board operation.
