# Reproduction guide

## Fastest path on EDA Playground

Select SystemVerilog and Cadence Xcelium. Use the full contents of `rtl/telemetry_100mhz.sv` as the only Design source. Replace the Testbench pane with **one** of the files below. The regression files define the same top and should be used separately. Leave UVM off.

| Testbench | Compile options | Check |
|---|---|---|
| `dv/tb_xcelium.sv` | `-top tb_asic_telemetry -access +rw -timescale 1ns/1ps` | 20 packets, 1,580 bytes, 9/9 sign × outcome bins |
| `dv/tb_asic_telemetry_dv.sv` | `-top tb_asic_telemetry -access +rw -timescale 1ns/1ps` | Same checks with six additional cover properties |
| `dv/tb_boundary.sv` | `-top tb_boundary -access +rw -timescale 1ns/1ps` | 4 accepted, 2 reset aborts, 2 completions, 158 bytes |

For the boundary test add `+waves` to Run Options if a waveform is needed. The VCD includes only selected pins. Open EPWave and inspect `sample_valid` remaining high until `sample_ready` rises. The two completed transfers carry −40.00 °C and +125.00 °C with different test keys. A simulator that shortens the run will not print the final PASS line.

## Colab

Open the accompanying notebook with **File → Upload notebook** in a new CPU session. The source snapshot is included. Run the first three code cells for the quick review, live Python decoding and post-route evidence. Continue through section 2 for new RTL tests and serial capture. Continue through the final cell to regenerate and download the evidence. First-run installation, mapping, compilation, routing and layout checks can take time. Download the ZIP before disconnecting.

## Linux x86-64

The reference environment used Python 3.12, gcc/g++ 14, GNU Make, Tcl 8.6, curl and dpkg-deb. Use an isolated Python environment. Several gigabytes of free disk space are needed. The scripts fetch versioned tool packages and verify hashes for the platform, OpenSTA and external flow utilities. The clock and budgets are set in `flow/telemetry_opensta.sdc` before any timing operation.

```bash
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install -r requirements.txt
bash run.sh all
```

Run the flow in a working copy. The scripts write into `build/` and refresh local evidence under `reports/` and `artifacts/`. The optional notebook collects a new ZIP. To focus on a stage, run these commands in order.

| Command | Output |
|---|---|
| `bash run.sh dv` | Python host demo, independent fixtures, RTL stress and instrumented regression |
| `bash run.sh capture` | Independent capture of all 20 UART frames and Python host replay |
| `bash run.sh map` | Mapped netlist, pre-layout timing, illustrative hold repair, Liberty-derived gate models |
| `bash run.sh gates` | Functional simulation of the mapped and hold-repaired gates |
| `bash run.sh route` | Layout database, placement, CTS, routing, extraction and database reload |
| `bash run.sh routed` | Functional simulation of the routed Verilog netlist |
| `bash run.sh stream` | GDS, layer preview and KLayout rule report |
| `bash run.sh report` | Summary checks, reports and implemented files |

For the same input netlist and constraints, `FROM_STAGE=repaired bash run.sh route` resumes after hold repair if that database exists. Use a fresh build after changes to any RTL or timing inputs. A positive placement estimate can change after routing. Review the extracted reports and tool warnings.

## Provenance

The telemetry RTL used here is separate from the original loopback project. The old Genus reports do not characterize this transmitter. The external platform and KLayout utilities come from [OpenROAD-flow-scripts](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts). Download paths and hashes are in `flow/resources.json`. The Nangate45 platform notice and license are in this directory. Tool and library licenses remain with their respective authors. Generated layout files contain the example cell geometries.
