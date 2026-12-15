-- Export the tiling fields seen around the habitat and the deck swatches.
-- Run from the project root. The normal game loads the checked-in PNGs.
local root = app.params.root or "."
local src = root .. "/artwork/station/surfaces/"
local art = root .. "/art/lunar/surfaces/"
local fields = {
  basalt = {1056,768}, impacts = {1200,768,"cutout"}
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
  local w,h,mode = table.unpack(fields[name])
  local doc = assert(app.open(src .. name .. ".aseprite"), name)
  assert(doc.width == w and doc.height == h and #doc.frames == 1
         and doc.colorMode == ColorMode.RGB, "Check size or format of " .. name)
  local sheet = Image(w,h,ColorMode.RGB)
  sheet:drawSprite(doc, 1)
  assert(sheet:shrinkBounds().width > 0)
  if mode ~= "cutout" then
    for pixel in sheet:pixels() do
      assert(app.pixelColor.rgbaA(pixel()) == 255, "Gap in " .. name)
    end
  end
  assert(sheet:saveAs(art .. name .. ".png"))
  doc:close()
  print(name, w, h)
end
