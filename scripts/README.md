# Generation Scripts

Python utilities that produce the data files consumed by the RTL design.
All scripts are self-contained and write outputs into the repository's
`data/` or `rtl/` directories.

## Setup

```bash
pip install -r requirements.txt
```

## Tools

| Script               | Output                       | Purpose                                                                 |
| -------------------- | ---------------------------- | ----------------------------------------------------------------------- |
| `gen_tanh_lut.py`    | `data/tanh_lut.hex`          | 256-entry tanh transfer-function LUT (k=2, THRESH=2^23). Matches the values hardcoded in `rtl/audio/preamp_engine.v`. |
| `wav2coe.py`         | `<input>.coe`                | Convert a cabinet IR WAV file to a 252-tap, 18-bit Q1.17 Vivado COE file. Resamples to 48 kHz and L1-normalizes. |
| `gen_lag_to_midi.py` | `data/lag_to_midi.hex`       | 564-entry lag-to-MIDI lookup for the AMDF pitch tracker (lags 37-600 at 48 kHz). |
| `gen_font_rom.py`    | `rtl/display/font_rom.v`     | Regenerate the 8x8 bitmap font ROM from the embedded CP437 table.        |

## Generating a new cabinet IR

```bash
python wav2coe.py samples/your_cabinet.wav ../ip/ir_cabinet.coe
```

After producing `ir_cabinet.coe`, in Vivado IP Manager re-customize the
`ir_coeff_rom` Block-Memory IP and re-point Coe File to the new path.

The included `samples/cabinet_ir.wav` is an OwnHammer 212 V30 IR. Used here
under personal, non-commercial use only.
