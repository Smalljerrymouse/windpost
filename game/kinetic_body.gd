extends RefCounted
## One physical throw. No inventory, triggers, route mutations or random draws.
## The preview and the live object use identical 120 Hz steps and release time.
const Field=preload("res://kinetic_field.gd")
const RAD=Field.RAD
const HEIGHT=Field.HEIGHT
const UP=Vector3.UP
const XZ=Vector3(1.,0.,1.)
const STEP=1./120.
const SPEED_LIMIT=32.
const REACH=42.
const SURFACES=["air","rock","ice","sand","grass","wet","bridge","pad","tree","wall","roof","water","lava"]
const FLOOR=["rock","ice","sand","grass","wet","bridge","pad"]
const SINK=[2,6,9,11,12,18,20,21,23,24,25,27,31,32,35,44,49,50,53,54,58,59,61,62]
const ROUND=[1,5,8,13,17,19,28,29,33,34,36,37,38,40,42,43,47,48]
const SOFT=[0,3,6,7,14,18,20,26,30,31,32,35,39,41,46,49,50,51,52,53,54,55,56,57]
var point:=Vector3.ZERO
var velocity:=Vector3.ZERO
var spin:=0.
var age:=0.
var item:=0
var grounded:=false
var resting:=false
var wet:=false
var lava:=false
var lost:=false
var hits:=0
var normal:=UP
var impact:=0.
var contact:=Vector3.ZERO
var surface:="air"
var floating:=false
var submerged:=false
var _field=Field.new()
var _origin:=Vector3.ZERO
var _code:=0
var _stage:=0
var _seed:=0
var _born:=0.
var _pending:=0.
var _air:=0.
var _nap:=0
var _rub:=0
var _seam:=Vector3.ZERO
var _still:=0.
var _near:=Vector3.ZERO
var _forest:=-1
var _support:=""
var _slope:=UP
var _wind:=0.
var _drag:=0.
var _bounce:=0.
var _retained:=0.
var _dense:=false

func _profile(id:int):
	item=id
	_wind=.26 if id in [17,27,31,44,50,52,54,57] else 1.38
	_dense=id in SINK
	# Rolling resistance, normal restitution and tangential retention.
	if id==0:
		_wind=2.28
		_drag=.83
		_bounce=.035
		_retained=.28
	elif id==22:
		_wind=2.01
		_drag=.66
		_bounce=.08
		_retained=.38
	elif id in ROUND:
		_drag=.29 if id in [17,28,34,38,42,43] else .45
		_bounce=.77 if id==8 else (.42 if id in [17,28,38,42] else .28)
		_retained=.70 if id in [17,34,38,42,43] else .59
	elif id in SOFT:
		_drag=.89 if id in [18,20,31,50,52,56,57] else .65
		_bounce=.105
		_retained=.31
	else:
		_drag=.53
		_bounce=.34 if id==27 else .21
		_retained=.55

func launch(j,item_id:int,origin:Vector3,initial:Vector3):
	var r=j.r
	lost=true
	if r==null or r.stage<0 or item_id<0 or item_id>=r.ITEMS.size():return
	if not Field.inside(r,origin) or not initial.is_finite() or not is_finite(initial.length_squared()) or not is_finite(j.clock):return
	if not Field.clear(r,origin):return
	_profile(item_id)
	_code=r.code
	_stage=r.stage
	_seed=r.terrain_seed
	_origin=origin
	_born=j.clock
	_pending=0.
	_air=0.
	_nap=0
	_rub=0
	_seam=origin
	_still=0.
	_near=origin
	_forest=r.forest.size()
	_support=""
	_slope=UP
	point=origin
	velocity=initial.limit_length(SPEED_LIMIT)
	age=0.
	spin=0.
	grounded=false
	resting=false
	wet=false
	lava=false
	lost=false
	hits=0
	normal=UP
	impact=0.
	contact=point
	surface="air"
	floating=false
	submerged=false

static func preview(j,item_id:int,origin:Vector3,initial:Vector3)->PackedVector3Array:
	var result=PackedVector3Array()
	if initial.is_zero_approx():return result
	var body=new()
	body.launch(j,item_id,origin,initial)
	for i in 8:
		body.tick(j,9.*STEP)
		if body.hits>0 or body.lost:break
		result.append(body.point)
	return result

