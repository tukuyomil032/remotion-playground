"""Makes the folder the film shows: drawn pictures, documents and source files.

Usage: uv run --with pillow --with numpy demo.py <data folder>
"""

import colorsys
import json
import os
import random
import sys
import time
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

data = Path(sys.argv[1])
root = data / "servers/server-1"
DAY = 86400


def put(path: str, content: bytes | str, age_days: float) -> None:
    target = root / path
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(content.encode() if isinstance(content, str) else content)
    stamp(path, age_days)


def stamp(path: str, age_days: float) -> None:
    when = time.time() - age_days * DAY
    os.utime(root / path, (when, when))


def hexed(color: str) -> np.ndarray:
    return np.array([int(color[i : i + 2], 16) for i in (1, 3, 5)], float)


def picture(path: str, sky: list[str], hills: list[str], age: float, sun=None, stars=0, seed=1, size=(1600, 1067)):
    """Layered hills under a graded sky."""
    rng = random.Random(seed)
    w, h = size
    stops = np.linspace(0, 1, len(sky))
    ramp = np.stack([np.interp(np.linspace(0, 1, h), stops, [hexed(c)[k] for c in sky]) for k in range(3)], 1)
    image = Image.fromarray(np.repeat(ramp[:, None, :], w, 1).astype("uint8"))
    if sun:
        x, y, r, color = sun
        glow = Image.new("RGBA", size, (0, 0, 0, 0))
        draw = ImageDraw.Draw(glow)
        for k in range(12, 0, -1):
            rr = r * (1 + k * 0.42)
            draw.ellipse([x * w - rr, y * h - rr, x * w + rr, y * h + rr], fill=(*map(int, hexed(color)), 12))
        glow = glow.filter(ImageFilter.GaussianBlur(26))
        ImageDraw.Draw(glow).ellipse([x * w - r, y * h - r, x * w + r, y * h + r], fill=(*map(int, hexed(color)), 255))
        image.paste(glow, (0, 0), glow)
    draw = ImageDraw.Draw(image)
    for _ in range(stars):
        x, y, r = rng.random() * w, rng.random() ** 1.4 * h * 0.7, rng.random() * 2.2 + 0.4
        draw.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255))
    xs = np.arange(0, w + 8, 8)
    for index, color in enumerate(hills):
        base = h * (0.52 + 0.46 * (index + 1) / (len(hills) + 1))
        line = np.full(len(xs), base)
        for octave in range(1, 6):
            line += np.sin(xs / w * np.pi * 2 * octave * (0.6 + rng.random()) + rng.random() * 7) * h * 0.085 / octave**1.25
        shape = [*zip(xs.tolist(), line.tolist()), (w, h), (0, h)]
        draw.polygon(shape, fill=tuple(map(int, hexed(color))))
    target = root / path
    target.parent.mkdir(parents=True, exist_ok=True)
    image.filter(ImageFilter.GaussianBlur(0.8)).save(target)
    stamp(path, age)


