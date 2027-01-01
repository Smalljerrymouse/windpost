extends Node3D
## Chipped edges and a tilted mineral band. Match a real lip and keep
## the pieces on the simulation trajectory, even with effects turned low.
var _chip_art=preload("res://chipart_rock.gd").new()
const Shadow=preload("res://parcel_site.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const ROCK={1:["6a4540","efa054","fed677"],3:["4885a4","bcf2fc","fffaff"],7:["864630","e89b6a","f6cb80"],9:["3f3036","81514b","ee7741"],10:["443566","997cce","ebe4fb"]}
var pieces=[]
var dust:Node3D
var used=0

func _make(zone:int,idx:int,alpha):
	var node=MeshInstance3D.new()
	node.mesh=_chip_art.model(zone,idx)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var bed=Node3D.new()
	add_child(bed)
	Shadow._shadow(bed,alpha,.34,.27)
	# Prefer a stable shape on weak devices. Only moving stones are drawn.
	pieces.append({"stone":node,"bed":bed})
	return pieces[idx]

func _bed(node,j,q:Vector3,radius:float):
	var n=j.r.footing(q)
	if n.y<.46:n=U
	node.visible=true
	node.transform=Transform3D(Basis(Quaternion(U,n)).scaled_local(Vector3(radius,1.,radius)),q)


# A little cast shade follows the actual creased surface. A flat disc can
# vanish beneath a snow ridge. Only rebuild at the start of a new shower.
var shade:MeshInstance3D
var imprint=Vector3.INF
var over=false
var plume={}
var land_time=-1.
var fall_key=-1

func _drape(r,at:Vector3,offset:Vector3):
	var v=at+offset
	v.y=maxf(r.height_at(v.x,v.z),r.upper_floor(v))
	if absf(v.y-at.y)>.045+offset.length()*.98:return Vector3.INF
	return v-at+U*.023

func _interval(r,at:Vector3,alpha:Material):
	var m=preload("res://alpine_mesh.gd").new()
	var c=Color(.051,.041,.072,.39)
	var edge=Color(.056,.057,.085,0.)
	var points=[]
	var prev=[]
	var center=U*.022
	for band in 3:
		var power=[.31,.63,1.][band]
		for i in 16:
			var angle=i*PI/8.
			var q=Vector3(.61*cos(angle),0,.46*sin(angle))*(1.+sin(angle*3.)*.11)
			points.append(_drape(r,at,q*power))
		for i in 16:
			var k=(i+1)%16
			if not points[k].is_finite() or not points[i].is_finite():continue
			if band==0:
				m.wash(center,points[i],points[k],c,c,c)
			elif prev[k].is_finite() and prev[i].is_finite():
				var mid=Color(c,.225)
				m.band(prev[k],prev[i],points[i],points[k],c if band==1 else mid,mid if band==1 else edge)
		prev=points
		points=[]
	if shade!=null:
		shade.hide()
		shade.queue_free()
	shade=m.emit(self,alpha,"ShatteredLight")
	if shade:shade.position=at
	imprint=at

func _overhead(j,b,alpha):
	if not b.scree.warnings.is_empty():
		var w=b.scree.warnings[0]
		if imprint!=w.p:_interval(j.r,w.p,alpha)
		if fall_key!=w.key or not over:
			plume=w.duplicate()
			fall_key=w.key
			land_time=-1.
		over=true
	elif over:
		if b.scree.stones.is_empty():over=false
		else:
			var first=b.scree.stones[0].body
			over=first.hits==0 and first.point.y>imprint.y+.37
	if shade:shade.visible=over

func _residue(j,b,fx,alpha,cam):
	if plume.is_empty() or not b.scree.warnings.is_empty():return
	if b.scree.stones.is_empty() or b.scree.stones[0].key!=fall_key:
		plume={}
		return
	var first=b.scree.stones[0].body
	if land_time<0. and first.hits>0:
		land_time=j.clock
		plume.p=first.contact-U*.145
	var elapsed=j.clock-land_time if land_time>=0. else -1.
	if elapsed>.41:
		plume={}
		return
	plume.left=-first.age
	dust.scatter(plume,cam,j.clock,j.book.prefs.low,fx.paint,alpha,ROCK[j.r.zone],elapsed)

func tick(j,b,fx,alpha,cam):
	if used==0 and b.scree.stones.is_empty() and b.scree.warnings.is_empty() and not over:return
	if dust==null:
		dust=preload("res://scree_dust.gd").new()
		add_child(dust)
	dust.clear()
	_overhead(j,b,alpha)
	_residue(j,b,fx,alpha,cam)
	var past=used
	used=0
	var t=j.clock
	var z=j.r.zone
	var low=j.book.prefs.low
	for w in b.scree.warnings:
		var o=pieces[0] if pieces.size() else _make(z,0,alpha)
		var stage=clampf(1.-w.left/w.span,0.,1.)
		var shake=sin(t*62.)*(.005+.028*stage*stage)
		o.stone.visible=true
		o.stone.transform=Transform3D(Basis.from_euler(Vector3(shake*3.,.41,shake*6.)).scaled_local(Vector3(.235,.209,.22)),w.q+X*shake-U*(.038+stage*.146))
		o.bed.visible=false
		dust.scatter(w,cam,t,low,fx.paint,alpha,ROCK[z])
		used+=1
	for row in b.scree.stones:
		var o=pieces[used] if pieces.size()>used else _make(z,used,alpha)
		var k=row.body
		var scale=row.scale*smoothstep(0.,.38,row.life-row.age)
		o.stone.visible=true
		var pos=k.point
		if k.grounded:
			pos-=U*(row.scale-scale)
			_bed(o.bed,j,k.point-U*.198,scale*4.8)
		else:o.bed.visible=false
		var a=Basis.from_euler(Vector3(k.spin,.41+k.spin*.76,k.spin*.43))
		o.stone.transform=Transform3D(a.scaled_local(Vector3.ONE*maxf(.0001,scale)),pos)
		used+=1
	for i in range(used,past):
		pieces[i].stone.visible=false
		pieces[i].bed.visible=false
