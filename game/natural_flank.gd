extends RefCounted
## Find a crack or a rain lip from the visible side of a physical outcrop.
## The chosen edge, outward normal and surveyed floor travel with the site.
## Neither camera state nor an intended route participates in the selection.
const Region=preload("res://natural_region.gd")
const UP=Vector3.UP
const FLAT=Vector3(1.,0.,1.)
const NUMBER=[13,9,20,17,14,9,15,11,13,9,12]
const FALLS=[0,0,3,0,0,0,0,0,0,0,0]
var sectors=[]
var falls=[]

func seed_faces(r,garden):
	if r.tors==null:return
	var key=Region.field_seed(r,10435)
	var rand=RandomNumberGenerator.new()
	var clips=[[],[],[],[]]
	for t in r.tors.list:
		if t.edge.size()<5 or t.bound<1.68 or absf(t.center.x)>106.:continue
		if r.tors.tags[t.idx] in ["trunk","spire","cap","isle","sail"]:continue
		if t.center.z> -4. or t.center.z< -r.DEPTH+2.:continue
		var k=r._area(-t.center.z)
		var start:Vector3=r.camps[k].p
		if t.center.y<start.y-19.:continue
		var weight=-999.
		var best={}
		rand.seed=key+7547*t.idx
		for i in t.edge.size():
			var a=t.top[t.edge[i]]
			var b=t.top[t.edge[(i+1)%t.edge.size()]]
			var c=t.bottom[t.edge[i]]
			var e=t.bottom[t.edge[(i+1)%t.edge.size()]]
			var mid=a.lerp(b,.5)
			var width=((b-a)*FLAT).length()
			if width<.61:continue
			var to_valley=((start-mid)*FLAT).normalized()
			var across=((b-a)*FLAT)/width
			var n=UP.cross(across)
			if n.dot(mid-t.center)<0.:n=-n
			var albedo=n.dot(to_valley)
			var light=.31*albedo+.5*n.z
			if light<-.09:continue
			var y=mid.y-maxf(r.height_at(mid.x,mid.z),(c.y+e.y)*.5)
			if y<.61:continue
			var q=mid+n*.11-UP*.29
			var rate=light+.21*log(1.+width)+rand.randf()*.52+.066*minf(10.,y)
			if rate<=weight or r.camera_blocked(q):continue
			var drop=maxf(r.height_at(q.x,q.z),r.upper_floor(q))
			if drop>q.y-.42:continue
			var share=clampf((mid.y-drop)*.5,.51,1.81)
			var check=mid+n*.08-UP*share
			if r.camera_blocked(check):continue
			weight=rate
			best={"id":t.idx,"a":a,"b":b,"n":n,"t":across,"w":width,"span":minf(y,mid.y-drop),
				"at":mid,"floor":drop,"view":albedo,"part":k,"power":.0,"key":rand.randi()}
		if best.is_empty():continue
		var p:Vector3=best.at
		var local=(p-start).length()
		var norm=clampf((start.z-p.z)/(start.z-r.camps[k+1].p.z),0.,1.)
		var offset=absf(p.x-lerpf(start.x,r.camps[k+1].p.x,norm))
		var entrance=1.-smoothstep(7.5,38.,local)
		best["rank"]=weight*.82+rand.randf()*.86+entrance*1.54-.016*offset
		clips[k].append(best)
	for k in 4:
		var group=clips[k]
		group.sort_custom(func(a,b):return a.rank>b.rank)
		var falls_left=FALLS[r.zone]
		if falls_left and garden.mood==3:falls_left+=1
		for u in group:
			if falls_left<=0:break
			if u.w<.92 or u.span<2.35 or u.view<.25:continue
			if not _space(u.at,18.5):continue
			var result=_stream(r,u)
			if result.is_empty() or garden.occupied(result.p,.71):continue
			u["river"]=result
			u.power=1.
			falls.append(result)
			sectors.append(u)
			garden.keepouts.append([result.p,result.half+.54])
			falls_left-=1
		var amount=NUMBER[r.zone]+(3 if garden.mood in [1,2] else 0)
		for u in group:
			if u.power>0. or not _space(u.at,5.1):continue
			sectors.append(u)
			amount-=1
			if amount<=0:break

func _space(p:Vector3,d:float)->bool:
	for site in sectors:
		if absf(site.at.z-p.z)<d and site.at.distance_squared_to(p)<d*d:return false
	return true

func _stream(r,face)->Dictionary:
	var top=face.at+face.n*.143
	var floor_y=maxf(r.height_at(top.x,top.z),r.upper_floor(top-UP*.47))
	var bottom=Vector3(top.x,floor_y,top.z)
	var length=top.y-bottom.y
	if length<2.83 or length>20.:return {}
	if r.roof(bottom)<top.y-.15 or r.footing(bottom).y<.73:return {}
	# This pool is optional, but a courier should be able to actually pause
	# under the middle third of the curtain. The outer jets may hit a slope.
	for near in [-.16,.0,.16]:
		for along in [.19,.42]:
			var step=bottom+face.n*along+face.t*near
			step.y=maxf(r.height_at(step.x,step.z),r.upper_floor(step+UP*.25))
			if absf(step.y-floor_y)>.293 or r.footing(step).y<.76:return {}
			if r.camera_blocked(step+UP*1.38) or r.roof(step)<step.y+1.98:return {}
	for edge in [1.,.66,.4]:
		var half=minf(1.68,face.w*.375)*edge
		if half<.32:continue
		var valid=true
		var level=[]
		for lane in [-1.,-.5,.0,.5,1.]:
			var q=top+face.t*half*lane
			var y=maxf(r.height_at(q.x,q.z),r.upper_floor(q-UP*.41))
			var real=lerpf(face.a.y,face.b.y,.5+half*lane/face.w)
			var foot=Vector3(q.x,y,q.z)
			if absf(y-floor_y)>.63 or real-y<1.88 or r.roof(foot)<real-.31 or r.camera_blocked(foot+UP*1.43):
				valid=false
				break
			level.append([real,y])
		if valid:return {"q":top,"p":bottom,"half":half,"n":face.n,"t":face.t,"h":level,"id":face.id}
	return {}

func touch(p:Vector3,h:float,extra:float)->bool:
	for f in falls:
		var d=p-f.p
		if absf(d.z)>f.half+1.46 or absf(d.x)>f.half+1.46:continue
		var side=d.dot(f.t)
		if absf(side)>f.half+extra:continue
		var u=clampf(side/f.half*2.+2.,.0,3.9999)
		var i=floori(u)
		var low=lerpf(f.h[i][1],f.h[i+1][1],u-i)
		var high=lerpf(f.h[i][0],f.h[i+1][0],u-i)
		if p.y>high-.03 or p.y+h<low-.14:continue
		var dist=d.dot(f.n)
		var splash=.56 if p.y<low+.31 else .22
		if dist>=-.124-extra and dist<=splash+extra:return true
	return false
