extends RefCounted
## A recognisable silhouette at the first bend of each province. Placement
## inspects the real sightline from the camp, not the order of route rows.
const Batch=preload("res://alpine_mesh.gd")
const Icons=preload("res://massif_icons.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const TINT=Color("286770")
const GOLD=Color("ffc142")
const IVORY=Color("fff4d8")
const INK=Color("26304b")
const RED=Color("e54830")
const BLUE=Color("5ce5eb")
const EYE=Vector3(0,1.494,4.356)
var anchor=Vector3.ZERO
var target=Vector3.ZERO
var altitude=0.0
var visible_start=false
var side=1.0
var actors=[]
var yaw=0.0
var scale=1.0
var eye=EYE
var forward=Vector3.FORWARD
var right=X
var projected=Vector2.ZERO
var biome:int

func install(w):
	biome=w.biome
	var r=w.route
	if r.shore():
		target=w.lighthouse.lens_center
		visible_start=w.lighthouse.reach<w.lighthouse.height-1.0
		if w.lighthouse.guide!=null:
			target=w.lighthouse.guide+U*9.94
			visible_start=true
		return
	altitude=[0.0,8.12,4.64,13.2,7.84,10.6][biome]
	_find(w)
	_traces(w)
	if not visible_start: return
	side=signf(anchor.dot(right))
	if absf(side)<0.1: side=1.0
	match biome:
		1: _kite(w)
		2: _mushrooms(w)
		3:
			w.places.whale_start=target
			w.places.whale_heading=yaw
		4: _lanterns(w)
		5: _sun_mail(w)

func _find(w):
	var r=w.route
	var blocks=r.get("tors")
	var caves=r.get("grottes")
	var first=r.safe_line[2]-r.camps[0].p
	yaw=atan2(-first.x,-first.z)*0.85
	forward=Vector3.FORWARD.rotated(U,yaw)
	right=X.rotated(U,yaw)
	eye=EYE.rotated(U,yaw)
	var route_side=signf(r.safe_line[6].dot(right))
	var best=-INF
	# Evaluate in camera coordinates, then sample the actual height field.
	# The scale adapts to narrow valleys and to the angle of the first turn.
	var spans=[10.1,13.3,17.6,22.5,29.3,37.4,46.3,55.7,68.9]
	if biome==3: spans=[31.6,39.8,46.3,54.8,64.2,75.3]
	for reach in spans:
		for ratio in [0.321,0.47,0.65,0.81]:
			for sign_ in [-1,1]:
				var wish=forward*reach+right*reach*ratio*sign_
				if absf(wish.x)>122 or wish.z>18: continue
				var q=r.place(wish.x,wish.z,2.7)
				if biome!=3:
					if q.length_squared()<82.0: continue
					if absf(q.x-r.trail_x(q.z))<4.07 or w.path_near(q.x,q.z,5.11): continue
					if not _free(w,q): continue
				var depth=(q-eye).dot(forward)
				var size=clampf((depth-2.5)/28.4,0.40,1.0)
				if biome==3: size=1.0
				var top=q+U*altitude*size
				var alert=0.0
				var margin=[0.,1.62,0.49,2.23,1.51,2.83][biome]*size
				for j in range(1,27):
					var f=j/27.0
					var p=eye.lerp(top-U*margin,f)
					var h=r.height_at(p.x,p.z)
					if blocks!=null:h=maxf(h,blocks.highest(p.x,p.z))
					if caves!=null:
						var roof=caves.span(p)
						if p.y>roof.x-.28:h=maxf(h,roof.y)
					var pass_=r.passage_at(p)
					if pass_!=null and p.y>r.ceiling_pos(pass_,p.x,p.z)-0.23:
						h=maxf(h,r.crown_pos(pass_,p.x,p.z))
					alert=maxf(alert,(h-p.y+0.39)/f)
				if biome==2 and alert>0.23: continue
				if alert>17.0: continue
				top.y+=alert
				var vertical=(top.y-eye.y)/depth
				var horizontal=absf(top.dot(right)/depth)
				var grade=-53.0*absf(vertical-0.326)-22.0*absf(horizontal-0.39)
				if biome==2: grade+=4.13*r.normal_at(q.x,q.z).y
				if horizontal<0.18: grade-=4.3
				if route_side==sign_: grade+=1.75
				if vertical<0.08 or vertical>0.481: grade-=13.0
				grade-=absf(depth-[0,32,22,58,28,39][biome])*0.104
				if grade>best:
					best=grade
					anchor=q
					target=top
					scale=size
					projected=Vector2(horizontal,vertical)
	if best> -INF:
		visible_start=true
		if biome==2:
			# Mark the middle of the glowing cap, not its narrower stalk.
			target.y+=0.67*scale
			projected.y=(target.y-eye.y)/(target-eye).dot(forward)
		if biome!=3: w.reserved.append([anchor,2.86])

func blocks_view(p:Vector3,h:float)->bool:
	if not visible_start: return false
	var d=target-eye
	var length=d.x*d.x+d.z*d.z
	var ratio=(d.x*(p.x-eye.x)+d.z*(p.z-eye.z))/maxf(length,1.0)
	if ratio<0.0 or ratio>1.07: return false
	var q=eye+d*ratio
	if absf(q.x-p.x)>h*0.39+1.5 or absf(q.z-p.z)>h*0.39+1.5: return false
	return p.y<q.y+1.35 and p.y+h>q.y-1.94

func _free(w,q:Vector3)->bool:
	if w.in_basin(q.x,q.z,3.):return false
	for a in w.route.passages:
		if absf(q.x-a.x)<a.w+4.06 and absf(q.z-a.z)<a.l+4.06: return false
	for t in w.route.tiles:
		if absf(t.p.x-q.x)<4.33 and absf(t.p.z-q.z)<4.33: return false
	for e in w.reserved:
		if q.distance_squared_to(e[0])<pow(e[1]+4.33,2.0): return false
	for bridge in w.route.bridges:
		var p=Vector2(q.x,q.z)
		var a=Vector2(bridge.from.x,bridge.from.z)
		var b=Vector2(bridge.to.x,bridge.to.z)
		if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))<24.2: return false
	return true

