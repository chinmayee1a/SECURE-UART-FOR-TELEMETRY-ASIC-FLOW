# Source in bash after installing the Python wheels.
# Use the executable shipped in the Verilator wheel if no standalone binary is on PATH.
if ! command -v verilator >/dev/null 2>&1; then
  VERILATOR_ROOT="$(python3 -c 'import pathlib,verilator; print(pathlib.Path(verilator.__file__).parent)')"
  export VERILATOR_ROOT
  export PATH="$VERILATOR_ROOT/bin:$PATH"
fi
for command_name in verilator z3 yowasp-yosys openroad make g++ curl dpkg-deb; do
  command -v "$command_name" >/dev/null || { echo "Missing $command_name"; return 1; }
done
