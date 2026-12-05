"""Rebuild Maren’s Godot resources after editing her native PNGs or clip timings."""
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
            default_times = clip["ms"]
            profile_times = clip.get("profile_ms", default_times)
            profile_keys = clip.get("profile_keys", range(len(default_times)))
            expected = (clip["width"] * len(default_times), HEIGHT * len(FACINGS))
            if (source.size != expected or not default_times or not profile_keys
                    or len(profile_keys) != len(profile_times)
                    or any(ms <= 0 for ms in default_times + profile_times)
                    or any(type(key) is not int or not 0 <= key < len(default_times) for key in profile_keys)):
                raise ValueError(f"{name} needs a {expected} sheet, valid source columns and positive frame durations")
            sheets[name] = source.convert("RGBA")
    return sheets


def frame(clip, sheet, facing, key):
    w = clip["width"]
    x, y = key * w, facing * HEIGHT
    return sheet.crop((x, y, x + w, y + HEIGHT))


def walking_atlas(clips, sheets, front_keys, side_keys):
    rows = [("stand", 0, 0)] + [("walk", front, side) for front, side in zip(front_keys, side_keys)]
    atlas = Image.new("RGBA", (4 * 24, len(rows) * HEIGHT))
    for row, (name, front, side) in enumerate(rows):
        for facing in range(4):
            picture = frame(clips[name], sheets[name], facing, side if facing >= 2 else front)
            left = (picture.width - 24) // 2
            atlas.paste(picture.crop((left, 0, left + 24, HEIGHT)), (facing * 24, row * HEIGHT))
    return atlas


def activity_atlas(clips, sheets, rows):
    atlas = Image.new("RGBA", (4 * 36, len(rows) * HEIGHT))
    for row, label in enumerate(rows):
        name, face = label.split()
        if clips[name]["width"] != 36 or len(clips[name]["ms"]) != 4:
            raise ValueError(f"{label} must keep four 36-pixel-wide keys for the resident loader")
        sequence = clips[name].get("profile_keys", range(4)) if face in ("l","r") else range(4)
        if len(sequence) != 4:
            raise ValueError(f"{label} needs four beats for the station activity sheet")
        for beat, key in enumerate(sequence):
            atlas.paste(frame(clips[name], sheets[name], FACINGS.index(face), key), (beat * 36, row * HEIGHT))
    return atlas


def spriteframes(clips, outfit):
    sources, regions, tracks = [], [], []
    for name, clip in clips.items():
        sources.append(f'[ext_resource type="Texture2D" path="res://art/maren/{outfit}/{name}.png" id="{name}"]')
        width = clip["width"]
        for row, face in enumerate(FACINGS):
            keys = []
            durations = clip.get("profile_ms", clip["ms"]) if face in ("l", "r") else clip["ms"]
            sequence = clip.get("profile_keys", range(len(durations))) if face in ("l", "r") else range(len(durations))
            for index in dict.fromkeys(sequence):
                region_id = f"{name}_{face}_{index}"
                regions.append(
                    f'[sub_resource type="AtlasTexture" id="{region_id}"]\n'
                    f'atlas = ExtResource("{name}")\n'
                    f'region = Rect2({index * width}, {row * HEIGHT}, {width}, {HEIGHT})\nfilter_clip = true'
                )
            for index, ms in zip(sequence, durations):
                keys.append(f'{{"duration": {ms / 1000:.3f}, "texture": SubResource("{name}_{face}_{index}")}}')
            loop = json.dumps(clip["loop"])
            tracks.append(f'{{"frames": [{", ".join(keys)}], "loop": {loop}, "name": &"{name}_{face}", "speed": 1.0}}')
    header = f'[gd_resource type="SpriteFrames" load_steps={len(sources) + len(regions) + 1} format=3]'
    animations = "[resource]\nanimations = [" + ",\n".join(tracks) + "]\n"
    return "\n\n".join([header, "\n".join(sources), *regions, animations])



def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--art-dir", type=Path, default=Path(__file__).resolve().parents[2] / "art")
    art = parser.parse_args().art_dir
    folder = art / "maren"
    manifest = json.loads((folder / "clips.json").read_text(encoding="utf-8"))
    clips = manifest["clips"]
    activity_rows = (art / "npc_maren_act_rows.txt").read_text(encoding="utf-8").splitlines()
    poses = art / "resident_poses"
    shared_rows = (poses / "npc_maren_rows.txt").read_text(encoding="utf-8").splitlines()
    key_count = len(clips["walk"]["ms"])
    if key_count < 4 or key_count % 4:
        raise ValueError("The walk needs four equal groups of frames for the station walk atlas")
    side_sequence = clips["walk"].get("profile_keys", range(key_count))
    quarters = (0,2,1,3)
    front_quarters = [beat * key_count // 4 for beat in quarters]
    side_quarters = [side_sequence[beat * len(side_sequence) // 4] for beat in quarters]
    # The movement atlas shares a grid with the front view. Fill its spare
    # profile rows with a valid pose for consumers of the station format.
    side_columns = [key if key in side_sequence else side_sequence[-1] for key in range(key_count)]
    for outfit in manifest["outfits"]:
        native = folder / outfit
        sheets = load_sheets(native, clips)
        slug = "npc_maren" + ("" if outfit == "clinic" else "_" + outfit)
        station_walk = walking_atlas(clips, sheets, front_quarters, side_quarters)
        station_walk.save(art / (slug + ".png"), optimize=True)
        motion = station_walk if key_count == 4 else walking_atlas(clips, sheets, range(key_count), side_columns)
        motion.save(native / "walk_motion.png", optimize=True)
        activity_atlas(clips, sheets, activity_rows).save(art / (slug + "_act.png"), optimize=True)
        activity_atlas(clips, sheets, EVENT_ROWS).save(art / (slug + "_event.png"), optimize=True)
        if outfit == "clinic":
            activity_atlas(clips, sheets, shared_rows).save(poses / "npc_maren.png", optimize=True)
        (native / "maren_animations.tres").write_text(spriteframes(clips, outfit), encoding="utf-8")

if __name__ == "__main__":
    main()