func _traces(w):
	# A brief crossing on soft soil. The tracks belong to a small animal
	# and cannot be followed to a summit or an invisible solution line.
	if w.zone not in [1,3,5,7,8]:return
	var m=Batch.new()
	var r=w.route
	var g=RandomNumberGenerator.new()
	g.seed=preload("res://natural_region.gd").field_seed(r,371)
	var tint=w.pal[7].lerp(w.pal[6],.44)
	if w.zone==3:tint=Color("8faec3")
	var hand=1. if g.randf()<.5 else -1.
	var start=Vector2(-hand*g.randf_range(1.4,2.87),-g.randf_range(3.7,6.6))
	for i in g.randi_range(6,11):
		var angle=.56*sin(i*.54)+.16
		var way=Vector2(hand*cos(angle),sin(angle))
		start+=way*g.randf_range(.34,.52)
		var v=start+Vector2(-way.y,way.x)*(.076 if i%2==0 else -.076)
		if i==4 and g.randf()<.5:continue
		var n=r.normal_at(v.x,v.y)
		if n.y<.83:continue
		var p=r.point(v.x,v.y)+n*.018
		if r.upper_floor(p)>p.y+.1:continue
		var ahead=Vector3(way.x,0,way.y).slide(n).normalized()
		var across=ahead.cross(n)
		var size=g.randf_range(.75,1.16)
		var ink=tint.lightened(g.randf_range(.03,.23))
		_pad(m,p-ahead*.029,ahead*size*.042,across*size*.051,ink)
		for toe in range(-1,2):
			var c=p+ahead*(.046-.013*absf(toe))+across*.041*toe
			_pad(m,c,(ahead*.027+across*toe*.008)*size,across*size*.014,ink)
	var node=m.emit(w,w.geology_mat,"FirstTracks")
	if node:node.visibility_range_end=21.

func _pad(m,p:Vector3,f:Vector3,b:Vector3,color:Color):
	for i in 7:
		var a=TAU*i/7.
		var z=a+TAU/7.
		m.wash(p,p+cos(a)*f+sin(a)*b,p+cos(z)*f+sin(z)*b,color.darkened(.084),color,color.lightened(.035))

