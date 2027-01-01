extends Node3D
## One cabinet per live stretch, with its own cloth pivot and paper hinge.
## The paper turns into the same physical object if released. No decal icons.
const Artisan=preload("res://windletter_art.gd")
const Shadow=preload("res://parcel_site.gd")
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const FLAT=Vector3(1,0,1)
const ROOT=Vector3(.006,1.08,0)
const CLIP=Vector3(0,.83,.235)
const EDGE=Vector3(0,.15,0)
var racks=[]
var packet:MeshInstance3D
var bed:Node3D
var papers=[]
var _zone=-1
var _maker=Artisan.new()
var _alpha
var _show=false

func _mesh(parent,mesh,shadows=true):
	var obj=MeshInstance3D.new()
	obj.mesh=mesh
	if not shadows:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	return obj

func _paper(mode:int):
	if papers[mode]==null:papers[mode]=_maker.packet(_zone,mode)
	return papers[mode]

func setup(j,sys,alpha):
	_zone=j.r.zone
	_alpha=alpha
	var low=j.book.prefs.low
	papers=[null,null,null]
	var frame=_maker.rack(_zone)
	var cloth=_maker.ribbon(_zone)
	packet=_mesh(self,_paper(0),not low)
	packet.visible=false
	bed=Node3D.new()
	add_child(bed)
	Shadow._shadow(bed,alpha,.32,.24)
	bed.visible=false
	for s in sys.sites:
		var base=_mesh(self,frame,not low)
		base.transform=Transform3D(Basis(UP,s.yaw),s.p)
		Shadow._shadow(base,alpha,.473,.29)
		var mail=_mesh(base,papers[0],not low)
		mail.position=CLIP
		var sail=_mesh(base,cloth,false)
		sail.position=ROOT
		racks.append({"site":s,"base":base,"mail":mail,"sail":sail})

func _fly(j,b,sys,x):
	var body=x.body
	var t=j.clock
	var q=body.point
	var rot=Basis.from_euler(Vector3(-.72+sin(body.spin)*.59,body.spin*.63,sin(t*8.4)*.34))
	bed.visible=body.grounded or x.pinned
	if bed.visible or body.floating:
		var normal=j.r.footing(q-UP*.2) if bed.visible else UP
		if body.normal.y>.49 and bed.visible:normal=body.normal
		if normal.y<.45:normal=UP
		var right=normal.cross(Z).normalized()
		var left=normal.cross(right).normalized()
		rot=Basis(right,left,normal)*Basis(Z,.22+sin(float(x.id))*.27)
		var pos=q-UP*.195
		bed.transform=Transform3D(Basis(right,normal,-left),pos)
		q=pos+normal*.066
		if body.floating:q=body.point-UP*(.065+.027*sin(t*4.1))
	packet.mesh=_paper(2 if sys.stamp else (1 if sys.damp>=.52 or body.wet else 0))
	packet.transform=Transform3D(rot,q)

func tick(j,b,cam):
	var sys=b.letter
	var eye=cam.global_position
	var t=j.clock
	var low=j.book.prefs.low
	packet.visible=false
	bed.visible=false
	var x=b.by_id(sys.uid) if sys.uid else null
	if x!=null and x.body.point.distance_squared_to(eye)<39.*39.:
		packet.visible=true
		_fly(j,b,sys,x)
	for a in racks:
		var s=a.site
		var d=eye.distance_squared_to(s.p)
		a.base.visible=d<(28.*28. if low else 49.*49.)
		if not a.base.visible:continue
		var active=s.part==sys.part
		var occupied=s.part>sys.part or active and sys.mode==sys.HUNG
		a.mail.visible=occupied
		a.sail.visible=d<34.*34.
		var gust=sys.strength if active else .132+sin(t*.41+s.slot)*.114
		var flutter=sin(t*8.6+float(s.slot)*.99)*.065+sin(t*15.4)*.027
		var breeze=preload("res://lee_air.gd").flow(j.r,s.clip,j.r.wind(t))
		var side=sin(t*1.42+s.part)*.18+breeze*.048
		a.sail.rotation=Vector3(flutter+gust*.12,side+gust*.28,-.29+.42*gust+flutter*.7)
		if occupied:
			var curl=.029+(.7+.3*cos(4.62*t))*.21*gust+absf(flutter)*.47
			var tilt=Basis(X,-curl)*Basis(Z,flutter*.23+gust*.031)
			a.mail.transform=Transform3D(tilt,CLIP+EDGE-tilt*EDGE)
			a.mail.mesh=_paper(1 if active and sys.damp>=.52 else 0)
		var cast=not low and d<14.*14.
		if bool(a.base.cast_shadow)!=cast:
			a.base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.mail.cast_shadow=a.base.cast_shadow

func point(b,s):
	if s.body.item==0 and packet!=null and packet.visible:return packet.global_position
	return s.body.point

func header(b)->Vector3:
	for a in racks:
		if a.site.part==b.letter.part and a.base.visible and a.mail.visible:return a.mail.global_position
	return Vector3.INF
