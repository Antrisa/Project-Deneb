extends RefCounted
const ART := preload("table_buttons.png")
const ORIGINS := {40:0, 62:40, 54:102, 44:156, 65:200, 96:265, 86:361, 100:447}

static func draw(host, clock:float, id:String, rect:Rect2, caption:String, main:bool=false, enabled:bool=true) -> void:
	var w:=roundi(rect.size.x)
	if not ORIGINS.has(w) or rect.size.y!=20:
		host.button(id,rect,caption,main,enabled)
		return
	host.hits.append([id,rect,enabled])
	var cv=host.canvas
	var hover:bool=enabled and host.hover==id
	var wager:=id.begins_with("wager/")
	var state:=4 if not enabled else (int(main)+2*int(hover))
	var pos:=rect.position.round()
	cv.draw_texture_rect_region(ART,Rect2(pos,rect.size),Rect2(ORIGINS[w],state*20,w,20))
	if wager:
		var socket:=1 if main else (0 if enabled else 2)
		cv.draw_texture_rect_region(ART,Rect2(pos+Vector2(7,4),Vector2(11,11)),Rect2(547,11*socket,11,11))
	var ink:=Color("#fff3cf") if main or hover else Color("#efe7ff")
	var amount:=Color("#ffdf7d") if enabled else Color("#aaa0bd")
	if not enabled: ink=amount
	var s:=caption.strip_edges()
	var left:=20 if wager else 8
	var avail:=w-left-8
	var gap:=s.rfind("  ")
	var has_price:=gap>0 and (wager or id.begins_with("bet/"))
	var word:=s.left(gap) if has_price else s
	var price:=s.substr(gap+2) if has_price else ""
	var spacer:=7 if has_price else 0
	var total:float=host.width(word,"label")+spacer+host.width(price,"label")
	# Keep all the digits in free play. The layout only compresses when necessary.
	if total>avail and has_price:
		spacer=3
		total-=4
	if total>avail and id.begins_with("bet/"):
		word=word.left(1)
		total=host.width(word,"label")+spacer+host.width(price,"label")
	var scale_x:=minf(1.0,avail/maxf(total,1.0))
	var at:=pos+Vector2(left+roundf((avail-total*scale_x)*.5),1)
	if scale_x<1:
		cv.draw_set_transform(at,0.0,Vector2(scale_x,1))
		at=Vector2.ZERO
	host.txt(at,word,"label",ink)
	if has_price:
		host.txt(at+Vector2(host.width(word,"label")+spacer,0),price,"label",amount)
	if scale_x<1: cv.draw_set_transform(Vector2.ZERO)
	if hover:
		# One passing glint confined to the trim. The text and hit box stay still.
		var t:=fposmod(clock,2.4)
		if t<.70:
			var x:=roundi(5+(w-11)*t/.70)
			cv.draw_rect(Rect2(pos+Vector2(x-2,1),Vector2(5,1)),Color("#fff1ac"))
			cv.draw_rect(Rect2(pos+Vector2(x,0),Vector2(1,3)),Color("#fffdf7"))
