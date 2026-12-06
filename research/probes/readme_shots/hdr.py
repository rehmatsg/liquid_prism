"""Turns an extended-sRGB float capture into a PQ BT.2020 HDR AVIF."""
import subprocess
import sys
from pathlib import Path

import numpy as np

source, width, height, out = Path(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]), Path(sys.argv[4])
rgb = np.fromfile(source, dtype=np.float32).reshape(height, width, 4)[..., :3]
magnitude = np.abs(rgb)
linear = np.sign(rgb) * np.where(magnitude <= 0.04045, magnitude / 12.92, ((magnitude + 0.055) / 1.055) ** 2.4)
to_2020 = np.array([[0.6274, 0.3293, 0.0433], [0.0691, 0.9195, 0.0114], [0.0164, 0.0880, 0.8956]], dtype=np.float32)
nits = np.clip(linear @ to_2020.T, 0, None) * 203 / 10000
m1, m2, c1, c2, c3 = 0.1593017578125, 78.84375, 0.8359375, 18.8515625, 18.6875
power = nits ** m1
pq = ((c1 + c2 * power) / (1 + c3 * power)) ** m2
frame = np.round(np.clip(pq, 0, 1) * 65535).astype("<u2")
subprocess.run(
    ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb48le", "-s", f"{width}x{height}", "-i", "-",
     "-frames:v", "1", "-c:v", "libsvtav1", "-crf", "18", "-pix_fmt", "yuv420p10le",
     "-color_primaries", "bt2020", "-color_trc", "smpte2084", "-colorspace", "bt2020nc", "-color_range", "tv",
     "-vf", "scale=in_range=full:out_range=tv:out_color_matrix=bt2020", str(out)],
    input=frame.tobytes(), check=True,
)
print(out.name, "peak nits", round(float(nits.max() * 10000)))
