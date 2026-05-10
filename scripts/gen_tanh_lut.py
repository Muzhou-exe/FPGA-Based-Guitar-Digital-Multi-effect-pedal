"""
Generate tanh transfer function LUT for FPGA guitar preamp.

Output: data/tanh_lut.hex (256 entries, 24-bit unsigned, one hex value per line)

The tanh function provides smooth, tube-like saturation:
  - No hard knee (all derivatives continuous)
  - Gradual asymptotic limiting
  - Harmonics decay naturally

LUT[i] = round(tanh(k * i/256) / tanh(k) * THRESH)
  where k=2 (drive curvature), THRESH=2^23 (24-bit signed positive max).

These values match the hardcoded LUT in rtl/audio/preamp_engine.v.
"""

import numpy as np
import os

N = 256
K = 2.0
THRESH = 2**23  # 8388608

# Generate normalized tanh curve
i = np.arange(N)
x_norm = i / N  # 0.0 to 255/256
y_norm = np.tanh(K * x_norm) / np.tanh(K)

# Scale to THRESH and quantize to integer
y_int = np.clip(np.round(y_norm * THRESH).astype(int), 0, THRESH)

# Write hex file to data/ at repo root
script_dir = os.path.dirname(os.path.abspath(__file__))
repo_root = os.path.abspath(os.path.join(script_dir, ".."))
data_dir = os.path.join(repo_root, "data")
os.makedirs(data_dir, exist_ok=True)
hex_path = os.path.join(data_dir, "tanh_lut.hex")

with open(hex_path, "w") as f:
    for val in y_int:
        f.write(f"{val:06X}\n")

print(f"Generated {hex_path}")
print(f"  Entries: {N}")
print(f"  k={K}, THRESH={THRESH}")
print(f"  LUT[0]   = {y_int[0]:>8d} (0x{y_int[0]:06X})")
print(f"  LUT[64]  = {y_int[64]:>8d} (0x{y_int[64]:06X})  [{y_norm[64]*100:.1f}% of THRESH]")
print(f"  LUT[128] = {y_int[128]:>8d} (0x{y_int[128]:06X})  [{y_norm[128]*100:.1f}% of THRESH]")
print(f"  LUT[192] = {y_int[192]:>8d} (0x{y_int[192]:06X})  [{y_norm[192]*100:.1f}% of THRESH]")
print(f"  LUT[255] = {y_int[255]:>8d} (0x{y_int[255]:06X})  [{y_norm[255]*100:.1f}% of THRESH]")
