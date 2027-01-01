extends RefCounted
## Extra branches and fluting for the obstacles around the island crossings.
## Never occupy the rim of a playable stone. The fine marks are discarded
## with the high mesh and all the large masses have a long-distance form.
const Detail=preload("res://grove_detail.gd")
const U=Vector3.UP
const BARK=Color("5c3a2d")
const MOSS=Color("658746")
const TEAL=Color("1a483a")
var rng=RandomNumberGenerator.new()
# Fine growth never advances the route's branch/link generator. Use the
# same stem and proxy in every quality tier; only omit small surface marks.
var growth=RandomNumberGenerator.new()
var detail=2
var links={}

func _shade(c:Color,f:float)->Color:
	# GROUND reads 1.0 - alpha as the fraction of bare mineral.
	return Color(c.r*f,c.g*f,c.b*f,1.)

# Public attachment frame for textured epiphytes. Both ends stay on the
# exact collision face, halfway between its two fluted shoulders.
static func bark_panel(t,k:int)->Dictionary:
	var n=t.edge.size()
	var a=t.edge[posmod(k,n)]
	var b=t.edge[posmod(k+1,n)]
	var high:Vector3=t.top[a]
	var next:Vector3=t.top[b]
	var top=high.lerp(next,.5)
	var foot:Vector3=t.bottom[a].lerp(t.bottom[b],.5)
	var edge=(next-high)*Vector3(1,0,1)
	var side=edge.normalized()
	var normal=U.cross(side)
	if normal.dot(top-t.top[0])<0.:normal=-normal
	return {"top":top,"base":foot,"normal":normal,"side":side,"width":edge.length(),"height":top.y-foot.y}

func _axis(a:float)->Vector3:
	return Vector3(cos(a),0,sin(a))

# Soft growth may not borrow the clear space of a real foothold. Use
# the support of the island's yawed bounding rectangle in the direction
# of each root and keep a margin along the mail line as well.
func _room(point:Vector3,pads:Array,wire:PackedVector2Array)->float:
	var p=Vector2(point.x,point.z)
	var free=INF
	for pad in pads:
		var delta:Vector2=p-pad[0]
		var d=delta.normalized()
		var support=absf(pad[1].dot(d))+absf(pad[2].dot(d))
		free=minf(free,delta.length()-support-.56)
	if not wire.is_empty():
		var closest=Geometry2D.get_closest_point_to_segment(p,wire[0],wire[1])
		free=minf(free,closest.distance_to(p)-1.31)
	return free

