extends Node3D
## A local player's display in the shared, physically walkable lower gallery.
const Book=preload("res://book.gd")
const Deck=preload("res://deck.gd")
const Cases=preload("res://deck_badges.gd")
const Exhibit=preload("res://deck_exhibits.gd")
const Art=preload("res://deck_gallery.gd")
const Sea=preload("res://deck_sea.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var room=Node3D.new()
var artifacts=Node3D.new()
var route
var silk:Material
var display:MeshInstance3D
var label_nodes=[]
var saved=[]
var sculptures=[]
const PARQUET="""
shader_type spatial;
render_mode cull_disabled,unshaded;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	vec2 p=pos.xz;
	vec2 d=vec2(abs(p.x)-8.45,abs(p.y-3.4275)-5.5425);
	float side=length(d);
	float table=length(p-vec2(0.,-3.41));
	float cup=length(p-vec2(0.,3.19));
	float shade=1.;
	shade-=.42*(1.-smoothstep(.86,1.86,side));
	shade-=.41*(1.-smoothstep(1.87,3.34,table));
	shade-=.46*(1.-smoothstep(.81,1.71,cup));
	shade-=.49*(1.-smoothstep(3.32,4.867,18.-abs(p.y-4.375)));
	shade-=.23*smoothstep(10.77,12.54,abs(p.x));
	float seam=abs(fract(p.y/3.994+.414+p.x*.042)-.5);
	float path=(1.-smoothstep(.367,.486,seam))*smoothstep(4.5,13.4,abs(p.x));
	float ray=.823+.28*path;
	float grain=(.016*cos(p.x*57.17+sin(p.y*3.2))+.023*cos(p.x*23.6))*step(.987,COLOR.r+.3)*step(.55,COLOR.g);
	ALBEDO=COLOR.rgb*(max(.23,shade)*ray+grain)+path*vec3(.048,.064,.061);
}
"""
const TITLES=["雪山沙盘","登顶纪念","救援绳结","山巅邮戳","晴海号","口袋风筝"]
var font

func build(r,dry:Material,glass:Material,flat:Material):
	route=r
	silk=flat
	if ResourceLoader.exists("res://RidgeSans.otf"):
		font=load("res://RidgeSans.otf")
	var landing=Art.new()
	landing.entering(r)
	landing.emit(self,dry,"HonourStairs")
	_label(self,"荣誉展厅",Vector3(0,3.13,Deck.STAIR_HEAD-.365),PI,.419)
	_label(self,"上层甲板",Vector3(0,3.142,Deck.STAIR_HEAD+.238),0.,.316)
	_label(self,"荣誉展厅",Vector3(-2.61,.043,-1.089),0.,.342,true)
	room.name="HallOfHonours"
	add_child(room)
	var arch=Art.new()
	var windows=Art.new()
	var floor_m=Art.new()
	arch.architecture(windows)
	floor_m.salon_floor()
	arch.emit(room,flat,"Gallery")
	floor_m.emit(room,Sea.paint(PARQUET),"Parquet")
	windows.emit(room,glass,"Portholes")
	_label(room,"上层甲板",Vector3(0.,Deck.GALLERY_Y+3.735,Deck.STAIR_FOOT+.253),0.,.382)
	_install()

func _label(parent:Node3D,title:String,p:Vector3,yaw:float,height:float,floor_mark:=false):
	var label=preload("res://ship_lettering.gd").new()
	if font: label.font=font
	label.font_size=64
	label.pixel_size=height/64.
	label.outline_size=4
	label.outline_modulate=Color("112c3e")
	label.modulate=Color("fff1b7")
	label.caption=title
	label.position=p
	label.rotation.y=yaw
	if floor_mark: label.rotation.x=-PI*.5
	label.double_sided=false
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)
	return label

func _install():
	var frame=Cases.new()
	for c in route.cabinets:
		frame.cabinet(c)
		var q=c.p+U*3.237+Z*.516*c.face
		var label=_label(room,Book.BADGE_GROUPS[c.id],q,PI if c.face<0 else 0.,.352)
		label_nodes.append(label)
	frame.emit(room,silk,"Cabinets")
	_medals()
	artifacts.name="Artifacts"
	room.add_child(artifacts)
	var supports=Exhibit.new()
	supports.pictures()
	var angles=[.0,0.,PI*.379,-PI*.334,PI*.448,-PI*.448]
	for i in route.exhibits.size():
		var spec=route.exhibits[i]
		supports.stand(spec,i)
		var model=Exhibit.new()
		model.call(spec.key)
		var sculpture=model.emit(artifacts,silk,spec.key.capitalize())
		sculpture.position=spec.p
		sculpture.rotation.y=angles[i]
		sculptures.append(sculpture)
		var plate=spec.p+U*(.373 if i==0 else .439)
		var offset=spec.r*.845+.112
		if i<2:
			for sign_z in [-1,1]:
				_label(artifacts,TITLES[i],plate+Z*sign_z*offset,PI if sign_z<0 else 0.,.201)
		else:
			var side=-signf(plate.x)
			_label(artifacts,TITLES[i],plate+X*side*offset,side*PI*.5,.19)
	supports.emit(artifacts,silk,"Exhibits")

func show_achievements(book):
	if not book: return
	var earned=[]
	for i in book.badges.size():
		earned.append(book.earned.has(book.badges[i][0]))
	if earned==saved: return
	saved=earned
	_medals()

func _medals():
	if is_instance_valid(display): display.free()
	var board=Cases.new()
	for c in route.cabinets:
		board.medals(c,saved)
		var lit=0
		for i in range(c.id*8,c.id*8+8):
			if i<saved.size() and saved[i]: lit+=1
		label_nodes[c.id].caption=Book.BADGE_GROUPS[c.id]+"   %d/8"%lit
	display=board.emit(room,silk,"Enamel")


func update(clock:float,p:Vector3,low:bool):
	var camera=get_viewport().get_camera_3d() if get_viewport() else null
	var sight=camera!=null and camera.global_basis.z.z<.21
	room.visible=p.y<-.6 or route.on_stairs(p) or (sight and p.z>-9.5 and p.z<15.1 and absf(p.x)<8.)
	artifacts.visible=room.visible and (not camera or camera.global_position.y<-.277 or p.z>12.165)
	if artifacts.visible and not low:
		sculptures[4].rotation.y=PI*.448+.34*sin(.32*clock)
		sculptures[5].rotation.y=-PI*.448+.22*sin(.81*clock)
