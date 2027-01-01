extends MultiMeshInstance3D
## One reusable draw for the occupied pin and its moving strand. Unoccupied
## ropes stay baked and do not advance a particle simulation.
const Line=preload("res://tension_line.gd")
const U=Vector3.UP
const INK=Color("2b4352")
const SUN=Color("ff9829")
const LIGHT=Color("efc882")
const GRIP=.022
var occupied=-1
var count=0

func _ready():
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rod=CylinderMesh.new()
	rod.radial_segments=9
	rod.rings=0
	rod.height=1.
	rod.bottom_radius=1.
	rod.top_radius=1.
	var tint=StandardMaterial3D.new()
	tint.vertex_color_use_as_albedo=true
	tint.roughness=.86
	rod.material=tint
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=rod
	multimesh.instance_count=Line.MAX_LINKS*2+10
	multimesh.visible_instance_count=0

func _rod(a:Vector3,b:Vector3,radius:float,color:Color):
	var y=b-a
	var extent=y.length()
	if extent<.0005:return
	y/=extent
	var x=y.cross(U if absf(y.y)<.95 else Vector3.RIGHT).normalized()
	var frame=Basis(x*radius,y*(extent+radius*.42),x.cross(y)*radius)
	multimesh.set_instance_transform(count,Transform3D(frame,(a+b)*.5))
	multimesh.set_instance_color(count,color)
	count+=1

func follow(a,trails:Dictionary):
	var slot:int=a.rope if a.state=="rope" and a.line.points.size()>=3 else -1
	if occupied!=slot:
		if trails.has(occupied):trails[occupied].visible=true
		occupied=slot
	visible=slot>=0
	if not visible:return
	if trails.has(occupied):trails[occupied].visible=false
	var line:PackedVector3Array=a.line.points
	count=0
	if slot!=0:
		_rod(line[0]-U*.97,line[0]+U*.09,.071,INK)
		_rod(line[0]-U*.025,line[0]+U*.16,.133,SUN)
	var dye=SUN.lerp(Color("f67824"),a.line.tension)
	# The loose tawny strap folds into the grip. Retain its vermilion
	# weave and pale bands all the way to the basket as tension rises.
	if slot==0:dye=Color("ff4826").lerp(Color("e44520"),a.line.tension)
	# Reserve the entire palm span for the narrow continuous grip. Put
	# both collars clear of the fingers, even during a hand-over-hand swap.
	var top=line[-2]+U*.082
	var tail=line[-1]-U*.082
	var joint=top+U*.034
	for i in range(1,line.size()-1):
		var prev=line[i-1]-U*.57 if slot==0 and i==1 else line[i-1]
		var next=line[i] if i<line.size()-2 else joint
		if slot==0:
			_rod(prev,next,.031,dye)
			if i%2==1 and prev.distance_squared_to(next)>.009:
				_rod(prev,prev.lerp(next,.155),.033,Color("ffe2a6"))
		else:
			_rod(prev,next,.023 if i<line.size()-2 else .022,dye)
			if prev.distance_squared_to(next)>.16:
				_rod(prev,prev.lerp(next,.10),.025,LIGHT)
	_rod(tail,top,GRIP,INK)
	_rod(tail-U*.019,tail+U*.005,.029,LIGHT)
	_rod(top-U*.006,top+U*.015,.027,SUN)
	_rod(top+U*.016,joint,GRIP,dye)
	multimesh.visible_instance_count=count
