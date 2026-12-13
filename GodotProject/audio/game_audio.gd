extends Node
## Short effects and independently mixed loops, one player per cue.
const LEVELS := {
    "siren":-13.0,"reel":-12.0,"container":-10.0,
    "city":-21.0,"traffic":-16.0,"engine":-12.0,"horn":-10.0,
    "yard":-17.0,"market":-19.0,"brake":-17.0,"drift":-15.0,
    "bump":-8.0,"splash":-6.0,"steam":-8.0,"impact":-4.0,"fit":-6.0,"search":-8.0,"buy":-10.0,"sell":-10.0
}
@onready var world := get_parent()
@onready var story := get_node("../Story")
var voices: Dictionary = {}
var horn_time := 0.0

func _ready() -> void:
    for cue in LEVELS:
        var voice := AudioStreamPlayer.new()
        voice.name = cue
        voice.stream = load("res://audio/"+cue+".ogg")
        voice.volume_db = LEVELS[cue]
        add_child(voice)
        voices[cue] = voice
    # Headless simulations need no mixer. Audio-specific tests opt in.
    set_process(DisplayServer.get_name()!="headless")
    story.sound_requested.connect(_effect)

func _effect(cue: String) -> void:
    if not is_processing() or not story.sound_enabled:return
    if cue=="start":
        var engine: AudioStreamPlayer = voices.engine.duplicate()
        add_child(engine)
        engine.pitch_scale=.73
        engine.play()
        var rev := engine.create_tween()
        rev.tween_property(engine,"pitch_scale",1.48,.65)
        rev.tween_property(engine,"pitch_scale",.83,.5)
        rev.tween_property(engine,"volume_db",-55,.6)
        rev.tween_callback(engine.queue_free)
        return
    if cue=="impact" and story.chassis.impact_speed<5.2:cue = "bump"
    var voice: AudioStreamPlayer = voices[cue]
    if cue in ["impact","bump"]:
        voice.volume_db = LEVELS[cue]-clampf(10.0-story.chassis.impact_speed,0.0,8.0)
    if cue=="horn":
        horn_time = .19
        if voice.playing:return
    if cue in ["search","fit","impact","bump"]:
        voice.pitch_scale = randf_range(.94,1.06)
    voice.play()

func _loop(cue: String, audible: bool) -> void:
    var voice: AudioStreamPlayer = voices[cue]
    if audible and not voice.playing:voice.play()
    elif not audible and voice.playing:voice.stop()

func silence() -> void:
    horn_time = 0.0
    for voice: AudioStreamPlayer in voices.values():voice.stop()

func _process(delta: float) -> void:
    if not story.sound_enabled:return
    var car = story.chassis
    var driving: bool = car.driving and not car.water.active
    var in_city: bool = story.location in ["town","site"] or car.driving
    _loop("yard",story.location in ["yard","club"])
    _loop("market",story.location=="market")
    var slip: float = absf(car.lateral_speed)
    var drifting: bool = driving and car.drift_left>0 and car.speed>2 and slip>.55
    var braking: bool = driving and not drifting and ((car.speed>.6 and car._held("car_brake")) or (absf(car.speed)>.6 and car._held("car_handbrake")))
    _loop("brake",braking)
    _loop("drift",drifting)
    if braking or drifting:
        var cue := "drift" if drifting else "brake"
        var intensity := clampf((slip/5.0 if drifting else absf(car.speed)/10.0),0.0,1.0)
        voices[cue].pitch_scale = .81+.32*intensity
        voices[cue].volume_db = LEVELS[cue]-7.0+7.0*intensity
    _loop("city",in_city)
    _loop("traffic",in_city)
    if in_city:
        var listener: Vector2 = world._display_focus
        var distance := 42.0
        for other in world.get_node("Traffic").cars:
            if other.visible and other.velocity.length_squared()>1.0:
                var pos: Vector3 = other.global_position
                distance = minf(distance,listener.distance_to(Vector2(pos.x,pos.z)))
        var traffic: AudioStreamPlayer = voices.traffic
        traffic.volume_db = lerpf(traffic.volume_db,LEVELS.traffic-distance*.48,1.0-exp(-delta*5.0))
    var running: bool = driving and car.assembly_ready and not car.overheated and story.component_condition("engine")>0
    _loop("engine",running)
    if running:
        var engine: AudioStreamPlayer = voices.engine
        var revs := clampf(absf(car.speed)/13.0,0.0,1.0)
        var load_factor := .21 if car._held("car_gas") or car.speed<-.1 else 0.0
        engine.pitch_scale = lerpf(engine.pitch_scale,.80+revs*1.35+load_factor,1.0-exp(-delta*8))
        engine.volume_db = LEVELS.engine-6.0+revs*5.0+load_factor*11.0
    horn_time = maxf(0.0,horn_time-delta)
    _loop("horn",driving and (horn_time>0 or car._held("car_horn")))
