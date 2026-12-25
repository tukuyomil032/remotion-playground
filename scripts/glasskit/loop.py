# Turns the frames in argv[1] into frames that differ only where the glass
# moves: pixels that match the first frame up to video noise are copied from it.
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

NOISE = 5


def clean(path: Path) -> None:
    first = Image.open(path.parent / "0001.png").convert("RGB")
    image = Image.open(path).convert("RGB")
    moved = np.abs(np.asarray(image, np.int16) - np.asarray(first, np.int16)).max(axis=2) > NOISE
    # Opening drops lone noisy pixels; growing keeps the soft edge of the glass.
    mask = Image.fromarray((moved * 255).astype(np.uint8))
    mask = mask.filter(ImageFilter.MedianFilter(3)).filter(ImageFilter.MaxFilter(9))
    image = Image.composite(image, first, mask)
    image.save(Path(sys.argv[2]) / path.name)


if __name__ == "__main__":
    frames = sorted(Path(sys.argv[1]).glob("*.png"))
    first, last = (np.asarray(Image.open(f).convert("RGB"), np.int16) for f in (frames[0], frames[-1]))
    seam = np.abs(first - last).mean()
    print(f"{len(frames)} frames, seam difference {seam:.2f}")
    if len(frames) != 294 or seam > 1:
        sys.exit("the take is incomplete or does not loop")
    with ProcessPoolExecutor(6) as pool:
        list(pool.map(clean, frames))