picture("Photos/Aurora.png", ["#071330", "#0d5f6f", "#4fe0a5", "#b7f5c9"], ["#0c3b46", "#082632", "#04141d"], 0.1, stars=160, seed=2)
picture("Photos/Coast.png", ["#3b8fd6", "#9ed8ef", "#fdf0d0"], ["#4aa7b5", "#2b7f95", "#e9cf9c"], 1.1, sun=(0.74, 0.3, 60, "#fff6d8"), seed=5)
picture("Photos/Dunes.png", ["#f7b267", "#f79d65", "#f4845f", "#f27059"], ["#d9643f", "#a94330", "#702a26"], 2.3, sun=(0.3, 0.36, 82, "#ffe9b8"), seed=9)
picture("Photos/First Snow.png", ["#7f9bc4", "#c5d5ea", "#f3f6fb"], ["#c4d3e8", "#e2eaf5", "#ffffff"], 3.2, seed=12)
picture("Photos/Lagoon.png", ["#0b4f8a", "#1fa2b8", "#a6ecd9"], ["#138c94", "#0c6470", "#06404d"], 4.6, sun=(0.55, 0.24, 46, "#ffffff"), seed=17)
picture("Photos/Meadow.png", ["#5ab0f2", "#c0e8fb", "#f5fbe6"], ["#8fcf6a", "#5aa84a", "#2f7a3a"], 6.4, seed=21)
picture("Photos/Night Sky.png", ["#05061a", "#1b1a52", "#5b3a94", "#c56aa9"], ["#2a1b52", "#170f33", "#090619"], 8.2, stars=420, seed=26)
picture("Photos/Red Ridge.png", ["#2d1b4e", "#a83265", "#f9705f", "#ffd08a"], ["#7c2752", "#4c173f", "#260b28"], 12.5, sun=(0.62, 0.45, 70, "#ffe0a0"), seed=31)
picture("Photos/Sunrise.png", ["#5562c4", "#c77dba", "#ffb48f", "#ffe6b3"], ["#9a5d9b", "#643e7c", "#352458"], 16.2, sun=(0.48, 0.48, 78, "#fff2c8"), seed=36)
picture("Photos/Valley.png", ["#8ec7e8", "#dcefe9", "#fff3cf"], ["#7aa88e", "#4c7f6e", "#274f4c"], 24.0, seed=43)
picture("cover.png", ["#241a6b", "#7a35c9", "#f0609e", "#ffb36b"], ["#6a2a92", "#3f1a6b", "#1d0d3d"], 0.3, sun=(0.5, 0.42, 90, "#ffe7bd"), seed=52)
picture("Design/icon.png", ["#2a7bff", "#7a4bff"], ["#a45cff", "#ff6fae"], 1.4, seed=60, size=(1024, 1024))
picture("Design/poster.png", ["#0f2027", "#2c5364", "#f8b500"], ["#24505c", "#122a33"], 2.4, seed=61, size=(900, 1273))

put("README.md", "# Field Guide\n\nNotes, pictures and the small app that shows them.\n\n- `Photos`: the originals\n- `Sources`: the app\n", 0.2)
put("Package.swift", "// swift-tools-version: 6.0\nimport PackageDescription\n\nlet package = Package(name: \"FieldGuide\")\n", 5)
put("settings.json", json.dumps({"theme": "system", "columns": 4, "caption": True}, indent=2), 1.2)
put("release.yml", "name: Release\non:\n  push:\n    tags: [\"v*\"]\n", 9)
put("build.log", "\n".join(f"[{i:03}] Compiling FieldGuide" for i in range(1, 400)), 0.05)
put("render.sh", "#!/bin/bash\nset -euo pipefail\nswift run FieldGuide\n", 12)
put("Sources/App.swift", "import SwiftUI\n\n@main\nstruct FieldGuide: App {\n    var body: some Scene {\n        WindowGroup { Gallery() }\n    }\n}\n", 0.4)
put("Sources/Gallery.swift", "import SwiftUI\n\nstruct Gallery: View {\n    var body: some View { Text(\"Hello\") }\n}\n", 0.6)
put("Documents/route.md", "# Route\n\n1. Coast\n2. Valley\n3. Red Ridge\n", 3)
put("Documents/packing.txt", "Tripod\nFilters\nWarm gloves\n", 4)
put("Design/colors.json", json.dumps({"ink": "#241a6b", "sun": "#ffb36b"}, indent=2), 2)
for folder, age in {"Photos": 0.1, "Design": 1.4, "Sources": 0.4, "Documents": 3, "": 0.05}.items():
    stamp(folder, age)

(data / "servers.json").write_text(json.dumps([{
    "id": "server-1", "name": "Field Guide", "version": "1.21.10", "software": "Paper", "port": 25565,
    "memory": 2048, "path": str(root), "status": "offline", "createdDate": "2026-01-01T00:00:00.000Z",
}]))
(data / "config.json").write_text(json.dumps({"locale": "en"}))
