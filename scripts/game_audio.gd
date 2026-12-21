extends Node
## User-supplied city ambience plus vehicle effects driven by live vehicle state.
# Vehicles are selected before this scene starts. Only load the assigned track.
const MOUNT_THEMES:={
	"turkey":"res://assets/audio/chicken_run.mp3",
	"sleigh":"res://assets/audio/holiday_sprinkle.mp3",
}
var mount_theme:AudioStreamPlayer
var world_audio:=preload("res://scripts/world_audio.gd").new()
var van: Node
var master_volume := 0.7
var nature_volume := 0.5
var players: Dictionary = {}
var previous_flash := false
var previous_engine := true
var impact_cooldown := 0.0
var previous_brake := false
var horn_time := 0.0
var seen_collision := 0
var seen_surface_bump:=0

func _exit_tree() -> void:
	shutdown()

func shutdown() -> void:
	set_process(false)
	world_audio.stop_all()
	if mount_theme:
		mount_theme.stop()
		mount_theme.stream=null
	for player in players.values():
		player.stop()
		player.stream = null
	players.clear()

func _ready() -> void:
	add_child(world_audio)
	var vehicle:String=van.get_parent().vehicle_id
	if MOUNT_THEMES.has(vehicle):
		var song:AudioStreamMP3=load(MOUNT_THEMES[vehicle])
		song.loop=true
		mount_theme=AudioStreamPlayer.new()
		mount_theme.stream=song
		add_child(mount_theme)
	for sound in ["engine_idle","engine_load","road","city_ambience","horn","indicator","impact","brake_air","starter","tire_squeal","bump","scrape","crash","sleigh_bells"]:
		var player := AudioStreamPlayer.new()
		var path: String = "res://assets/audio/"+sound+".wav"
		if ResourceLoader.exists(path):
			var stream: AudioStreamWAV = load(path).duplicate()
			if sound in ["engine_idle","engine_load","road","city_ambience","horn","tire_squeal","sleigh_bells"]:
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				stream.loop_begin = 0
				stream.loop_end = int(stream.get_length()*stream.mix_rate)
			player.stream = stream
		player.volume_db = -80
		add_child(player)
		players[sound] = player

func level(sound: String, amount: float, pitch := 1.0) -> void:
	var player: AudioStreamPlayer = players[sound]
	player.pitch_scale = pitch
	player.volume_db = linear_to_db(maxf(0.0001,amount*master_volume))
	if amount > 0.001 and van.active and player.stream:
		if not player.playing:
			player.play()
	elif player.playing:
		player.stop()

func effect(sound: String, amount := 0.5) -> void:
	var player: AudioStreamPlayer = players[sound]
	player.volume_db = linear_to_db(maxf(0.0001,amount*master_volume))
	if player.stream:
		player.play()

func _process(delta: float) -> void:
	world_audio.tick(van.get_parent(),delta,master_volume,nature_volume)
	# Inventory and docking can disable movement without dismounting.
	if mount_theme:
		var mounted:bool=van.get_parent().driving and not van.driver_on_foot and not van.wrecked
		mount_theme.volume_db=linear_to_db(maxf(.0001,master_volume*.36))
		if mounted and not mount_theme.playing:mount_theme.play()
		elif not mounted and mount_theme.playing:mount_theme.stop()
	if not van.active:
		for player in players.values():
			player.stop()
		return
	var speed: float = absf(van.speed)
	var engine: float = float(van.engine_on)
	var motor:=0.0 if str(van.get_parent().get("vehicle_id"))=="turkey" else 1.0
	level("engine_idle",motor*engine*(0.28 if van.cockpit else 0.42),clampf(van.rpm/1000,0.65,3.5))
	level("engine_load",motor*engine*van.throttle_load*0.30,clampf(van.rpm/1100,0.65,3))
	var rough:bool=van.ground_kind=="grass"
	level("road",motor*float(not van.stunts.active or (is_instance_valid(van.roll_body) and van.roll_body.supported))*clampf(speed/35,0,1)*(.56 if rough else .42),(.68 if rough else .8)+speed/65)
	level("tire_squeal",motor*van.tire_squeal*0.52 if speed > 0.1 and not van.driver_on_foot else 0.0,0.9+speed/120)
	level("city_ambience",.55*nature_volume)
	level("sleigh_bells",(.26 if van.get_parent().get("winter") else .55) if van.fleet_flight and van.fleet_flight.effects_active() else 0.0)
	level("horn",0.55 if Input.is_physical_key_pressed(KEY_B) or horn_time > 0 else 0.0)
	horn_time = maxf(0,horn_time-delta)
	var flash: bool = fmod(van.blink_time,1.0) < 0.5 and (van.hazards or van.indicator != 0)
	if flash != previous_flash:
		effect("indicator",0.28)
	previous_flash = flash
	if van.engine_on and not previous_engine:
		effect("starter",0.5)
	previous_engine = van.engine_on
	impact_cooldown = maxf(0,impact_cooldown-delta)
	if van.collision_serial != seen_collision:
		seen_collision = van.collision_serial
		effect(van.collision_kind,0.22+van.collision_level*0.6)
	if seen_surface_bump!=van.surface_bump_serial:
		seen_surface_bump=van.surface_bump_serial;effect("bump",.09+van.surface_bump_strength*.35)
	var braking: bool = van.brake_load > 0.5 and speed > 4
	if braking and not previous_brake:
		effect("brake_air",0.4)
	previous_brake = braking
