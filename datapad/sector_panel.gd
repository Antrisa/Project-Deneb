extends RefCounted

# The player and all three layers share a map. Keep the world coordinates
# intact. If a badge would cover another target, a short line leads back to
# its true position. Each target also has one full-width directory entry.
const MAP := Rect2i(69,137,368,204)
const ROWS := 8
const LAYERS := ["mark","person","forage"]
const LABELS := ["Places","People","Finds"]
const PERSON := "#90ddf4"
const GUEST := "#ffca68"
const GATHER := "#a7e48a"
const PLAYER := "#ca463f"

var layer := 0
var sheet := 0
var selected := ""
var tip_at := Vector2i.ZERO

func reset() -> void:
	layer = 0
	sheet = 0
	selected = ""

func _data(pad, index: int) -> Array:
	match index:
		0: return pad.sector_marks
		1: return pad.sector_people
		_: return pad.sector_forage

func _pin_id(id: String) -> String:
	if id.begins_with("directory/"):
		return LAYERS[layer]+"/"+id.get_slice("/",1)
	return id

# In co-op the clock keeps ticking while a partner walks. A resident can
# move or change rows, and a collected find can disappear. Follow the
# actual person (including the guest number) or the exact resource site.
func _follow(id: String, group: int, old: Array, fresh: Array) -> String:
	if _pin_id(id).get_slice("/",0) != LAYERS[group]:
		return id
	var index := id.get_slice("/",1).to_int()
	if index < 0 or index >= old.size():
		return ""
	var row: Array = old[index]
	var next := fresh.find(row)
	if next < 0 and group == 1:
		var identity := row.slice(1)
		next = fresh.find_custom(func(person): return person.slice(1) == identity)
	return id.get_slice("/",0)+"/"+str(next) if next >= 0 else ""

func update_live(pad, people: Array, finds: Array) -> void:
	for group in [1,2]:
		var old := _data(pad, group)
		var fresh := people if group == 1 else finds
		if old == fresh:
			continue
		selected = _follow(selected, group, old, fresh)
		var focus := _follow(pad._focus_id, group, old, fresh)
		if focus != pad._focus_id:
			pad._focus_id = focus if focus != "" else "map_layer/"+str(layer)
			if _pin_id(focus).get_slice("/",0) == LAYERS[layer]:
				sheet = focus.get_slice("/",1).to_int()/ROWS
		if pad._focus_by_page.has("Map"):
			pad._focus_by_page["Map"] = _follow(pad._focus_by_page["Map"], group, old, fresh)
		# A moving pin may no longer be under the mouse.
		if pad._hover_id.begins_with(LAYERS[group]+"/"):
			var index: int = pad._hover_id.get_slice("/",1).to_int()
			if index >= fresh.size() or index >= old.size() or fresh[index] != old[index]:
				pad._hover_id = ""
	pad.sector_people = people
	pad.sector_forage = finds

func activate(pad, kind: String, arg: String) -> void:
	if kind=="mark_pages":
		sheet += 1 if arg=="next" else -1
	elif kind=="map_layer":
		layer = arg.to_int()
		sheet = 0
		selected = ""
	else:
		var pin := _pin_id(kind+"/"+arg)
		layer = LAYERS.find(pin.get_slice("/",0))
		sheet = arg.to_int()/ROWS
		selected = "" if selected==pin else pin

# Jump between a list entry and its exact pin, including in a crowd
# where the nearest neighbour in all four directions can be another pin.
func linked_focus(id: String, direction: Vector2) -> String:
	var kind := id.get_slice("/",0)
	var index := id.get_slice("/",1).to_int()
	if kind == "directory":
		if direction == Vector2.LEFT:
			return _pin_id(id)
		if direction == Vector2.UP and index%ROWS == 0:
			return "map_layer/"+str(layer)
	elif kind in LAYERS and direction == Vector2.RIGHT:
		layer = LAYERS.find(kind)
		sheet = index/ROWS
		return "directory/"+str(index)
	return ""

func _pin_colour(type: int, row: Array) -> String:
	if type==1:
		return GUEST if row.size()>2 else PERSON
	return GUEST if row.size()>2 else GATHER

