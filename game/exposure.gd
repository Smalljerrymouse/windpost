extends RefCounted
# All effects follow the shared voyage clock. Intensity and protection are
# individual. Stay inside an actual refuge to recover instead of waiting for
# the icon or changing the system clock.
const REFUGE=["树荫","避雨棚","暖泉","凉泉","避雷塔","岩洞","营地","岩壁背阴"]
const BURST=["熔泉","喷孢","落雷","喷潮"]
const CONDITION=["中暑","冻伤","孢子中毒"]
const TITLE=["热","寒","孢"]
const Sites=preload("res://risk_site.gd")

static func _dose(p,kind:int)->float:
	if kind<0 or p.climate_guard>0.:return 0.
	if kind==Sites.SPORES and p.antidote>0.:return 0.
	if kind==Sites.ICE:
		if p.warm>0. or 6 in p.perks:return 0.
		if p.goggles or p.powder>0.:return .45
	return 1.

# Only natural ground recovery is suppressed. Food still restores its
# whole amount, and the player can jump or climb clear of the surface.
static func regen(p,r)->float:
	if not r.has_meta("risk_sites"):return 1.
	return 1.-.76*_dose(p,Sites.contact(p,r))

static func _surface(p,r,dt:float):
	var kind=Sites.contact(p,r)
	var dose=_dose(p,kind)
	# Classic charts have no background climate simulation. Let any
	# accumulated exposure dissipate without starting a weather cycle.
	if not r.voyage_live:
		var relief=14. if p.climate_guard>0. else 2.
		p.heat=maxf(0.,p.heat-dt*relief)
		p.chill=maxf(0.,p.chill-dt*(9. if p.warm>0. else relief))
		p.bloom=maxf(0.,p.bloom-dt*(12. if p.antidote>0. else relief))
	if dose<=0.:return
	var amount=dt*dose*(6.5 if p.mode==0 else 13.5)
	match kind:
		Sites.HEAT:p.heat=minf(100.,p.heat+amount)
		Sites.ICE:p.chill=minf(100.,p.chill+amount)
		Sites.SPORES:p.bloom=minf(100.,p.bloom+amount)

static func worst(p)->int:
	return 0 if p.heat>=maxf(p.chill,p.bloom) else (1 if p.chill>=p.bloom else 2)

static func rate(p)->float:
	return maxf(p.heat,maxf(p.bloom,p.chill))

static func _burst(p,r):
	p.field_time=0.0
	p.field_warning=""
	if p.burst_lock>0. or p.climate_cover in [0,1,2,3,4,5,6] or p.rope>=0 or p.climate_guard>0.:return
	for cell in r.squalls:
		if absf(cell.p.z-p.p.z)>7.5:continue
		var x=p.p.x-cell.p.x
		var z=p.p.z-cell.p.z
		var dist=x*x+z*z
		var radius=cell.radius
		if dist>pow(radius+4.6,2) or absf(cell.p.y-p.p.y)>4.5:continue
		var phase=r.storm_phase(cell)
		if phase<0.48 or phase>=0.96: continue
		if phase<0.82:
			p.field_time=(0.82-phase)*9.0
			p.field_warning=BURST[cell.kind]+"  %.1f 秒"%p.field_time
			continue
		p.field_warning=BURST[cell.kind]
		if p.invul>0 or dist>radius*radius or absf(cell.p.y-p.p.y)>(3.1 if cell.kind==2 else 1.6):continue
		p.burst_lock=2.2
		p.field_warning=""
		match cell.kind:
			0:
				p.heat=minf(100.,p.heat+25.)
				p.spend(14.)
				p.action.emit("field_note","溅上了热水")
			1:
				if p.antidote>0:return
				p.bloom=minf(100.,p.bloom+34.)
				p.spend(9.)
				p.action.emit("field_note","吸入孢子")
			2:
				p.injury("落雷")
			3:
				# A spout makes a useful, short jump if the player plans for it.
				if p.wall>=0 or r.roof(p.p)<p.p.y+4.4:return
				p.ground=-1
				p.coy=0.
				p.buffered=0.
				p.grace=0.16
				p.fall_from=p.p.y
				p.v.y=maxf(9.65,p.v.y)
				p.action.emit("field_note","借浪跃起")
		return

# A level, dry foothold inside a real corner blocks sun and cold wind.
# Require two separated high shoulders. The valley floor, a free-standing
# ledge, a steep face and a hanging pose do not count. No shelter from
# spores, lightning, standing on a hazard or the rising cloud.
const TANGENTS=[Vector3(2.4,0,0),Vector3(1.697,0,1.697),Vector3(0,0,2.4),Vector3(-1.697,0,1.697),
	Vector3(-2.4,0,0),Vector3(-1.697,0,-1.697),Vector3(0,0,-2.4),Vector3(1.697,0,-1.697)]
