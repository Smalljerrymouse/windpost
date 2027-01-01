extends RefCounted
## Local colonisation around occupied woodland and scrub sites. These parts
## are visual only. They neither extend the terrain nor register anything.
const M=preload("res://grove_mesh.gd")
const Old=preload("res://massif_oldgrowth.gd")
const Detail=preload("res://grove_detail.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const G=2.39996323
const SCALE=37.
# The last band is the station silhouette. Keep it in the immediate
# surroundings even on low without bringing back forest floor layers.
const STATION=2
const RANGE=[[0.,0.,16.],[18.,0.,24.],[32.,13.,32.],[47.,25.,47.]]
var groups={}
var instances=[]
var mat
var palette
var r
var zone:int
var level=-1
var last_time=-900.
var roots=0
var leaves=0
var nests=0
var rejected=0
var triangles=0

func _tile(p:Vector3,band:int):
	var key=Vector3i(floori(p.x/SCALE),floori(p.z/SCALE),band)
	if not groups.has(key):groups[key]=M.new()
	return groups[key]

func build(w,g,source):
	r=w.route
	palette=source
	zone=w.zone
	mat=M.material(w)
	mat.set_shader_parameter("flex",.041)
	# Per-site seeds intentionally depend on the coordinates, not on
	# traversal order or the order in which templates are selected.
	var f=RandomNumberGenerator.new()
	for code in g.stands:
		var kind:int=code.z
		if kind not in [0,1,3]:continue
		for tr in g.stands[code]:
			var p:Vector3=tr.origin
			if absf(p.x-r.trail_x(p.z))>43. or w.in_basin(p.x,p.z,.81):continue
			if g._forbidden(p.x,p.z) or absf(p.y-r.height_at(p.x,p.z))>.25:continue
			f.seed=r.terrain_seed*3719+roundi(p.x*87.)*73856093+roundi(p.z*87.)*19349663+kind*4381
			if kind==3 and f.randf()>.311:continue
			if kind<2 and f.randf()>.923:continue
			var height=tr.basis.y.length()
			var face=r.normal_at(p.x,p.z)
			var warm=clampf(.13+face.dot(w.sun_position)*.81,.11,.89)
			var fall=Vector3(face.x,0.,face.z)
			var aspect=atan2(fall.z,fall.x) if fall.length_squared()>.025 else f.randf()*TAU
			var angle=aspect+f.randf_range(-.884,.884)
			var damp=f.randf()*.55+.42*(1.-warm)
			var count=f.randi_range(3,7) if kind<2 else f.randi_range(2,4)
			if zone in [3,9]:count=ceili(count*.74)
			for j in count:
				var a=angle+(j-1)*f.randf_range(.54,1.29)
				if j>3:a+=G
				var d=M.axis(a)
				var distance=f.randf_range(.49,1.14) if kind==3 else f.randf_range(.105,.376)*height
				var q=p+d*distance
				var root=r.point(q.x,q.z)
				if not _clear(root,p,w,g):
					rejected+=1
					continue
				var normal=r.normal_at(q.x,q.z)
				var s=f.randf_range(.36,.88)*(.74+damp*.45)
				var up=normal.lerp(U,.51).normalized()
				roots+=1
				var base=root-normal*.049
				var m=_tile(root,0)
				if j%3==0 or (j%3==1 and damp>.46):
					_clump(m,base,up,normal,d,s,f,damp)
				else:
					_sprout(m,base,up,d,s,f)
				var near=_tile(root,1)
				for k in (3 if kind<=1 else 1):
					var reach=M.axis(a+f.randf_range(-2.19,2.23))
					var tip=root+reach*f.randf_range(.126,.51)
					var at=r.point(tip.x,tip.z)
					if absf(at.y-root.y)>.156 or g._forbidden(at.x,at.z):continue
					_debris(near,at,reach,f,s)
	if zone==8 and r.tors:_trails(w)
	_station_sprays(w)
	for k in groups:
		var mesh=groups[k].mesh(mat)
		if mesh==null:continue
		triangles+=groups[k].ix.size()/3
		var node=MeshInstance3D.new()
		node.mesh=mesh
		node.name="GroveSkirt"+str(k.z)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=.11
		w.mid.add_child(node)
		instances.append([node,k.z,mesh.get_aabb().size.length()*.44])
	groups.clear()
	r=null
	palette=null

func _clear(q:Vector3,p:Vector3,w,g)->bool:
	if absf(q.y-p.y)>1.14 or g._forbidden(q.x,q.z) or w.in_basin(q.x,q.z,.64):return false
	if zone in [0,6] and q.y<.19:return false
	if r.normal_at(q.x,q.z).y<.709:return false
	if r.tors and r.tors.highest(q.x,q.z)>q.y+.042:return false
	# The game's apron already covers signs, camp supplies, cables, pads
	# and the principal path. Keep an extra margin around tiny plants.
	if g._forbidden(q.x+.41,q.z) or g._forbidden(q.x-.41,q.z):return false
	if g._forbidden(q.x,q.z+.41) or g._forbidden(q.x,q.z-.41):return false
	return true

func _clump(m,p:Vector3,u:Vector3,n:Vector3,d:Vector3,s:float,f,damp:float):
	var cool:Color=palette.cool
	var sun:Color=palette.sun
	var warm=Color("b4ad58")
	if zone==7 or zone==10:
		if zone==7:warm=Color("c8b875")
		for j in 7:
			var dir=M.axis(j*G+atan2(d.z,d.x))
			var h=s*(.608 if zone==7 else .452)
			var tint=cool.lerp(sun,.108*j)
			if j==0:tint=warm if zone==7 else Color("62769f")
			var delta=(u*(.33+.103*j)+dir*(.771-.08*j))*h
			m.leaf(p,delta,u*h*.098,dir.cross(u)*h*.141,M.BLADE,tint,.262 if zone==7 else .034,.35,2,-.31)
		return
	if zone==3:
		# Only a little of the shrub escapes the snow. Its two noticeably
		# lower tips grow away from the reflected light.
		for j in 4:
			var ray=M.axis(j*G+.71)
			var tip=p+(u*(.31+.077*j)+ray*.454)*s
			m.spray(p,tip,ray.cross(n)*s*.215,M.FROST,Color("a2bfcc"),.86,.286,.39)
		return
	var cell=[M.FERN,M.MAPLE,M.FERN,M.FROST,M.WILLOW,M.MAPLE,M.LAUREL,M.REED,M.FERN,M.MAPLE,M.FERN][zone]
	var amount=[.52,.626,.026,.69,.063,.158,.267,.12,.54,.19,.06][zone]
	if damp>.627 and zone in [0,1,5,8]:cell=M.FERN;amount=.262
	for j in f.randi_range(3,6):
		var ray=M.axis(j*G+atan2(d.z,d.x)+f.randf_range(-.184,.184))
		var span=f.randf_range(.326,.611)*s
		var q=p+ray*span+u*s*f.randf_range(.296,.79)
		var dye=cool.lerp(sun,f.randf_range(.238,.738))
		if zone==2 and j%2:dye=dye.lerp(Color("9971ce"),.67)
		m.spray(p,q,(ray.cross(u)+u*.179)*span*.662,cell,dye,amount,.418,.342)
	if zone in [0,2,4,6,8] and damp>.5:
		for k in 3:
			var v=M.axis(k*G)
			m.leaf(p,(v*.461+u*.489)*s,u*s*.197,v.cross(u)*s*.086,M.RIB,cool.lerp(sun,.48),.293 if zone in [0,6,8] else .056,.412,3,.374)

func _sprout(m,p:Vector3,u:Vector3,d:Vector3,s:float,f):
	var dye=palette.cool.lerp(palette.sun,f.randf_range(.391,.811))
	var cell=[M.REED,M.REED,M.FERN,M.PINE,M.WILLOW,M.REED,M.REED,M.REED,M.LAUREL,M.REED,M.PINE][zone]
	var ink=[.38,.54,.076,.148,.042,.24,.24,.45,.427,.29,.027][zone]
	if zone==3:dye=Color("73929d")
	if zone==7:dye=Color("af853c")
	for j in 3:
		var dir=M.axis(j*G+atan2(d.z,d.x))
		var h=s*f.randf_range(.236,.502)
		m.spray(p,p+(u+dir*.37)*h,dir.cross(u)*h*.481,cell,dye,ink,.307,.21,0.,true)
	if zone==8 or zone==4:
		var tip=p+u*(s*.54)
		m.stem(p,tip,s*.02,s*.016,palette.sun,-1,3,false,.0,.0,.146)
		var color=Color("70ccac") if zone==8 else Color("f8bd6e")
		m.seed(tip,Vector3(.082,.061,.082)*s,color,M.CAP,4,Vector3.ZERO,.146,.074)

func _debris(m,p:Vector3,d:Vector3,f,s:float):
	# Press the first node into the exact terrain triangle. The dry tip
	# curls above a second terrain sample, rather than floating over a slope.
	var length=f.randf_range(.118,.346)*s
	var end=p+d*length
	end=r.point(end.x,end.z)
	if absf(end.y-p.y)>length*.396:return
	var axis=d.cross(U)
	var color=Color("a0672f").lerp(Color("d8ad56"),f.randf())
	var tile=M.DRY
	var width=.238
	var source=.473
	match zone:
		0,6:
			color=color.lerp(palette.cool,.275);width=.134
		1,5:
			_maple(m,p,end,f)
			leaves+=1
			return
		2,4:
			color=Color("597e89").lerp(Color("aa80c2"),f.randf())
			source=.073
		3,10:
			if f.randf()<.71:
				m.stem(p-U*.005,end+U*.008,.012,.007,palette.bark,M.BARK,4,true,.167)
				leaves+=1
				return
			color=Color("758ead");width=.124;source=.124
		7,9:
			color=Color("574034").lerp(color,.38);width=.083;tile=M.WOOD
		8:
			color=Color("7e8435").lerp(color,.46)
	m.leaf(p-U*.002,end-p+U*.006,U*(.047*length+.012),axis*length*width,tile,color,source,.007,3,-.246,.18)
	leaves+=1

func _maple(m,p:Vector3,q:Vector3,f):
	var side=(q-p).cross(U)*.467
	var tint=Color("ee9a31").lerp(Color("a73a22"),f.randf())
	if zone==5:tint=tint.lerp(Color("d26373"),.711)
	var id=m.v.size()
	var centre=p.lerp(q,.349)+U*.021
	m.pt(centre,U,tint*1.12,0.,M.uv(M.DRY,.5,.41),Vector2(0,.264))
	for j in 12:
		var a=PI*2.*(j%11)/11.
		var t=(1.-cos(a))*.5
		var w=sin(a)
		if j%2==0 and j!=0 and j!=10:t*=.736;w*=.475
		var at=p.lerp(q,t)+side*w
		var ground=r.point(at.x,at.z)
		m.pt(ground+U*(.005+.006*t),U,tint*(.866+.111*t),0.,M.uv(M.DRY,.5+.45*w,t),Vector2(0,.264))
		if j:m.face(id,id+j,id+j+1)

# Old trees belong to the rock solver. Follow their real side panels, never
# their caps. Whole-tree margins exclude pads and both ends of the cable.
func _trails(w):
	var f=RandomNumberGenerator.new()
	var keep=[]
	var wires=[]
	for wall in r.walls:
		if not wall.has("basin_kind"):continue
		for pad in wall.get("islands",[]):
			if pad.role!=2:keep.append([Vector2(pad.p.x,pad.p.z),Vector2(pad.rx,pad.rz).length()])
		var cable=wall.get("mail_cable",{})
		if not cable.is_empty():
			wires.append([Vector2(cable.a.x,cable.a.z),Vector2(cable.b.x,cable.b.z)])
	for t in r.tors.list:
		if t.idx<0 or t.idx>=r.tors.tags.size() or r.tors.tags[t.idx]!="trunk":continue
		var center=Vector2(t.center.x,t.center.z)
		var distance=INF
		for pad in keep:distance=minf(distance,center.distance_to(pad[0])-t.bound-pad[1])
		for line in wires:
			var q=Geometry2D.get_closest_point_to_segment(center,line[0],line[1])
			distance=minf(distance,center.distance_to(q)-t.bound)
		if distance<3.9 or distance>48.:continue
		f.seed=roundi(t.center.z*311.)+41211*t.idx+91*r.terrain_seed
		var first=f.randi_range(0,t.edge.size()-1)
		for j in 4:
			var panel=Old.bark_panel(t,first+j*3)
			if panel.height<6.2 or panel.width<.78:continue
			var u=f.randf_range(.16,.54)
			var base=panel.top.lerp(panel.base,u)
			if w.path_near(base.x,base.z,4.4):continue
			var width=minf(1.42,panel.width*.517)
			var d:Vector3=panel.normal
			var side:Vector3=panel.side
			var last=base-d*.17
			var m=_tile(base,0)
			for k in 6:
				var along=minf(.93,u+.58*(k+1)/panel.height)
				var node=panel.top.lerp(panel.base,along)
				var here=node+d*.16+side*width*.16*sin(k*1.19+j)
				m.stem(last,here,.041,.037,Color("557635"),M.MOSS,4,false,.21)
				if k%2==0:m.stem(here,node-d*.165,.039,.052,Color("5e632a"),M.MOSS,4)
				var sign_side=1 if k%2==0 else -1
				var end=here+side*width*.437*sign_side+d*width*.403+U*f.randf_range(-.75,.34)
				var ink=Color("3d883e").lerp(Color("94c745"),f.randf())
				m.spray(here,end,side*width*.313,M.FERN if k%3==0 else M.LAUREL,ink,.511,.64,.27)
				last=here
				if along>=.92:break
			nests+=1

# On the coast and on the ice ridge the station uses an older combined
# tent mesh. The existing tree-shade record is the anchor; if a station
# has no matching anchor, nothing new is planted there.
func _station_sprays(w):
	if zone not in [0,3]:return
	for t in r.camps:
		if not w.station_frames.has(t.row):continue
		var frame:Transform3D=w.station_frames[t.row]
		for item in w.shade_requests:
			if not item[2]:continue
			var p:Vector3=item[0]
			if absf(p.y-t.p.y)>.003 or p.distance_squared_to(t.p)>27.:continue
			var height:float=item[1]/.65
			if absf(height-3.28)>.002 and absf(height-2.43)>.002:continue
			var heel:Vector3=frame.affine_inverse()*p-t.p
			if absf(heel.z+1.6)>.61 or absf(heel.x)<2.94:continue
			var m=_tile(p,STATION)
			var tile=M.PINE if zone==0 else M.FROST
			var tint=Color("48864b") if zone==0 else Color("7297a4")
			var axis=frame.basis.x
			for j in 3:
				var rise=.19+.205*j
				var root=p+(U+axis*.09)*height*rise
				var spread=(.364-.047*j)*height
				for k in 8:
					var d=M.axis(k*.7854+j*1.1+p.x*.471)
					var end=root+d*spread+U*height*(.038*sin(k*2.76)-.033)
					m.spray(root+U*height*.108,end,d.cross(U)*spread*.46+U*spread*.29,tile,tint*(.91+.083*j),.777,.43,.427)
					var base=root+d*spread*.59+U*height*.074
					var top=root+d*spread*.312+U*height*(.371-.018*j)+axis*height*.038
					m.spray(base,top,d.cross(U)*spread*.426,tile,tint,.84,.37,-.371)
					var elbow=root+d*spread*.57+U*height*.184
					m.spray(elbow-U*height*.007-d*spread*.272,elbow+d*spread*.226-U*height*.112,d.cross(U)*spread*.391+U*.102,tile,tint*1.071,.879,.61,.281)
			m.spray(p+U*height*.75+axis*.069*height,p+height*(U*1.053+axis*.092),frame.basis.z*height*.108,tile,tint,.82,.619,.271)

func tick(time:float,low:bool,haze:Vector2,ref_mat:ShaderMaterial):
	var now=Detail.get_level(low)
	if now!=level:
		level=now
		for entry in instances:
			var distance:float=RANGE[level][entry[1]]
			entry[0].visible=distance>0.
			entry[0].visibility_range_end=distance+entry[2]
	if level==0 and zone not in [0,3]:return
	mat.set_shader_parameter("phase",time)
	if absf(time-last_time)>.098:
		last_time=time
		mat.set_shader_parameter("mist",ref_mat.get_shader_parameter("mist"))
		mat.set_shader_parameter("daylight",ref_mat.get_shader_parameter("daylight"))
		mat.set_shader_parameter("haze",haze)

func report():
	return {"clusters":roots,"litter":leaves,"rejected":rejected,"epiphytes":nests,"total_triangles":triangles,"sections":instances.size()}
