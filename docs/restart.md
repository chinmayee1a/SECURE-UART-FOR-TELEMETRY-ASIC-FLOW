# Restart the physical study

This guide assumes you have a local checkpoint from a previous build or the complete project archive. A fresh clone starts with [the from-source flow](reproduce.md).

Use [the Linux setup](reproduce.md) to install the pinned Python wheels in a virtual environment. Run from the project root. Verify the checksum list if you have the complete archive.

```bash
if test -f SHA256SUMS; then sha256sum -c SHA256SUMS; fi
source flow/toolchain.sh
bash flow/checkpoint.sh
```

This fetches the technology inputs with hash checks, creates simulation cell models, reads the saved global database and checks placement and power connectivity. It does not invoke full synthesis. Keep the 100 MHz SDC and the same tool versions. Run the following to rebuild detailed routing from the saved post-repair placement and clock tree.

```bash
FROM_STAGE=repaired bash run.sh route
bash run.sh routed
bash run.sh stream
bash run.sh capture
bash run.sh report
```

If a **routed** database is present, `FROM_STAGE=routed bash run.sh route` skips detailed routing and repeats extraction, filler insertion and the timing audit. Keep the original router report with the database. The script preserves the earlier router log when you resume after detailed routing. Check that it came from the same database. For the fastest repeat of the saved physical checks after dependency setup and the checkpoint command, run the following.

```bash
FROM_STAGE=routed bash run.sh route
bash run.sh routed
bash run.sh stream
bash run.sh report
```

The detector in `flow/clock_eco.sh` selects the local metal change only when the unmodified DEF has the same SHA-256 as the known input layout. Other placements and netlists can need a different repair. For an exact input match the script rebuilds the database with the revised clock wire and repeats extraction. On other inputs the patch is skipped and the rule deck evaluates the new geometry.

For code or constraint changes, work in a fresh directory and run the flow from the start. Reusing an older database would characterize the older design. The notebook is self-contained and uses the from-source path. The standalone ZIP is intended for reviewing the evidence or resuming the physical run.