func old_tree(m,far,t,water:float,bay):
	rng.seed=194717*t.idx+873
	detail=Detail.get_level(false)
	var n=t.edge.size()
	var width=clampf(t.bound,2.2,8.6)
	var top:Vector3=t.top[0]
	var depth=maxf(top.y-water,9.)
	growth.seed=13747*t.idx+int(floor(top.x*37.))*29+int(floor(top.z*43.))*311+64223
	var thicket=Color("28513e").lerp(Color("669f49"),rng.randf()*.92)
	var leaf=thicket.lerp(Color("d4c95d"),rng.randf_range(.22,.53))
	var root_count=rng.randi_range(4,7)
	# A branch can reach over the route only above the jumping envelope.
	var clearance=water+5.8
	var keep=[]
	var wire=PackedVector2Array()
	var distance=INF
	for pad in bay.get("islands",[]):
		if pad.role==2:continue
		var reach=width*3.95+maxf(pad.rx,pad.rz)
		var range2=Vector2(top.x-pad.p.x,top.z-pad.p.z).length_squared()
		if range2<reach*reach:clearance=maxf(clearance,pad.p.y+5.87)
		var span=sqrt(range2)-t.bound
		distance=minf(distance,span-maxf(pad.rx,pad.rz))
		if span<Vector2(pad.rx,pad.rz).length()+4.3:
			var axis=Vector2(cos(pad.angle),-sin(pad.angle))
			keep.append([Vector2(pad.p.x,pad.p.z),axis*pad.rx,Vector2(-axis.y,axis.x)*pad.rz])
	if not bay.get("mail_cable",{}).is_empty():
		clearance=maxf(clearance,maxf(bay.mail_cable.a.y,bay.mail_cable.b.y)+4.4)
		var src:Vector3=bay.mail_cable.a
		var dst:Vector3=bay.mail_cable.b
		var pair=PackedVector2Array([Vector2(src.x,src.z),Vector2(dst.x,dst.z)])
		var point=Vector2(top.x,top.z)
		var gap=point.distance_to(Geometry2D.get_closest_point_to_segment(point,pair[0],pair[1]))-t.bound
		if gap<5.2:wire=pair
		distance=minf(distance,gap)
	# Spend small-leaf and cambium geometry where a courier can see it.
	# The crown frame and the distant mesh stay independent of quality.
	if distance>36.:detail=0
	elif distance>15.:detail=mini(detail,1)
	var crowd=rng.randf_range(.82,1.29)
	for k in n:
		var a=t.edge[k]
		var b=t.edge[(k+1)%n]
		var high:Vector3=t.top[a]
		var low:Vector3=t.bottom[a]
		var rad=(high-top)*Vector3(1,0,1)
		var outward=rad.normalized()
		var side=outward.cross(U)
		var shoulder=high.lerp(low,rng.randf_range(.16,.52))
		var ridge=shoulder+outward*rng.randf_range(.08,.46)
		var tone=BARK.lerp(MOSS,rng.randf_range(.02,.49))
		# Loose flutes continue into the buttress roots at the waterline.
		var toe=low+U*(water-low.y-.43)
		var curl=toe+outward*rng.randf_range(1.26,2.50)+side*rng.randf_range(-.76,.86)
		var lo=toe.lerp(shoulder,.22)+outward*rng.randf_range(.7,1.42)
		var half=side*rng.randf_range(.29,.66)
		var scar=growth.randf()
		var season=growth.randf()
		var spread=growth.randf()
		ridge+=half*(scar-.5)*1.12
		lo+=half*(.5-season)*.86
		var room=_room(high,keep,wire)
		var fit=clampf(room/3.25,0.,1.)
		if fit<1.:
			half*=fit
			ridge=shoulder.lerp(ridge,fit)
			lo=toe.lerp(shoulder,.22).lerp(lo,fit)
			curl=toe.lerp(curl,fit)
		var foot:Vector3=t.bottom[a-2*n] if a>2*n else toe
		foot.y=toe.y
		if fit>.2:_flute(m,far,high,shoulder,ridge,lo,curl,foot,half,tone,outward,scar)
		var next:Vector3=t.top[b]
		var end:Vector3=t.bottom[b]
		var tangent=((next-high)*Vector3(1,0,1)).normalized()
		var normal=U.cross(tangent)
		if normal.dot(outward)<0.:normal=-normal
		var safe=_room(high.lerp(next,.5),keep,wire)
		if detail>=1 and safe>.48:
			var scarred=k==t.idx%n or (detail>=2 and k==posmod(t.idx+5,n))
			_bark(m,high,next,low,end,tangent,normal,tone,season,scar,scarred and safe>1.3)
		# A single continuous cut through each knee, including the elbow.
		# The toe is below water and the heel buried in the fluted ridge.
		if k%2==0 and fit>.41:
			var s=shoulder.lerp(toe,.53)-outward*.52
			var tip=curl+side*.57*fit
			var knob=s.lerp(tip,.73)+outward*.86*fit+U*.73
			_bend(m,s,knob,tip,.77*fit,.48*fit,.28*fit,tone,true)
			far.pole(s,tip,.73*fit,.26*fit,tone,4,false)
		# New colonies sprout from the actual centre seam of the buttress.
		# Prefer small nests beside a path and leave tighter shoulders bare.
		var node=lo.lerp(ridge,.05+season*.29)
		if room>3.32:
			if spread<.48 or k==posmod(t.idx+3,n):
				_nest(m,node,outward,side,minf(2.46,width*.47)*(.81+.27*scar),season)
			elif spread>.68:
				_shelf(m,node,outward,.76+.23*season,scar,true)
				_shelf(m,node.lerp(ridge,.051),outward.rotated(U,.48),.44+.23*scar,season)
			elif detail>0:
				_climber(m,lo,ridge,outward,side,scar)
		elif detail>=1 and room>1.95:
			_nest(m,node,outward,side,.62+.44*season,scar)
		if k%3==0:
			var bracket=high.lerp(low,rng.randf_range(.19,.53))
			var p=bracket.lerp(next.lerp(end,.39),.22)
			var count=rng.randi_range(2,4)
			for j in count:
				var rad_=rng.randf_range(.41,1.05)
				var u=.31+.16*(j%2)+.13*season-.029*j
				var q=high.lerp(next,u)
				q.y=clampf(p.y,low.lerp(end,u).y+.18,q.y-.22-.41*(count-1))+.41*j
				if safe>2.1 or q.y>clearance+.61:_shelf(m,q,normal,rad_,fposmod(.30*j+spread,1.))
	# Lower asymmetric branch fans punctuate the silhouette. Avoid
	# approach and landing routes, including the optional overhead cable.
	var offset=rng.randf_range(0.,TAU)
	for i in range(3):
		var y=water+depth*(.43+.147*i)+rng.randf_range(-1.39,1.82)
		if y<clearance+1.39 or y>top.y-2.51:continue
		var dir=_axis(offset+2.4*i)
		var side=dir.cross(U)
		var stem=Vector3(top.x,y,top.z)+dir*width*.34
		var crook=stem+dir*width*.87+U*1.41
		var bent=crook+dir*width*.78+side*width*.55+U*1.98
		var r=width*rng.randf_range(.54,.89)
		_bend(m,stem,crook,bent,width*.183,width*.121,width*.06,BARK,false)
		far.pole(stem,bent,width*.16,width*.064,BARK,4,false)
		_bough(m,far,bent,r,thicket,dir)
		_vine(m,bent-dir*r*.64,side,leaf,minf(10.16,bent.y-clearance))

	for i in root_count:
		var a=offset+TAU*i/root_count+rng.randf_range(-.29,.26)
		var dir=_axis(a)
		var side=dir.cross(U)
		var reach=width*rng.randf_range(1.46,2.35)*crowd
		var thick=minf(width*.23,1.43)*rng.randf_range(.73,1.19)
		var stem=top+dir*width*.31-U*minf(.31*depth,6.2)*rng.randf_range(.38,1.21)
		var elbow=stem+dir*width*.79+U*minf(.27*depth,5.9)*rng.randf_range(.51,1.23)
		var crown=top+dir*reach+U*width*rng.randf_range(.07,1.4)
		var fork=elbow+side*width*.81+U*width*.62
		var size=width*rng.randf_range(.69,1.26)
		if stem.y<clearance-1.6 and clearance<top.y+1.:stem.y=clearance-1.6
		if clearance<top.y+1.:
			crown.y=maxf(crown.y,clearance+size*.64)
			fork.y=maxf(fork.y,clearance+size*.43)
			elbow.y=maxf(elbow.y,clearance)
		else:
			# Restrict low canopies to the trunk immediately over a pass.
			crown=crown.lerp(top,.39)+U*width*.61
			size*=.71
		var shade=BARK.lerp(MOSS,rng.randf_range(.02,.38))
		_bend(m,stem,elbow,crown,thick,thick*.66,thick*.15,shade,false)
		m.pole(elbow,fork,thick*.48,thick*.07,shade,4,false,.78)
		far.pole(stem,crown,thick*.88,thick*.14,shade,4,false,.7)
		var wash=thicket.lerp(leaf,rng.randf()*.69)
		_bough(m,far,crown,size,wash,dir)
		_spray(m,fork,side*size,dir*.74*size,.41*size,_shade(wash,.94),growth.randf())
		if i%2==0 and fork.y>clearance+1.44:_vine(m,fork,side,leaf,minf(9.21,fork.y-clearance))
		if i%3!=1 and crown.y>clearance+1.44:_vine(m,crown+dir*size*.56,-side,leaf,minf(10.4,crown.y-clearance))
	var heart=top+U*width*.72
	m.pole(top-U*.32,heart,width*.39,width*.16,BARK,5,false)
	far.pole(top-U*.32,heart,width*.39,width*.16,BARK,3,false)
	_bough(m,far,heart,width*1.27,thicket,_axis(offset))
	_bough(m,far,heart+U*width*.61+_axis(offset+2.)*.66*width,width*.93,leaf,_axis(offset+2.))
	_tangle(m,far,bay,t,top,width,clearance,leaf)

