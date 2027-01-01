extends SubViewport
## One portrait strip, four seats. Only render when the outfit or dye changes.
## The UI samples a circle inside the seat, leaving room for the other arms.
const Actor=preload("res://courier.gd")
const UNIT=.84
const GAP=1.05
const SPAN=192
var _models=[null,null,null,null]
var _keys=[null,null,null,null]
var setup_complete=false
var exposures=0
var lit:Camera3D

func _ready():
	own_world_3d=true
	transparent_bg=true
	size=Vector2i(SPAN*5,SPAN)
	handle_input_locally=false
	gui_disable_input=true
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	lit=Camera3D.new()
	add_child(lit)
	lit.projection=Camera3D.PROJECTION_ORTHOGONAL
	lit.size=UNIT
	lit.position=Vector3(0,1.407,2.6)
	lit.current=true
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.TRANSPARENT
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e3edff")
	env.ambient_light_energy=.63
	lit.environment=env
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.position=Vector3(-3.,4.,5.)
	sun.look_at(Vector3.ZERO)
	sun.light_color=Color("fff1da")
	sun.light_energy=.76
	setup_complete=true

func portrait(idx:int,data:Dictionary)->Texture2D:
	if not setup_complete or idx<0 or idx>=4:return null
	var combo=Vector4i(data.style,data.get("hat",0),data.get("gear",0),data.get("pigment",-1))
	if _keys[idx]!=combo:
		if _models[idx]==null:
			_models[idx]=Actor.new()
			add_child(_models[idx])
		var frog=_models[idx]
		if _keys[idx]==null or _keys[idx].x!=combo.x:
			frog.build(combo.x)
			frog.silhouette.visible=false
			frog.position=Vector3(GAP*(idx-1.5),0,0)
			frog.rotation.y=PI+.08
		frog.outfit(combo.y,combo.z)
		frog.dye(combo.w)
		_keys[idx]=combo
		exposures+=1
		render_target_update_mode=SubViewport.UPDATE_ONCE
	return get_texture()
