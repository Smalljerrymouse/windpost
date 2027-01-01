extends RefCounted
## A chain of basins connects high passes. Every stretch has a branching
## graph of foot-sized shores, broad islands and a second, faster crossing.
## Heights and silhouettes vary independently. Coordinates are stored with
## the chart so the summit, rope winch and gusts agree between phones.
const PRIMARY=0
const BYPASS=1
const SCATTER=2
const Tor=preload("res://tor.gd")
const U=Vector3.UP
var g=RandomNumberGenerator.new()
var ranges=[]
var by_index={}
var jump_to={}
var drafts=[]
var pollen=[]
var pulses=[]
var phase=0.
var local=0
var periods=[17.,16.,12.]

static func active(z:int,k:int)->bool:
	match z:
		8:return k==0 or k==2
		9:return k!=1
		10:return k!=2
	return false

static func profile(r,spans,rises):
	if r.special<8:return
	var steep=[3,1,2][r.special-8]
	var original=r.citadel
	for seq in [spans,rises]:
		var top=seq[original]
		seq[original]=seq[steep]
		seq[steep]=top
	r.citadel=steep
	for k in 4:
		if not active(r.special,k):continue
		rises[k]=[5.,7.,17.][r.special-8]+float((r.terrain_seed+47*k)%4)

func shape(r,k:int,w):
	if not active(r.special,k):return
	w["basin_kind"]=r.special
	w["water"]=r._camp_y[k]-[1.80,3.46,14.61][r.special-8]
	w["cycle"]=float((r.terrain_seed*61+3997*k)%991)/991.
	w["islands"]=[]
	w["route"]=[]
	w["forks"]=[]
	w["mail_cable"]={}
	w["hubs"]=[]
	w["trunks"]=[]
	w["fastest"]=[]
	w["crossing"]=true
	w["approach"]=r.segment_z[k]+17.
	w["exit"]=r.segment_z[k+1]-17.
	w["crest"]=r._camp_y[k+1]
	w["bottom"]=w.water-[5.9,7.1,21.][r.special-8]
	w["d"]=lerpf(w.approach,w.exit,.5)

func cut(r):
	g.seed=r.terrain_seed*934719+33917+r.special*31
	r.walls[0]["variant"]=r.special
	for w in r.walls:
		if not w.has("basin_kind"):continue
		_carve(r,w)
		_chart(r,w)

func _carve(r,w):
	var k=w.k
	var lo=r.segment_z[k]
	var hi=r.segment_z[k+1]
	var y0=r._camp_y[k]
	var y1=r._camp_y[k+1]
	var f=r.terrain_noise
	var s=r.hill_noise
	for iz in range(roundi((lo+r.Z0)/r.CELL),roundi((hi+r.Z0)/r.CELL)+1):
		var d=iz*r.CELL-r.Z0
		var delta=minf(d-lo,hi-d)
		var first=d-lo<=hi-d
		var bank=y0 if first else y1
		var mid=r._bend[k] if first else r._bend[k+1]
		var shift=s.get_noise_2d(19.,d)*24.
		var shoulder=105.+13.*sin(.053*d+w.k)
		var variation=39.+25.*cos(.078*d+w.bias)
		for ix in r.NX+1:
			var x=r.X0+ix*r.CELL
			var id=iz*r.STRIDE+ix
			var field=f.get_noise_2d(x,d)
			var m=s.get_noise_2d(x+10.*field,d-7.*field)
			var u=absf(x-shift+m*8.)
			var valley=w.bottom+2.4*field+2.*m
			var cliff=lerpf(y0,y1,(d-lo)/(hi-lo))+variation+24.*m+11.*field
			var crag=smoothstep(shoulder+6.*m,shoulder+18.+5.*field,u)
			var h=lerpf(valley,cliff,crag)
			h-=smoothstep(137.,169.,absf(x))*(74.+12.*field)
			var slope=smoothstep(7.,43.,absf(x-mid))
			var cove=13.3+slope*(m*11.+field*6.+.9)+1.9*field
			var high=bank+slope*(7.*m+4.*field-1.9)
			var blend=smoothstep(cove-2.,cove+4.,delta)
			h=lerpf(high,h,blend)
			h=lerpf(r.values[id],h,smoothstep(.0,8.,delta))
			if delta<18. and absf(x-mid)<17.:
				h=lerpf(h,lerpf(bank,h,smoothstep(11.,17.,delta)),1.-smoothstep(7.,17.,absf(x-mid)))
			r.values[id]=snappedf(h,1./64.)