func _tangle(m,far,bay,t,p:Vector3,width:float,min_y:float,leaf:Color):
	if not bay.has("trunks") or links.get(t.idx,0)>=2:return
	var landing=null
	var best=INF
	for id in bay.trunks:
		var q=bay.islands[id]
		if q.tor<=t.idx or links.get(q.tor,0)>=2:continue
		var span=q.p.distance_to(p)
		if span>43. or span<8.:continue
		if minf(p.y,q.p.y)<min_y+1.53:continue
		var score=span+.63*absf(q.p.y-p.y)
		if score<best:
			landing=q
			best=score
	if landing==null:return
	var q:Vector3=landing.p
	var side=(q-p).cross(U).normalized()
	var a=p-U*minf(p.y-min_y,rng.randf_range(3.,9.6))
	var b=q-U*minf(q.y-min_y,rng.randf_range(3.4,8.9))
	# Cross only above the jumping arc of the islands below the branch.
	var floor_y=min_y
	for pad in bay.islands:
		if pad.role==2:continue
		var nearest=Geometry2D.get_closest_point_to_segment(Vector2(pad.p.x,pad.p.z),Vector2(a.x,a.z),Vector2(b.x,b.z))
		if nearest.distance_to(Vector2(pad.p.x,pad.p.z))<maxf(pad.rx,pad.rz)+5.8:
			floor_y=maxf(floor_y,pad.p.y+6.6)
	if floor_y>minf(p.y,q.y)-1.23:return
	a.y=maxf(a.y,floor_y)
	b.y=maxf(b.y,floor_y)
	links[t.idx]=links.get(t.idx,0)+1
	links[landing.tor]=links.get(landing.tor,0)+1
	var swing=rng.randf_range(-3.6,3.6)
	var radius=minf(1.41,width*.221)
	var ease=rng.randf_range(-1.7,4.)
	var prev=a
	var vine=a
	var last_radius=radius
	for k in range(1,8):
		var f=k/7.
		var lift=sin(PI*f)
		var curve=side*(swing*lift+sin(f*TAU)*1.62)
		var tip=a.lerp(b,f)+curve+U*lift*(ease+.97*cos(.7+k*1.8))
		tip.y=maxf(tip.y,floor_y)
		var h=radius*(1.-.69*lift)
		m.pole(prev,tip,last_radius,h,BARK,5,false)
		var ribbon=tip+(U*cos(1.83*k)+side*sin(1.83*k))*(h*.97)
		if detail>0:m.pole(vine,ribbon,.16,.11,MOSS,4,false)
		far.pole(prev,tip,last_radius,h,BARK,3,false)
		if k in [2,4,5]:
			var spread=side*(1.4 if k%2==0 else -1.3)+U*1.06
			var joint=m.vertices.size()
			m.pole(tip,tip+spread,.31,.08,BARK,4,false)
			_spray(m,tip+spread,side*1.91,side.cross(U)*1.42,.87,_shade(leaf,.89),growth.randf())
			if tip.y>floor_y+1.8:_vine(m,tip,side,leaf,minf(tip.y-floor_y,8.7),m.vertices[joint])
		prev=tip
		vine=ribbon
		last_radius=h

