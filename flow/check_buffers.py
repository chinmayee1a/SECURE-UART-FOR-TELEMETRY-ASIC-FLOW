"""Check that the repaired netlist only adds non-inverting buffers to the logic."""
from pathlib import Path
import re

def parse(path):
    s = Path(path).read_text()
    pattern = r"^\s{2}(\w+)\s+(\w+) \((.*?)\);"
    ports = lambda body: {name: "".join(net.split()) for name, net in re.findall(r"\.(\w+)\(([^()]*)\)", body)}
    return s, {name: (kind, ports(body)) for kind, name, body in re.findall(pattern, s, re.M | re.S)}

before_txt, before = parse("telemetry_before_hold.v")
after_txt, after = parse("telemetry_mapped.v")
added = {name: cell for name, cell in after.items() if name not in before}
assert added and all(kind == "BUF_X1" and set(pins) == {"A", "Z"} for kind, pins in added.values())
assert set(before) <= after.keys()
drivers = {pins["Z"]: pins["A"] for _, pins in added.values()}
assert len(drivers) == len(added)

def normalize(net):
    visited = set()
    while net in drivers:
        assert net not in visited, "Added buffers form a loop"
        visited.add(net)
        net = drivers[net]
    return re.sub(r"hold_out_(sample_ready|packet_done|uart_tx_line)_\d+", r"\1", net)

for name, (kind, pins) in before.items():
    new_kind, new_pins = after[name]
    assert new_kind == kind and {port: normalize(net) for port, net in new_pins.items()} == pins, name

def assignments(text):
    result = []
    for line in text.splitlines():
        if line.lstrip().startswith("assign "):
            result.append(re.sub(r"hold_out_(sample_ready|packet_done|uart_tx_line)_\d+", r"\1", line))
    return result

assert assignments(before_txt) == assignments(after_txt)
for port in {"sample_ready", "packet_done", "uart_tx_line"}:
    assert normalize(port) == port
print(f"Connectivity preserved through {len(added)} non-inverting buffers.")
