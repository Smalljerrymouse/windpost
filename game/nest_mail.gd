extends RefCounted
## One living consignment. It belongs to the desk, not the slot in hand.
## Pure state only. No back-reference to the session, graph, bird or scene.
const Arrival=preload("res://tide_arrival.gd")
const Sites=preload("res://risk_site.gd")
const Stove=preload("res://massif_camps.gd")
const PIP=.42
const EGGSHELL=0
const BEAK=1
const SWIFT=2
const XZ=Vector3(1.,0.,1.)
const COOL=[17,28,33,34,42,49]
const HEAT=[6,27,32,43,45,54,55,58]
const FRUIT=[1,5,17,33,34,37,40,42,47,48,51]
# Signature pairs refer to the receiving station, in Ridge zone order.
const LETTERS=[
	["潮水退了，篮里轻轻响了一下。船坞快多一个水手了。","它认准了你来时的风。小船有领航员了。"],
	["我给蛋裹了点蜂蜡，留个小孔，听蜜蜂唱歌。","有只小家伙在蜂箱旁练习悬停，蜜蜂都看呆了。"],
	["接雨槽旁放了个小窝。壳里在跟雨声对拍。","雨停了，它还在抖水珠给我听。"],
	["我把篮子搁在鲸歌旁边。蛋动了一下。","它把白鲸当成了一朵会游泳的云。"],
	["灯下透出一双小脚丫，正蹬着壳呢。","它飞过灯前，山谷里多了一只好大的鸟。"],
	["山顶收到一枚还没寄出的春天。","它飞得比你快，却在门口等你先到。"],
	["蛋在篮里轻轻摇，跟海上的浮标一个拍子。","小翅膀绕塔一圈，回来叼走了我的帽子。"],
	["我用遮阳布给它留下一小块会移动的阴凉。","它在井口叫了一声，井底也回了一声。"],
	["伞菇底下干干爽爽，正好放你的篮子。","它在大伞菇上蹦了三回。第四回，飞起来了。"],
	["篮子送进了最凉的窑洞。我陪它等天亮。","它学会了看烟。比我还早知道风往哪儿吹。"],
	["雷声那么响，我还是听见了壳里的动静。","起风时它张开翅膀。瞧，和你的伞一模一样。"]]
var strap=preload("res://nest_strap.gd").new()
var part=-1
var fire=Vector3.INF
var warmth=0.
var hungry=false
var echo=0.
var warming=false
var _previous=Vector3.INF

# Independent of the two usual offers, loot and today's terrain stream.
# A guest can verify a previous order without building the old mountain.
static func desk(code:int,stage:int,zone:int)->int:
	return 0 if zone%6==0 else posmod((code*1151+stage*311+zone*877)^((code>>5)+stage*371),4)

func setup(r):
	part=desk(r.code,r.stage,r.zone)
	var t=r.main[part*r.length]
	fire=Vector3(-2.38,0.,.12) if part==0 and r.shore() else t.p+Basis(Vector3.UP,Arrival.station_yaw(r,t))*Stove.FIRE

func phase()->int:
	return SWIFT if warmth>=1. else (BEAK if warmth>=PIP else EGGSHELL)

func live()->bool:
	return phase()==SWIFT

func snapshot()->Dictionary:
	return {"part":part,"warmth":warmth,"hungry":hungry}

func valid(data)->bool:
	return valid_at(data,part)

static func valid_at(data,station:int)->bool:
	if not data is Dictionary or not data.get("part") is int or data.part!=station:return false
	var v=data.get("warmth")
	return (v is int or v is float) and is_finite(float(v)) and v>=0. and v<=1.

func restore(data):
	if not valid(data):return
	warmth=data.warmth
	hungry=live() and data.get("hungry") is bool and data.hungry

func _change(j,d,amount:float):
	if live():return
	var prev=phase()
	# A pipped shell never seals itself up when it gets cold.
	warmth=clampf(warmth+amount,PIP if prev==BEAK else 0.,1.)
	if phase()==prev:return
	echo=1.
	j.sound.emit("nest_open" if live() else "nest_tap")
	d.refresh(j)

func on_item(j,d,id:int):
	if live():
		if hungry and id in FRUIT:
			hungry=false
			echo=1.
			j.sound.emit("nest_fed")
		return
	if id in COOL:_change(j,d,-.41)
	if id in HEAT:_change(j,d,.54)