func _chart(r,w):
	var k=w.k
	var lo=w.approach
	var hi=w.exit
	var a=Vector3(r._bend[k],r._camp_y[k],-lo)
	var b=Vector3(r._bend[k+1],r._camp_y[k+1],-hi)
	var n=clampi(floori((hi-lo)/[46.,49.,47.][r.special-8]),1,5)
	var left=1. if g.randi()%2 else -1.
	var weave=g.randf_range(15.,32.)
	var hubs=[a]
	var path=[]
	var goals=[]
	for i in range(1,n):
		var t=i/float(n)
		var X=lerpf(a.x,b.x,t)+weave*left*(1. if i%2 else -.76)*g.randf_range(.76,1.21)
		var Z=lerpf(a.z,b.z,t)+g.randf_range(-3.3,3.3)
		var y=_altitude(r,w,t,PRIMARY)
		hubs.append(Vector3(clampf(X,-66.,66.),y,Z))
	hubs.append(b)
	var links=[]
	for i in hubs.size():
		var root:Vector3=hubs[i]
		var size=g.randf_range(7.6,9.6) if i>0 and i<n else g.randf_range(7.28,8.15)
		var island=_cap(r,w,root,size,size*g.randf_range(.95,1.15),PRIMARY)
		island["hub"]=true
		w.hubs.append(island.id)
		links.append(island.id)
	for i in range(n):
		var start=hubs[i]
		var stop=hubs[i+1]
		var normal=Vector3(start.z-stop.z,0,stop.x-start.x).normalized()
		var away=normal*left
		if absf((stop.x+start.x)*.5+away.x*30.)>85.:away=-away
		var width=clampf(Vector2(start.x-stop.x,start.z-stop.z).length()*.43,14.,32.)
		var mid=start.lerp(stop,g.randf_range(.38,.63))
		var main=mid-away*g.randf_range(3.,10.)
		var branch=mid+away*width
		if r.special==9:
			main=mid-away*width*.93
			branch=mid+away*g.randf_range(1.,7.)
		elif r.special==10:
			var sign_=1 if i%2 else -1
			main.x=clampf(mid.x+sign_*g.randf_range(11.,24.),-78.,78.)
			branch.x=clampf(mid.x-sign_*g.randf_range(12.,32.),-80.,80.)
			main.z=mid.z+3.
			branch.z=mid.z-4.
		var route=_lane(r,w,links[i],links[i+1],main,PRIMARY)
		var bypass=_lane(r,w,links[i],links[i+1],branch,BYPASS)
		w.forks.append([route,bypass])
		if i==0:
			path.append(links[i])
			goals.append(links[i])
		path.append_array(route.slice(1))
		goals.append_array(bypass.slice(1))
		left=-left if g.randf()<.6 else left
	w.route=path
	w.fastest=goals
	# A thin overhanging fungus cannot be gripped from arbitrarily far below.
	# Distribute each rise while preserving noise and downhill landings.
	if r.special==8:
		for lane in [path,goals,path,goals]:
			for j in range(lane.size()-2,0,-1):
				var at=w.islands[lane[j]]
				at.p.y=maxf(at.p.y,w.islands[lane[j+1]].p.y-1.63)
			for j in range(1,lane.size()-1):
				var at=w.islands[lane[j]]
				at.p.y=minf(at.p.y,w.islands[lane[j-1]].p.y+1.63)
	_fit_reaches(r,w)
	_cable(r,w)
	_mask_forks(r,w)
	_scatter(r,w)
	w.cuts=[]
	w.course=[]
	w.tunnel=false
	var last=r.camps[k].p if r.camps.size()>k else Vector3(r._bend[k],r._camp_y[k],-r.segment_z[k])
	var dist=0.
	for id in path:
		var top:Vector3=w.islands[id].p
		w.course.append(Vector2(top.x,top.z))
		dist+=last.distance_to(top)
		last=top
	w["span_m"]=dist+17.
	w.steps=0

