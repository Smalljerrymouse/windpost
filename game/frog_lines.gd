extends RefCounted
## Host picks one clip for an accepted group action. Only its number travels
## with that action. Physical reactions are private, with a longer cooldown.
signal spoke(clip:int,peer:int)
var rng=RandomNumberGenerator.new()
var quiet=0.
var effort=0.
var laugh=0.
var last=[]
var family=0
var retry={}

func tick(dt:float):
	quiet=maxf(0.,quiet-dt)
	effort=maxf(0.,effort-dt)
	laugh=maxf(0.,laugh-dt)
	if not retry.is_empty():
		for cue in retry.keys():
			retry[cue]-=dt
			if retry[cue]<=0.:retry.erase(cue)

func _kind(n:int)->int:
	if n>=10:return 10
	return 2 if n==3 else n

# Repeated entries weight the main line. Keep recent clips as a fallback
# only when all alternatives are blocked by family or laugh cooldown.
func _pick(options:Array,chance:float)->int:
	if rng.randf()>=chance:return 0
	var choices=[]
	var fallback=[]
	for i in options:
		if (i>=10 and laugh>0.) or _kind(i)==family:continue
		if i in last:fallback.append(i)
		else:choices.append(i)
	if choices.is_empty():choices=fallback
	if choices.is_empty():return 0
	return choices[rng.randi_range(0,choices.size()-1)]

func group(tag:String,data:Dictionary)->int:
	if quiet>0.:return 0
	match tag:
		"ping":
			match data.get("call",-1):
				0:return _pick([1,1,4],.72)
				1:return _pick([3,3,3,2],.90)
				2:return _pick([2,2,2,3],.75)
				3:return _pick([4,4,1],.72)
				4:return _pick([8,8,8,8,10,11,12],.82)
				5:return _pick([5,5,5,5,8,10,11,13],.75)
		"photo":return _pick([8,8,8,8,8,10,11,12,13],.92)
		"carry":return _pick([7,7,5,4],.55)
		"pull","revive":return _pick([5,5,4],.68)
		"gift","share":return _pick([4,4,4,8],.48)
		"unseal":
			# A blocked main line must never turn a rare chuckle into a certainty.
			if rng.randf()<.02 and laugh<=0. and family!=10:return 10
			return _pick([8,8,8,2,4],.44)
		"pouch":
			if data.get("verb")=="open":return _pick([4,4,8,1],.34)
		"piton":return _pick([6,6,1],.36)
		"flare":return _pick([6,6,1,8],.52)
	return 0

func hear(clip:Variant,peer:int):
	if quiet>0. or not clip is int or clip<1 or clip>13 or peer<=0:return
	if _kind(clip)==family or (clip>=10 and laugh>0.):return
	quiet=rng.randf_range(4.,8.)
	effort=maxf(effort,rng.randf_range(12.,20.))
	if clip>=10:laugh=75.
	family=_kind(clip)
	last.append(clip)
	if last.size()>3:last.pop_front()
	spoke.emit(clip,peer)

func movement(kind:String,amount,aboard:bool,peer:int):
	if effort>0. or quiet>0. or retry.has(kind) or peer<=0:return
	var clip=0
	match kind:
		"fall":
			if aboard:return
			clip=_pick([3],.55)
		"hurt","sick","tide":clip=_pick([3,3,3,2],.38)
		"tired":clip=_pick([5,5,5,2,3],.20)
		"spring":clip=_pick([9,9,9,7,7,6],.26)
		"vault":clip=_pick([9,9,9,7,6],.05 if aboard else .14)
		"rope":clip=_pick([9,9,9,7],.38)
		"sling":clip=_pick([6,6,6,9],.35)
		"land":
			if amount<2.8 or amount>8.5:return
			clip=_pick([7,7,6],.12)
		"camp":clip=_pick([8,8,8,5,5,10,11,12,13],.48)
		"pulled","revived":clip=_pick([5,5,8],.58)
		_:return
	retry[kind]=9.
	if clip:
		hear(clip,peer)
		# Allow social actions soon after a private reaction.
		quiet=2.
		effort=rng.randf_range(16.,26.)