func kick(impulse:Vector3):
	if lost or not impulse.is_finite() or not is_finite(impulse.length_squared()) or impulse.is_zero_approx():return
	velocity=(velocity+impulse.limit_length(SPEED_LIMIT)).limit_length(SPEED_LIMIT)
	resting=false
	_nap=0
	_rub=0
	_seam=point
	_still=0.
	_near=point
	if grounded:
		if velocity.dot(_slope)>.09:_detach()
		else:velocity=velocity.slide(_slope)

func _detach():
	grounded=false
	resting=false
	_support=""
	_air=0.
	_rub=0
	_still=0.

func _hit(n:Vector3,kind:String,speed:float):
	normal=n
	surface=kind
	impact=maxf(0.,speed)
	contact=point
	hits+=1

func _friction()->float:
	if wet:return _drag*1.25
	match _support:
		"ice":return _drag*.195
		"sand":return _drag*1.88
		"grass":return _drag*1.42
		"wet":return _drag*.61
		"pad":return _drag*2.06
		"bridge":return _drag*1.13
	return _drag

# A dry item in a receding puddle can settle. A rising tide can lift it
# again without a fresh kick. The cloud ocean has no supporting surface.
# A low throw can skip on the open sea. The tangential speed lost to
# each touch bounds the series, including over a save/reload. Drops, deep
# splashes and motion inside the water always use the usual buoyancy.
func _skim(r,depth:float)->bool:
	if grounded or _field.liquid!=1 or depth>.085 or _air<.056 or item not in [7,8,38,52,55]:return false
	var side=Vector2(velocity.x,velocity.z).length()
	if side<8.1 or velocity.y>=-.59 or -velocity.y>side*.74:return false
	var top=Vector3(point.x,_field.level+RAD+.008,point.z)
	if not Field.clear(r,top):return false
	point=top
	_hit(UP,"water",-velocity.y)
	var carry=.74 if item==8 else (.65 if item==38 else .69)
	velocity=Vector3(velocity.x*carry,minf(4.25,-velocity.y*(.56 if item==8 else .39)),velocity.z*carry)
	_air=0.
	return true

func _water(r,t:float):
	_field.water(r,point,t)
	if _field.liquid==10:
		if point.y<_field.level:lost=true
		wet=false
		lava=false
		submerged=false
		floating=false
		return
	var depth:float=_field.level+RAD-point.y
	if depth<(-.012 if wet else .003):
		wet=false
		lava=false
		submerged=false
		floating=false
		return
	lava=_field.liquid==9
	if not wet:
		if _skim(r,depth):return
		_hit(UP,"lava" if lava else "water",-velocity.y)
		velocity*=Vector3(.55,.245,.55) if _field.liquid==1 else Vector3(.29,.13,.29)
	wet=true
	submerged=depth>RAD+.10
	var lift=not _dense and not lava
	if lift and grounded and depth>.19:_detach()
	floating=lift and not grounded

func _in_water(r,t:float,wind:float,h:float):
	var current:Vector3=_field.flow(r,point,t,wind)
	var slow=2.55 if _field.liquid==1 else 6.8
	velocity.x+=(current.x-velocity.x)*slow*h
	velocity.z+=(current.z-velocity.z)*slow*h
	if floating:
		var draft=.106 if item==0 else .048
		var depth:float=_field.level+draft-point.y
		velocity.y+=(clampf(depth*58.,-6.,18.)+(current.y-velocity.y)*12.)*h
	else:
		velocity.y-=((4.9 if item==27 else 3.6)+velocity.y*slow)*h

func _roll(wind:float,h:float):
	var gust=wind*(.48 if _support=="ice" else (.75 if item==0 else .12))
	var force=Vector3(gust,-18.,0.)
	var tangent=force.slide(_slope)
	var friction=_friction()*maxf(0.,-force.dot(_slope))
	# A body straddling nearly parallel facets can alternate their slope
	# without ever leaving a two-centimetre patch. Treat that as static
	# contact after half a second, not motion that needs continual ticks.
	var slow=velocity.length_squared()<.0144
	if not slow or point.distance_squared_to(_near)>.0004:
		_near=point
		_still=0.
	elif slow:_still+=h
	if slow and (tangent.length()<=friction*1.22 or _still>.50):
		_still=0.
		velocity=Vector3.ZERO
		resting=true
		_nap=0
		return
	velocity=(velocity.slide(_slope)+tangent*h).move_toward(Vector3.ZERO,friction*h)