# Follow the old fluting exactly along the top, shoulder, knee and curl.
# The narrow buttress at crown height broadens and darkens at the water.
func _flute(m,far,high:Vector3,shoulder:Vector3,ridge:Vector3,lo:Vector3,curl:Vector3,foot:Vector3,half:Vector3,tone:Color,out:Vector3,age:float):
	var face=tone.lerp(Color("996441"),.21+.28*age)
	var hollow=Color("35272b").lerp(TEAL,.29*age)
	var amber=face.lerp(Color("c28d54"),.14)
	var moss=Color("7b8946").lerp(Color("305343"),age)
	var slick=Color("2a4641").lerp(TEAL,.66*age)
	var bark=face.lerp(moss,.12+.51*age)
	var front=shoulder-half*(.90+.36*age)-out*.19
	var back=shoulder+half*(1.1-.37*age)-out*.16
	var base=foot.lerp(shoulder,.22)
	var left=base-half*1.46
	var right=base+half*1.26
	var a=foot-half*1.55
	var b=foot+half*1.63
	m.wash(high,ridge,front,tone,face,hollow)
	m.wash(high,back,ridge,amber,tone,amber)
	m.wash(ridge,lo,front,face,bark,hollow)
	m.wash(front,lo,left,hollow,bark,hollow)
	m.wash(ridge,back,lo,amber,tone,moss)
	m.wash(back,right,lo,tone,hollow,bark)
	m.wash(lo,curl,left,bark,slick,hollow)
	m.wash(lo,right,curl,moss,hollow,slick)
	m.wash(left,curl,a,hollow,slick,TEAL)
	m.wash(right,b,curl,hollow,TEAL,slick)
	far.wash(high,ridge,a,face,face,slick)
	far.wash(ridge,curl,a,face,slick,hollow)
	far.wash(ridge,b,curl,amber,slick,slick)
	if detail>=2 and age>.19:
		# One splinter catches light along the changing direction of the
		# wood fibres. It is a ridge on the board, never a floating decal.
		var start=high.lerp(ridge,.33+.48*age)
		var finish=ridge.lerp(lo,.44+.46*age)
		var edge=ridge.lerp(back,.19+.23*age)
		var seam=amber.lerp(moss,age*.47)
		m.wash(start,edge,ridge,face,face,seam)
		m.wash(ridge,edge,finish,seam,face,bark)
		var pit=front.lerp(lo,.57)+out*.103
		var stem=front.lerp(ridge,.25)
		var tail=lo.lerp(left,.48)
		var lean=pit+half*.26-out*.093
		m.wash(stem,lean,pit,hollow,hollow,bark)
		m.wash(lean,tail,pit,hollow,hollow,face)
		m.wash(stem,pit,tail,face,amber,hollow)
		var tear=lo.lerp(right,.38)
		var heel=lo.lerp(curl,.61)
		var bead=lo+out*.061+half*.14
		m.wash(tear,lo,bead,hollow,moss,face)
		m.wash(heel,bead,lo,slick,hollow,bark)

# The lips sit on the true planar outer strip, with one or two narrow
# channels of different lengths. Knots remain embedded below the cut bark.
func _bark(m,p:Vector3,q:Vector3,a:Vector3,b:Vector3,side:Vector3,out:Vector3,tone:Color,phase:float,age:float,knot:bool):
	var width=minf(.52,absf((q-p).dot(side))*.16)
	var line=.34+.26*phase
	var head=p.lerp(q,line)
	var sole=a.lerp(b,.74-.29*phase)
	var brow=head.lerp(sole,.07+.19*age)-out*.03
	var foot=sole-out*.035
	var lip=brow.lerp(foot,.31+.29*phase)+out*.14+side*(age-.5)*width
	var l=lip-side*width-out*.17
	var r=lip+side*width*.69-out*.16
	var groove=Color("35262c").lerp(tone,.28)
	var warm=tone.lerp(Color("b88650"),.37+.26*age)
	m.wash(brow,l,lip,tone,groove,warm)
	m.wash(l,foot,lip,groove,groove,tone)
	m.wash(brow,lip,r,tone,warm,groove)
	m.wash(lip,foot,r,groove,tone,tone)
	if detail>=2:
		var edge=lip.lerp(l,.28)
		var chip=brow.lerp(lip,.33)+out*.036
		var end=lip.lerp(foot,.73)+out*.04
		var shine=warm.lerp(Color("d29c59"),.26)
		m.wash(chip,lip,edge,tone,shine,groove)
		m.wash(end,edge,lip,groove,tone,warm)
		if phase>.61 or detail>=3:
			var seed=p.lerp(q,.78).lerp(a.lerp(b,.76),.21*age)
			var tip=seed.lerp(b.lerp(a,.24),.55+.31*phase)
			var mark=seed.lerp(tip,.28)+out*.07
			m.wash(seed,tip,mark,groove,warm,groove)
			m.wash(seed,mark,mark+side*.34*width-out*.092,tone,groove,warm)
	if not knot:return
	# A healed branch scar is tucked into the facet; the lower lip is
	# exposed amber wood while the hollow and curled north edge stay dark.
	var radius=minf(.47,width)
	var offset=.32 if phase>.51 else .68
	var center=p.lerp(q,offset).lerp(a.lerp(b,offset),.39+.28*age)+out*.036
	var up=U*minf(radius*1.57,(head.y-sole.y)*.17)+side*(.13-.26*age)
	var axis=side*radius
	var prev=axis
	var heart=Color("2b1d21")
	var amber=warm.lerp(Color("d1a264"),.38)
	var cap=center+out*.17
	for i in range(1,9):
		var angle=TAU*i/8.
		var point=axis*cos(angle)*(1.-.31*sin(angle))+up*sin(angle)
		var light=amber.lerp(groove,.5+.48*sin(angle))
		var e0=cap+prev
		var e1=cap+point
		m.wash(center,e0,e1,heart,tone,groove)
		m.band(e0,e1,center+point*1.72-out*.15,center+prev*1.72-out*.15,light,tone)
		prev=point
	if detail<2:return
	var crack=cap+up
	m.wash(crack-axis*.34,crack,center+up*2.6-out*.09,tone,heart,groove)
	m.wash(crack+axis*.24,crack,center+up*2.6-out*.09,amber,heart,tone)
	var sprout=cap-up
	for j in 4:
		var t=phase*TAU+j*2.2
		var tip=sprout+(side*.93*cos(t)+out*.75+U*(sin(t)-.56))*radius
		var elbow=sprout.lerp(tip,.62)+(out+U)*radius*.31
		_blade(m,sprout,tip,elbow,(side*.31-out*.23*cos(t))*radius,MOSS.lerp(amber,j*.13))

