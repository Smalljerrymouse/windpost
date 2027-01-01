extends RefCounted
## Wetness belongs to a surface in the world. The same overhead height
## resource clips the drops and keeps snow off the floor of the cave.
## There is no per-frame ray pass and no duplicate texture per sky layer.
const Quality=preload("res://seasons_quality.gd")
var _wet=0.
var _snow=0.
var _last_zone=-1
var _last_tier=-1
var _last_clock=-1.
var _bound=false
var _count_kind=-1

func install(w):
	_last_zone=w.zone
	_last_tier=-1
	_last_clock=-1.
	_count_kind=-1
	_bound=false
	_wet=0.
	_snow=0.
	if w.terrain_mat!=null:
		w.terrain_mat.set_shader_parameter("seasons_env",Vector4.ZERO)
		w.terrain_mat.set_shader_parameter("seasons_tier",-1.)

func tick(w,_dt:float,elapsed:float,_player_pos:Vector3,gust:float,low:bool):
	if w.terrain_mat==null or w.route==null:return
	if w.zone!=_last_zone:install(w)
	var tier=Quality.tier_from_low(low)
	var wx=clampi(w.route.weather,0,9)
	var changed=tier!=_last_tier
	if changed:
		_last_tier=tier
		Quality.apply_budget(w,tier)
	if not _bound and w.climate.skyline_ready:
		var rain=w.climate.particles
		w.terrain_mat.set_shader_parameter("seasons_roof",rain.get_shader_parameter("sky_height"))
		w.terrain_mat.set_shader_parameter("seasons_grid",rain.get_shader_parameter("sky_grid"))
		_bound=true
	if (changed or wx!=_count_kind) and w.climate.particles!=null:
		var density=Quality.particle_density_scale(tier)
		var count=float(w.climate.FALL[wx][2])*density/816.
		w.climate.particles.set_shader_parameter("count",count)
		_count_kind=wx
	# Single-player pause and the group portrait stop the passage of
	# simulated time. A fresh load starts on the current front immediately.
	var target_wet=.85 if wx in [2,9] else (.23 if w.zone in [2,6,8] else 0.)
	var target_snow=.82 if wx==5 else (.37 if w.zone==3 else 0.)
	var jump=elapsed-_last_clock
	var rate=1. if _last_clock<0. or jump<0. or jump>2. else 1.-exp(-2.8*jump)
	_last_clock=elapsed
	_wet=lerpf(_wet,target_wet,rate)
	_snow=lerpf(_snow,target_snow,rate)
	w.terrain_mat.set_shader_parameter("seasons_env",Vector4(_wet,_snow,clampf(gust/2.6,-1.,1.),float(_bound)))
	if w.tide!=null and w.tide.material!=null:
		w.tide.material.set_shader_parameter("rain_mix",smoothstep(.23,.85,_wet))
