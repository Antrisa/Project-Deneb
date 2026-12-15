-- A single Aseprite document covers each character and outfit. Clip
-- numbers, frame timings and direction names come from the game data.
local function text(path)
  local f, err = io.open(path, "r")
  assert(f, err)
  local value = f:read("a")
  f:close()
  return value
end

local directions = {"South", "North", "West", "East"}
local function paths(art, name)
  assert(name:match("^[a-z_]+$"), "Invalid resident name")
  local folder = name
  if name == "tally" then
    folder = "eshu"
  elseif name == "maren" then
    folder = "maren/clinic"
  elseif name ~= "ana_chernog" then
    folder = name:gsub("_", "/")
  end
  local actor = folder:match("^[^/]+")
  local source = art .. "/" .. actor .. "/clips.json"
  local manifest = json.decode(text(source))
  assert(manifest.directions[1] == "front" and manifest.directions[4] == "right", source)
  return art .. "/" .. folder, manifest.clips
end

local function tag_name(action, d)
  return action .. " " .. directions[d]
end

return {paths=paths, tag=tag_name, text=text}