func tick(j,d,dt:float):
	strap.update(j,d)
	echo=maxf(0.,echo-dt)
	warming=false
	var p=j.me
	var distance=_previous.distance_to(p.p) if _previous.is_finite() else 0.
	_previous=p.p
	if live():
		_flight(j,d,dt)
		return
	if p.lost or p.down>0 or p.did_finish or p.carried_by or j.cables.riding:return
	var c=d.cast
	if p.rope==0 or (c.away() and c.state!=c.LANDED):return
	var placed=c.away()
	var q:Vector3=c.point-Vector3.UP*c.RAD if placed else p.p
	# Camping, putting the phone down, climbing against a wall and walking
	# into a rock do not incubate the parcel by elapsed real-world time.
	var rate=0.
	if q.distance_squared_to(fire)<=1.14*1.14:
		rate=.17
	elif placed and j.wildlings!=null and j.wildlings.shelters(j,c.point):
		rate=.123
	elif d.bait.fieldwork.near(d.bait,j,"hearth",q+Vector3.UP*.22):
		rate=.115
	elif c._hot if placed else Sites.contact(p,j.r)==Sites.HEAT:
		rate=.104
	elif not placed and j.r.weather in [6,8] and p.climate_guard<=0. and not p.under_ledge and p.climate_cover<0:
		# Measure actual progress between simulation steps. A blocked input
		# and jumping directly to a respawn must never count as travel.
		if dt>0. and distance<.11+dt*15.:rate=.012*minf(distance/dt,2.8)
	elif not placed and (p.water>.02 or p.basin_time>0. or p.climate_cover<0 and j.r.weather in [2,5,9]):
		rate=-.12
	if rate<0. and warmth>(PIP if phase()==BEAK else 0.) and "senses" in j:j.senses.mail(j,d,d.wrap>0.)
	if d.wrap>0.:return
	if rate!=0.:
		warming=rate>0.
		var prior=phase()
		_change(j,d,rate*dt)
		# The crack and hatch are discrete discoveries. The player may
		# close the game after hearing either. No per-frame writes, and
		# item-driven changes share the normal inventory transaction.
		if phase()!=prior:j.persist()

# The first glide toward a visible, grounded basket gets a single wingbeat.
# The stamp belongs to the delivery. Neither saving nor a second throw refills it.
const FLAP=.30
var cast
var left=0.
var launched=false
var delay=0.
var flying=0.

func end_flight():
	_previous=Vector3.INF
	left=0.
	launched=false
	delay=0.
	flying=0.

func _clear(r,from:Vector3,to:Vector3)->bool:
	var steps=maxi(1,ceili(from.distance_to(to)/.19))
	for k in range(1,steps):
		if r.camera_blocked(from.lerp(to,float(k)/steps)):return false
	return true

func wind(p,r,dt:float,motion:Vector3,can_glide:bool)->Vector3:
	if not can_glide or cast.state!=cast.LANDED or p.ground>=0 or p.wall>=0 or p.rope>=0 or p.stam<=0.:
		left=0.
		return Vector3.ZERO
	if hungry and left<=0.:return Vector3.ZERO
	var toward=cast.point-p.p
	var flat=toward*XZ
	var far=flat.length_squared()
	if far<1.5 or flat.normalized().dot(motion)<.45 or r.roof(p.p)<p.p.y+2.1:
		left=0.
		return Vector3.ZERO
	if left<=0.:
		if delay>0. or far<10.24 or far>16.8*16.8 or toward.y< -6.5 or toward.y>4.25 or p.v.y>=0. or p.v.y< -6. or p.stam<5.4:
			return Vector3.ZERO
		if not _clear(r,p.p+Vector3.UP*1.2,cast.point+Vector3.UP*.26):
			delay=.14
			return Vector3.ZERO
		hungry=true
		launched=true
		left=FLAP
	var active=clampf(left/dt,0.,1.)
	left=maxf(0.,left-dt)
	return (flat.normalized()*1.72+Vector3.UP*1.35)*active

func _flight(j,d,dt:float):
	if launched:
		launched=false
		flying=.75
		j.sound.emit("nest_flight")
		j.persist()
	flying=maxf(0.,flying-dt)
	delay=maxf(0.,delay-dt)
	var p=j.me
	if cast.state!=cast.LANDED or p.wall>=0 or p.ground>=0 or p.rope>=0 or p.lost or p.down>0 or p.did_finish or j.cables.riding:
		left=0.
