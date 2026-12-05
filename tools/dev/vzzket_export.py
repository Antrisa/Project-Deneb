"""Rebuild Vzz’ket’s Godot resources after editing his native PNGs or clip timings."""
import argparse
import base64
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


def walking_atlas(clips, sheets):
    atlas = Image.new("RGBA", (4 * 24, 5 * HEIGHT))
    # The resident loader stores direction in columns and alternates its walk rows.
    for row, (name, key) in enumerate((("stand", 0), ("walk", 0), ("walk", 2), ("walk", 1), ("walk", 3))):
        for facing in range(4):
            atlas.paste(frame(clips[name], sheets[name], facing, key), (facing * 24, row * HEIGHT))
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


def spriteframes(clips, directory):
    sources, regions, tracks = [], [], []
    for name, clip in clips.items():
        sources.append(f'[ext_resource type="Texture2D" path="res://art/{directory}/{name}.png" id="{name}"]')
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



def refresh_preview(art, manifest):
    preview = art.parent / "previews" / "Vzzket_Animation_Preview.html"
    if not preview.is_file():
        return
    text = preview.read_text(encoding="utf-8")
    marker = '<script type="application/json" id="pack">'
    before, opening, last = text.partition(marker)
    previous, closing, after = last.partition("</script>")
    if not (opening and closing):
        raise ValueError(f"{preview.name} has no embedded frame data")
    clips = {}
    for name, clip in manifest["clips"].items():
        fields = dict(clip)
        for key, subdirectory in (("image",""),("summer","summer"),("winter","winter")):
            native = (art / "vzzket" / subdirectory / f"{name}.png").read_bytes()
            fields[key] = "data:image/png;base64," + base64.b64encode(native).decode("ascii")
        clips[name] = fields
    data = json.dumps(dict(manifest, clips=clips), separators=(",", ":"))
    if data != previous:
        preview.write_text(before + opening + data + closing + after, encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    default_art_dir = Path(__file__).resolve().parents[2] / "art"
    parser.add_argument("--art-dir", type=Path, default=default_art_dir)
    art = parser.parse_args().art_dir
    folder = art / "vzzket"
    manifest = json.loads((folder / "clips.json").read_text(encoding="utf-8"))
    if manifest["directions"] != ["front", "back", "left", "right"]:
        raise ValueError("The resident loader uses front, back, left, right row order")
    clips = manifest["clips"]
    rows = (art / "npc_vzzket_act_rows.txt").read_text(encoding="utf-8").splitlines()
    poses = art / "resident_poses"
    labels = (poses / "npc_vzzket_rows.txt").read_text(encoding="utf-8").splitlines()
    for directory, suffix in (("vzzket",""),("vzzket/summer","_summer"),("vzzket/winter","_winter")):
        outfit = art / directory
        sheets = load_sheets(outfit, clips)
        slug = f"npc_vzzket{suffix}"
        outputs = {f"{slug}.png": walking_atlas(clips, sheets),
                   f"{slug}_act.png": activity_atlas(clips, sheets, rows),
                   f"{slug}_event.png": activity_atlas(clips, sheets, EVENT_ROWS)}
        for filename, image in outputs.items():
            image.save(art / filename, optimize=True)
        if suffix:
            season_path = art / suffix[1:]
            season_path.mkdir(exist_ok=True)
            outputs[f"{slug}.png"].save(season_path / "npc_vzzket.png", optimize=True)
        if not suffix:
            activity_atlas(clips, sheets, labels).save(poses / "npc_vzzket.png", optimize=True)
        (outfit / "vzzket_animations.tres").write_text(spriteframes(clips, directory), encoding="utf-8")
    refresh_preview(art, manifest)


if __name__ == "__main__":
    main()