func _bound(at: Vector2i, radius: int) -> Vector2i:
	var margin := Vector2i.ONE*(radius+2)
	return at.clamp(MAP.position+margin,MAP.end-margin-Vector2i.ONE)

func _free(box: Rect2i, placed: Array[Rect2i]) -> bool:
	for used in placed:
		if box.intersects(used):
			return false
	return true

func _place(at: Vector2i, radius: int, placed: Array[Rect2i]) -> Rect2i:
	var extent := Vector2i.ONE*radius
	var step := 4
	# Search successive rings, nearest first. In normal play most markers
	# fit at their true position, even on the busiest concourse.
	for ring in 1+maxi(MAP.size.x,MAP.size.y)/step:
		var count := maxi(1,ring*8)
		for i in count:
			var offset := Vector2i.ZERO
			if ring>0:
				offset = Vector2i((Vector2.RIGHT.rotated(i*TAU/count)*ring*step).round())
			var center := _bound(at+offset,radius)
			var box := Rect2i(center-extent,2*extent+Vector2i.ONE)
			if _free(box,placed):
				placed.append(box.grow(1))
				return box
	return Rect2i(_bound(at,radius)-extent,2*extent+Vector2i.ONE)

func _pins(pad, origin: Vector2i, active: String) -> void:
	var placed: Array[Rect2i] = []
	var badges: Array = []
	var player := _bound(origin+Vector2i(pad.sector_you),5)
	if pad.sector_you.x>=0:
		placed.append(Rect2i(player-Vector2i(6,6),Vector2i(13,13)))
	for type in LAYERS.size():
		var entries := _data(pad,type)
		for i in entries.size():
			var id: String = LAYERS[type]+"/"+str(i)
			var actual := _bound(origin+Vector2i(entries[i][0]),0)
			var box := _place(actual,[7,5,4][type],placed)
			var center := box.get_center()
			if center != actual:
				pad._line(actual.x,actual.y,center.x,center.y,pad.HUD_INK,2.0)
				pad._line(actual.x,actual.y,center.x,center.y,"#e6ddd2",1.0)
			if id==active: tip_at = center
			badges.append([box,type,i,id])
	for badge in badges:
		var box: Rect2i = badge[0]
		var type: int = badge[1]
		var i: int = badge[2]
		var id: String = badge[3]
		var center := box.get_center()
		var x := center.x
		var y := center.y
		var lit := id==active or id==selected
		if lit:
			var r := box.grow(2)
			pad._outline(r.position.x,r.position.y,r.size.x,r.size.y,pad.IVORY)
		if type==0:
			pad._rect(x-7,y-7,15,15,pad.HUD_INK)
			pad._rect(x-6,y-6,13,13,pad.HUD_GOLD)
			pad._rect(x-5,y-5,11,11,pad.ORANGE if lit else "#5c392e")
			var number := str(i+1)
			pad._txt(x+1-pad._width(number,"micro")/2,y-5,number,"micro",pad.IVORY)
		else:
			var col := _pin_colour(type,_data(pad,type)[i])
			var r := 4 if type==1 else 3
			pad._rect(x-r,y-r,r*2+1,r*2+1,pad.HUD_INK)
			pad._rect(x-r+1,y-r+1,r*2-1,r*2-1,col)
			if type==1:
				pad._img("i_crew",x-3,y-3,7,7,pad.HUD_INK)
			else:
				pad._rect(x-r+1,y-r+1,r*2-1,1,pad.IVORY)
		pad._hit(id,box.position.x,box.position.y,box.size.x,box.size.y)
	if pad.sector_you.x>=0:
		for dy in range(-6,7):
			var r := 6-absi(dy)
			pad._rect(player.x-r,player.y+dy,2*r+1,1,pad.HUD_INK)
			if r>0: pad._rect(player.x-r+1,player.y+dy,2*r-1,1,pad.IVORY)
			if r>1: pad._rect(player.x-r+2,player.y+dy,2*r-3,1,PLAYER)

