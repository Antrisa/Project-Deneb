-- Six values from cool shade to sunlit edge for each editable dye.
-- Each row is the Aseprite swatch, the native light and its Godot channel.
local rgba = app.pixelColor.rgba
local function hex(s) return rgba(tonumber(s:sub(1,2),16),tonumber(s:sub(3,4),16),tonumber(s:sub(5,6),16),255) end
local function ramp(s)
  local values={}
  for k in s:gmatch('%x%x%x%x%x%x') do table.insert(values,hex(k)) end
  return values
end
local channels={bottoms={},tops={},hair={},faces={}}
local function set(field, display, source, mask)
  local colours,shade = ramp(display),ramp(source)
  assert(#colours == #shade)
  for i,key in ipairs(colours) do
    table.insert(channels[field],{key,shade[i],hex(mask)})
  end
end
local cloth='413958 655675 8c8c8c b6b0a6 dcd3b8 f8f0cd'
local skin='672d40 96555b b07572 b9b5ad bdcfcb b48b88'
set('bottoms','2e1e2e 493040 64434b 815459 9d685e b87b6e',cloth,'ff0040')
set('tops','1a304b 294b6b 397881 4a9799 5ab2aa 64cebe',cloth,'ff0040')
set('hair','452036 642a32 89492c b76837 d48946 f0ad55','4d365f 673e68 8f8a86 c7bbac ead6c8 fff5df','ff0040')
for _,role in ipairs{'bottoms','tops'} do
  set(role,'883d46 c96053 ea9374 f5b58a fed09a f58a71',skin,'00ff40')
end
set('faces','883d46 c96053 ea9374 f5b58a fed09a f58a71','4e2230 724045 855956 8c8983 8f9d9a 886967','ff0040')
set('faces','263526 42613a 70a355','565656 969696 e3e3e3','0000ff')
return {hex=hex, ramp=ramp, channels=channels}
