extends Control
var outerbelt:=false
var arcade:=false
var recovery:=false
var zen:=false
const HERO=preload("res://assets/art/presentation/cleveland-key-art.png")
const HEADING=preload("res://assets/fonts/Bangers-Regular.ttf")
const BODY=preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
const CREAM=Color("fff1da")
const GOLD=Color("ffd04d")

var visits := ""

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	if OS.has_feature("web"):
		load_visits()

func load_visits() -> void:
	var live = JavaScriptBridge.eval("""
		(() => {
			if (location.origin !== 'https://tylerbailey216.github.io' ||
				!/^[/]fed-up-game-demo[/](index[.]html)?$/.test(location.pathname)) return false;
			if (!window.fedupVisitStarted) {
				window.fedupVisitStarted = true;
				fetch('https://countapi.mileshilliard.com/api/v1/hit/tylerbailey216-fed-up-game-demo-menu-v1', {
					cache: 'no-store', credentials: 'omit', referrerPolicy: 'no-referrer',
					signal: AbortSignal.timeout(8000)
				}).then(r => r.ok ? r.json() : null).then(data => {
					if (Number.isSafeInteger(data?.value) && data.value > 0)
						window.fedupVisits = data.value.toLocaleString('en-US');
				}).catch(() => {});
			}
			return true;
		})()
	""")
	if not live: return
	for attempt in range(36):
		await get_tree().create_timer(0.25).timeout
		var value = JavaScriptBridge.eval("window.fedupVisits || ''")
		if value is String and not value.is_empty():
			visits = value
			queue_redraw()
			return

func visit_badge(at:Vector2) -> void:
	if visits.is_empty(): return
	var width := HEADING.get_string_size(visits,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x + 111
	var box := Rect2(at,Vector2(width,44))
	draw_rect(box.grow(5),Color("100b18"))
	draw_rect(box,Color("472458"))
	draw_rect(box,GOLD,false,3)
	title(at+Vector2(12,32),"VISITS",27,GOLD)
	title(at+Vector2(93,33),visits,30,CREAM)

func title(at:Vector2,value:String,px:int,color:Color) -> void:
	draw_string_outline(HEADING,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,9,Color("100b18"))
	draw_string(HEADING,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func artwork(rect:Rect2) -> void:
	draw_rect(rect.grow(6),Color("110d18"))
	draw_rect(rect.grow(8),GOLD,false,2)
	draw_texture_rect(HERO,rect,false)
	draw_line(rect.position-Vector2(10,9),rect.position+Vector2(58,-9),Color("ff941e"),6,true)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("21142e"))
	for i in range(-10,40):draw_line(Vector2(i*85,0),Vector2(i*85-size.y*.6,size.y),Color(.7,.4,.8,.035),2)
	var compact:=size.x/maxf(1,size.y)<1.6
	if compact:
		var factor:=size.x/720;var h:=size.y/factor
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE*factor)
		title(Vector2(34,82),"Fed",66,CREAM);title(Vector2(127,82),"Up",66,Color("ff941e"));title(Vector2(231,82),"DRIVER",66,GOLD)
		draw_string(BODY,Vector2(36,113),"MISPLACED MANIFEST / SEARCH. COLLECT. DOCK." if recovery else "DELIVERY MAYHEM / DRIVE. TOSS. DELIVER." if arcade else "ZEN DRIVE / FIND YOUR OWN PACE" if zen else "CLEVELAND / EVERY PACKAGE COUNTS",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("cfb0dc"))
		var width:=minf(656,h*.3*1.5)
		artwork(Rect2((720-width)/2,141,width,width/1.5))
		visit_badge(Vector2((720-width)/2+12,153))
		return
	var factor:=minf(size.x/1280,size.y/720)
	draw_set_transform((size-Vector2(1280,720)*factor)/2,0,Vector2.ONE*factor)
	draw_string(BODY,Vector2(36,42),"MISPLACED MANIFEST / SEARCH. COLLECT. DOCK." if recovery else "DELIVERY MAYHEM / DRIVE. TOSS. DELIVER." if arcade else "ZEN DRIVE / CITY STREETS + OPEN ROAD" if zen else "CLEVELAND DELIVERY ADVENTURE",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("cfb0dc"))
	title(Vector2(34,133),"Fed",96,CREAM);title(Vector2(173,133),"Up",96,Color("ff941e"));title(Vector2(325,133),"DRIVER",96,GOLD)
	draw_string(BODY,Vector2(38,185),"YOUR TRUCK. YOUR PACE. TAKE THE LONG WAY." if zen else "YOUR TRUCK. YOUR CITY. EVERY PACKAGE COUNTS.",HORIZONTAL_ALIGNMENT_LEFT,-1,25,CREAM)
	artwork(Rect2(38,236,672,448))
	visit_badge(Vector2(50,248))
