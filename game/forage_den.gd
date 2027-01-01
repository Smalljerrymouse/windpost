extends RefCounted
## Supplies are carried from a real plant to the animal's original patch.
## The bit of wrapping left by a cooked gift becomes the final lining.
const U=Vector3.UP
const H=Vector3(1,0,1)
const Ground=preload("res://wildling_layout.gd")
var center=Vector3.ZERO
var normal=U
var level=0
var loaded=false
var fabric=false
var branch=Vector3.INF
var pause=6.4
var tuck=0.
var flight=0.
var _attempt=0.

func _init(s):
	pause+=2.*sin(s.phase)
	var along=((s.pet-s.root)*H).normalized()
	branch=s.root+along*.228+U.cross(along)*(.23 if sin(s.phase)>0. else -.23)+U*.29
	center=s.pet
	normal=s.normal

# The resident waits beside the mail, not on top of it. Find enough bearing
# surface for the entire ring, not just a ray falling under its centre.
func settle(r,s):
	var k=int(s.slot/3)
	var front=((s.stand-s.pet)*H).normalized()
	var away=((s.pet-s.root)*H).normalized()
	var side=signf(U.cross(away).dot(front))
	if side==0.:side=1.
	var turns=[1.06,.5,1.57,-.4,-1.24,-1.7,2.03,-2.07,0.]
	for i in turns.size()*2:
		var edge=i>=turns.size()
		var turn=turns[i%turns.size()]+(.15 if edge else 0.)
		var arm=away.rotated(U,turn*side)
		var at=Ground._point(r,k,s.pet+arm*(.591 if edge else .651),s.islet)
		if absf(at.y-s.pet.y)>(.24 if edge else .186) or not Ground._open(r,k,at,s.islet,.899 if edge else .937,1.22):continue
		if at.distance_squared_to(s.stand)<.572*.572 or at.distance_squared_to(s.root)<.861*.861:continue
		var slope=r.footing(at)
		var fit=true
		for sector in 8:
			var q=Ground._point(r,k,at+Vector3.RIGHT.rotated(U,sector*TAU/8.)*.398,s.islet)
			if absf(slope.dot(q-at))>.062 or r.camera_blocked(q+U*.28):
				fit=false
				break
		if fit:
			center=at
			normal=slope
			return

func snap()->int:
	return level+(4 if loaded else 0)+(8 if fabric else 0)

func restore(n):
	if not n is int or n<0 or n>15:return
	level=n&3
	fabric=n&8!=0 or level==3
	loaded=n&4!=0 and level<(3 if fabric else 2)
	if loaded:pause=.2

func offered(cooked:bool):
	if cooked:fabric=true
	if level>=(3 if fabric else 2):return
	loaded=true
	tuck=0.
	pause=.43
	_attempt=0.

func _reset(m):
	m.walk.halt()
	m._target=Vector3.INF
	m._pause=0.
	m._home=true
	tuck=0.
	_attempt=0.

func unfinished()->bool:
	return level<(3 if fabric else 2)

func work(j,w,s,m,dt:float,gift:bool,dist:float)->bool:
	if not unfinished() or dist>15.*15.:return false
	if pause>0.:
		pause-=dt*(1.65 if j.r.weather in [1,2,5,9] else 1.)
		return false
	var home=m.walk.home
	# Picking up a present takes precedence. It is fine to stop work
	# mid-journey, or to show the player the sprig before heading home.
	var here=s.at.distance_squared_to(home)<.27*.27
	var guest=j.me if w.focus==null else w.focus
	if gift and not m.tending and dist<2.55*2.55 and guest.p.distance_squared_to(home)<3.15*3.15 and not (here and loaded):return false
	if m._rest>0. or m.walk.stuck>.09:return false
	_attempt+=dt
	if _attempt>6.5:
		# A low fork can sit below a lip that paws cannot step across.
		# On the next visit look for a branch on the near side of the same
		# plant. Keep the original reach, sight and support checks.
		if not loaded:
			var along=((s.pet-s.root)*H).normalized()
			var side=U.cross(along)
			var fork=-.115 if (branch-s.root).dot(side)>=0. else .115
			var h=clampf(s.pet.y-s.root.y+.33,.24,.63)
			branch=s.root+along*.415+side*fork+U*h
		_reset(m)
		pause=4.1
		return false
	if not loaded:
		var reach=s.at+U*.38
		m.face=((branch-s.at)*H).normalized()
		if reach.distance_squared_to(branch)<.60*.60 and w.clear_path(j.r,reach,branch):
			m.walk.halt()
			m.intent="pluck"
			tuck+=dt
			if tuck>=.38:
				_reset(m)
				loaded=true
				j.dispatch.bait.cue(j,"leaf",branch,"twig")
			return true
		m.intent="fetch"
		tuck=0.
		m.walk.travel(j,s,branch,m.PACE[w.zone],dt)
		return true
	if not here:
		tuck=0.
		m.intent="carry"
		m.walk.travel(j,s,home,m.PACE[w.zone]*1.17,dt,not m.walk.steps.is_empty())
		m.face=m.walk.toward
		return true
	m.intent="weave"
	m.walk.halt()
	m.face=(((center if center!=home else s.root)-s.at)*H).normalized()
	tuck+=dt
	if tuck>=.68:
		level+=1
		loaded=false
		flight=.38
		pause=1.27+.74*absf(sin(s.phase))
		_reset(m)
		var b=j.dispatch.bait
		b.cue(j,"leaf",center+U*.15,"paper_wing" if level==3 else "twig")
		b._dirty=true
	return true
