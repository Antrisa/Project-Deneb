extends Node2D
## Self-contained 960 by 540 title. The wing stays detached until scene reload.
signal wing_snapped

const BASE = preload("art/Moon_base.png")
const OPENING = preload("media/01_opening.ogv")
const LOOP = preload("media/02_station_loop.ogv")
const MUSIC = preload("media/theme.mp3")
const FIGHTER = preload("art/Fighter.png")
const BROKEN = preload("art/Fighter_broken.png")
const WING = preload("art/Wing.png")
const FLASH = preload("art/Snap.png")
const CHIPS = preload("art/Fragments.png")
const LOGO = preload("art/Echo_Landing.png")
const BARS = [preload("art/echo_bar_1.png"), preload("art/echo_bar_2.png"), preload("art/echo_bar_3.png")]
const PULSES = [-25.5,-22.9,-18.0,-12.1,-8.7,-4.2,3.1,11.0,20.4,31.7,44.2,53.8,67.4,81.3,91.8,106.8,116.1]
const BURSTS = [-24.2,-21.0,-16.1,-9.7,-3.8,4.8,14.6,27.2,43.7,60.1,77.0,89.6,105.0,114.3]

var craft := Node2D.new()
var video := VideoStreamPlayer.new()
var music := AudioStreamPlayer.new()
var looping := false
var hits := 0
var elapsed := 100.0
var t := 0.0
var ship_pos := Vector2.ZERO
var release := Vector2.ZERO
var release_pan := 0.0
var pick_mask := BitMap.new()
var ship_tex: ImageTexture
var broken_tex: ImageTexture
var wing_tex: ImageTexture
var flash_tex: ImageTexture
var chips_tex: ImageTexture
var wordmark: ImageTexture
var waves: Array[ImageTexture] = []

func scaled_sprite(tex: Texture2D, factor: int = 3) -> ImageTexture:
    var img := tex.get_image()
    img.convert(Image.FORMAT_RGBA8)
    img.resize(img.get_width() * factor, img.get_height() * factor, Image.INTERPOLATE_NEAREST)
    img.fix_alpha_edges()
    return ImageTexture.create_from_image(img)

func _ready() -> void:
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    craft.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    craft.draw.connect(draw_fighter)
    add_child(craft)
    pick_mask.create_from_image_alpha(FIGHTER.get_image(), 0.5)
    ship_tex = scaled_sprite(FIGHTER)
    broken_tex = scaled_sprite(BROKEN)
    wing_tex = scaled_sprite(WING)
    flash_tex = scaled_sprite(FLASH)
    chips_tex = scaled_sprite(CHIPS)
    wordmark = scaled_sprite(LOGO,1)
    for bar in BARS:
        waves.append(scaled_sprite(bar,1))
    video.show_behind_parent = true
    video.expand = true
    video.size = Vector2(960, 540)
    video.mouse_filter = Control.MOUSE_FILTER_IGNORE
    video.stream = OPENING
    add_child(video)
    video.finished.connect(begin_loop)
    music.stream = MUSIC
    add_child(music)
    music.finished.connect(music.play)
    music.play()
    video.play()

func begin_loop() -> void:
    if not looping:
        looping = true
        video.stop()
        video.stream = LOOP
    video.play()

func ramp(q: float) -> float:
    return q*q*q*(1.0-0.5*q)

func camera(seconds: float) -> float:
    var d := clampf(seconds-8.0, 0.0, 18.0)
    if d < 4.0:
        return 4.0*ramp(d/4.0)/14.0
    if d <= 14.0:
        return (d-2.0)/14.0
    return 1.0-4.0*ramp((18.0-d)/4.0)/14.0

func _process(delta: float) -> void:
    elapsed += delta
    t = (26.0 if looping else 0.0) + video.stream_position
    var pan := camera(t)
    var a := TAU*(t-26.0)/120.0
    ship_pos.x = 427.0-225.0*pan+5.8*sin(2*a+0.5)+(1.0-pan)*4.9*sin(t*0.47)
    ship_pos.y = 193.5+61.0*pan+6.2*sin(3*a-0.85)+(1.0-pan)*2.6*sin(t*0.4+0.6)
    if hits == 3:
        ship_pos += Vector2(3.5,1.8)*elapsed*8.0*exp(-elapsed*5.0)
    elif elapsed < 0.33:
        ship_pos.y += sin(elapsed*42.0)*exp(-elapsed*9.0)*hits
    queue_redraw()
    craft.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_S and not looping:
            begin_loop()
        if event.keycode == KEY_M:
            music.volume_db = -80 if music.volume_db == 0 else 0
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if try_hit(make_canvas_position_local(event.position)):
            get_viewport().set_input_as_handled()

func try_hit(point: Vector2) -> bool:
    if hits >= 3:
        return false
    var px := Vector2i(((point - ship_pos)/3.0).floor())
    if not Rect2i(Vector2i.ZERO, pick_mask.get_size()).has_point(px) or not pick_mask.get_bitv(px):
        return false
    hits += 1
    elapsed = 0.0
    if hits == 3:
        release = ship_pos
        release_pan = camera(t)
        wing_snapped.emit()
    return true

