-- Example: aseprite -b --script-param name=job,kit --script tools/dev/aseprite/export_residents.lua
local root = app.params.root or "."
local files = dofile(root .. "/tools/dev/aseprite/resident_files.lua")
local art = root .. "/art"
local source = root .. "/artwork/crew/residents"
local events = {"talk d", "laugh d", "sad d", "jump d", "gift r", "bench d", "wave d"}

local function read_labels(path)
  local rows = {}
  for line in files.text(path):gmatch("[^\r\n]+") do
    rows[#rows+1] = line
  end
  return rows
end

local function plates(sprite, clips)
  assert(sprite.width == 36 and sprite.height == 48 and sprite.colorMode == ColorMode.RGB)
  local index = {}
  for _, tag in ipairs(sprite.tags) do
    assert(not index[tag.name], "Repeated tag " .. tag.name)
    index[tag.name] = tag
  end
  local result = {}
  for name, clip in pairs(clips) do
    local w = math.floor(clip.width)
    local sheet = Image(w * #clip.ms, 4 * 48, ColorMode.RGB)
    for d = 1, 4 do
      local key = files.tag(name, d)
      local range = assert(index[key], "Missing animation " .. key)
      local start = range.fromFrame.frameNumber
      assert(range.toFrame.frameNumber - start + 1 == #clip.ms, "Check length " .. key)
      for i, duration in ipairs(clip.ms) do
        local n = start + i - 1
        assert(math.abs(sprite.frames[n].duration * 1000 - duration) < 0.5,
               "Check timing of " .. key .. " frame " .. i .. " against clips.json")
        local frame = Image(36, 48, ColorMode.RGB)
        frame:drawSprite(sprite, n)
        if w == 24 then
          local box = frame:shrinkBounds()
          assert(box.width == 0 or (box.x >= 6 and box.x + box.width <= 30),
                 "Walk key outside 24 px in " .. key .. " frame " .. i)
          frame = Image(frame, Rectangle(6, 0, w, 48))
        end
        sheet:drawImage(frame, Point((i - 1) * w, (d - 1) * 48))
      end
    end
    result[name] = sheet
  end
  return result
end

local function motion(sheets, idle, cycle, order)
  local result = Image(96, (#order + 1) * 48, ColorMode.RGB)
  for r = 0, #order do
    local name = r == 0 and idle or cycle
    local pad = name == "cap_wait" and 6 or 0
    local x = r == 0 and pad or (order[r] - 1) * 24
    for d = 0, 3 do
      local cel = Image(sheets[name], Rectangle(x, d * 48, 24, 48))
      result:drawImage(cel, Point(d * 24, r * 48))
    end
  end
  return result
end

local function strip(sheets, labels)
  local result = Image(144, #labels * 48, ColorMode.RGB)
  for r, key in ipairs(labels) do
    local name, face = key:match("^([%w_]+) ([dulr])$")
    if name == "valve_d" or name == "valve_l" then name = "valve" end
    local row = assert(sheets[name], "Missing action " .. key)
    local d = string.find("dulr", face, 1, true) - 1
    assert(row.width == 144, key)
    result:drawImage(Image(row, Rectangle(0, d * 48, 144, 48)), Point(0, (r - 1) * 48))
  end
  return result
end

local function export(name)
  local folder, clips = files.paths(art, name)
  local sprite = assert(app.open(source .. "/" .. name .. ".aseprite"), name)
  local sheets = plates(sprite, clips)
  sprite:close()
  local prefix = art .. "/npc_" .. name
  local labels = prefix .. "_act_rows.txt"
  if not app.fs.isFile(labels) then
    labels = art .. "/npc_" .. name:match("^[a-z]+") .. "_act_rows.txt"
  end
  local walk = motion(sheets, "stand", "walk", {1,3,2,4})
  local exports = {
    [prefix] = walk,
    [prefix .. "_act"] = strip(sheets, read_labels(labels)),
    [prefix .. "_event"] = strip(sheets, events)
  }
  local extra = art .. "/resident_poses/npc_" .. name
  if app.fs.isFile(extra .. "_rows.txt") then
    exports[extra] = strip(sheets, read_labels(extra .. "_rows.txt"))
  end
  if name == "kit" then
    exports[folder .. "/walk_motion"] = motion(sheets, "stand", "walk", {1,2,3,4})
    exports[folder .. "/cap_motion"] = motion(sheets, "cap_wait", "cap_walk", {1,2,3,4})
    exports[folder .. "/run_motion"] = motion(sheets, "stand", "run", {1,2,3,4,5,6,7,8})
  elseif name:match("^maren") then
    exports[folder .. "/walk_motion"] = walk
  end
  local id, season = name:match("^([a-z]+)_([a-z]+)$")
  if season == "winter" or season == "summer" then
    local seasonal = art .. "/" .. season .. "/npc_" .. id
    if app.fs.isFile(seasonal .. ".png") then exports[seasonal] = walk end
  end
  for key, sheet in pairs(sheets) do exports[folder .. "/" .. key] = sheet end
  local count = 0
  for path, image in pairs(exports) do
    assert(image:saveAs(path .. ".png"), path)
    count = count + 1
  end
  print(name, count, "PNG sheets")
end

if app.params.name then
  for name in app.params.name:gmatch("[^,]+") do export(name) end
else
  for _, filename in ipairs(app.fs.listFiles(source)) do
    if app.fs.fileExtension(filename) == "aseprite" then
      export(app.fs.fileTitle(filename))
    end
  end
end
