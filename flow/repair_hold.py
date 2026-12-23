"""Educational Nangate45 netlist hold repair for this mapped single-clock design."""
from collections import Counter
from pathlib import Path
import re
import subprocess
import sys

sta = sys.argv[1]
netlist = Path("telemetry_before_hold.v").read_text()
candidate = Path("telemetry_mapped.v")
source_tcl = Path("all_hold.tcl")
source_tcl.write_text("""read_liberty NangateOpenCellLibrary_typical.lib
read_verilog telemetry_mapped.v
link_design secure_uart_telemetry_tx
read_sdc telemetry_opensta.sdc
report_checks -path_delay min -slack_max 0.01 -group_count 5000 -endpoint_count 1 -digits 4 -format full > all_hold.rpt
""")
endpoints = re.compile(r"^Endpoint:\s+(\S+)\s+\((.*?)\).*?([-+]?[0-9]+\.[0-9]+)\s+slack \([A-Z]+\)", re.M | re.S)
cells = re.compile(r"(^  )(\w+)\s+(_\d+_)\s*\((.*?)\n  \);", re.M | re.S)
outputs = {"packet_done", "sample_ready", "uart_tx_line"}
serial = 0
added = Counter()

for iteration in range(24):
    candidate.write_text(netlist)
    result = subprocess.run([sta, "-exit", str(source_tcl)], capture_output=True, text=True, check=True)
    if re.search(r"^(?:Error|Warning):", result.stdout + result.stderr, re.M):
        raise RuntimeError(result.stdout + result.stderr)
    paths = [(name, desc, float(slack)) for name, desc, slack
             in endpoints.findall(Path("all_hold.rpt").read_text()) if float(slack) < 0.005]
    if not paths:
        print("Hold repair converged. Inserted", sum(added.values()), "buffers.")
        sys.exit(0)
    print("Iteration", iteration, "endpoints", len(paths), "worst", min(v for _, _, v in paths), flush=True)
    by_ff = {name for name, desc, _ in paths if "flip-flop" in desc}
    by_output = {name for name, desc, _ in paths if "output port" in desc}
    if len(by_ff) + len(by_output) != len(paths) or not by_output <= outputs:
        raise RuntimeError("Unexpected hold endpoint in this design")
    new_wires = []
    new_cells = []
    seen = set()
    def buffer(source, dest=None):
        global serial
        serial += 1
        if dest is None:
            dest = f"hold_net_{serial}"
            new_wires.append(dest)
        new_cells.append(f"  BUF_X1 hold_buf_{serial} (.A({source.strip()} ), .Z({dest}));")
        return dest
    def edit_ff(match):
        _, kind, name, pins = match.groups()
        if name not in by_ff:
            return match.group()
        if kind != "DFF_X1":
            raise RuntimeError(f"Unsupported flip-flop {kind} on {name}")
        seen.add(name)
        added[name] += 1
        rewritten, matched = re.subn(r"\.D\(([^\n)]*)\)",
                                     lambda m: f".D({buffer(m.group(1))})", pins, count=1)
        if matched != 1:
            raise RuntimeError(f"Missing D pin on {name}")
        return f"  {kind} {name} ({rewritten}\n  );"
    netlist = cells.sub(edit_ff, netlist)
    if seen != by_ff:
        raise RuntimeError(f"Missing mapped instance(s): {by_ff - seen}")
    for name in sorted(by_output):
        # Rename the internal output net in instance connections and assigns,
        # keeping its port declaration. The buffer alone drives the port.
        alias = f"hold_out_{name}_{iteration}"
        new_wires.append(alias)
        reference = re.compile(r"(?<![\w$])" + re.escape(name) + r"(?![\w$])")
        netlist = "\n".join(reference.sub(alias, line) if
                           (line.lstrip().startswith((".", "assign ")) or
                            re.match(r"\s*BUF_X1 hold_buf_", line)) else line
                           for line in netlist.splitlines()) + "\n"
        buffer(alias, name)
        added[name] += 1
    # Declarations precede added instances. This file is a single flattened module.
    netlist = netlist.replace("endmodule", "".join(f"  wire {w};\n" for w in new_wires)
                              + "\n".join(new_cells) + "\nendmodule", 1)

raise RuntimeError("Hold repair failed to reach its target")