func _legend(pad) -> void:
	pad._rect(69,341,368,20,pad.HUD_INK)
	var key := [["YOU",PLAYER],["PLACE",pad.HUD_GOLD],["RESIDENT",PERSON]]
	if pad.sector_people.any(func(p): return p.size()>2):
		key.append(["GUEST",GUEST])
	if not pad.sector_forage.is_empty():
		key.append(["FIND",GATHER])
	if pad.sector_forage.any(func(p): return p.size()>2):
		key.append(["RARE",GUEST])
	var x := 79
	for part in key:
		pad._rect(x,348,6,6,part[1])
		pad._txt(x+11,345,part[0],"micro",pad.IVORY)
		x += 26+pad._width(part[0],"micro")

func _directory(pad, active: String) -> void:
	var groups := 2 if pad.sector_forage.is_empty() else 3
	var step := 240/groups
	for k in groups:
		var label: String = "%s (%d)" % [LABELS[k],_data(pad,k).size()]
		pad._btn("map_layer/"+str(k),458+k*step,137,step-3,21,label,k==layer)
	var entries := _data(pad,layer)
	if entries.is_empty():
		pad._txt(461,173,"No people here" if layer==1 else "No marked places","body",pad.MUTED)
		return
	var pages := ceili(entries.size()/float(ROWS))
	sheet = clampi(sheet,0,pages-1)
	var first := sheet*ROWS
	for i in range(first,mini(first+ROWS,entries.size())):
		var row := i-first
		var y := 162+row*22
		var pin: String = LAYERS[layer]+"/"+str(i)
		var lit := pin==active or pin==selected
		if lit or row%2==0:
			pad._rect(458,y,237,20,"#f0d4b9" if lit else "#eae8df")
		if layer==0:
			var number := str(i+1)
			pad._rect(462,y+2,18,16,pad.ORANGE if lit else "#5c392e")
			pad._txt(471-pad._width(number,"micro")/2,y+4,number,"micro",pad.IVORY)
		else:
			pad._rect(466,y+5,10,10,pad.HUD_FACE)
			pad._rect(468,y+7,6,6,_pin_colour(layer,entries[i]))
		var name := str(entries[i][1])
		pad._txt(486,y+2,pad._clip(name,205,"label"),"label",pad.INK)
		pad._hit("directory/"+str(i),458,y,237,20)
	if pages>1:
		pad._btn("mark_pages/prev",458,343,62,20,"Prev",false,sheet>0)
		var text := "Page %d / %d" % [sheet+1,pages]
		pad._txt(577-pad._width(text,"label")/2,345,text,"label",pad.MUTED)
		pad._btn("mark_pages/next",633,343,62,20,"Next",false,sheet+1<pages)

func draw(pad) -> void:
	if layer==2 and pad.sector_forage.is_empty():
		reset()
	var title: String = pad.sector_title
	var heading := "title" if pad._width(title,"title")<=366 else "mid"
	pad._txt(68,97 if heading=="title" else 103,title,heading)
	pad._txt(458,103,"Directory","mid")
	pad._rect(69,130,368,1,pad.RULE)
	pad._rect(458,130,237,1,pad.RULE)
	pad._rect(69,137,368,204,pad.HUD_FACE)
	var origin := MAP.position+(MAP.size-Vector2i(pad.sector_size))/2
	pad._img("sector_map",origin.x,origin.y,pad.sector_size.x,pad.sector_size.y)
	pad._outline(69,137,368,204,pad.HUD_INK)
	var active: String = pad._hover_id
	if active=="" and not pad._pointer_active and pad._focus_moved:
		active=pad._focus_id
	active=_pin_id(active)
	_pins(pad,origin,active)
	_legend(pad)
	_directory(pad,active)

func tip(pad, id: String) -> void:
	var pin := _pin_id(id)
	var i := pin.get_slice("/",1).to_int()
	match pin.get_slice("/",0):
		"mark": pad._map_place_tip(i)
		"person":
			if i<pad.sector_people.size():
				pad._map_person_tip(str(pad.sector_people[i][1]))
		"forage":
			if i<pad.sector_forage.size():
				pad._tip([["text",str(pad.sector_forage[i][1])]],190)
