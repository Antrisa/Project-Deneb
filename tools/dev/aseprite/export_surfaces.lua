-- Export habitat surfaces from Aseprite. Run from the project root.
-- Swatches are named by tag so reordering their frames is safe.
-- Animations keep timeline order in a horizontal strip.
local root = app.params.root or "."
local src = root .. "/artwork/station/surfaces/"
local art = root .. "/art/lunar/surfaces/"
local fields = {
  basalt = {1056, 768}, impacts = {1200, 768, cutout=true},
  linings = {192, 192, tags={
    "walnut", "oak", "maple", "terracotta", "ocean", "wine", "galley", "porcelain", "cabin"
  }},
  industrial = {192, 192, tags={
    "tread", "kiln", "coolant", "grate", "hangar", "apron", "module", "cement", "track", "court_mat"
  }},
  paving = {192, 192, tags={
    "walk", "crossing", "court", "commons", "arcade", "garden", "patina", "spring", "marble"
  }},
  precinct = {360, 312, cutout=true},
  wayfinding = {144, 144, cutout=true, tags={
    "tracer", "sprig", "mariner", "rosette", "undertow", "astrolabe"
  }},
  tapestry = {384, 324, cutout=true},
  basin = {264, 264, cutout=true},
  jet = {168, 168, cutout=true, strip=8}
}
local jobs = {}
if app.params.name then
  for name in app.params.name:gmatch("[^,]+") do
    assert(fields[name], "Unknown surface " .. name)
    jobs[#jobs+1] = name
  end
else
  for name in pairs(fields) do jobs[#jobs+1] = name end
  table.sort(jobs)
end
assert(#jobs > 0)
app.fs.makeAllDirectories(art)
for _, name in ipairs(jobs) do
  local spec = fields[name]
  local w, h = spec[1], spec[2]
  local doc = assert(app.open(src .. name .. ".aseprite"), name)
  assert(doc.width == w and doc.height == h and doc.colorMode == ColorMode.RGB,
         "Check size or format of " .. name)
  local count = spec.tags and #spec.tags or spec.strip or 1
  assert(#doc.frames == count, "Check frames in " .. name)
  local frames, seen = {}, {}
  if spec.tags then
    assert(#doc.tags == count, "Check tags in " .. name)
    for _, tag in ipairs(doc.tags) do
      local frame = tag.fromFrame.frameNumber
      assert(not seen[frame] and not frames[tag.name] and tag.toFrame.frameNumber == frame,
             "Check labels for " .. tag.name)
      frames[tag.name], seen[frame] = frame, true
    end
  end
  local sheet
  for i = 1, count do
    local id = spec.tags and spec.tags[i] or name
    local frame = spec.tags and assert(frames[id], "Missing material " .. id) or i
    local image = Image(w, h, ColorMode.RGB)
    image:drawSprite(doc, frame)
    assert(image:shrinkBounds().width > 0, id)
    if not spec.cutout then
      for pixel in image:pixels() do
        assert(app.pixelColor.rgbaA(pixel()) == 255, "Gap in " .. id)
      end
    end
    if spec.strip then
      sheet = sheet or Image(w * count, h, ColorMode.RGB)
      sheet:drawImage(image, Point((i - 1) * w, 0))
    else
      assert(image:saveAs(art .. id .. ".png"))
    end
  end
  if sheet then assert(sheet:saveAs(art .. name .. ".png")) end
  doc:close()
  print(name, w, h, count)
end