func _altitude(r,w,t:float,kind:int)->float:
	var y=r._camp_y[w.k]
	match r.special:
		8:return lerpf(y,w.crest,smoothstep(.03,1.,t))+g.randf_range(.18,1.69)+(.68 if kind==BYPASS else 0.)
		9:
			if kind==BYPASS and t<.62:return y+g.randf_range(-1.14,.56)
			return lerpf(y,w.crest,smoothstep(.54,1.,t))+g.randf_range(.84,2.25)
		_:return lerpf(y,w.crest,t)+sin(t*8.+w.bias)*3.+g.randf_range(-1.4,1.6)

func _lane(r,w,a:int,b:int,via:Vector3,kind:int)->Array:
	var route=[a]
	var start=w.islands[a].p
	var end=w.islands[b].p
	var pieces=PackedVector3Array()
	var distance=0.
	var distances=PackedFloat32Array()
	var control=via*2.-.5*(start+end)
	for j in 65:
		var t=j/64.
		var at=start.lerp(control,t).lerp(control.lerp(end,t),t)
		at.x=clampf(at.x,-88.,88.)
		at.z=clampf(at.z,-w.exit,-w.approach)
		if j>0:distance+=Vector2(at.x-pieces[-1].x,at.z-pieces[-1].z).length()
		pieces.append(at)
		distances.append(distance)
	var count=maxi(2,roundi(distance/g.randf_range(11.25,13.8)))
	var phase=1
	var radius=clampf((distance/count-1.8)*.5,3.75,6.8)
	for j in range(1,count):
		var t=j/float(count)
		while phase<64 and distances[phase]<distance*t:phase+=1
		var m=inverse_lerp(distances[phase-1],distances[phase],distance*t)
		var p=pieces[phase-1].lerp(pieces[phase],m)
		var walk=clampf((-p.z-w.approach)/(w.exit-w.approach),0.,1.)
		p.y=lerpf(lerpf(start.y,end.y,t),_altitude(r,w,walk,kind),.46)
		if r.special==9 and kind==BYPASS and walk<.67:
			var base=r._camp_y[w.k]
			var dip=g.randf_range(-1.84,-.84)
			# The basalt path has a dry refuge between each pair of tidal rocks.
			p.y=base+(.65+.19*sin(w.bias+j) if j%3==0 else dip)
		if r.special==10 and kind==BYPASS:
			p.y+=2.49*sin(t*TAU-.35)
		var scale_=g.randf_range(.92,1.058) if kind==PRIMARY else g.randf_range(.87,1.11)
		if j==1 or j==count-1:scale_*=.765
		if r.special==10 and kind==BYPASS and (j==2 or j==count-2):scale_*=.93
		var radius_x=radius*g.randf_range(.91,1.27)*scale_
		var radius_z=radius*g.randf_range(.97,1.16)*scale_
		# Rotate long axes along the contour rather than turning every
		# landing into a flat round drum. Keep the take-off distance fair.
		var isle=_cap(r,w,p,radius_x,radius_z,kind)
		var along=pieces[mini(64,phase+1)]-pieces[maxi(0,phase-2)]
		var tilt=atan2(-along.z,along.x)
		var turn=sin(.37*isle.seed)
		if r.special==8:
			isle.rx*=.98+.21*turn
			isle.rz*=1.09+.19*sin(2.8*j+t)
			isle.angle=tilt+isle.angle*.46
			isle.hy*=1.05+.43*turn
		elif r.special==9:
			isle.angle=tilt+.47*isle.angle
			isle.rx*=1.06+.04*turn
			isle.rz*=maxf(.49,1.+.53*turn)
			isle.hy*=1.36+.85*turn if kind==PRIMARY else .78
			if kind==PRIMARY:isle.p.y+=.28+2.27*smoothstep(.02,.96,turn)
		else:
			isle.angle=tilt+.48*isle.angle
			isle.rx*=1.04+.06*turn
			isle.rz*=.89+.39*turn
			isle.hy*=1.75+.72*cos(.49*isle.seed)
			if kind==PRIMARY:isle.p.y+=1.73*sin(t*TAU)
		route.append(isle.id)
	route.append(b)
	return route

