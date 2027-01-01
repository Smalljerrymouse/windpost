extends RefCounted
## Field cooking uses the same portions as the ship's recipe book.  Cold
## macerations need loose snow or water, not a warm frying pan.  Tools can
## season a patch of ground but are never free products of that patch.
const R=preload("res://ridge.gd")
const Roots=preload("res://item_routes.gd")
const Stove=preload("res://massif_camps.gd")
const Arrival=preload("res://tide_arrival.gd")
const Risk=preload("res://risk_site.gd")
const UP=Vector3.UP
const XZ=Vector3(1,0,1)
const COOKED=[6,7,14,19,30,31,32,49,50,51,52,53,54,55,56,57]
const HERBS=[3,25]
const GEAR=[2,20,22,27]
const COLD=[25,30,49]
const HOT=[6,7,14,19,20,31,32,50,51,52,53,54,55,56,57]
# fruit A, fruit B, hot result, cold result. Keep ordinary inventory IDs.
const STEEP=[[21,42,51,49],[26,34,6,25],[40,47,56,49],[39,45,53,0],
	[1,21,7,30],[17,34,6,49],[19,40,56,49]]
var fires=[]
var zones=[]

static func aroma(r,item:int,settled:float)->float:
	if item not in COOKED or item not in HOT or r.weather in [2,9]:return 0.
	return 1.-smoothstep(5.,18.,settled)

static func throwable(id:int)->bool:
	return id in GEAR or id in HERBS or Roots.is_food(id)

static func mix(a:int,b:int,source:String)->int:
	if source not in ["snow","spray","ember"] or not throwable(a) or not throwable(b):return 0
	if a in GEAR or b in GEAR:return 0
	for pair in STEEP:
		if mini(a,b)==pair[0] and maxi(a,b)==pair[1]:return pair[2] if source=="ember" else pair[3]
	var batch=HOT if source=="ember" else COLD
	for row in R.RECIPES:
		if row.item not in batch:continue
		if a==b:
			if row.cost.get(a,0)==2:return row.item
		elif row.cost.has(a) and row.cost.has(b):return row.item
	return 0

func setup(r):
	fires.clear()
	for i in 5:
		var t=r.main[i*r.length]
		var fire=Vector3(-2.38,0,.12) if r.shore() and i==0 else t.p+Basis(UP,Arrival.station_yaw(r,t))*Stove.FIRE
		fires.append(fire)
	zones=r.get_meta("risk_sites",[])

func hearth(q:Vector3,radius:float=1.03)->int:
	for i in fires.size():
		var dist:Vector3=q-fires[i]
		if absf(dist.y-.63)>.86 or absf(dist.z)>radius:continue
		if (dist*XZ).length_squared()<radius*radius:return i
	return -1

func climate(j,body)->String:
	if body.lava:return "ember"
	if body.wet:return "spray"
	if hearth(body.point)>=0:return "ember"
	if body.grounded and body.surface not in ["bridge","pad"]:
		var kind=Risk.surface(j.r,body.point-UP*preload("res://kinetic_field.gd").HEIGHT,zones)
		if kind==Risk.HEAT:return "ember"
		if kind==Risk.ICE:return "snow"
	if body.surface=="ice" or j.r.zone==3 and j.r.weather in [3,5]:return "snow"
	var living=j.r.living
	if living!=null and j.r.zone in [2,3,6,9]:
		var k=living._find(j.r,body.point-UP*.20,.11)
		if k>=0:
			if j.r.zone==3:return "snow"
			if j.r.zone==9:return "ember"
			if j.r.zone==6 or j.r.weather in [2,9]:return "spray"
	if j.r.weather in [2,9] and j.r.roof(body.point)>body.point.y+80.:return "spray"
	return "plain"