func _fly(wind:float,h:float):
	if item==22:
		velocity+=Vector3(wind+2.3*sin(age*8.4)-velocity.x*.87,-14.2-velocity.y*2.2,1.38*cos(age*6.)-velocity.z*.87)*h
	elif item!=0:
		velocity+=Vector3(wind,-18.,0.)*h
	else:
		# A tumbling sheet sheds its forward speed and flutters broadside.
		var flutter=sin(7.8*age+_origin.x*.15)
		var ease=smoothstep(.06,.48,_air)
		velocity.x+=(wind+3.4*flutter*ease-velocity.x*1.24)*h
		velocity.z+=(2.38*cos(6.2*age)*ease-velocity.z*1.24)*h
		velocity.y+=(-12.6+2.35*flutter*ease-velocity.y*(3.83 if velocity.y<0. else 1.52))*h
	velocity.y=maxf(-28.,velocity.y)

# When two facets support the same object, gravity still works along
# their common edge. Do not apply a new bounce at every change of facet.
# A third contact in the same tiny pocket can finally arrest the slide.
func _seated(n:Vector3,speed:float)->bool:
	if not grounded or speed>1.45:return false
	var dot=n.dot(_slope)
	if dot>.88:return false
	var axis=n.cross(_slope).normalized()
	if axis.is_zero_approx():return false
	if point.distance_squared_to(_seam)>.045*.045:
		_seam=point
		_rub=0
	_rub+=1
	velocity=axis*velocity.dot(axis)
	var support=UP.slide(axis).normalized()
	var stable=_slope.y>=dot*n.y and n.y>=dot*_slope.y and support.y>.05
	var slope=sqrt(maxf(0.,1.-support.y*support.y))
	var balanced=stable and slope<=support.y*_friction()*1.22
	if (balanced and velocity.length_squared()<.018) or (_rub>=5 and velocity.length_squared()<.45) or _rub>=13:
		velocity=Vector3.ZERO
		resting=true
		_nap=0
		_rub=0
	elif stable:
		_slope=support
	return true

func _land(r,p:Vector3,n:Vector3,kind:String):
	# Stay on the incident side of a sharp discontinuity; never teleport to
	# a cliff top. A short rise is followed only on an actual supporting face.
	p.y=_field.top+HEIGHT
	if p.y>_field.roof-RAD or Field.trunk(r,p)!=null:
		_strike(r,p,n,false)
		return
	point=p
	var speed=maxf(0.,-velocity.dot(n))
	if _seated(n,speed):
		_support=kind
		if resting:_slope=n
		normal=_slope
		surface=kind
		return
	if hits>0 and _air<.045 and speed<1.15:
		# A brief separation over an uneven rolling face is sustained
		# contact, not another landing (nor another loss of tangent speed).
		velocity=velocity.slide(n)
		grounded=true
		_slope=n
		_support=kind
		normal=n
		surface=kind
		_air=0.
		floating=false
		return
	var rebound=_bounce*speed
	var carry=_retained
	match kind:
		"sand":rebound*=.42;carry*=.63
		"grass":rebound*=.74;carry*=.76
		"ice":rebound*=.88;carry=lerpf(carry,.93,.76)
		"wet":rebound*=.77;carry=lerpf(carry,.82,.42)
		"bridge":rebound*=.85
		"pad":rebound*=.21;carry*=.42
	if wet:
		rebound=0.
		carry*=.34
	if item==8:rebound=minf(6.8,rebound)
	_hit(n,kind,speed)
	velocity=velocity.slide(n)*carry
	if rebound>1.16 and n.y>.19:
		velocity+=n*rebound
		_detach()
	else:
		_support=kind
		_slope=n
		grounded=true
		_air=0.
		floating=false