func _cap(r,w,p:Vector3,rx:float,rz:float,role:int,tag=""):
	if tag.is_empty():tag=["cap","isle","spire"][r.special-8]
	var thick=g.randf_range(.56,1.1)
	if role==SCATTER:
		thick=minf(rx,rz)*g.randf_range(.33,.93)
		if tag=="trunk":thick=minf(thick,1.5)
	var ground=w.bottom-4.
	var data={"p":p,"rx":rx,"rz":rz,"role":role,"id":w.islands.size(),"hy":thick,
		"angle":g.randf_range(-1.6,1.6),"seed":g.randi_range(10003,113945909),"tag":tag,"low":ground,
		"hub":false,"hot":r.special==9 and p.y<w.water+2.85 and role==BYPASS}
	if r.special==10 and tag=="spire" and data.seed%4!=0:
		# In the upper wind belt the undersides are eroded into free keels,
		# leaving genuine empty space rather than shafts down to the floor.
		data.low=p.y-5.7-6.2*(.5+.5*sin(float(data.seed)))
	w.islands.append(data)
	return data

func _survey_rock(t):
	var stone=Tor.new()
	stone.build(t.p-U*t.hy,t.rx,t.rz,t.hy,t.angle,t.seed,t.low,t.tag,t.get("apron",INF))
	return stone

func _fit_reaches(r,w):
	# Keep the long side of each fork a demanding dry alternative. The
	# optional route may take the wind, low tide or a spring to complete.
	# Measure true convex supports along each crossing, including yaw,
	# rather than subtracting the two nominal radii from the distance.
	var probes=[]
	for t in w.islands:probes.append(_survey_rock(t))
	for path in [w.route,w.fastest]:
		var normal=path==w.route
		for j in range(1,path.size()):
			var a=w.islands[path[j-1]]
			var b=w.islands[path[j]]
			var step=b.p-a.p
			step.y=0.
			var direction=step.normalized()
			var start=probes[a.id].rim(b.p)
			var finish=probes[b.id].rim(a.p)
			var gap=direction.dot(finish-start)
			var rise=finish.y-start.y
			var limit=4.15 if normal else 4.72
			if rise>1.2:limit-=.43
			if r.special==8 and rise>.48:limit-=.31
			if gap>limit or gap<-.75:
				# Adjust one shoulder at a time; avoid a single gap turning
				# both of its neighbours into a continuous pavement.
				var left=gap-limit if gap>limit else gap+.15
				for t in [b,a]:
					if t.hub:continue
					var axis=absf((probes[t.id].rim(t.p+direction*12.)-t.p).dot(direction))
					var scale_=clampf(1.+left/maxf(1.,axis),.81,1.245)
					t.rx*=scale_
					t.rz*=scale_
					probes[t.id]=_survey_rock(t)
					left-=axis*(scale_-1.)
					if absf(left)<.02:break
			start=probes[a.id].rim(b.p)
			finish=probes[b.id].rim(a.p)
			gap=direction.dot(finish-start)
			if finish.y-start.y>.44:
				# The lip should meet the high hand of a jump. Keep an
				# eroded gap below and let the player climb the remaining wall.
				var offset=clampf(1.20-maxf(0.,gap-2.10)*.56,-.46,1.20)
				if r.special==8:offset=maxf(offset,.49)
				var apron=start.y+offset
				if probes[b.id].sill>apron-.24:
					b["apron"]=minf(apron,b.get("apron",INF))

