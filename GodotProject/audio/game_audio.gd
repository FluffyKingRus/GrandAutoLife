extends Node
## Short effects and independently mixed loops, one player per cue.
const LEVELS := {
    "service":-9.,"tyres":-11.,"wash":-10.,"spray":-9.,"dispatch":-9.,"scrap":-10.,
    "search2":-9.,"found":-16.,"fit2":-9.,"train_hit":-5.,"light_hit":-9.,"heavy_hit":-6.,
    "barrier":-9.,"timber":-9.,"pole":-8.,
    "siren":-13.0,"reel":-12.0,"container":-10.0,
    "birds":-24.,"surf":-19.,"counter":-19.,
    "city":-36.0,"traffic":-20.0,"engine":-12.0,"horn":-10.0,
    "yard":-17.0,"market":-19.0,"brake":-17.0,"drift":-15.0,
    "bump":-8.0,"splash":-6.0,"steam":-8.0,"impact":-4.0,"fit":-6.0,"search":-8.0,"buy":-10.0,"sell":-10.0
}
@onready var world := get_parent()
@onready var story := get_node("../Story")
var voices: Dictionary = {}
var exhaust:=AudioStreamPlayer.new()
var horn_time := 0.0
var traffic_mix:=AudioStreamPlayer.new()
var traffic_phase:=0.
var traffic_gain:=-60.

var last_hit:=-1000
var search_serial:=0
var motor:AudioStreamOggVorbis
var sport:=preload("res://audio/sport.ogg") as AudioStreamOggVorbis

func _ready() -> void:
    add_child(tour_fx)
    exhaust.stream=preload("res://audio/engine.ogg")
    add_child(exhaust)
    for cue in LEVELS:
        var voice := AudioStreamPlayer.new()
        voice.name = cue
        voice.stream = load("res://audio/"+cue+".ogg")
        voice.volume_db = LEVELS[cue]
        add_child(voice)
        voices[cue] = voice
    motor=voices.engine.stream
    sport.loop=true
    # Use two overlapping non-looping voices to conceal discontinuous loop boundaries.
    var clip:=voices.traffic.stream.duplicate() as AudioStreamOggVorbis
    clip.loop=false
    voices.traffic.stream=clip
    traffic_mix.stream=clip
    traffic_mix.volume_db=-60.
    add_child(traffic_mix)
    # Headless simulations need no mixer. Audio-specific tests opt in.
    set_process(DisplayServer.get_name()!="headless")
    story.sound_requested.connect(_effect)

func _effect(cue: String) -> void:
    if not is_processing() or not story.sound_enabled:return
    if cue in ["impact","bump","train_hit","pole","barrier","timber"]:
        var now:=Time.get_ticks_msec()
        if now-last_hit<100:return
        last_hit=now
        if cue in ["impact","bump"]:
            cue="light_hit" if cue=="bump" or story.chassis.impact_speed<5.2 else "heavy_hit"
        voices[cue].volume_db=LEVELS[cue]-clampf(10.-story.chassis.impact_speed,0.,8.)
    if cue=="search":
        search_serial+=1
        var token:=search_serial
        cue="search2" if token%2 else "search"
        get_tree().create_timer(.72,false).timeout.connect(func():
            if token==search_serial and story.sound_enabled:voices.found.play())
    if cue=="fit" and randi()%2:cue="fit2"
    if cue=="sell" and story.district.paying_cargo:cue="dispatch"
    if cue=="start":
        var engine: AudioStreamPlayer = voices.engine.duplicate()
        add_child(engine)
        engine.stream=sport if story.fleet.model in [5,8,11] else motor
        engine.pitch_scale=.73
        engine.play()
        var rev := engine.create_tween()
        rev.tween_property(engine,"pitch_scale",1.22,.65)
        rev.tween_property(engine,"pitch_scale",.83,.5)
        rev.tween_property(engine,"volume_db",-55,.6)
        rev.tween_callback(engine.queue_free)
        return

    var voice: AudioStreamPlayer = voices[cue]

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
    search_serial+=1
    exhaust.stop()
    traffic_mix.stop()
    traffic_phase=0.
    traffic_gain=-60.
    tour_fx.stop()
    horn_time = 0.0
    for voice: AudioStreamPlayer in voices.values():voice.stop()

