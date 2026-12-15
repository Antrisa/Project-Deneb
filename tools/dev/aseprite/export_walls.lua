-- Public pressure walls. The static sheets stay with the editable
-- artwork. The game only imports the baked walls and roof fixtures.
local root = app.params.root or "."
local src = root .. "/artwork/station/walls/"
local art = root .. "/art/lunar/"
local function tagged(name, w, h, targets, output)
  local sprite = assert(app.open(src .. name .. ".aseprite"))
  assert(sprite.width == w and sprite.height == h and sprite.colorMode == ColorMode.RGB)
  local want, seen = 0, {}
  for _ in pairs(targets) do want = want + 1 end
  assert(#sprite.frames == want and #sprite.tags == want)
  for _, tag in ipairs(sprite.tags) do
    local id = tag.name
    local rect = assert(targets[id], "Unknown tag " .. id)
    local frame = tag.fromFrame.frameNumber
    assert(not seen[id] and not seen[frame] and frame == tag.toFrame.frameNumber, id)
    seen[id], seen[frame] = true, true
    local image = Image(w, h, ColorMode.RGB)
    image:drawSprite(sprite, frame)
    if rect == true then
      for pixel in image:pixels() do
        assert(app.pixelColor.rgbaA(pixel()) == 255, "Gap in wall " .. id)
      end
    else
      local bounds = image:shrinkBounds()
      assert(bounds.width > 0 and bounds.x + bounds.width <= rect[1] and
             bounds.y + bounds.height <= rect[2], "Check crop " .. id)
      image = Image(image, Rectangle(0, 0, rect[1], rect[2]))
    end
    assert(image:saveAs(output .. id .. ".png"))
  end
  sprite:close()
  print(name, want)
end
local name = app.params.name
if not name or name == "casing" then
  tagged("casing", 480, 192, {
    port=true, quarters=true, copper=true, works=true, garden=true,
    pools=true, salon=true, survey=true, cafe=true, sanctum=true
  }, src)
end
if not name or name == "fittings" then
  app.fs.makeAllDirectories(art)
  tagged("fittings", 96, 72, {
    roof_skylight={48,48}, roof_garden={96,63}, roof_pipe={48,46},
    roof_box={48,42}, roof_lights={60,12}, roof_solar={87,48},
    roof_fan={48,48}, roof_hatch={48,48}, roof_duct={60,30},
    roof_tank={46,72}, roof_dish={42,60}
  }, art)
end