func _mask_forks(r,w):
	# Forest buttresses and fractured shields interrupt sightlines across the
	# two branches. Search the space between the surveyed legs, never their
	# entrances, landings or the moving seat's envelope.
	var rng=RandomNumberGenerator.new()
	rng.seed=r.terrain_seed*2903+(w.k+5)*38723
	for pair in w.forks:
		var a=w.islands[pair[0][0]].p
		var b=w.islands[pair[0][-1]].p
		var best=Vector3.ZERO
		var width=3.05
		for sample in 31:
			var t=rng.randf_range(.24,.8)
			var c=pair[0]
			var d=pair[1]
			var u=w.islands[c[roundi(t*(c.size()-1))]].p
			var v=w.islands[d[roundi(t*(d.size()-1))]].p
			var p=u.lerp(v,rng.randf_range(.34,.65))
			var margin=13.0
			for i in w.islands:
				var gap=Vector2(p.x-i.p.x,p.z-i.p.z).length()
				margin=minf(margin,(gap-maxf(i.rx,i.rz)*1.21-1.84)/1.21)
				if margin<width:break
			if margin<=width:continue
			for fork in w.forks:
				for route in fork:
					for j in range(1,route.size()):
						margin=minf(margin,(_distance(w.islands[route[j-1]].p,w.islands[route[j]].p,p)-3.13)/1.31)
			if not w.mail_cable.is_empty():
				margin=minf(margin,(_distance(w.mail_cable.a,w.mail_cable.b,p)-3.12)/1.29)
			if margin<=width or _distance(a,b,p)>32.:continue
			width=margin
			best=p
		if width<=3.05:continue
		var n=3 if r.special!=8 else 1
		var side=(b-a).normalized()
		side.y=0
		for j in n:
			var section=best
			var radius=minf(9.4 if r.special!=8 else 6.32,width)
			var ratio=1. if j==0 else .6
			if j>0:section+=side*(radius*.69*(1. if j==1 else -1.))
			section.y+=rng.randf_range(16.,39.)*ratio*[1.,.68,1.18][r.special-8]
			var tag="trunk" if r.special==8 else "bulk"
			var needle=_cap(r,w,section,radius*ratio*.86,radius*ratio*.73,SCATTER,tag)
			needle.hy*=1.28
			if tag=="trunk":w.trunks.append(needle.id)

func _scatter(r,w):
	var count=clampi(roundi(r.dry_span(w.k)*.36),27,77)
	for i in count*11:
		if count<=0:break
		var p=Vector3(g.randf_range(-107.,107.),0.,-g.randf_range(w.approach+1.,w.exit-1.))
		var tall=i%5<2
		var scale_=g.randf_range(2.67,7.25) if tall else g.randf_range(1.4,5.68)
		var valid=true
		for isle in w.islands:
			var delta=Vector2(isle.p.x-p.x,isle.p.z-p.z).length()
			if delta<maxf(isle.rx,isle.rz)+scale_+(2.8 if tall else .65):
				valid=false
				break
		if not valid:continue
		for fork in w.forks:
			if not valid:break
			for route in fork:
				if not valid:break
				for j in range(1,route.size()):
					var a=w.islands[route[j-1]].p
					var b=w.islands[route[j]].p
					if _distance(a,b,p)<scale_+3.15:
						valid=false
						break
		if not valid:continue
		if not w.mail_cable.is_empty() and _distance(w.mail_cable.a,w.mail_cable.b,p)<scale_+2.03:continue
		var t=(-p.z-w.approach)/(w.exit-w.approach)
		var y=lerpf(r._camp_y[w.k],w.crest,t)
		var tag=""
		if tall:
			p.y=y+g.randf_range(13.,38.)*(.56 if r.special==9 else 1.)
			tag="trunk" if r.special==8 else "bulk"
		else:
			p.y=y+g.randf_range(-2.,5.69)
			if r.special==9:p.y=maxf(p.y,w.water+1.6)
		var stone=_cap(r,w,p,scale_,scale_*g.randf_range(.81,1.26),SCATTER,tag)
		if tag=="trunk":w.trunks.append(stone.id)
		count-=1

