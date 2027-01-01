extends RefCounted
## Prepare at most one upcoming rock recipe while walking the ship or
## resting past the first post. It is just a hint to the terrain cache.
## No node, mailbox, shared chart or save is ever passed to the worker.
const R=preload("res://ridge.gd")
class Survey:
	extends RefCounted
	var r
	var wild
	var express=[]
	var aboard=false
	func bake(key:Vector3i)->Array:
		r=preload("res://massif.gd").new()
		r.build(key.x,key.y,key.z)
		if not r.from_atlas:return []
		express=preload("res://express.gd").routes(r,[])
		wild=preload("res://hazard_field.gd").new()
		wild.setup(self,[])
		r.set_meta("solo_field",true)
		r.enable_solo_detours(express,wild.hazards)
		preload("res://risk_site.gd").place(self)
		preload("res://solo_provisions.gd").place(r)
		preload("res://wind_cut.gd").new().carve(self)
		return preload("res://drift_field.gd").new().preview(self)

const NONE=Vector3i(-1,-1,-1)
var _worker:Thread
var _asked=NONE
var _running=NONE
var _stable=0.
var _started=false

func tick(sim,dt:float)->void:
	var key=NONE
	if sim.running and not sim.me.lost and sim.me.down<=0.:
		var chart=sim.r
		var next=chart.stage+1
		if (sim.aboard or sim.me.cp>=chart.length) and (sim.aboard or next%R.leg_count(chart.code)!=0) and R.is_extended(chart.code) and R.chart_source(chart.code,next)>=0:
			key=Vector3i(chart.code,next,chart.mode)
	if key!=_asked:
		_asked=key
		_stable=0.
		_started=false
		sim.upcoming_rocks=[]
	if _worker!=null:
		if _worker.is_alive():return
		var result=_worker.wait_to_finish()
		_worker=null
		if key==_running and result is Array and not result.is_empty():
			sim.upcoming_rocks=result
			_started=true
	if key==NONE or _started:return
	_stable+=minf(.08,dt)
	if _stable<(.75 if sim.aboard else 2.3):return
	if not sim.aboard and (sim.me.wall>=0 or sim.me.ground<0):return
	_started=true
	_running=key
	_worker=Thread.new()
	if _worker.start(_survey.bind(key),Thread.PRIORITY_LOW)!=OK:_worker=null

static func _survey(key:Vector3i)->Array:
	return Survey.new().bake(key)

func settle():
	if _worker!=null:
		_worker.wait_to_finish()
		_worker=null
