#!/usr/bin/env python3
"""Generate lag-to-MIDI lookup table for FPGA pitch detector (AMDF)."""
import math, os

FS = 48000
LAG_MIN = 37   # ~1297 Hz
LAG_MAX = 600  # ~80 Hz

script_dir = os.path.dirname(os.path.abspath(__file__))
repo_root = os.path.abspath(os.path.join(script_dir, ".."))
data_dir = os.path.join(repo_root, "data")
os.makedirs(data_dir, exist_ok=True)
out_path = os.path.join(data_dir, "lag_to_midi.hex")

lines = []
for lag in range(LAG_MIN, LAG_MAX + 1):
    freq = FS / lag
    midi_exact = 69.0 + 12.0 * math.log2(freq / 440.0)
    midi_note = int(round(midi_exact))
    cents = int(round((midi_exact - midi_note) * 100.0))
    midi_note = max(0, min(127, midi_note))
    cents = max(-50, min(49, cents))
    # Pack: {midi[6:0], cents_signed[7:0]} in 16-bit hex
    val = ((midi_note & 0x7F) << 8) | (cents & 0xFF)
    lines.append(f"{val:04X}\n")

with open(out_path, "w") as f:
    f.writelines(lines)

print(f"Generated {len(lines)} entries ({LAG_MIN}-{LAG_MAX})")
print(f"  Output: {out_path}")

# Verify a few entries
for lag in [583, 436, 327, 245, 194, 146]:
    freq = FS / lag
    midi = 69.0 + 12.0 * math.log2(freq / 440.0)
    note_names = ["C","C#","D","D#","E","F","F#","G","G#","A","A#","B"]
    mn = int(round(midi))
    ct = round((midi - mn) * 100)
    nn = note_names[mn % 12]
    oc = mn // 12 - 1
    print(f"  lag={lag:3d}  f={freq:7.1f} Hz  -> {nn}{oc} (MIDI {mn}) {ct:+d}c")