# A continuous elbow ring removes the open end of each of the previously
# overlapping sticks. All three centres and all end radii are unchanged.
func _bend(m,a:Vector3,b:Vector3,c:Vector3,ra:float,rb:float,rc:float,tone:Color,knee:bool):
	var enter=(b-a).normalized()
	var leave=(c-b).normalized()
	var across=enter.cross(leave)
	if across.length_squared()<.00001:
		across=enter.cross(U if absf(enter.y)<.8 else Vector3.RIGHT)
	across=across.normalized()
	var va=across.cross(enter)
	var vc=across.cross(leave)
	var vb=(va+vc).normalized()
	var p=a+across*ra
	var q=b+across*rb
	var r=c+across*rc
	var tint=tone.lerp(Color("ab804b"),.26)
	var end=tint.lerp(TEAL,.82) if knee else tone
	var sides=4 if detail==0 else 5
	for i in range(1,sides+1):
		var angle=TAU*i/sides
		var x=across*cos(angle)
		var y=sin(angle)
		var p1=a+(x+va*y)*ra
		var q1=b+(x+vb*y)*rb
		var r1=c+(x+vc*y)*rc
		var dir=(q+q1-2.*b).normalized()
		var lum=.94+.3*dir.dot(Vector3(.69,.68,.25))
		var lit=_shade(tint,lum)
		m.band(p,p1,q1,q,_shade(tone,.81*lum),lit)
		m.band(q,q1,r1,r,lit,_shade(end,lum))
		p=p1
		q=q1
		r=r1

# Shells grow out of a vertical crease. A sloping scalloped edge and pale
# gills keep them unlike the broad red tops of real landing mushrooms.
func _shelf(m,p:Vector3,d:Vector3,r:float,age:float,fluted:bool=false):
	var side=d.cross(U)
	var crown=p+(U*.28-d*.12)*r
	var base=p-(U*.21+d*.09)*r
	var skin=Color("a45337").lerp(Color("d69355"),age)
	var rim=skin.lerp(Color("f1d991"),.71)
	var gill=skin.lerp(Color("552f39"),.59)
	var step=3 if detail==0 else (6 if fluted and detail>1 else 4)
	var prev=p
	var lip=p
	for j in range(step+1):
		var a=PI*j/step
		var curl=sin(a)
		var tip=p+(d*(curl*(.62+.15*age)-.06)-side*cos(a)*.76)*r
		tip+=U*(.16-.28*curl+.14*age*cos(a)+.057*sin(a*3.7))*r
		var under=tip-U*r*(.08+curl*.07)
		if j:
			if fluted and detail>1:
				var u0=crown.lerp(prev,.69)+U*r*.064
				var u1=crown.lerp(tip,.69)+U*r*.064
				m.wash(crown,u0,u1,gill,skin,skin)
				m.band(u0,u1,tip,prev,gill,skin)
			else:m.wash(crown,prev,tip,gill,skin,rim)
			if detail==0:m.wash(base,tip,prev,gill,rim,skin)
			else:
				m.band(prev,tip,under,lip,rim,skin)
				m.wash(base,under,lip,gill,rim,skin)
		prev=tip
		lip=under