static func sheltered(p,r)->bool:
	if not p.solo_footwork or p.quiet_stance<.59 or p.ground<0 or p.wall>=0:return false
	var here:Vector3=p.p
	var floor_y=r.height_at(here.x,here.z)
	if r.has_meta("drift"):floor_y=maxf(floor_y,r.upper_floor(here))
	if r.footing(here).y<.77 or absf(here.y-floor_y)>.085:return false
	if r.shore() and here.y<=r.sea_level(r.live_time)+.15:return false
	if r.has_meta("risk_sites") and Sites.contact(p,r)>=0:return false
	# A lip as wide as a courier stops driving wind. Require the centre
	# and most of the shoulders to stay dry. Thin ledges only stop rain.
	if r.has_meta("drift") and p.climate_cover==5:
		var gap=r.roof(here)-here.y
		if gap<1.54 or gap>10.:return false
		var shade=0
		for off in [Vector3(.44,0,0),Vector3(-.44,0,0),Vector3(0,0,.44),Vector3(0,0,-.44)]:
			if r.roof(here+off)<here.y+10.5:shade+=1
		return shade>=3
	var walls=0
	for u in 8:
		var side=TANGENTS[u]
		var adjacent=here+side
		if r.height_at(adjacent.x,adjacent.z)<here.y+2.9:
			if not r.has_meta("drift") or r.tors==null:continue
			if not r.tors.blocks(adjacent+Vector3.UP*1.35) or not r.tors.blocks(adjacent+Vector3.UP*2.9):continue
		if walls & ((1<<((u+2)%8))|(1<<((u+3)%8))|(1<<((u+5)%8))|(1<<((u+6)%8))):return true
		walls|=1<<u
	return false

static func tick(p,r,dt:float):
	if not r.voyage_live:
		if p.solo_footwork and r.has_meta("drift"):
			p.front_clock-=dt
			if p.front_clock<=0.0 or p.last_climate!=r.weather:
				p.front_clock=.09
				p.climate_cover=r.classic_shelter(p.p)
				p.climate_cover=preload("res://reply_field.gd").shelter(p,r,p.climate_cover)
				p.last_climate=r.weather
				p.under_ledge=p.climate_cover==5 and sheltered(p,r)
		_surface(p,r,dt)
		_ailment(p,false)
		return
	p.front_clock-=dt
	p.last_ailment=maxf(0.,p.last_ailment-dt)
	p.burst_lock=maxf(0.,p.burst_lock-dt)
	p.tonic=maxf(0.,p.tonic-dt)
	if p.front_clock<=0.0 or p.last_climate!=r.weather:
		p.front_clock=0.09
		p.climate_cover=r.shelter_at(p.p)
		p.climate_cover=preload("res://reply_field.gd").shelter(p,r,p.climate_cover)
		p.under_ledge=(p.climate_cover<0 or p.climate_cover==7 or (p.climate_cover==5 and r.has_meta("drift"))) and sheltered(p,r)
		p.last_climate=r.weather
		if p.climate_cover in [0,1,2,3,4]:
			p.climate_seen[p.climate_cover]=true
	var cover=p.climate_cover
	var outdoors=cover<0
	var immune=p.climate_guard>0.
	var speed=dt*(1.24 if r.rank>=4 else 1.0)*(0.48 if p.mode==0 else 1.0)
	var hot=r.weather in [6,8] and outdoors and not p.under_ledge and not immune
	var frigid=r.weather==5 and p.warm<=0 and 6 not in p.perks and outdoors and not p.under_ledge and not immune
	var spore=r.weather==7 and outdoors and p.antidote<=0. and not immune
	p.heat=clampf(p.heat+((2.24 if r.weather==8 else 1.92)*speed if hot else -dt*(13.0 if cover in [3,6] or immune else (7.0 if not outdoors or p.under_ledge else 0.81))),0.,100.)
	p.chill=clampf(p.chill+(speed*1.92 if frigid else -dt*(14.0 if cover in [2,6] or immune else (6.5 if not outdoors or p.under_ledge or p.warm>0 else 0.84))),0.,100.)
	p.bloom=clampf(p.bloom+(speed*1.45 if spore else -dt*(12.0 if cover in [1,6] or p.antidote>0. or immune else (6.6 if not outdoors else 0.72))),0.,100.)
	if r.has_meta("risk_sites"):_surface(p,r,dt)
	p.storm_clock-=dt
	if p.storm_clock<=0.0:
		p.storm_clock=0.052
		_burst(p,r)
	_ailment(p,outdoors and (hot or frigid or spore))

static func _ailment(p,notify:bool):
	if p.down>0 or p.lost:return
	var peak=rate(p)
	if peak<61.:return
	var n=worst(p)
	if peak>=100.0:
		if n==0:p.heat=42.
		elif n==1:p.chill=42.
		else:
			p.bloom=36.
			if p.mode!=0:p.poison=maxf(20.,p.poison)
		p.injury(CONDITION[n])
		p.last_ailment=12.
	elif p.last_ailment<=0. and notify:
		p.last_ailment=16.
		p.action.emit("field_note",TITLE[n]+" "+str(ceili(peak))+"%")
