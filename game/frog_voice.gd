extends Node
## Two outputs share one slot. Local speech is centred even in photo mode.
## A teammate's voice follows their position, fading out by fifteen metres.
var clips=[]
var own=AudioStreamPlayer.new()
var nearby=AudioStreamPlayer3D.new()
var actor=0
var sim
var block=0.

var take:AudioStream
var performer=0
func _perform(who:int):
	if not _active() or (who!=sim.id and (performer or block>0.)):return
	if who!=sim.id and (not sim.players.has(who) or sim.me.p.distance_to(sim.players[who].p)>9.):return
	silence()
	performer=who
	if who==sim.id:
		own.stream=take
		own.volume_db=-8.8
		own.play()
	else:
		actor=who
		if not _locate():
			silence()
			return
		nearby.stream=take
		nearby.play()

func _ended(who:int):
	if performer==who:silence()

func setup(j):
	sim=j
	add_child(own)
	add_child(nearby)
	nearby.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
	nearby.panning_strength=.78
	nearby.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	for n in range(1,14):
		clips.append(load("res://frog_%02d.ogg"%n))
	take=load("res://joy_take.ogg")
	sim.lines.spoke.connect(_say)
	sim.laughing.connect(_perform)
	sim.laugh_ended.connect(_ended)

func silence():
	performer=0
	own.stop()
	nearby.stop()
	actor=0

func _active()->bool:
	return sim.running and sim.book.prefs.sound and sim.book.prefs.get("voice",true) and not get_parent().hidden

func _locate()->bool:
	if actor==0 or not sim.players.has(actor):return false
	var other=sim.players[actor]
	if other.get("lost",false) or other.get("down",false):return false
	var dist=sim.me.p.distance_to(other.p)
	if dist>=15.:return false
	nearby.global_position=other.p+Vector3.UP*1.42
	nearby.volume_db=-10.+linear_to_db(maxf(.0001,1.-smoothstep(1.,15.,dist)))
	return true

func _say(clip:int,peer:int):
	if not sim.laughs.is_empty() or block>0 or not _active() or own.playing or nearby.playing:return
	if peer==sim.id:
		own.stream=clips[clip-1]
		own.volume_db=-8.
		own.play()
	else:
		actor=peer
		if not _locate():
			actor=0
			return
		nearby.stream=clips[clip-1]
		nearby.play()

func tick(dt:float):
	block=maxf(0.,block-dt)
	if not own.playing and not nearby.playing:
		performer=0
		actor=0
		return
	if not _active() or (nearby.playing and not _locate()):silence()