# Bent blade with a raised, sunlit midrib. The two overlapping halves are
# one continuous surface and both share the branch vertex.
func _blade(m,base:Vector3,tip:Vector3,knee:Vector3,wing:Vector3,col:Color):
	var fold=knee.lerp(base.lerp(tip,.46),.56)
	var left=fold-wing
	var right=fold+wing*.76+(tip-base)*.13
	var vein=col.lerp(Color("ccda7e"),.27)
	var back=col.lerp(TEAL,.46)
	if detail>0:
		m.wash(base,left,knee,TEAL,back,col)
		m.wash(left,tip,knee,back,col,col)
		m.wash(base,knee,right,TEAL,vein,col)
		m.wash(right,knee,tip,col,vein,back)
	else:
		m.wash(base,left,tip,TEAL,back,col)
		m.wash(base,tip,right,TEAL,vein,col)

# The broadest fern blades unfurl in two bends. The older section
# twists, grows paler along the keel and rolls under at the very tip.
func _frond(m,p:Vector3,knee:Vector3,tip:Vector3,wing:Vector3,col:Color):
	var curl=knee-p.lerp(tip,.5)
	var a=p.lerp(knee,.74)
	var b=knee.lerp(tip,.43)
	var l=a-wing*.74-curl*.11
	var r=a+wing*.67-curl*.14
	var u=b-wing-curl*.19
	var v=b+wing*.72-curl*.13
	var deep=col.lerp(TEAL,.52)
	var vein=col.lerp(Color("d7d781"),.33)
	m.wash(p,l,a,TEAL,deep,col)
	m.wash(p,a,r,TEAL,vein,col)
	m.wash(l,u,a,deep,col,col)
	m.wash(a,u,b,col,deep,vein)
	m.wash(a,b,r,vein,vein,col)
	m.wash(r,b,v,col,vein,deep)
	m.wash(b,u,tip,col,deep,col)
	m.wash(b,tip,v,vein,col,deep)

func _nest(m,p:Vector3,out:Vector3,side:Vector3,r:float,age:float):
	var blade=Color("559857").lerp(Color("a6b95c"),age)
	var phase=age*6.2
	var spread=r*(.68+.14*age)
	var origin=p-out*.041
	var stalk=origin+(U*.18+out*.068+side*(age-.5)*.24)*r
	m.wash(origin-side*.11*r,stalk,origin,TEAL,blade,MOSS)
	m.wash(origin,stalk,origin+side*.13*r,MOSS,blade,TEAL)
	# Different ages mix in one tuft: upright curled new blades and
	# sagging, bronze lower leaves. Short blades are hidden on low.
	for j in range(4 if detail==0 else 6):
		var t=phase+j*2.4
		var stem=origin.lerp(stalk,.18+.15*j)
		var rise=.16+sin(t*1.27)*.64
		var width=side*cos(t)
		var d=out*minf(1.16/spread,.61+.24*sin(t))+width*.98
		var tip=stem+d*spread+U*rise*r
		var knee=stem+d*.58*spread+U*(rise*.56+.24)*r
		var wing=(side*(.79+.18*sin(t))-out*.63*cos(t))*(.129+.032*cos(2.1*t))*r
		var col=blade.lerp(TEAL,.36-.26*sin(t))
		if j==3:col=blade.lerp(Color("c58144"),.61)
		if detail>=2 and j!=3:_frond(m,stem,knee,tip,wing,col)
		else:_blade(m,stem,tip,knee,wing,col)
	if detail<2:return
	# A hanging pinnate frond under the older rosettes.
	var end=origin+out*minf(1.11,r*.63)+(side*(age-.5)-U*1.04)*r
	var bend=origin+out*.37*r-U*.21*r
	var web=side*.026*r
	m.band(origin-web,origin+web,bend+web,bend-web,TEAL,blade)
	m.wash(bend-web,bend+web,end,blade,blade,MOSS)
	for i in (4 if detail>=3 else 3):
		var start=bend.lerp(end,.23*i)
		var size=(1.-i*.14)*r
		for sign_ in [-1,1]:
			var tip=start+(side*sign_*.31+out*.11-U*(.32+.052*sign_))*size
			var edge=start+side*sign_*.181*size-U*.26*size
			m.wash(start,tip,edge,TEAL,blade,MOSS)
			m.wash(start,tip,start+(tip-start)*.66+U*.084*size,TEAL,blade,blade)

# Alternate sides on the moisture seam rather than scattering dots.
func _climber(m,a:Vector3,b:Vector3,out:Vector3,side:Vector3,age:float):
	var extent=minf(7.6,(b-a).length()*.81)
	var span=(b-a).normalized()*extent
	var start=a+span*.07
	var web=side*.054
	var leaf=MOSS.lerp(Color("96c867"),age*.71)
	for i in range(1,5):
		var f=float(i)*.23
		var q=a+span*f
		var direction=side*(1. if i%2 else -1.)
		var length=.61+age*.83-.12*f
		var tip=q+(direction*.81-U*.47+out*.31)*length
		var elbow=q.lerp(tip,.59)+(U+out)*length*.27
		var width=(U*.31+direction*.06-out*.17)*length
		m.band(start-web,start+web,q+web,q-web,TEAL,MOSS)
		_blade(m,q,tip,elbow,width,leaf)
		start=q

