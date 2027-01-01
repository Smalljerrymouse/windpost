extends Node3D
## Wind-scattered chips and a soft puff beneath a live crack. All shapes
## share two tiny meshes. No post-processing or screen-space warning.
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var grit
var puffs
var n=0
var m=0

func _batch(mesh,limit:int):
	var obj=MultiMeshInstance3D.new()
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=limit
	mm.visible_instance_count=0
	obj.multimesh=mm
	add_child(obj)
	return mm

func _build(rock,alpha):
	var shard=Batch.new()
	var cloud=Batch.new()
	var top=Vector3(-.26,.98,.034)
	var bottom=Vector3(.31,-.87,.18)
	for i in 5:
		var a=X.rotated(U,i*TAU/5.)
		var b=X.rotated(U,(i+1)*TAU/5.)
		shard.tri(a,b,top,Color.WHITE*(.79+.055*i))
		shard.tri(b,a,bottom,Color.WHITE*(.67+.047*i))
	var c=Color(1.,1.,1.,.44)
	var edge=Color(1.,1.,1.,0.)
	for i in 10:
		var a=U.rotated(Z,i*TAU/10.)
		var b=U.rotated(Z,(i+1)*TAU/10.)
		cloud.wash(Vector3.ZERO,a,b,c,edge,edge)
	var shape=shard.emit(self,rock)
	var sheet=cloud.emit(self,alpha)
	grit=_batch(shape.mesh,64)
	puffs=_batch(sheet.mesh,26)
	shape.queue_free()
	sheet.queue_free()

func _piece(camera,at:Vector3,size:float,tone:Color,i:float):
	if n>=64:return
	# Limit near-camera flecks. The courier may stand under the crack.
	size=minf(size,at.distance_to(camera.global_position)*.029)
	if size<.004:return
	var pose=Basis.from_euler(Vector3(i*3.21,i*1.43,i*.87)).scaled_local(Vector3(.66,1.17,.72)*size)
	grit.set_instance_transform(n,Transform3D(pose,at))
	grit.set_instance_color(n,tone)
	n+=1

func _haze(camera,at:Vector3,size:float,tone:Color,density:float):
	if m>=26:return
	var d=camera.global_position.distance_to(at)
	density*=smoothstep(.13,.49,d)
	if density<.012:return
	var pose=camera.global_basis.scaled_local(Vector3(1.25,.92,1.)*minf(d*.31,size))
	puffs.set_instance_transform(m,Transform3D(pose,at))
	puffs.set_instance_color(m,Color(tone,density))
	m+=1

func clear():
	if grit!=null:
		grit.visible_instance_count=0
		puffs.visible_instance_count=0


func scatter(w,cam,t:float,small:bool,rock,alpha,colors,landed:float=-1.):
	if grit==null:_build(rock,alpha)
	n=0
	m=0
	var ridge=Vector3(w.q.x-w.p.x,0,w.q.z-w.p.z).normalized()
	var left=ridge.cross(U)
	var ratio=clampf(1.-w.left/w.span,0.,1.)
	var tint=Color(colors[1])
	var mist=tint.lerp(Color.WHITE,.50)
	var bottom=Color(colors[0])
	var shadow=bottom.darkened(.28 if w.ice else .08)
	var h=w.q.y-w.p.y
	var time=w.span-w.left
	var trail=1.-smoothstep(0.,.35,landed)
	var bloom=1.-smoothstep(.08,.41,landed) if landed>=0. else 1.
	var eject=1.+smoothstep(0.,.37,landed)*.84
	var period=maxf(.5,sqrt(h/9.))
	# Chips fall in short groups. The darker faces stand out against ice
	# even when small highlights and snowflakes merge on a low-res display.
	for i in (23 if small else 31):
		var tip=fposmod(float(i)*.618034+time/period,1.)
		var v=tip*(.17+.83*tip)
		var side=left*((.17+.33*tip)*sin(i*3.29)+.085*sin(t*6.+i))
		var key=Color(colors[2]) if i%3==0 else tint if i%3==1 else shadow
		var q=w.q.lerp(w.p,v)+side-ridge*.17*sin(PI*tip)
		var radius=(.035+.012*(i%4))*(1.+.28*ratio)
		_piece(cam,q,radius*trail,key,tip*3.1+i)
		if i%3==0:_haze(cam,q,.165+.16*tip,mist,(.26+.25*ratio)*trail)
	# A low, wind-torn plume and the skipping shards are readable from a
	# horizontal first-person gaze. Nothing appears between camera and rock.
	for i in (17 if small else 24):
		var tip=fposmod(i*.4139+time*(1.3+.14*(i%4)),1.)
		var dir=X.rotated(U,i*2.4)
		var span=(.13+.68*tip)*(.68+.32*ratio)*eject
		var rise=(.26+.11*(i%5))*(.67+.44*ratio)
		var q=w.p+dir*span+U*(.07+4.*tip*(1.-tip)*rise)
		var hue=shadow if i%4<2 else (mist if i%2 else tint)
		var size=(.049+(i%3)*.014)*(.8+.31*ratio)
		_piece(cam,q,size*bloom,hue,tip*6.8+i)
		if i%2==0:
			var veil=w.p+dir*(span*.75)+U*(.125+tip*(.52+ratio*.29))
			_haze(cam,veil,(.34+tip*.55)*eject,mist,(.6+.40*ratio)*(1.-tip)*bloom)
	# Fine dust rakes through the last metres close to the wall.
	for i in (6 if small else 9):
		var f=fposmod(i*.213+time*1.39,1.)
		var pos=w.p+left*(.55*sin(i*2.32+t)) +ridge*(.29+.11*cos(i*.72))
		pos.y+=.32+f*minf(2.36,h-.29)
		_piece(cam,pos,(.034+.022*sin(f*PI))*trail,tint if i%2==0 else shadow,i+2.*f)
	grit.visible_instance_count=n
	puffs.visible_instance_count=m
