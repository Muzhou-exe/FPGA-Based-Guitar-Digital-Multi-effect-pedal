# FPGA-Based Guitar Digital Multi-effect Pedal

<p align="center">
  <img src="docs/images/hero.jpg" alt="Basys3 running the pedal with VGA signal-chain display, OLED parameter page, and guitar in frame" width="780">
</p>

A real-time, multi-effect electric-guitar pedal implemented entirely in
hardware on a Digilent Basys3 (Xilinx Artix-7) FPGA. The full effects chain
runs at a 48 kHz, 24-bit sample rate over an I2S codec with a worst-case
sample-to-sample latency of one audio period (~21 us).

The design exposes a dual-mode user interface (Performance / Edit) and a
dual-display front-end: a 96x64 SSD1331 OLED for parameter pages and a
640x480 VGA monitor for signal-chain visualization with a real-time
waveform.

> Status: working hardware. Bitstream included at `bitstream/top.bit`.

---

## Features

- **Preamp** with four selectable modes (Clean / Glass / Overdrive / Lead)
  driving a 256-entry tanh saturation LUT with linear interpolation.
  4x oversampling suppresses aliasing of high-gain harmonics.
- **252-tap FIR cabinet impulse response** convolution. A pipelined MAC
  engine completes the entire convolution within one 48 kHz sample period
  (~2080 cycles at 100 MHz).
- **Schroeder reverb**: 4 parallel comb filters with mutually-prime delay
  lengths followed by 2 series allpass filters. Coefficient multiplications
  use only shifts and adds.
- **Digital delay** with a 32 768-sample BRAM circular buffer (~683 ms
  maximum). Manual +/- 10 ms adjustment and a tap-tempo mode driven by the
  centre button.
- **2nd-order Butterworth low-pass filter** (9 kHz cutoff) in
  Direct-Form-II Transposed.
- **8-level output volume** (mute through 16x) with saturation, multiplier
  free (bit-shift only).
- **Performance / Edit dual-mode UI**: Performance mode gives one-touch
  access to volume, preamp mode and tap tempo. Edit mode walks five
  parameter pages (Preamp, IR, Reverb, Volume, Delay) with per-parameter
  adjustment.
- **Dual-display front-end**: SSD1331 OLED shows eight context-sensitive
  pages; VGA shows the signal chain, a parameter overview and a live
  audio waveform.
- **Dual clock domain** (100 MHz system + 12.288 MHz audio from MMCM)
  with 2-flip-flop CDC synchronizers on every cross-domain control bit.

> Note: a single-string AMDF tuner (`rtl/audio/tuner_engine.v`) is
> included for completeness but has not been tuned for stability on the
> low-E string. It is not advertised as a feature.

---

## Hardware

| Component         | Notes                                                   |
| ----------------- | ------------------------------------------------------- |
| Digilent Basys3   | Xilinx Artix-7 `xc7a35tcpg236-1`                        |
| Pmod I2S2         | 24-bit, 48 kHz I2S stereo codec (header JA)             |
| Pmod OLED RGB     | SSD1331-based 96x64 SPI OLED (header JC)                |
| VGA monitor       | 640x480 @ 60 Hz, 12-bit colour over the on-board DAC    |
| Electric guitar   | Standard 1/4" output, fed into the I2S2 line input      |

---

## Signal chain

```mermaid
flowchart LR
    GUITAR([Guitar]) --> ADC[Pmod I2S2 ADC]
    ADC --> PRE[Preamp\ntanh LUT + 4x OS]
    PRE --> IR[252-tap FIR\ncabinet IR]
    IR  --> LPF[Butterworth LPF\n9 kHz]
    LPF --> DLY[Digital Delay\nBRAM + tap tempo]
    DLY --> REV[Schroeder Reverb\n4 comb + 2 allpass]
    REV --> VOL[Volume\nmute - 16x]
    VOL --> DAC[Pmod I2S2 DAC]
    DAC --> AMP([Amp / Speaker])

    BTN[5 Buttons] --> CTRL[button_ctrl\nperf / edit FSM]
    CTRL --> PRE
    CTRL --> IR
    CTRL --> REV
    CTRL --> DLY
    CTRL --> VOL
    CTRL --> OLED[OLED UI]
    CTRL --> VGA[VGA UI]
```