func engine(u: float) -> float:
    var level := 0.065+0.025*sin(TAU*u/8.0)
    for i in PULSES.size():
        var q: float = (u-PULSES[i])/(2.15 if i%3 == 0 else 1.38)
        if q>=0 and q<1:
            level += smoothstep(0,0.24,q)*(1-smoothstep(0.39,1,q))*(0.89+0.085*sin(11*q+0.5)+0.035*sin(24*q))*(0.7+0.12*(i%3))
    return level

# Wing.png at 3x. Use the painted area as the center of rotation.
const WING_PIVOT := Vector2(32.3, 21.1)
func wing_motion(age: float) -> Vector3:
    var kick := 1.0 - exp(-4.5 * age)
    return Vector3(-7*kick - 16*age, -5*kick - 11*age + 0.55*age*age, -age*PI/24.0)

func draw_fighter() -> void:
    var u := t-26.0
    var day := 0.49+0.51*smoothstep(4.4,11.8,t)
    var shade := Color(day,day,day+(1-day)*0.1)
    var power := [engine(u), engine(u-0.23)*(0.83+0.09*sin(PI*u/20+1.6))]
    for i in 2:
        var v: float = power[i]
        for k in ceili(6.0+17*v):
            var strength := (0.12+0.69*v)*pow(1.0-k/(6.0+17*v),2)
            craft.draw_rect(Rect2(ship_pos+Vector2(39+24*i-k,93+15*i+k*0.54),Vector2(3,4)),Color(0.5,0.71,0.89,strength))
    craft.draw_texture(broken_tex if hits==3 else ship_tex,ship_pos,shade)
    for i in 2:
        var nozzle := ship_pos+Vector2(36+24*i,90+15*i)
        craft.draw_rect(Rect2(nozzle,Vector2(6,4.5)), Color(1,0.6,0.28,0.1+0.88*power[i]))
        craft.draw_rect(Rect2(nozzle+Vector2(3,3),Vector2(4.5,3)), Color(1,0.88,0.62,0.95*power[i]))
    for st in BURSTS:
        if u<st or u>st+1.6:
            continue
        for i in 5:
            var k: float = (u-st-i*0.049)/(0.67+0.1*i)
            if k>0 and k<1:
                var point := ship_pos+Vector2(136.5+sin(st*6.3+2*i)*k*9,111+(7+2*i)*k)
                craft.draw_rect(Rect2(point,Vector2(1.6,1.6)),Color(1,0.73,0.36,0.9*sin(PI*k)))
    if hits<3 and elapsed<0.22:
        craft.draw_rect(Rect2(ship_pos+Vector2(57-12*elapsed,43.5-33*elapsed),Vector2(3,3)),Color(1,0.86,0.5,1-elapsed/0.22))
    if hits==3 and elapsed<22:
        var motion := wing_motion(elapsed)
        var origin := release + Vector2(6,24) + WING_PIVOT
        var center := origin + Vector2(motion.x, motion.y) + Vector2(-225,61)*(camera(t)-release_pan)
        craft.draw_set_transform(center, motion.z)
        craft.draw_texture(wing_tex, -WING_PIVOT, shade)
        craft.draw_set_transform(Vector2.ZERO, 0.0)
        if elapsed<2.8:
            var velocities := [Vector2(-56,-6),Vector2(-21,-48),Vector2(-38,20)]
            for i in 3:
                var at: Vector2 = ship_pos+Vector2(49.5,40.5)+velocities[i]*elapsed
                craft.draw_texture_rect_region(chips_tex,Rect2(at.round(),Vector2(15,15)),Rect2(i*15,0,15,15),Color(1,1,1,minf(1,2.8-elapsed)))
        var n := floori(elapsed*20)
        if n<8:
            craft.draw_texture_rect_region(flash_tex,Rect2((ship_pos+Vector2(9,-3)).round(),Vector2(96,96)),Rect2(n*96,0,96,96))

const RUNWAY = [[372,534,539,534],[441,505,576,509],[495,485,616,488],[534,470,644,472],[567,458,665,460]]

func lamp(x: int, y: int, intensity: float, beacon := false) -> void:
    var color := Color("ff8054") if beacon else Color("ffaf52")
    color.a = intensity*0.11
    for r in [4,3,2,1]:
        draw_rect(Rect2(x-2*r,y-r,4*r,2*r), color)
    var w := 1 if beacon else 3
    draw_rect(Rect2(x-w,y-1,2*w,2),Color(1.0,0.96,0.74,intensity*0.94))

func _draw() -> void:
    if looping:
        draw_texture_rect(BASE,Rect2(-10,108,970,440),false)
        var u := t-26.0
        lamp(842,158,pow(maxf(0,cos(PI*u/3)),4),true)
        for i in 5:
            var v := clampf(fposmod(u+0.4-0.54*i,5.0)/1.55,0,1)
            var strength := pow(sin(PI*v),2)
            var pair: Array = RUNWAY[i]
            lamp(pair[0],pair[1],strength)
            lamp(pair[2],pair[3],strength)
    if t>=20.5:
        var k := clampf((t-20.5)/4.2,0,1)
        var fade := k*k*k*(10+k*(-15+6*k))
        draw_texture(wordmark,Vector2(565,53),Color(1,1,1,fade))
        for i in 3:
            var v := clampf((fposmod(t-20.5,4.0)-0.05-0.87*i)/1.48,0,1)
            draw_texture(waves[i],Vector2(557,50),Color(1,1,1,fade*(0.22+0.78*pow(sin(PI*v),2))))

func _exit_tree() -> void:
    video.stop()
    music.stop()
    music.stream = null