func _kite(w):
	var m=Batch.new()
	var seam=Vector3(0,0.29,0.63)
	var top=Vector3(0,2.65,0)
	var bottom=Vector3(0,-1.99,-0.43)
	for s in [-1,1]:
		var corner=Vector3(s*3.62,0.29,-0.15)
		var elbow=Vector3(s*1.73,0.94,0.09)
		m.tri(top,seam,elbow,RED)
		m.tri(elbow,seam,corner,GOLD)
		m.tri(bottom,seam,corner,RED*0.91)
		m.tri(elbow,top,corner,TINT)
		m.tri(seam+Z*0.02,seam.lerp(corner,0.44)+Z*0.03,seam.lerp(bottom,0.57)+Z*0.03,IVORY)
		m.pole(corner,seam,0.038,0.051,INK,4,false)
		var old=corner
		for j in range(1,8):
			var p=corner+Vector3(s*0.54*sin(j*1.1),-0.61*j,-0.71*j)
			m.quad(old-X*0.11,old+X*0.11,p+X*0.078,p-X*0.078,RED if j%2 else IVORY)
			old=p
	m.pole(top,bottom,0.051,0.042,INK,4)
	if w.zone==7: m=Icons.sun_compass()
	var kite=m.emit(w,w.geology_mat,"SunKite" if w.zone==7 else "OchreKite")
	kite.position=target
	kite.scale=Vector3.ONE*scale
	actors.append([kite,target,0.0])
	var line=Batch.new()
	var hook=anchor+U*1.16
	line.pole(anchor-U*0.17,hook,0.095,0.052,INK,6)
	line.stone(anchor,Vector3(0.52,0.33,0.34),w.pal[6],6)
	line.pole(hook,target,0.009,0.012,IVORY,3,false)
	line.emit(w,w.geology_mat,"KiteString")

func _mushrooms(w):
	var m=Batch.new()
	w.trunks.append({"p":anchor,"radius":0.61})
	w.shade_requests.append([anchor,4.6,true])
	if w.zone==2:
		Icons.geode(w,anchor,target,scale)
		return
	for k in range(6):
		var angle=k*2.39
		var axis=Vector3(cos(angle),0,sin(angle))
		var height=4.54*scale/(1+k*0.71)
		var offset=anchor+axis*(0.39*k)*scale
		var root=w.route.point(offset.x,offset.z)-U*0.14
		var curve=root+U*height*0.54-axis*height*0.087
		var tip=root+U*height+axis*0.14
		var tone=Color("eb6a41") if k%2 else Color("db4258")
		m.pole(root,curve,height*0.14,height*0.071,Color("758ec7"),7,false,0.56)
		m.pole(curve,tip,height*0.071,height*0.095,Color("d6f5ec"),7,false)
		var rim=tip+U*height*0.054
		m.pole(tip-U*0.033*height,rim,height*0.139,height*0.476,BLUE,11,false)
		m.pole(rim,rim+U*height*0.11,height*0.476,height*0.414,Color("ffda76"),11,false)
		m.pole(rim+U*height*0.11,rim+U*height*0.24,height*0.414,height*0.259,tone,11,false)
		m.pole(rim+U*height*0.24,rim+U*height*0.29,height*0.259,0.0,tone.lerp(IVORY,0.41),11)
		for j in 6:
			var a=j*PI/3
			var fleck=tip+Vector3(cos(a)*0.344,0.237,sin(a)*0.344)*height
			m.stone(fleck,Vector3(0.073,0.052,0.071)*height,IVORY,5)
		w.stations.lantern(tip,BLUE)
	m.emit(w,w.pm,"SporeGrove")