All audio-path samples are 24-bit signed and run on the 12.288 MHz audio
clock. Control state lives on the 100 MHz system clock and crosses through
2-flop synchronizers (`rtl/io/sync_bits.v`).

---

## Controls

### Switches

| Switch | Function                                          |
| ------ | ------------------------------------------------- |
| sw[0]  | Hardware bypass (clean signal to DAC)             |
| sw[1]  | Tuner enable (experimental)                       |
| sw[2]  | Delay enable                                      |
| sw[3]  | Delay mode: 0 = manual time, 1 = tap tempo        |
| sw[4]  | UI mode: 0 = Edit, 1 = Performance                |

### Buttons (Performance mode)

| Button | Action                            |
| ------ | --------------------------------- |
| Up     | Volume +                          |
| Down   | Volume -                          |
| Left   | Cycle preamp mode                 |
| Right  | Toggle IR / reverb / delay        |
| Centre | Tap tempo                         |

### Buttons (Edit mode)

Centre cycles through five parameter pages (Preamp, IR, Reverb, Volume,
Delay). Up / Down / Left / Right adjust the selected parameter on the
current page. The OLED renders each page with a focus highlight.

---

## Build and flash

The repo does **not** ship a Vivado `.xpr` project. Run the Tcl script
to rebuild it from source:

```bash
# Tested with Vivado 2018.2
vivado -mode batch -source vivado/create_project.tcl
vivado vivado_project/guitar_pedal.xpr
```

Then `Generate Bitstream` from the GUI, or use the included pre-built
bitstream:

```bash
openFPGALoader -b basys3 bitstream/top.bit
```

See `vivado/README.md` for details.

> **Vivado version note.** The project was built with **Vivado 2018.2**.
> Newer Vivado versions will prompt to upgrade the two IP cores
> (`clk_wiz_0`, `ir_coeff_rom`) on first open - accept and regenerate.
> The pre-built `bitstream/top.bit` is Vivado-version-independent and
> can be flashed with any tool that supports Artix-7 (Vivado Hardware
> Manager, openFPGALoader, Digilent Adept, etc.) without installing
> Vivado at all.

---

## Generation scripts

`scripts/` regenerates the data tables consumed by the RTL.

```bash
pip install -r scripts/requirements.txt

python scripts/gen_tanh_lut.py        # -> data/tanh_lut.hex
python scripts/gen_lag_to_midi.py     # -> data/lag_to_midi.hex
python scripts/gen_font_rom.py        # -> rtl/display/font_rom.v
python scripts/wav2coe.py my_ir.wav   # -> my_ir.coe (252-tap, 18-bit)
```

See `scripts/README.md` for details.

---

## Repository layout

```
.
├── rtl/
│   ├── top.v
│   ├── audio/      preamp, IR, reverb, delay, LPF, gain, tuner
│   ├── io/         I2S, button FSM, CDC, debounce
│   └── display/    OLED + VGA UI, font and tuner ROM
├── ip/             clk_wiz_0 (MMCM) and ir_coeff_rom (BRAM) .xci configs
├── constraints/    Basys3 pin map and timing constraints
├── data/           tanh_lut.hex, lag_to_midi.hex
├── scripts/        Python generation toolchain + IR samples
├── vivado/         create_project.tcl rebuild script
├── bitstream/      pre-built top.bit
└── reports/        Vivado utilization / timing / power summaries
```

---

## Resource utilization (Basys3 / xc7a35t)

| Resource         | Used  | Available | Utilization |
| ---------------- | ----: | --------: | ----------: |
| Slice LUTs       | 7 286 |    20 800 |       35.0% |
| Slice Registers  | 7 485 |    41 600 |       18.0% |
| Block RAM Tiles  |    33 |        50 |       66.0% |
| DSP48E1          |    20 |        90 |       22.2% |

Worst negative slack: **+2.771 ns** (no failing endpoints) with the
default 100 MHz / 12.288 MHz clocks. Full reports in `reports/`.

---

## License

MIT - see `LICENSE`.

The bundled cabinet IR (`scripts/samples/cabinet_ir.wav`) is an OwnHammer
212 V30 capture used here for personal, non-commercial demonstration of
the convolution engine. Replace it with your own IR before redistributing.