func _strike(r,p:Vector3,n:Vector3,is_tree:bool):
	var speed=-velocity.dot(n)
	if speed<=0.:
		n=(point-p).normalized()
		if n.is_zero_approx():n=UP
		speed=maxf(0.,-velocity.dot(n))
	point=Field.approach(r,point,p)
	if grounded:
		# The nearest safe point can be beyond the supporting lip. Preserve
		# contact only if the actual ground still reaches the lower pole.
		_field.probe(r,point,point,_support)
		var base=Vector3(point.x,_field.top+HEIGHT,point.z)
		if absf(base.y-point.y)<=.017 and base.y<=_field.roof-RAD and Field.trunk(r,base)==null:
			point=base
		else:_detach()
	else:_field.roof=r.roof(point)
	if _seated(n,speed):return
	if speed<1.15 and hits>0 and contact.distance_squared_to(point)<.0625:
		velocity=velocity.slide(n)+n*.095
		return
	_hit(n,"tree" if is_tree else ("roof" if n.y<-.18 else "wall"),speed)
	var retain=.76 if is_tree else .86
	var outward=clampf(speed*(.12+_bounce*.57),.09,5.1)
	velocity=velocity.slide(n)*retain+n*outward
	if grounded:
		velocity=velocity.slide(_slope)
	if not grounded and n.y<-.18:velocity.y=minf(-.05,velocity.y)

# Intersect the incident segment with the supporting triangle. Following
# the whole horizontal step then snapping vertically would let a fast throw
# climb a steep wall by several tenths of a metre in one frame.
func _touchdown(r,p:Vector3,n:Vector3,kind:String,gap:float,weather:int):
	var approach=n.dot(point-p)
	# A rolling object already lies on its plane. Intersecting that
	# plane again would pin it to t=0 at a change of grade.
	if not grounded and gap<-.014 and approach>.00001:
		var fraction=clampf(-gap*n.y/approach,0.,1.)
		var at=p.lerp(point,fraction)
		_field.probe(r,at,point,_support)
		if absf(at.y-_field.top-HEIGHT)<.012:
			_land(r,at,_field.slope(r,at),_field.material(r,at,weather))
			return
		# A triangle boundary or a second layer interrupted the plane.
		# Walk back to the near side and keep the normal of the touched face.
		if _field.deck=="":
			at=Field.approach(r,point,p)
			_field.probe(r,at,point,_support)
			if absf(at.y-_field.top-HEIGHT)<.014:
				_land(r,at,_field.slope(r,at),_field.material(r,at,weather))
				return
		_field.probe(r,p,point,_support)
	if gap<-.14:
		_strike(r,p,_field.face(r,point,p,false),false)
		return
	_land(r,p,n,kind)

# The trunk collider stops at 4.5 m. A vertical drop onto that cap
# brushes down the branches. Keep the tangential progress instead of
# repeatedly rewinding to the same point on the cylinder's flat lid.
func _brush(r,p:Vector3,n:Vector3,y:float)->bool:
	var skimming=surface=="tree" and normal.y>.2 and point.y<y+.008
	p.y=y+Field.SKIN
	if not Field.clear(r,p):return false
	point=p
	var drop=maxf(0.,-velocity.y)
	if not skimming:
		var face=(n+UP*.72).normalized()
		_hit(face,"tree",-velocity.dot(face))
		velocity*=.67
		velocity.y=minf(1.7,drop*.12)
	else:velocity.y=0.
	velocity+=n*maxf(0.,clampf(.5*drop,1.4,5.1)-velocity.dot(n))
	velocity=velocity.limit_length(SPEED_LIMIT)
	_field.roof=r.roof(point)
	return true

func _move(r,p:Vector3,weather:int):
	var tree=Field.trunk(r,p)
	if tree!=null:
		var n:Vector3=((p-tree.p)*XZ).normalized()
		if n.is_zero_approx():n=Vector3.RIGHT
		if not grounded and point.y>=tree.p.y+4.5 and _brush(r,p,n,tree.p.y+4.5):return
		_strike(r,p,n,true)
		return
	_field.probe(r,p,point,_support)
	if p.y>_field.roof-RAD:
		_strike(r,p,_field.face(r,point,p,true),false)
		return
	var gap:float=p.y-_field.top-HEIGHT
	if gap<.025:
		var n:Vector3=_field.slope(r,p)
		var kind:String=_field.material(r,p,weather)
		if _field.top>point.y+.01 and (_field.top>_field.bed or n.y<.28 or grounded):
			_strike(r,p,_field.face(r,point,p,false),false)
			return
		if grounded and gap>=-.044 and velocity.dot(n)<.83 and (n.dot(_slope)>.66 or gap>0.):
			var adjusted=p
			adjusted.y=_field.top+HEIGHT
			if adjusted.y<=_field.roof-RAD and Field.trunk(r,adjusted)==null:
				point=adjusted
				_slope=n
				_support=kind
				velocity=velocity.slide(n)
				normal=n
				surface=kind
				return
		if gap<=0.:
			if gap<-.14 and (_field.top>_field.bed or n.y<.24):
				_strike(r,p,_field.face(r,point,p,false),false)
				return
			_touchdown(r,p,n,kind,gap,weather)
			return
	if grounded:_detach()
	point=p