static func _distance(a:Vector3,b:Vector3,p:Vector3)->float:
	var d=Vector2(b.x-a.x,b.z-a.z)
	var q=Vector2(p.x-a.x,p.z-a.z)
	return (q-d*clampf(q.dot(d)/maxf(.01,d.length_squared()),0.,1.)).length()

func _cable(r,w):
	# Connect nonconsecutive islands where the usual path turns aside.
	# This leaves any low stepping stones under the line fully playable.
	var candidates=[]
	for i in range(w.route.size()-2):
		for step in [3,2]:
			if i+step>=w.route.size():continue
			var a=w.islands[w.route[i]]
			var b=w.islands[w.route[i+step]]
			var dist=a.p.distance_to(b.p)
			if dist<16. or dist>34.:continue
			var score=dist*.57+minf(a.rx,b.rx)+minf(a.rz,b.rz)
			if b.p.y<a.p.y-.4 or b.p.y>a.p.y+4.1:continue
			var clear=true
			for j in w.islands:
				if j.id==a.id or j.id==b.id:continue
				if _distance(a.p,b.p,j.p)>maxf(j.rx,j.rz)*1.45+.65:continue
				var u=clampf((j.p-a.p).dot(b.p-a.p)/(dist*dist),.0,1.)
				if j.p.y+maxf(.0,(b.p.y-a.p.y)*j.rx/dist)>lerpf(a.p.y,b.p.y,u)+.12:
					clear=false
					break
				score+=3.
			if not clear:continue
			if maxf(b.rx,b.rz)*absf(a.p.y-b.p.y)/dist>.78:continue
			if i<2:score-=6.
			if i+step>w.route.size()-3:score-=3.
			candidates.append([score,a.p,b.p])
	if not candidates.is_empty():
		candidates.sort_custom(func(a,b):return a[0]>b[0])
		w.mail_cable={"a":candidates[0][1],"b":candidates[0][2]}

func areaways(r,w):
	# Launch and land on open ground, never inside a buried base column.
	var ids=w.route
	var step_points=[]
	for id in ids:
		var q=w.islands[id]
		step_points.append(q.p)
	return step_points

func activate(r):
	ranges.clear()
	by_index.clear()
	jump_to.clear()
	drafts.clear()
	pollen.clear()
	pulses.clear()
	for w in r.walls:
		if not w.has("basin_kind"):continue
		ranges.append(w)
		for item in w.islands:
			var stone=_survey_rock(item)
			r.tors.append(stone,item.tag)
			by_index[stone.idx]=[w.k,item.id]
			item["tor"]=stone.idx
		# Record the exact source/destination for diagnostics and the optional
		# guide. Gameplay itself uses only the real rim and contact triangles.
		if not w.get("cabled",false):_test_line(r,w)
		lay_features(r,w)
		var source=-1
		for id in w.route:
			var landing=w.islands[id]
			if source>=0:jump_to[landing.p]=[w.islands[source].tor,landing.tor]
			source=id

func lay_features(r,w):
	# Derive the visual and physical centres from the same surveyed surfaces.
	# They do not write back into the route file or consume the map RNG.
	for i in w.islands:
		if i.role==SCATTER or i.hub:continue
		if w.basin_kind==8 and (i.role==BYPASS or (i.seed%4)==1):
			pollen.append([i.p,clampf(minf(i.rx,i.rz)*.42,1.28,2.14),i.tor])
		elif w.basin_kind==9 and i.hot:pulses.append([i.p,w,i.tor])
	if w.basin_kind!=10:return
	for pair in w.forks:
		var branch=pair[1]
		for j in range(1,branch.size(),2):
			var a=w.islands[branch[j-1]]
			var b=w.islands[branch[j]]
			var ta=r.tors.list[a.tor]
			var tb=r.tors.list[b.tor]
			var first=ta.rim(b.p)
			var last=tb.rim(a.p)
			var mid=first.lerp(last,.5)
			if r.roof(mid+U*1.7)<mid.y+7.:continue
			drafts.append([mid,2.85,first.direction_to(last),w.k])

func bloom(pos:Vector3)->bool:
	for f in pollen:
		var diff:Vector3=f[0]-pos
		if absf(diff.y)<.46 and diff.x*diff.x+diff.z*diff.z<=f[1]*f[1]:return true
	return false