# Two displaced ridges, on both the top and underside. The crown is built
# lengthwise around the branch rather than converging at a single apex.
func _spray(m,p:Vector3,x:Vector3,z:Vector3,h:float,c:Color,age:float,bevel:bool=false):
	var y=U*h
	var stem=p-x*.96+z*.13-y*.12
	var a=p-x*(.55+.21*age)+z*.72-y*.36
	var b=p+x*(.15+.18*age)+z*.94-y*(.16+age*.23)
	var nose=p+x*.96+z*.32-y*.26
	var d=p+x*(.74+.18*age)-z*.59-y*.17
	var e=p+x*.02-z*(.91+.11*age)-y*.48
	var f=p-x*.74-z*.54-y*.11
	var u=p-x*.39+z*(.1+.21*age)+y*.66
	var v=p+x*.45-z*.12+y*(.79-.28*age)
	var r=p-x*.36-z*.19-y*.86
	var s=p+x*.52+z*.23-y*.61
	var green=c.lerp(Color("a0bf55"),.21+.16*age)
	var high=green.lerp(Color("dece74"),.22)
	var shade=c.lerp(Color("17473c"),.49)
	var hollow=shade.lerp(Color("1a3540"),.59)
	var under=c.lerp(shade,.58)
	if bevel:
		# Sun-bleached shoulders and a flatter broken skylight on the
		# older branches. The younger clumps lean to fill the gaps.
		var l=p-x*.65+z*.18+y*(.34+.25*age)
		var m0=p+x*.08+z*.68+y*.51
		var n=p+x*.67+z*.08+y*(.53-.13*age)
		var j=p+x*.21-z*.61+y*.41
		var k=p-x*.43-z*.48+y*.62
		m.wash(stem,a,l,shade,under,green)
		m.wash(a,m0,l,under,high,green)
		m.wash(a,b,m0,under,c,green)
		m.wash(b,nose,n,c,under,green)
		m.wash(b,n,m0,c,green,high)
		m.wash(nose,d,n,c,shade,green)
		m.wash(d,j,n,under,c,green)
		m.wash(d,e,j,shade,c,c)
		m.wash(e,k,j,c,green,c)
		m.wash(e,f,k,under,c,green)
		m.wash(f,stem,l,c,shade,green)
		m.wash(f,l,k,c,green,high)
		m.wash(l,m0,k,green,high,high)
		m.wash(k,m0,j,high,high,green)
		m.wash(m0,n,j,high,green,green)
	else:
		m.wash(stem,a,u,shade,under,green)
		m.wash(a,b,u,under,c,high)
		m.wash(b,v,u,c,green,high)
		m.wash(b,nose,v,under,c,green)
		m.wash(nose,d,v,c,under,green)
		m.wash(d,e,v,shade,under,c)
		m.wash(e,u,v,under,c,green)
		m.wash(e,f,u,shade,c,green)
		m.wash(f,stem,u,c,shade,c)
	m.wash(a,stem,r,under,shade,hollow)
	m.wash(b,a,r,c,shade,hollow)
	m.wash(b,r,s,c,hollow,shade)
	m.wash(nose,b,s,under,c,shade)
	m.wash(d,nose,s,shade,c,shade)
	m.wash(e,d,s,under,shade,hollow)
	m.wash(e,s,r,shade,hollow,hollow)
	m.wash(f,e,r,c,shade,hollow)
	m.wash(stem,f,r,shade,under,hollow)

func _bough(m,far,p:Vector3,r:float,c:Color,d:Vector3):
	var age=growth.randf()
	var angle=growth.randf_range(-.25,.25)
	var x=d.rotated(U,angle)
	var z=x.cross(U)
	var tint=c.lerp(Color("b3c657"),.18+.12*age)
	var offset=z*(.41-.82*age)
	_spray(m,p,x*r,z*.84*r,.56*r,c,age,detail>0)
	var bud=p+(x*.48+offset+U*.24)*r
	_spray(m,bud,(x*.66+offset*.39)*r,z*.55*r,.4*r,tint,1.-age,detail>=2)
	_spray(far,p+(x*.15+offset*.43+U*.075)*r,x*r*1.17,z*.89*r,.68*r,c,age)
	# Each draping cluster turns towards the light, then folds back
	# towards the crown. Lower edges stay inside the former .61 r skirt.
	_lappet(m,p,r,c,x.rotated(U,-.81+age*2.7),age)
	if detail>0:_lappet(m,p,r,c,-x.rotated(U,.71-age*1.69),1.-age)
	if detail>=2:_lappet(m,bud,r*.68,tint,x.rotated(U,.31-.66*age),age)

func _lappet(m,p:Vector3,r:float,c:Color,dir:Vector3,age:float):
	var d=dir*r
	var z=dir.cross(U)*r
	var y=U*r
	var green=c.lerp(Color("b6c967"),.39)
	var deep=c.lerp(Color("1e5440"),.64)
	var base=p+d*.42+y*.06
	var count=3 if detail>=2 else 2
	for j in count:
		var f=j-.5*(count-1)
		var tip=p+d*(.93+.08*age)+z*(.32*f+.1*age)-y*(.57-absf(f)*.17)
		var fold=p+d*(1.04-.17*absf(f))+z*(.34*f)-y*(.16*age+.07)
		var left=fold-z*.17-y*.16-d*.12
		var right=fold+z*.14-y*.11-d*.11
		m.wash(base,left,fold,c,deep,green)
		m.wash(base,fold,right,c,green,c)
		m.wash(left,tip,fold,deep,deep,c)
		m.wash(fold,tip,right,green,deep,c)

