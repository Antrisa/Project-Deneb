"""Rebuild Kit’s Godot resources after editing his native PNGs or clip timings."""
import argparse
import json
from pathlib import Path

from PIL import Image


FACINGS = "dulr"
HEIGHT = 48
EVENT_ROWS = ("talk d", "laugh d", "sad d", "jump d", "gift r", "bench d", "wave d")


def load_sheets(folder, clips):
    sheets = {}
    for name, clip in clips.items():
        with Image.open(folder / f"{name}.png") as source:
            expected = (clip["width"] * len(clip["ms"]), HEIGHT * len(FACINGS))
            if source.size != expected or any(ms <= 0 for ms in clip["ms"]):
                raise ValueError(f"{name} needs a {expected} sheet and positive key durations")
            sheets[name] = source.convert("RGBA")
    return sheets


def frame(clip, sheet, facing, key):
    w = clip["width"]
    x, y = key * w, facing * HEIGHT
    return sheet.crop((x, y, x + w, y + HEIGHT))


def walking_atlas(clips, sheets, standing, moving, keys):
    count = len(clips[moving]["ms"])
    if count != (8 if moving == "run" else 4):
        raise ValueError(f"{moving} has an unexpected number of stride frames")
    rows = [(standing, 0)] + [(moving, key) for key in keys]
    atlas = Image.new("RGBA", (4 * 24, len(rows) * HEIGHT))
    for row, (name, key) in enumerate(rows):
        for facing in range(4):
            picture = frame(clips[name], sheets[name], facing, key)
            left = (picture.width - 24) // 2
            atlas.paste(picture.crop((left, 0, left + 24, HEIGHT)), (facing * 24, row * HEIGHT))
    return atlas


def activity_atlas(clips, sheets, rows):
    atlas = Image.new("RGBA", (4 * 36, len(rows) * HEIGHT))
    for row, label in enumerate(rows):
        name, face = label.split()
        if clips[name]["width"] != 36 or len(clips[name]["ms"]) != 4:
            raise ValueError(f"{label} must keep four 36-pixel-wide keys for the resident loader")
        for key in range(4):
            atlas.paste(frame(clips[name], sheets[name], FACINGS.index(face), key), (key * 36, row * HEIGHT))
    return atlas


def spriteframes(clips):
    sources, regions, tracks = [], [], []
    for name, clip in clips.items():
        sources.append(f'[ext_resource type="Texture2D" path="res://art/kit/{name}.png" id="{name}"]')
        width = clip["width"]
        for row, face in enumerate(FACINGS):
            keys = []
            for index, ms in enumerate(clip["ms"]):
                region_id = f"{name}_{face}_{index}"
                regions.append(
                    f'[sub_resource type="AtlasTexture" id="{region_id}"]\n'
                    f'atlas = ExtResource("{name}")\n'
                    f'region = Rect2({index * width}, {row * HEIGHT}, {width}, {HEIGHT})\nfilter_clip = true'
                )
                keys.append(f'{{"duration": {ms / 1000:.3f}, "texture": SubResource("{region_id}")}}')
            loop = json.dumps(clip["loop"])
            tracks.append(f'{{"frames": [{", ".join(keys)}], "loop": {loop}, "name": &"{name}_{face}", "speed": 1.0}}')
    header = f'[gd_resource type="SpriteFrames" load_steps={len(sources) + len(regions) + 1} format=3]'
    animations = "[resource]\nanimations = [" + ",\n".join(tracks) + "]\n"
    return "\n\n".join([header, "\n".join(sources), *regions, animations])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    default_art_dir = Path(__file__).resolve().parents[2] / "art"
    parser.add_argument("--art-dir", type=Path, default=default_art_dir)
    art = parser.parse_args().art_dir
    folder = art / "kit"
    manifest = json.loads((folder / "clips.json").read_text(encoding="utf-8"))
    if manifest["directions"] != ["front", "back", "left", "right"]:
        raise ValueError("The resident loader uses front, back, left, right row order")
    clips = manifest["clips"]
    sheets = load_sheets(folder, clips)
    rows = (art / "npc_kit_act_rows.txt").read_text(encoding="utf-8").splitlines()
    outputs = {
        # Stock residents read these four quarter-stride poses in row order 1, 3, 2, 4.
        "npc_kit.png": walking_atlas(clips, sheets, "stand", "walk", (0, 2, 1, 3)),
        "kit/walk_motion.png": walking_atlas(clips, sheets, "stand", "walk", range(4)),
        "kit/run_motion.png": walking_atlas(clips, sheets, "stand", "run", range(8)),
        "kit/cap_motion.png": walking_atlas(clips, sheets, "cap_wait", "cap_walk", range(4)),
        "npc_kit_act.png": activity_atlas(clips, sheets, rows),
        "npc_kit_event.png": activity_atlas(clips, sheets, EVENT_ROWS),
    }
    resource = spriteframes(clips)
    for filename, image in outputs.items():
        image.save(art / filename, optimize=True)
    poses = art / "resident_poses"
    labels = (poses / "npc_kit_rows.txt").read_text(encoding="utf-8").splitlines()
    activity_atlas(clips, sheets, labels).save(poses / "npc_kit.png", optimize=True)
    (folder / "kit_animations.tres").write_text(resource, encoding="utf-8")


if __name__ == "__main__":
    main()
