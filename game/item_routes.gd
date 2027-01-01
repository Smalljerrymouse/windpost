extends RefCounted
## Only assign existing pickup sites. Stage geometry, pickup IDs, the course
## RNG, postmarks and the coastal tutorial never change in this pass.
const HARVEST=[
	[33,34,35,40], [36,37,38,43], [39,40,41,34], [42,43,44,37],
	[40,41,46,47], [47,48,42,45], [33,34,35,42], [36,37,38,34],
	[39,40,41,43], [45,44,46,38], [47,48,46,42]]
const KITCHEN=[
	[49,50,57], [51,52,55], [53,59,56], [54,55,58], [51,53,59],
	[56,57,58], [49,50,57], [49,51,52], [53,57,59], [54,55,58], [56,59,49]]
const SPECIAL=[
	[60,64,62], [61,60,62], [61,64,63], [60,61,63], [62,64,60],
	[60,63,64], [64,62,60], [60,63,61], [61,63,64], [64,61,63], [62,63,60]]
const FOODS=[1,5,6,7,8,13,14,17,18,19,21,26,28,29,30,31,32]
const HEALING=[3,14,15,25,26,32,34,36,41,51,53,56,59]
const GROUP=[57,58,59]
const TOOLS=[2,8,9,10,11,12,16,20,22,23,24,27,58,60,61,62,63,64]
const FLIGHT=[10,16,22,60,64]

static func is_food(item:int)->bool:
	return (item>=33 and item<=57) or item in FOODS

static func is_healing(item:int)->bool:
	return item in HEALING

static func distribute(r):
	if r.stage<0: return
	var zone=clampi(r.zone,0,HARVEST.size()-1)
	var dice=RandomNumberGenerator.new()
	dice.seed=(r.terrain_seed*37073+zone*45161+119873)
	var fresh=HARVEST[zone]
	var meals=KITCHEN[zone]
	var kit=SPECIAL[zone]
	var common=dice.randi_range(0,3)
	var uncommon=dice.randi_range(0,2)
	var meal=dice.randi_range(0,2)
	var nearby=0
	var cache=0
	var n=0
	for t in r.tiles:
		if t.item<=0 or t.item==4 or t.kind in ["camp","hazard","ledge"]: continue
		if r.stage==0 and t.row<=8 and absi(t.lane)<=1: continue
		var far=t.kind=="cache" or absi(t.lane)>=2
		if far:
			# Outlying caches reward a detour. Rotate through the unusual
			# tools and meals so no ecology depends on a lucky roll.
			var slot=cache%10
			cache+=1
			if slot in [0,7]:
				t.item=kit[uncommon%3]
				uncommon+=1
			elif slot in [2,8]:
				t.item=meals[meal%3]
				meal+=1
			elif slot in [4,6]:
				t.item=fresh[common%4]
				common+=1
		else:
			var slot=nearby%12
			nearby+=1
			if slot in [0,2,5,8]:
				t.item=fresh[common%4]
				common+=1
			elif slot==7:
				t.item=kit[uncommon%3]
				uncommon+=1
			elif slot==10:
				t.item=meals[meal%3]
				meal+=1
			elif slot==9:
				# Trail staples can always be cooked into a basic ration.
				t.item=1 if n%2==0 else 3
				n+=1

static func share(pilot,item:int):
	if pilot==null or pilot.down>0 or pilot.did_finish: return
	match item:
		57:
			pilot.food=minf(100.,pilot.food+48.)
			pilot.stam=minf(pilot.max_stam(),pilot.stam+32.)
		58:
			pilot.warm+=65.
			pilot.chill=maxf(0.,pilot.chill-60.)
		59:
			pilot.hp=maxi(0,pilot.hp-1)
			pilot.poison=0.
			pilot.bloom=0.