func gust(pos:Vector3)->bool:
	for f in drafts:
		var diff:Vector3=f[0]-pos
		if diff.y<8.8 and diff.y> -3.6 and diff.x*diff.x+diff.z*diff.z<=f[1]*f[1]:return true
	return false

func _test_line(r,w):
	var cables=preload("res://mail_cables.gd")
	w["cabled"]=true
	if not w.mail_cable.is_empty():
		if not cables._plan(r,w.k,0,w.mail_cable).is_empty():return
	var options=[]
	for seq in [w.route,w.fastest]:
		for i in seq.size()-1:
			var a=w.islands[seq[i]]
			if not stable(r,a.p):continue
			for j in range(i+1,mini(seq.size(),i+5)):
				var b=w.islands[seq[j]]
				var span=a.p.distance_to(b.p)
				if span<9. or span>36. or absf(a.p.y-b.p.y)>5.:continue
				if not stable(r,b.p) or b.p.z>a.p.z+2.:continue
				var gain=b.p.y-a.p.y
				var rank=span+clampf(gain,-3.,1.45)*3.+minf(a.rx,b.rx)+((8. if j-i>1 else 0.))
				if i<1 or j==seq.size()-1:rank-=7.
				options.append([rank,a,b])
	options.sort_custom(func(a,b):return a[0]>b[0])
	w.mail_cable={}
	for option in options:
		var a=option[1]
		var b=option[2]
		var item={"a":a.p,"b":b.p}
		if cables._plan(r,w.k,0,item).is_empty():continue
		w.mail_cable=item
		# A relocated winch must not hide a parcel or a collectible stamp.
		for t in r.tiles:
			if t.item==0 or (t.p!=a.p and t.p!=b.p):continue
			for n in range(15):
				var angle=float(n)*.9137
				var q=t.p+Vector3(cos(angle),0.,sin(angle))*2.49
				var m=r.tors.highest(q.x,q.z)
				if absf(m-t.p.y)>.34:continue
				q.y=m
				if r.footing(q).y<.78:continue
				t.p=q
				break
		break

func dock(r):
	# Old grid rows remain stable for save compatibility. Move their actual
	# contents onto the landings, and give every fork an off-route reward.
	var safe_rng=RandomNumberGenerator.new()
	safe_rng.seed=r.terrain_seed*21+9097
	var loot=[1,3,5,1,2,5,7,8,10,12,14,18,20,21,24,27,28,29,31,32]
	r.hazards=r.hazards.filter(func(t):return not active(r.special,r.tiles[t.id].row/r.length))
	for w in r.walls:
		if not w.has("basin_kind"):continue
		var foot=w.k*r.length
		var pool=[]
		var available=[]
		for t in r.tiles:
			if t.row<=foot or t.row>=foot+r.length:continue
			var frac=(t.row-foot)/float(r.length)
			var seq=w.route if t.lane==0 else w.fastest
			var item=w.islands[seq[clampi(roundi(frac*(seq.size()-1)),0,seq.size()-1)]]
			t.p=item.p
			t.kind="rock" if abs(t.lane)<2 else "cache"
			t["sign"]=false
			pool.append(t)
			t.item=0
		for f in w.forks:
			if f[1].size()>=3:
				var stone=w.islands[f[1][f[1].size()/2]]
				available.append(stone.id)
		for stone in w.islands:
			if stone.role!=SCATTER and not available.has(stone.id):available.append(stone.id)
		var cursor=0
		var placed=[]
		var drop_targets=[]
		for t in pool:
			if t.lane!=0:drop_targets.append(t)
		# Some shoulders in short basins have fewer tile records than islands.
		# Fill the empty outer slots with real caches rather than fake markers.
		for slot in available:
			if cursor>=23:break
			var item=w.islands[slot]
			var pos=item.p
			if r.height_at(pos.x,pos.z)>pos.y+.05:continue
			var occupied=false
			if not w.mail_cable.is_empty() and (pos==w.mail_cable.a or pos==w.mail_cable.b):continue
			for j in placed:
				if j.distance_squared_to(pos)<13.:occupied=true
			if occupied:continue
			var t=drop_targets[cursor]
			t.item=4 if cursor==0 else loot[safe_rng.randi_range(0,loot.size()-1)]
			t.kind="cache" if item.role==BYPASS else "rock"
			t.p=pos
			placed.append(pos)
			cursor+=1
		if cursor<1:push_error("No open landing")
		# Keep pickup rows sorted by the physical world depth. The first tile
		# per row is always reserved for the main camp progress table.
		for t in drop_targets:
			t.row=clampi(r.row_of(t.p.z),foot+1,foot+r.length-1)
		# All four branches still have a stamp even when the old cliff was
		# unable to offer it on a sufficiently horizontal face.
		for t in pool:
			if t.kind=="hazard":t.kind="rock"
	r.posts=r.posts.filter(func(id):return r.tiles[id].sign)
	r.outposts=r.outposts.filter(func(id):return not active(r.special,r.tiles[id].row/r.length))
	r.airways=r.airways.filter(func(id):return not active(r.special,r.tiles[id].row/r.length))
	r.stamps=0
	for t in r.tiles:
		if t.item==4:r.stamps+=1
	r.rows.clear()
	for i in r.end+1:r.rows.append([r.main[i]])
	for t in r.tiles:
		if t.id!=r.main[t.row].id:r.rows[t.row].append(t)

