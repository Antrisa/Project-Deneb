-- Open the resident's Aseprite file to edit the cels, then run this from
-- the project root. Add --script-param name=ana,job before --script to
-- publish just those two files. The PNG strips are the runtime assets.
local root = app.params.root or "."
local folder = root .. "/artwork/portraits"
local extra = {ana = "chernog", maren = "weekend", sara = "solid"}
local size, count = 96, 7
local function strip(doc, tag)
  local first = tag.fromFrame.frameNumber
  assert(tag.toFrame.frameNumber - first + 1 == count, "Expected seven expressions in " .. tag.name)
  local sheet = Image(size * count, size, ColorMode.RGB)
  local frames = {}
  for i = 0, count - 1 do
    local img = Image(size, size, ColorMode.RGB)
    img:drawSprite(doc, first + i)
    local b = img:shrinkBounds()
    assert(b.width > 0 and b.x > 0 and b.x + b.width < size and b.y > 0 and
           b.y + b.height == size, "Check clearance around frame " .. (first + i))
    for j, other in ipairs(frames) do
      assert(not img:isEqual(other), "Repeated expressions " .. j .. " and " .. (i + 1))
    end
    frames[i + 1] = img
    sheet:drawImage(img, Point(i * size, 0))
  end
  return sheet
end

local function export(key)
  assert(key:match("^[a-z0-9_]+$"), key)
  local doc = assert(app.open(folder .. "/" .. key .. ".aseprite"), key)
  local tags = {base = true, summer = true, winter = true}
  if extra[key] then tags[extra[key]] = true end
  assert(doc.width == size and doc.height == size and doc.colorMode == ColorMode.RGB)
  assert(#doc.frames == #doc.tags * count)
  local files, used = {}, {}
  for _, tag in ipairs(doc.tags) do
    local variant = tag.name
    assert(tags[variant], "Unexpected tag " .. variant)
    tags[variant] = nil
    for i = tag.fromFrame.frameNumber, tag.toFrame.frameNumber do
      assert(not used[i], "Overlapping tags at frame " .. i)
      used[i] = true
    end
    local id, dir = key, root .. "/art"
    if variant == extra[key] then
      id = key .. "_" .. variant
    elseif variant ~= "base" then
      dir = dir .. "/" .. variant
    end
    files[dir .. "/portrait_" .. id .. ".png"] = strip(doc, tag)
  end
  assert(not next(tags), "Missing outfit for " .. key)
  for path, img in pairs(files) do
    app.fs.makeAllDirectories(app.fs.filePath(path))
    assert(img:saveAs(path), path)
  end
  print(key, #doc.tags, "outfits")
  doc:close()
end

if app.params.name then
  for key in app.params.name:gmatch("[^,]+") do export(key) end
else
  for _, path in ipairs(app.fs.listFiles(folder)) do
    if app.fs.fileExtension(path) == "aseprite" then export(app.fs.fileTitle(path)) end
  end
end
