extends Node
## Independent of engine activity. Walking, conversations and payments continue after handoff.
var cash:AudioStreamPlayer
var orb:AudioStreamPlayer
var walking:AudioStreamPlayer
var running:AudioStreamPlayer
var crickets:AudioStreamPlayer
var balance:=-1
var last_notice:=-10000
var last_page:=""
var last_inventory:=""
var ambience:=0.0

func track(stream:AudioStreamMP3,repeating:=false) -> AudioStreamPlayer:
	var player:=AudioStreamPlayer.new()
	player.stream=stream
	stream.loop=repeating
	add_child(player)
	return player

func _ready() -> void:
	cash=track(preload("res://assets/audio/cash_register.mp3"))
	orb=track(preload("res://assets/audio/alien_beeps.mp3"))
	walking=track(preload("res://assets/audio/footsteps_walking.mp3"),true)
	running=track(preload("res://assets/audio/footsteps_running.mp3"),true)
	crickets=track(preload("res://assets/audio/night_crickets.mp3"),true)

func stop_all() -> void:
	for player in get_children():player.stop()

func loop_sound(player:AudioStreamPlayer,gain:float) -> void:
	player.volume_db=linear_to_db(maxf(.0001,gain))
	if gain>.001:
		if not player.playing:player.play()
	elif player.playing:player.stop()

func orb_text(text:String) -> bool:
	var words:=" "+text.to_upper().replace("/"," ").replace("-"," ")
	return " ORB" in words or "ALIENORB" in words or "H 17" in words or "POWER SOURCE" in words

func story_sounds(game:Node,master:float) -> void:
	var beep:=false
	var page:=""
	var career:Node=game.career
	if career:
		var ledger:RefCounted=career.ledger
		if balance>=0 and balance!=ledger.money and master>.001:cash.play()
		balance=ledger.money
		var inventory:String=ledger.selected_orb+"|"+ledger.equipped_orb_id()+"|"+str(ledger.orbs.size())+"|"+ledger.egg
		if not last_inventory.is_empty() and inventory!=last_inventory:beep=true
		last_inventory=inventory
		if career.panel.visible:
			if career.prompt=="orb_inventory":
				if ledger.orb_count()>0:page="inventory/"+inventory+career.secondary.text
			elif career.prompt in ["egg","stored","source","ending"] or orb_text(career.message.text):
				page=career.prompt+career.message.text
	if game.incident and game.incident.panel and game.incident.panel.visible:
		var panel:Node=game.incident.panel
		if game.incident.state in ["hatching","revealed"] or orb_text(panel.message.text) or orb_text(panel.heading.text):
			page=panel.heading.text+panel.message.text
	if not page.is_empty() and page!=last_page:beep=true
	last_page=page
	if game.van.notice_last_at!=last_notice:
		last_notice=game.van.notice_last_at
		if orb_text(game.van.notice) or "POWER RESTORED" in game.van.notice:beep=true
	if beep and master>.001:orb.play()

func tick(game:Node,delta:float,master:float,nature:float) -> void:
	if not game.driving or game.paused or game.options.visible or game.switching_location or game.caught:
		stop_all()
		return
	cash.volume_db=linear_to_db(maxf(.0001,master*.52))
	orb.volume_db=linear_to_db(maxf(.0001,master*.36))
	story_sounds(game,master)
	var actor:Node=game.cargo.actor if game.cargo and game.cargo.on_foot else null
	var moving:bool=actor and actor.is_physics_processing() and actor.is_on_floor() and not actor.moves.climbing and actor.animation_speed>.3
	loop_sound(walking,master*.32 if moving and not actor.running_animation else 0.0)
	loop_sound(running,master*.36 if moving and actor.running_animation else 0.0)
	var clock:Node=game.zen_clock if game.zen else game.town_clock
	var target:=0.0
	if clock:target=maxf(smoothstep(17.0,19.5,clock.hour),1.0-smoothstep(5.5,8.0,clock.hour))
	ambience=move_toward(ambience,target,delta*.65)
	loop_sound(crickets,master*nature*.36*ambience)
