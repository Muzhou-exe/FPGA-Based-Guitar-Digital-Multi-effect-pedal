# Vivado Build

The repository does **not** ship a `.xpr` project. Instead, the Tcl script
`create_project.tcl` rebuilds the Vivado project from the source-of-truth
files in `rtl/`, `ip/`, and `constraints/`.

Tested with **Vivado 2018.2** targeting the **Digilent Basys3** board
(`xc7a35tcpg236-1`).

## Rebuild and flash

From the repository root:

```bash
# 1. Recreate the project (writes to ./vivado_project, gitignored)
vivado -mode batch -source vivado/create_project.tcl

# 2. Open it in the GUI to synthesize / implement / generate bitstream
vivado vivado_project/guitar_pedal.xpr
```

Or run a complete batch build:

```bash
vivado -mode batch -source vivado/build.tcl
```

(`build.tcl` is not provided; if you need fully headless builds you can
add `launch_runs impl_1 -to_step write_bitstream -jobs 4; wait_on_run impl_1`
to the bottom of `create_project.tcl`.)

## Pre-built bitstream

A pre-built bitstream is provided at `bitstream/top.bit`. Flash it directly
with the Vivado Hardware Manager or with `openFPGALoader`:

```bash
openFPGALoader -b basys3 bitstream/top.bit
```

Use this only if you do not need to modify the design.
