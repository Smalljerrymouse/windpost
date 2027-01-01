extends RefCounted
## Read-only survey of the same surfaces used by Massif and the courier.
## Results are scratch values owned by one body, never stored on the route.
const Foot=preload("res://tide_foot.gd")
const Bay=preload("res://basin.gd")
const RAD=.20
const SKIN=.002
const HEIGHT=RAD+SKIN
const UP=Vector3.UP
const XZ=Vector3(1.,0.,1.)
const VOID=-10000.
var bed:float
var top:float
var roof:float
var deck:String
var deck_normal:Vector3
var level:float
var liquid:int
var pool

static func inside(r,p:Vector3)->bool:
	return p.is_finite() and absf(p.x)<-r.X0 and p.z<r.Z0 and p.z> -r.DEPTH-r.Z0 and p.y>r.haze_floor-42. and p.y<r.camps[-1].p.y+175.

static func trunk(r,p:Vector3):
	if r.forest.is_empty():return null
	var trees=r.forest.get(Vector2i(floori(p.x*.25),floori(p.z*.25)))
	if trees==null:return null
	for tree in trees:
		var v:Vector3=p-tree.p
		var radius:float=tree.radius+.24
		if v.y>0. and v.y<4.5 and v.x*v.x+v.z*v.z<radius*radius:return tree
	return null

static func clear(r,p:Vector3)->bool:
	return p.y>=r.height_at(p.x,p.z)+RAD and p.y>=r.upper_floor(p)+RAD and p.y<=r.roof(p)-RAD and trunk(r,p)==null

# Only refine a real strike. Free flight needs just one probe at a time.
static func approach(r,a:Vector3,b:Vector3)->Vector3:
	for k in 5:
		var m=(a+b)*.5
		if clear(r,m):a=m
		else:b=m
	return a

# Deck planks, leaf lifts, ice flumes and a rescue net are one-sided.
# Match the sag derivative instead of silently treating a bridge as flat.
func probe(r,p:Vector3,previous:Vector3,riding:String):
	bed=r.height_at(p.x,p.z)
	top=maxf(bed,r.upper_floor(p))
	roof=r.roof(p)
	deck=""
	deck_normal=UP
	if riding=="" and p.y>previous.y and p.y-previous.y>.001:return
	if not r.bridges.is_empty():
		var b=r.bridge_here(p,r.row_of(p.z))
		if b!=null:
			var dx:float=b.to.x-b.from.x
			var u:float=(p.x-b.from.x)/dx
			var y:float=r.bridge_point(b,u).y
			if y>top and previous.y>=y+RAD-.008-absf(p.x-previous.x)*.68:
				top=y
				deck="bridge"
				deck_normal=Vector3((b.from.y-b.to.y+PI*b.sag*cos(PI*u))/dx,1.,0.).normalized()
	var plate:float=r.letter_floor(p)
	if plate>top and previous.y>=plate+RAD-(.145 if riding=="bridge" else .055):
		deck="bridge"
		deck_normal=UP
		top=plate
		if r.has_meta("icepass"):
			var span=r.get_meta("icepass")._under(p)
			if span!=null:deck_normal=(UP+span.dir*((span.a.y-span.b.y)/span.length)).normalized()
	var pad:Vector3=r.aid_pad
	if pad.is_finite() and pad.y>top and previous.y>=pad.y+RAD-.008 and Foot.over_pad(pad,p):
		top=pad.y
		deck="pad"
		deck_normal=UP

func slope(r,p:Vector3)->Vector3:
	if deck!="":return deck_normal
	if top<=bed:return r.normal_at(p.x,p.z)
	return r.footing(p)

func material(r,p:Vector3,weather:int)->String:
	if deck!="":return deck
	if r.zone==3:return "ice"
	if r.shore() and p.z> -63. and p.y<4.05 and top<=bed:return "sand"
	if (weather==2 or weather==9) and roof>9000.:return "wet"
	if (r.zone==2 or r.zone==8) and top<=bed:return "grass"
	return "rock"

# On double-sided rocks, use the actual underside normal or the convex
# perimeter. A ray entering the side of a thick overhang is not a ceiling hit.
func face(r,prev:Vector3,p:Vector3,below:bool)->Vector3:
	var horizontal:Vector3=(prev-p)*XZ
	if r.tors!=null:
		for rock in r.tors.nearby(p):
			var band:Vector2=rock.span(p)
			if p.y<band.x-HEIGHT or p.y>band.y+HEIGHT:continue
			if below and absf(band.x-roof)<.003 and prev.y+HEIGHT<=band.x+.06:
				var n:Vector3=rock.low_normal
				if n.dot(prev-p)>0.:return n
			rock.rim(p)
			if rock.outward.dot(horizontal)>.00001:return rock.outward
	if below and prev.y+HEIGHT<=roof+.06:
		var x=clampf((r.roof(p+Vector3.RIGHT*.025)-roof)*40.,-1.5,1.5)
		var z=clampf((r.roof(p+Vector3.BACK*.025)-roof)*40.,-1.5,1.5)
		var n=Vector3(x,-1.,z).normalized()
		if n.dot(prev-p)>0.:return n
	if absf(horizontal.x)>.0001 and not clear(r,Vector3(p.x,prev.y,prev.z)):
		return Vector3.RIGHT*signf(horizontal.x)
	if absf(horizontal.z)>.0001 and not clear(r,Vector3(prev.x,prev.y,p.z)):
		return Vector3.BACK*signf(horizontal.z)
	if horizontal.length_squared()>.00000001:return horizontal.normalized()
	return Vector3.DOWN if below else UP

func water(r,p:Vector3,t:float):
	liquid=0
	level=VOID
	pool=null
	if r.crossings!=null:
		pool=r.crossings.spot(r,p)
		if pool!=null:
			liquid=pool.basin_kind
			level=Bay.water_level(pool,t)
			return
	if r.shore() and p.y<.2:
		liquid=1
		level=r.sea_level(t)

func flow(r,p:Vector3,t:float,wind:float)->Vector3:
	var ahead:float=Bay.water_level(pool,t+.125) if pool!=null else r.sea_level(t+.125)
	var rise=(ahead-level)*8.
	var eddy=sin(t*.84+p.x*.17+p.z*.153)
	if liquid==1:
		# Incoming water moves inland (-Z), then runs back down the beach.
		return Vector3(.27*wind+.24*eddy,rise,-2.36*rise+.13*cos(t*.51+p.x*.14))
	return Vector3(.085*wind-.11*eddy,rise,-.31*rise+.115*cos(t*.56+p.z*.12))

# A forecast may straddle a front boundary. Read its schedule without
# calling update_climate() on the live chart or changing the voyage clock.
static func climate(r,t:float)->int:
	if r.fronts.is_empty() or (t>=r.live_time and t<r.live_time+r.change_in):return r.weather
	var local=fposmod(t*(r.living.rate if r.living!=null else 1.),r.front_length)
	for part in r.fronts:
		if local<part.end:return part.kind
	return r.weather

static func breeze(r,t:float,weather:int)->float:
	if r.weather==weather:return r.wind(t)
	# Same strengths as Ridge.wind, solely while previewing the other front.
	if r.mode==0:return 0.
	var strength=1.85 if weather==1 else (1.15 if r.biome==5 or r.stage>=6 else 0.)
	if weather==9:strength=2.8
	elif weather==8:strength=1.4
	elif weather==3 and r.biome!=5:strength=.25
	if r.rank>=2:strength*=1.28
	return strength*sin(t*.72+r.wind_phase)
