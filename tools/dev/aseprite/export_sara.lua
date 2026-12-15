-- Export S.A.R.A.'s in-game projection and the two smaller atlas variants.
local root = app.params.root or "."
local files = dofile(root .. "/tools/dev/aseprite/resident_files.lua")
local function source(name, w)
  local path = root .. "/artwork/crew/" .. name .. ".aseprite"
  local sprite = assert(app.open(path), path)
  assert(sprite.width == w and sprite.height == 48 and sprite.colorMode == ColorMode.RGB)
  local tags = {}
  for _, tag in ipairs(sprite.tags) do
    assert(not tags[tag.name], "Duplicate tag " .. tag.name)
    tags[tag.name] = tag
  end
  local function start(name, count)
    local tag = assert(tags[name], "Missing tag " .. name)
    local first = tag.fromFrame.frameNumber
    assert(tag.toFrame.frameNumber - first + 1 == count, "Check frame count in " .. name)
    return first
  end
  return sprite, start
end

local function project()
  local sprite, start = source("sara", 64)
  local actors = {}
  for _, layer in ipairs(sprite.layers) do
    actors[layer.name] = layer
  end
  assert(actors.Projection and actors.Summoned, "Name layers Projection and Summoned")
  local folder = root .. "/sara/"
  local manifest = json.decode(files.text(folder .. "animations.json"))
  local outputs = {}
  for _, clip in ipairs(manifest.animations) do
    local first = start(clip.name, clip.frames)
    for _, key in ipairs({"body", "objects"}) do
      local width = key == "body" and 40 or 64
      local sheet = Image(width * clip.frames, 48, ColorMode.RGB)
      for _, layer in ipairs(sprite.layers) do
        layer.isVisible = (layer == actors.Projection and key == "body")
                       or (layer == actors.Summoned and key == "objects")
      end
      for i = 0, clip.frames - 1 do
        local idx = first + i
        assert(math.abs(sprite.frames[idx].duration * 1000 - 1000 / clip.fps) <= 0.51,
               "Change timing in the manifest too for " .. clip.name)
        local frame = Image(sprite.width, 48, ColorMode.RGB)
        frame:drawSprite(sprite, idx)
        local box = frame:shrinkBounds()
        local pad = (sprite.width - width) // 2
        assert(box.width == 0 or (box.x >= pad and box.x + box.width <= pad + width),
               "Projection clips at frame " .. idx)
        sheet:drawImage(Image(frame, Rectangle(pad, 0, width, 48)), Point(i * width, 0))
      end
      -- The projector in the game draws at half the normal actor scale.
      local pixels = Image(sheet.width * 2, 96, ColorMode.RGB)
      for pixel in sheet:pixels() do
        local value = pixel()
        if value ~= 0 then
          local x, y = 2 * pixel.x, 2 * pixel.y
          pixels:drawPixel(x, y, value)
          pixels:drawPixel(x + 1, y, value)
          pixels:drawPixel(x, y + 1, value)
          pixels:drawPixel(x + 1, y + 1, value)
        end
      end
      outputs[folder .. clip[key]] = pixels
    end
  end
  sprite:close()
  for path, sheet in pairs(outputs) do assert(sheet:saveAs(path), path) end
  print("S.A.R.A.", #manifest.animations, "projection clips")
end

local function small()
  local sprite, start = source("sara_solid", 36)
  local prefix = root .. "/art/npc_sara"
  local function motion(key, order)
    local sheet = Image(96, #order * 48, ColorMode.RGB)
    for d = 1, 4 do
      for j, beat in ipairs(order) do
        local name = key .. " " .. ("dulr"):sub(d, d)
        local frame = Image(36, 48, ColorMode.RGB)
        frame:drawSprite(sprite, start(name, #order) + beat)
        local box = frame:shrinkBounds()
        assert(box.x >= 6 and box.x + box.width <= 30, "Key outside 24 px in " .. name)
        sheet:drawImage(Image(frame, Rectangle(6, 0, 24, 48)), Point((d - 1) * 24, (j - 1) * 48))
      end
    end
    return sheet
  end
  local solid = motion("solid", {0, 1, 3, 2, 4})
  local legacy = motion("pad", {0, 1, 2})
  local actions = {}
  for name in files.text(prefix .. "_solid_act_rows.txt"):gmatch("[^\r\n]+") do
    actions[#actions + 1] = start(name, 4)
  end
  local strip = Image(144, #actions * 48, ColorMode.RGB)
  for r, idx in ipairs(actions) do
    for i = 0, 3 do
      strip:drawSprite(sprite, idx + i, Point(i * 36, (r - 1) * 48))
    end
  end
  sprite:close()
  assert(legacy:saveAs(prefix .. ".png"))
  assert(solid:saveAs(prefix .. "_solid.png"))
  assert(strip:saveAs(prefix .. "_solid_act.png"))
  assert(Image(solid, Rectangle(0, 0, 24, 48)):saveAs(prefix .. "_solid_idle.png"))
end

if app.params.part ~= "solid" then project() end
if app.params.part ~= "projection" then small() end