static func surge(w,t:float)->float:
	var local_time=fposmod(t/[17.,16.,12.][w.basin_kind-8]+w.cycle,1.)
	match w.basin_kind:
		8:return .54*sin(TAU*local_time)
		9:return 2.44*smoothstep(.30,.61,local_time)*(1.-smoothstep(.69,.96,local_time))
		_:return 1.83*sin(TAU*local_time)

static func water_level(w,t:float)->float:
	return w.water+surge(w,t)

func spot(r,p:Vector3):
	var k=r._area(-p.z)
	var w=r.walls[k]
	if not w.has("basin_kind") or -p.z<w.approach-6. or -p.z>w.exit+6.:return null
	return w

func stable(r,p:Vector3)->bool:
	var w=spot(r,p)
	return w==null or p.y>w.water+[.87,2.7,3.0][w.basin_kind-8]

func check(p,r,dt:float)->bool:
	var w=spot(r,p.p)
	if w==null or p.rope>=0 or p.state=="sit":
		p.basin_time=0.
		return false
	var y=water_level(w,r.live_time)
	var pos=p.p
	var diff=pos.y-y
	if w.basin_kind==10:
		# The cloud deck is far enough below the lowest pier to allow
		# a deliberate leap, a low glide and a final grip on the rim.
		if diff<0.:
			p._fall(r,"落入云海")
			return true
		if p.ground<0 and p.wall<0 and p.v.y<0. and diff<4.5:
			p.field_warning="即将落入云海"
			p.field_time=.3
		return false
	if diff>.1:
		p.basin_time=0.
		if w.basin_kind==9 and pos.y<w.water+2.55 and p.ground>=0:
			var f=fposmod(r.live_time/16.+w.cycle,1.)
			if f>.22 and f<.64:
				p.field_warning="热潮将淹没低岩"
				p.field_time=.32
		return false
	p.basin_time+=dt
	if w.basin_kind==8:
		p.field_warning="孢浆沾身"
		p.field_time=.36
		var immune=p.antidote>0. or p.climate_guard>0.
		if not immune:
			p.bloom=minf(100.,p.bloom+dt*19.)
			p.spend(dt*7.)
		if diff< -1.34 or p.basin_time>(2.35 if immune else 1.05):
			p._fall(r,"陷进孢浆")
			return true
	else:
		p.field_warning="热潮没过脚边"
		p.field_time=.35
		if p.invul<=0. and p.climate_guard<=0.:
			p.heat=minf(100.,p.heat+dt*38.)
			p.spend(dt*13.)
		if diff< -1.15 or p.basin_time>1.23:
			p._fall(r,"跌进熔流")
			return true
	return false

