# Glimmerjack art in Gemini: the kit

Gemini ignores long rule lists, but it follows two things well: a **picture to copy** and a **short, front-loaded prompt**. So this kit leans on those. Exact size, palette and magenta clean-up are done by the import script afterwards, so don't spend prompts fighting Gemini over pixel counts.

## 1. Make a Gem once (Gemini > Gems > New Gem)

Name: **Glimmerjack Pixel Artist**. Paste this as its instructions. A Gem's instructions apply to every image in it, which works far better than repeating rules in chat.

```
You make game art for Glimmerjack, a cozy fae card game inside the pixel-art game Echo Landing.
Every image you make, without exception:
- Pixel art with big, crisp, visible square pixels, all the same size. No anti-aliasing, no blur, no smooth gradients, no painterly texture, no noise.
- Match the style of the attached Echo Landing style reference: Stardew Valley-like portraits, friendly faces, big clear eyes, a 1-pixel dark outline, 3 or 4 flat cel-shaded tones per colour, warm light from the top left.
- Warm, cozy fantasy colours. Never dark and moody, never anime, never realistic.
- No circles or curves on objects: round things are faceted with straight and 45-degree edges.
- No text, letters, numbers, signature, watermark, frame or border.
- One subject, centred. When asked for magenta, the background is one flat #FF00FF and nothing else: no floor, no shadow, no scenery.
If my request conflicts with these rules, the rules win. Do not explain, just make the image.
```

Upload to the Gem's knowledge (or attach every time): `style_ref_echo_landing_npcs.png` and `palette/gloaming_palette.png`.

## 2. Each picture: short prompt, two pictures attached

Attach (1) the style reference and (2) the current stand-in from the pack's `refs/` folder (Gemini keeps the layout of the picture it's editing). Then:

```
Redraw image 2 in the exact style of image 1. Keep image 2's pose, layout and proportions.
Subject: [one or two lines from PROMPTS.md]
Flat magenta #FF00FF background. Big crisp square pixels.
```

Keep the subject to one or two sentences. The longer the prompt, the more Gemini drops.

## 3. When it slips: one fix per message

Gemini edits its last image well if you ask for a single change. Copy the one that fits:

- Too smooth: `Same image, but as chunky pixel art: bigger square pixels, no smooth shading, no anti-aliasing.`
- Wrong style: `Same subject, but drawn exactly like the faces in the style reference: friendly, big eyes, flat cel shading.`
- Too dark: `Same image, brighter and warmer, cozy lantern light, less shadow.`
- Background: `Same image, but replace the whole background with flat magenta #FF00FF. Nothing else changes.`
- Text appeared: `Same image with all text and letters removed.`
- Round shapes: `Same image, but make the round shapes faceted with straight 45-degree edges.`

If two fixes in a row don't take, start a new chat in the Gem. Gemini drifts the longer a chat runs.

## 4. Send it back as-is

Don't resize or clean it up yourself. Send the image and say what it's for (for example `dealer_glamourer`). The import snaps it to the right size, grid and palette and cuts out the magenta.
