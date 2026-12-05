"""Rebuild Jasper's Godot resources from his editable native sheets."""
import argparse
import json
from pathlib import Path

from freya_export import EVENT_ROWS, activity_atlas, load_sheets, spriteframes, walking_atlas


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--art-dir", type=Path, default=Path(__file__).resolve().parents[2] / "art")
    art = parser.parse_args().art_dir
    folder = art / "jasper"
    manifest = json.loads((folder / "clips.json").read_text(encoding="utf-8"))
    if manifest["directions"] != ["front", "back", "left", "right"]:
        raise ValueError("The resident loader expects front, back, left and right rows")
    clips = manifest["clips"]
    sheets = load_sheets(folder, clips)
    rows = (art / "npc_jasper_act_rows.txt").read_text(encoding="utf-8").splitlines()
    textures = {
        "npc_jasper.png": walking_atlas(clips, sheets),
        "npc_jasper_act.png": activity_atlas(clips, sheets, rows),
        "npc_jasper_event.png": activity_atlas(clips, sheets, EVENT_ROWS),
    }
    resource = spriteframes(clips).replace("res://art/freya/", "res://art/jasper/")
    for filename, texture in textures.items():
        texture.save(art / filename, optimize=True)
    (folder / "jasper_animations.tres").write_text(resource, encoding="utf-8")


if __name__ == "__main__":
    main()
