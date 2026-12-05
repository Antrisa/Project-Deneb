"""Rebuild the two Ana atlases and SpriteFrames from the editable native PNGs."""
import argparse
import json
from pathlib import Path

from freya_export import EVENT_ROWS, activity_atlas, load_sheets, spriteframes, walking_atlas

APPEARANCES = ('ana', 'ana_chernog')

def rebuild(art, look):
    folder = art / look
    manifest = json.loads((folder / 'clips.json').read_text(encoding='utf-8'))
    if manifest['directions'] != ['front', 'back', 'left', 'right']:
        raise ValueError('The direction rows must be front, back, left, right.')
    clips = manifest['clips']
    sheets = load_sheets(folder, clips)
    prefix = f'npc_{look}'
    rows = (art / f'{prefix}_act_rows.txt').read_text(encoding='utf-8').splitlines()
    extra = art / 'resident_poses'
    extra_rows = (extra / f'{prefix}_rows.txt').read_text(encoding='utf-8').splitlines()
    for path, sheet in (
        (art / f'{prefix}.png', walking_atlas(clips, sheets)),
        (art / f'{prefix}_act.png', activity_atlas(clips, sheets, rows)),
        (art / f'{prefix}_event.png', activity_atlas(clips, sheets, EVENT_ROWS)),
        (extra / f'{prefix}.png', activity_atlas(clips, sheets, extra_rows)),
    ):
        sheet.save(path, optimize=True)
    resource = spriteframes(clips).replace('res://art/freya/', f'res://art/{look}/')
    (folder / 'ana_animations.tres').write_text(resource, encoding='utf-8')

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--art-dir', type=Path, default=Path(__file__).resolve().parents[2] / 'art')
    args = parser.parse_args()
    for appearance in APPEARANCES:
        rebuild(args.art_dir, appearance)