func _advance(r,t:float,h:float):
	var weather=Field.climate(r,t)
	var wind=Field.breeze(r,t,weather)*_wind
	if _field.roof<9000.:wind*=.12
	elif wind!=0.:wind=preload("res://lee_air.gd").flow(r,point,wind)
	var prior=velocity
	if grounded:_roll(wind,h)
	elif wet:_in_water(r,t,wind,h)
	else:_fly(wind,h)
	if resting:return
	velocity=velocity.limit_length(SPEED_LIMIT)
	var next=point+(prior+velocity)*(.5*h)
	_move(r,next,weather)
	if not grounded and not wet:_air+=h
	if item==0:spin+=h*(4.6+1.28*sin(age*7.)+.36*wind)
	elif grounded:spin+=h*minf(35.,velocity.length()/RAD)
	else:spin+=h*((1.1 if wet else 4.9)+.29*velocity.length())
	_water(r,t+h)
	if _air>6. or not Field.inside(r,point) or point.distance_squared_to(_origin)>REACH*REACH:lost=true

# The route registers its trunks after restoring Dispatch. Check again on
# installation, not once per collision candidate while the object sleeps.
func _trees(r):
	_forest=r.forest.size()
	var tree=Field.trunk(r,point)
	if tree==null:return
	var radial:Vector3=((point-tree.p)*XZ).normalized()
	if radial.is_zero_approx():radial=Vector3.RIGHT
	for turn in [0.,.52,-.52,1.05,-1.05,1.57,-1.57,2.1,-2.1,PI]:
		var n=radial.rotated(UP,turn)
		var q:Vector3=tree.p+n*(tree.radius+.25)
		q.y=point.y
		var rise=maxf(r.height_at(q.x,q.z),r.upper_floor(q))+HEIGHT-q.y
		if rise>.33:continue
		q.y+=maxf(0.,rise)
		if Field.inside(r,q) and Field.clear(r,q):
			point=q
			if velocity.dot(n)<0.:velocity=velocity.slide(n)
			_detach()
			return
	lost=true

func _watch(r,t:float):
	_field.probe(r,point,point,_support)
	if grounded:
		var gap:float=point.y-HEIGHT-_field.top
		var riding=_support=="bridge" and _field.deck=="bridge"
		if absf(gap)>(.14 if riding else .017):
			_detach()
		else:
			var place=point-UP*gap
			if place.y<=_field.roof-RAD and Field.trunk(r,place)==null:
				point=place
				var kind:String=_field.material(r,point,Field.climate(r,t))
				if kind!=_support:
					resting=false
					_support=kind
				_slope=_field.slope(r,point)
			else:_detach()
	_water(r,t)

func tick(j,dt:float):
	if lost or dt<=0. or not is_finite(dt):return
	var r=j.r
	if r==null or r.code!=_code or r.stage!=_stage or point.y<j.fog:
		lost=true
		return
	var first=_forest<0
	if _forest!=r.forest.size():_trees(r)
	if lost:return
	if age==0.:_watch(r,_born+age)
	elif first:
		# Ordinary rolling keeps both components of its saved contact.
		# Late-bound decks and pads must still be present in the new scene.
		if _support=="bridge" or _support=="pad":_watch(r,_born+age)
		else:
			_field.roof=r.roof(point)
			_field.water(r,point,_born+age)
	_pending+=minf(.25,dt)
	var count=floori((_pending+1.e-9)/STEP)
	_pending=maxf(0.,_pending-count*STEP)
	for i in count:
		var t=_born+age
		if resting:
			if _nap<=0 or _support=="bridge" or _support=="pad":
				_watch(r,t)
				_nap=12
			_nap-=1
		if not resting and not lost:
			# Max 12 cm per query even during a fall or a very strong kick.
			var steps=clampi(ceili((velocity.length()+.18)*STEP/.12),1,3)
			var h=STEP/steps
			for sub in steps:
				_advance(r,t+sub*h,h)
				if lost or resting:break
		age+=STEP
		if point.y<j.fog:lost=true
		if lost:return

