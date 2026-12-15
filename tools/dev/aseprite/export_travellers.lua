-- The first key is stationary, then comes a full two-step cycle in time order.
local root = app.params.root or "."
local sprite = assert(app.open(root .. "/artwork/crew/travellers.aseprite"))
assert(sprite.width == 24 and sprite.height == 48 and sprite.colorMode == ColorMode.RGB)
local tags, guests = {}, {}
for _, tag in ipairs(sprite.tags) do
  assert(not tags[tag.name], "Duplicate tag " .. tag.name)
  tags[tag.name] = tag
end

for n = 1, 10 do
  local image = Image(96, 240, ColorMode.RGB)
  for d = 1, 4 do
    local name = string.format("%02d %s", n, ("dulr"):sub(d, d))
    local tag = assert(tags[name], name)
    local first = tag.fromFrame.frameNumber
    assert(tag.toFrame.frameNumber - first == 4, "Check frame count in " .. name)
    for r, beat in ipairs({0, 1, 3, 2, 4}) do
      local frame = Image(24, 48, ColorMode.RGB)
      frame:drawSprite(sprite, first + beat)
      local box = frame:shrinkBounds()
      assert(box.y + box.height == 46, "Guest " .. name .. " frame " .. beat .. " lost ground contact")
      image:drawImage(frame, Point((d - 1) * 24, (r - 1) * 48))
    end
  end
  guests[n] = image
end
sprite:close()
for n, image in ipairs(guests) do
  assert(image:saveAs(string.format("%s/art/guests/guest_%02d.png", root, n)))
end
print(#guests, "guest sheets")