func _vine(m,p:Vector3,axis:Vector3,col:Color,length:float,hook:Vector3=Vector3.INF):
	var phase=growth.randf_range(0.,TAU)
	var arch=growth.randf_range(.23,.65)
	var prev=p
	var edge=axis*.101
	var sway=axis.cross(U)
	# Joint cylinders are open-ended. Weld this shoot to an actual
	# vertex on the side branch, across the open ring at the elbow.
	if hook.is_finite():m.wash(p-edge,p+edge,hook,TEAL,MOSS,TEAL)
	var count=4 if detail==0 else 6
	var leaf_size=minf(1.63,length*.29)
	for k in range(1,count+1):
		var f=float(k)/count
		var drift=axis*(arch*sin(PI*f)+.19*sin(f*TAU+phase)*f)
		drift+=sway*(cos(f*4.3+phase)-cos(phase))*.23
		var q=p-U*(f*length)+drift
		var next=(axis+sway*sin(phase+f*4.))*(.108-.052*f)
		m.band(prev-edge,prev+edge,q+next,q-next,TEAL,MOSS)
		var root=(prev+edge).lerp(q+next,.12+.31*absf(sin(phase+k*1.7)))
		var axis2=axis.rotated(U,phase+k*2.34)
		var reach=leaf_size*(.75+.26*sin(phase+4.*f))*(1.-f*.14)
		var tip=root+(axis2*.9-U*.83)*reach
		tip.y=maxf(tip.y,p.y-length)
		var knee=root.lerp(tip,.44)+(U+axis2)*.16*reach
		var wing=axis2.cross(U)*reach*.37
		var base=col.lerp(MOSS,.11+.37*f)
		_blade(m,root,tip,knee,wing,base)
		prev=q
		edge=next

func ribs(m,far,t,water:float,zone:int,tag:String):
	# Vertical parting and mineral smears follow the actual side triangles,
	# with muted rust and chalk near the foot of each detached column.
	rng.seed=1597*t.idx+837
	var n=t.edge.size()
	var bulk=tag=="bulk"
	var warm=zone==9
	var rock=Color("423332") if warm else Color("485464")
	var oxide=Color("9c4d31") if warm else Color("8b8e7d")
	var dark=Color("281e26") if warm else Color("2d3643")
	var base=Color("793325") if warm else Color("a9bac8")
	for k in n:
		var a=t.edge[k]
		var b=t.edge[(k+1)%n]
		if not bulk:
			a-=n
			b-=n
		var p:Vector3=t.top[a] if bulk else t.bottom[a+n]
		var next:Vector3=t.top[b] if bulk else t.bottom[b+n]
		var q:Vector3=t.bottom[a]
		if not bulk and q.y>water-.35 and a>n:q=t.bottom[a-n]
		if p.y-q.y<1.5:continue
		var side=((next-p)*Vector3(1,0,1)).normalized()
		var out=U.cross(side)
		if out.dot(p-t.center)<0.:out=-out
		var reach=clampf(p.distance_to(next)*.14,.11,.69)
		var tip=p.lerp(q,rng.randf_range(.07,.32))
		var sole=p.lerp(q,rng.randf_range(.71,1.))
		var edge=tip.lerp(sole,rng.randf_range(.26,.79))+out*reach*.31
		var strip=rock.lerp(oxide,rng.randf_range(.22,.64))
		var low=strip.lerp(base,1.-smoothstep(water,water+8.,sole.y))
		m.wash(tip,edge-side*reach*.73,sole,rock,strip,low)
		m.wash(tip,sole,edge+side*reach*.4,dark,low,rock)
		if k%3==0:far.wash(tip,edge-side*reach*.73,sole,rock,strip,low)
		if bulk and k%2==0:
			# Fractured ribs occur at separate heights. A few wide facets
			# replace the visually uniform extrusion on the side faces.
			var stone=strip.lerp(dark,.39)
			var apex=p.lerp(q,rng.randf_range(.03,.36))
			var toe=t.bottom[t.edge[k]-n]
			var knuckle=apex.lerp(toe,.51)+out*reach*1.67
			var skirt=side*reach*1.61
			m.wash(apex,knuckle,apex+skirt,strip,stone,rock)
			m.wash(apex+skirt,knuckle,toe,rock,stone,low)
			m.wash(apex,apex-skirt,knuckle,dark,rock,dark)
			m.wash(apex-skirt,toe,knuckle,rock,low,dark)
			far.wash(apex,knuckle,toe,strip,stone,low)
			if k%4==0:
				var p2=p.lerp(next,.49)
				var size=Vector3(1.,.69,1.)*reach*1.47
				m.stone(p2-out*.17-U*size.y,size,strip,5)
		if warm and k%4==0:
			var ember=Color("e07034")
			var elbow=tip.lerp(sole,.73)+out*.025
			var center=edge+out*.027
			m.wash(center,elbow,elbow-side*.074,oxide,ember,ember)
			m.wash(elbow-side*.074,elbow,sole+out*.03,ember,ember,oxide)