func save()->Dictionary:
	if lost:return {}
	return {"v":1,"code":_code,"stage":_stage,"seed":_seed,"item":item,"origin":_origin,
		"point":point,"velocity":velocity,"spin":spin,"age":age,"born":_born,"pending":_pending,
		"air":_air,"grounded":grounded,"resting":resting,"wet":wet,"lava":lava,"floating":floating,
		"submerged":submerged,"hits":hits,"normal":normal,"impact":impact,"contact":contact,
		"surface":surface,"slope":_slope,"support":_support,"nap":_nap,"seam":_seam,"rub":_rub,"near":_near,"still":_still}

static func _valid(r,d:Dictionary)->bool:
	for k in ["v","code","stage","seed","item","hits","nap","rub"]:
		if not d.get(k) is int:return false
	if d.v!=1 or d.code!=r.code or d.stage!=r.stage or d.seed!=r.terrain_seed:return false
	if d.rub<0 or d.rub>100000:return false
	if d.item<0 or d.item>=r.ITEMS.size() or d.hits<0 or d.hits>1000000 or d.nap<0 or d.nap>12:return false
	for k in ["origin","point","contact","velocity","normal","slope","seam","near"]:
		if not d.get(k) is Vector3 or not d[k].is_finite():return false
	for pos in [d.origin,d.point,d.contact,d.seam,d.near]:
		if not Field.inside(r,pos) or pos.distance_squared_to(d.origin)>REACH*REACH+.1:return false
	for k in ["spin","age","born","pending","air","impact","still"]:
		if not (d.get(k) is float or d.get(k) is int) or not is_finite(d[k]) or d[k]<0. or d[k]>1.e8:return false
	if d.still>.53 or d.pending>=STEP or d.air>6.01 or d.impact>SPEED_LIMIT+.01 or d.velocity.length()>SPEED_LIMIT+.01:return false
	if d.air>d.age+.00001 or d.spin>35.*d.age+.01 or d.hits>ceili(d.age*720.)+1:return false
	if absf(d.normal.length_squared()-1.)>.001 or absf(d.slope.length_squared()-1.)>.001:return false
	for k in ["grounded","resting","wet","lava","floating","submerged"]:
		if not d.get(k) is bool:return false
	if not d.get("surface") is String or not d.surface in SURFACES or not d.get("support") is String:return false
	if d.resting and (not d.grounded or not d.velocity.is_zero_approx()):return false
	if d.grounded:
		if not d.support in FLOOR or d.slope.y<=0. or d.hits==0:return false
		if d.support not in ["pad","bridge"] and absf(d.point.y-HEIGHT-maxf(r.height_at(d.point.x,d.point.z),r.upper_floor(d.point)))>.022:return false
	elif d.support!="":return false
	if d.wet:
		if d.hits==0 or (not r.shore() and r.zone not in [8,9]):return false
		if d.lava!=(r.zone==9):return false
	elif d.submerged or d.floating or d.lava:return false
	if d.floating and (d.grounded or d.lava or d.item in SINK):return false
	if (d.hits==0)!=(d.surface=="air"):return false
	return Field.clear(r,d.point)

func restore(j,data:Dictionary)->bool:
	var r=j.r
	if r==null or r.stage<0 or not _valid(r,data):return false
	_profile(data.item)
	_code=data.code
	_stage=data.stage
	_seed=data.seed
	_origin=data.origin
	_born=data.born
	_pending=data.pending
	_air=data.air
	_nap=data.nap
	_rub=data.rub
	_seam=data.seam
	_still=data.still
	_near=data.near
	_forest=-1
	_support=data.support
	_slope=data.slope
	point=data.point
	velocity=data.velocity
	spin=data.spin
	age=data.age
	grounded=data.grounded
	resting=data.resting
	wet=data.wet
	lava=data.lava
	lost=false
	hits=data.hits
	normal=data.normal
	impact=data.impact
	contact=data.contact
	surface=data.surface
	floating=data.floating
	submerged=data.submerged
	return true