func _lanterns(w):
	for k in 7:
		var m=Batch.new()
		var size=scale*(1.0 if k==0 else 0.46+0.068*k)
		var root=target+Vector3(1.66*k*side,2.96*sin(1.69*k),-1.89*k).rotated(U,yaw)*scale
		# Leave the survey and forest exclusion corridor intact. A ridge
		# between survey samples can obscure the floating lights. Test the
		# lower edge of the animated lanterns from both starting cameras.
		var depth=root.dot(forward)
		var head=Vector3(0,1.32,0)
		var best=INF
		var adjusted=root
		var factor=1.0
		for pull in [1.0,0.79,0.58,0.41,0.28,0.17]:
			var ratio=clampf(pull, minf(1.0,9.3/depth),1.0)
			var q=head.lerp(root,ratio)
			var lift=0.0
			var n=ceili((q-eye).length()*3.6)
			for start in [eye,head]:
				for edge in [-1,0,1]:
					var end=q+right*edge*(0.28+size*ratio*0.52)-U*(0.57+size*ratio*0.86)
					for i in range(1,n+1):
						var t=float(i)/n
						var p=start.lerp(end,t)
						var h=w.route.height_at(p.x,p.z)
						var cave=w.route.passage_at(p)
						if cave!=null: h=maxf(h,w.route.crown_pos(cave,p.x,p.z))
						lift=maxf(lift,(h+0.4-p.y)/t)
			q.y+=lift
			var slope=(q.y-head.y)/(depth*ratio)
			var cost=1.0-ratio+maxf(0.0,slope-0.50)*60.0
			if cost<best:
				best=cost
				adjusted=q
				factor=ratio
			if slope<=0.50 or depth*ratio<=9.31: break
		root=adjusted
		size*=factor
		if w.zone==10:
			Icons.storm_token(m,k)
		else:
			var top=U*1.57
			m.pole(-top-U*0.168,-top,0.91,0.97,RED,7)
			m.pole(-top,-top*0.63,0.96,1.23,GOLD,7,false)
			m.pole(-top*0.63,top*0.79,1.23,1.34,Color("fff198"),7,false)
			m.pole(top*0.79,top,1.34,1.15,RED,7)
			m.pole(top,top+U*0.23,1.15,1.05,GOLD,7)
			for sign_ in [-1,1]:
				m.tri(-top+X*0.49*sign_,-top+X*0.68*sign_,-top-U*0.98+X*0.43*sign_,RED)
		var light=m.emit(w,w.geology_mat,"Lodestone" if w.zone==10 else "EveningLight")
		light.scale=Vector3.ONE*size
		light.position=root
		actors.append([light,root,1.39*k])
		w.stations.lantern(root-forward*1.37*size,Color("4bd7ff" if w.zone==10 else "ff7636"))

func _sun_mail(w):
	var wings=Batch.new()
	var p=Vector3.ZERO
	for k in range(24):
		var a=k*TAU/24
		var b=(k+1)*TAU/24
		var d=Vector3(cos(a),sin(a),0)
		var e=Vector3(cos(b),sin(b),0)
		wings.pole(d*3.38,e*3.38,0.17,0.17,GOLD,6,false)
		if k%2==1 and k>0:
			wings.tri(d*3.44,e*3.44,(d+e)*2.41,IVORY)
	wings.pole(p-U*2.3,p+U*1.69,2.37,1.07,GOLD,11)
	wings.pole(p-U*2.45,p-U*1.94,2.61,2.57,RED,11)
	wings.pole(p+U*1.63,p+U*2.03,1.11,0.98,RED,11)
	wings.pole(p+U*1.93,p+U*3.44,0.18,0.21,INK,5)
	wings.stone(p-U*2.59,Vector3.ONE*0.53,Color("d1873e"),8)
	var charm=wings.emit(w,w.geology_mat,"DawnChime")
	charm.position=target
	charm.rotation.y=yaw
	charm.scale=Vector3.ONE*scale
	actors.append([charm,target,0.0])
	var frame=Batch.new()
	for sign_ in [-1,1]:
		var spot=anchor+right*2.17*sign_*scale
		var root=w.route.point(spot.x,spot.z)-U*0.34
		var edge=target+right*3.45*sign_*scale
		frame.pole(root,edge,0.19,0.11,RED,6)
		frame.pole(edge-U*1.57,edge+U*0.44,0.23,0.19,GOLD,6)
		frame.pole(root+U*0.41,root+U*1.33,0.33,0.31,INK,6)
		w.trunks.append({"p":root+U*0.34,"radius":0.19})
	frame.emit(w,w.geology_mat,"DawnArch")
	w.shade_requests.append([anchor,5.1,true])

func tick(t:float,p:Vector3,low:bool):
	for actor in actors:
		var node=actor[0]
		node.visible=p.distance_squared_to(actor[1])<(20736.0 if low else 46225.0)
		if not node.visible: continue
		match biome:
			1:
				node.rotation=Vector3(-0.19+sin(t*1.2)*0.06,yaw+side*0.18+0.18*sin(1.43*t),0.23*cos(t*1.16))
			4:
				node.position=actor[1]+Vector3(0.19*cos(t*0.72+actor[2]),0.52*sin(t*1.19+actor[2]),0.0)
				node.rotation.z=0.084*sin(1.37*t+actor[2])
			5:
				node.rotation.x=0.17*sin(t*1.28)