func _process(delta: float) -> void:
    if not story.sound_enabled:return
    var car = story.chassis
    var driving: bool = car.driving and not car.water.active
    var touring:bool=story.location=="intro"
    if not touring and tour_fx.playing:tour_fx.stop()
    var in_city: bool = story.location in ["town","site","intro"] or car.driving
    voices.city.volume_db=-23. if touring else LEVELS.city
    for cue in ["yard","market"]:
        var active:bool=story.location==cue or (cue=="yard" and story.location=="club")
        if touring:
            var d:float=world._display_focus.distance_to(tour_sources.get(cue,Vector2.INF))
            active=d<30.
            voices[cue].volume_db=lerpf(voices[cue].volume_db,LEVELS[cue]-minf(45.,d*1.55),1.-exp(-delta*6.))
        else:
            voices[cue].volume_db=LEVELS[cue]
        _loop(cue,active)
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
    if not in_city:
        for cue in ["surf","birds","counter"]:
            if voices[cue].playing:voices[cue].stop()
    _loop("city",in_city)
    if in_city:
        var listener: Vector2 = world._display_focus
        _neighborhood(listener,delta)
        var distance := 42.0
        var traffic_pitch:=.85
        for other in world.get_node("Traffic").cars:
            if other.visible and other.velocity.length_squared()>1.0:
                var pos: Vector3 = other.global_position
                var range_m:=listener.distance_to(Vector2(pos.x,pos.z))
                if range_m>=distance:continue
                distance=range_m
                var gear_pitch:=.73 if other.asset_id in ["offroad","crossover","niva"] else .86
                traffic_pitch=gear_pitch+clampf(other.velocity.length()*.038,0.,.48)
        voices.traffic.pitch_scale=lerpf(voices.traffic.pitch_scale,traffic_pitch,1.-exp(-delta*3.))
        traffic_mix.pitch_scale=voices.traffic.pitch_scale
        traffic_gain=lerpf(traffic_gain,LEVELS.traffic-distance*.48,1.0-exp(-delta*5.0))
    else:traffic_gain=lerpf(traffic_gain,-60.,1.0-exp(-delta*5.0))
    _traffic_loop(delta,in_city)
    var running: bool = driving and car.assembly_ready and not car.overheated and story.component_condition("engine")>0
    var classic:bool=story.fleet.model==0
    var selected:=sport if story.fleet.model in [5,8,11] else motor
    if voices.engine.stream!=selected:voices.engine.stream=selected
    _loop("engine",running and not classic)
    if running and classic:
        if not exhaust.playing:exhaust.play()
    elif exhaust.playing:exhaust.stop()
    if running:
        var engine:AudioStreamPlayer=exhaust if classic else voices.engine
        var revs:=clampf(absf(car.speed)/float(car.GEARS[car.gear]),0.,1.15)
        var cut:=smoothstep(.0,.18,car.shift_left)
        var gas:=1. if car._held("car_gas") or car.speed<-.1 else 0.
        var pitch:=.72+revs*.80+gas*.055-cut*.16 if classic else .78+revs*.62+gas*.04-cut*.14
        if story.fleet.model in [3,9,10]:pitch*=.84
        engine.pitch_scale=lerpf(engine.pitch_scale,pitch,1.-exp(-delta*14.))
        engine.volume_db=-17.+revs*3.+gas*5.-cut*7.
    horn_time = maxf(0.0,horn_time-delta)
    _loop("horn",(in_city and horn_time>0) or (driving and car._held("car_horn")))

var tour_sources:Dictionary={}
var tour_fx:=AudioStreamPlayer.new()
func visit(cue:String) -> void:
    if story.location!="intro" or not is_processing() or not story.sound_enabled:return
    tour_fx.stream=voices[cue].stream
    tour_fx.volume_db=LEVELS[cue]
    tour_fx.play()

var calls := 2.
var swell := 0.
var nearby := 1.
var reply := 0.

func _neighborhood(listener: Vector2, delta: float) -> void:
    calls-=delta
    swell-=delta
    nearby-=delta
    reply-=delta
    if calls<=0.:
        calls=randf_range(10.,23.)
        voices.birds.pitch_scale=randf_range(.85,1.14)
        _effect("birds")
    var coast := 76. if listener.x < -78. else 49.
    var distance := absf(listener.y-coast)
    voices.surf.volume_db=LEVELS.surf-minf(50.,distance*.87)
    if distance<22. and swell<=0.:
        swell=randf_range(7.,13.)
        _effect("surf")
    if story.location=="intro" or nearby>0.:return
    nearby=1.
    for id in story.trade.sites:
        var pos: Vector3=story.trade.sites[id]
        var d := listener.distance_to(Vector2(pos.x,pos.z))
        if d>13.:continue
        if id in story.district.FOOD or id=="Банк":
            voices.counter.volume_db=LEVELS.counter-d*.8
            _effect("counter")
        elif id in ["Автосервис","Шиномонтаж","Гаражи","Переработка"]:
            _effect("fit")
        else:continue
        nearby=randf_range(7.,14.)
        break
    var civic := world.get_node_or_null("Civic")
    if not civic or reply>0. or not story.chassis.driving or not OS.has_feature("web"):return
    for person in civic.walkers:
        var at: Vector3=person.node.global_position
        if listener.distance_to(Vector2(at.x,at.z))>7.:continue
        reply=randf_range(19.,35.)
        var languages := DisplayServer.tts_get_voices_for_language("ru")
        if not languages.is_empty() and not DisplayServer.tts_is_speaking():
            DisplayServer.tts_speak(["Эй, полегче!","Ты куда прёшь?","Глаза разуй!"].pick_random(),languages[0],52,randf_range(.85,1.16),1.1)
        break

# Equal-power crossfade: fade each voice at its sample edges rather than abruptly restart.
func _traffic_loop(delta:float,audible:bool) -> void:
    var first:AudioStreamPlayer=voices.traffic
    if not audible and traffic_gain<-55.:
        first.stop()
        traffic_mix.stop()
        traffic_phase=0.
        return
    var duration:float=first.stream.get_length()
    if duration<=.05:return
    var overlap:=minf(.24,duration*.30)
    var period:=duration-overlap
    if not first.playing and not traffic_mix.playing:
        traffic_phase=0.
        first.volume_db=-60.
        first.play()
    traffic_phase+=delta*first.pitch_scale
    var a:AudioStreamPlayer=first if int(traffic_phase/period)%2==0 else traffic_mix
    var b:AudioStreamPlayer=traffic_mix if a==first else first
    var elapsed:=fposmod(traffic_phase,period)
    if not a.playing:
        a.volume_db=-60.
        a.play(minf(elapsed,maxf(0.,duration-.01)))
    var fade:=clampf(elapsed/overlap,0.,1.)
    a.volume_db=traffic_gain+linear_to_db(maxf(.001,sin(fade*PI*.5)))
    if b.playing:
        if fade>=1.:b.stop()
        else:b.volume_db=traffic_gain+linear_to_db(maxf(.001,cos(fade*PI*.5)))
