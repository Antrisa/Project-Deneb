"""Plant the two neutral beats in the original roster's remaining five-row walk atlases."""
import argparse
import hashlib
import json
import os
from pathlib import Path
from tempfile import NamedTemporaryFile
from PIL import Image

def apply(project):
    signatures = json.loads(Path(__file__).with_name("legacy_walk_signatures.json").read_text())
    changed, current, skipped = [], [], []
    for relative, (before, after) in signatures.items():
        path = project / relative
        if not path.is_file():
            continue
        with Image.open(path) as source:
            image = source.convert("RGBA")
        digest = hashlib.sha256(image.tobytes()).hexdigest()
        if image.size == (96, 240) and digest == after:
            current.append(relative)
            continue
        if image.size != (96, 240) or digest != before:
            skipped.append(relative)
            continue
        standing = image.crop((0, 0, 96, 48))
        image.paste(standing, (0, 144))
        image.paste(standing, (0, 192))
        if hashlib.sha256(image.tobytes()).hexdigest() != after:
            raise ValueError(f"Unexpected output for {relative}")
        with NamedTemporaryFile(dir=path.parent, suffix=".png", delete=False) as handle:
            temporary = Path(handle.name)
        try:
            image.save(temporary, optimize=True)
            os.chmod(temporary, path.stat().st_mode & 0o777)
            os.replace(temporary, path)
        finally:
            temporary.unlink(missing_ok=True)
        changed.append(relative)
    print(f"Updated {len(changed)} older walking sheets. {len(current)} already current.")
    for name in skipped:
        print(f"Locally revised sheet skipped: {name}")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, default=Path(__file__).resolve().parents[2])
    apply(parser.parse_args().project)
