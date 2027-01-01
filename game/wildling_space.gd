extends RefCounted
## Soft bodies in the same metre coordinates used by Pilot and ForageWalk.
## Only stop inward motion. No forced displacement at cliff edges, no
## support under the courier and no collision with decorative wing tips.
const H=Vector3(1,0,1)
const R=[.343,.235,.258,.261,.244,.247,.341,.279,.274,.329,.261]
const LOW=[0.,.726,0.,0.,.844,.284,0.,0.,0.,0.,.291]
const HIGH=[.485,1.169,.524,.596,1.274,.824,.578,.473,.762,.535,.889]
const BOOTS=.314

static func same_level(foot:Vector3,s,z:int)->bool:
	var base:float=s.at.y+s.mind.lift
	return foot.y+.035<base+HIGH[z] and foot.y+1.52>base+LOW[z]

static func slide(w,p:Vector3,v:Vector3,dt:float)->Vector3:
	if dt<=0.:return v
	var z:int=w.zone
	var radius:float=BOOTS+R[z]
	var reach=radius+v.length()*dt
	for s in w.sites:
		if not s.animal:continue
		var delta:Vector3=(p-s.at)*H
		var d2=delta.length_squared()
		if d2>reach*reach or d2<.000001 or delta.dot(v)>=0. or not same_level(p,s,z):continue
		var d=sqrt(d2)
		var n=delta/d
		var inside=-v.dot(n)-maxf(0.,d-radius)/dt
		if inside>0.:v+=n*inside
	return v

static func near(foot:Vector3,s,z:int,margin:float)->bool:
	var d:Vector3=(s.at-foot)*H
	var r:float=R[z]+BOOTS+margin
	return d.length_squared()<r*r and same_level(foot,s,z)

static func nearest(j,s,margin:float)->Vector3:
	var z:int=j.r.zone
	var best=Vector3.INF
	if not j.me.lost and not j.me.did_finish and near(j.me.p,s,z,margin):best=j.me.p
	if j.get("crew")!=null:
		for who in j.players:
			if who==j.id:continue
			var a=j.players[who]
			if not a.lost and not a.done and near(a.p,s,z,margin) and a.p.distance_squared_to(s.at)<best.distance_squared_to(s.at):best=a.p
	return best

static func closer(foot:Vector3,s,q:Vector3,z:int)->bool:
	var r:float=R[z]+BOOTS+.026
	var dx:Vector3=(q-foot)*H
	return dx.length_squared()<r*r and dx.length_squared()<((s.at-foot)*H).length_squared() and same_level(foot,s,z)

static func blocked(j,s,q:Vector3)->bool:
	var z:int=j.r.zone
	if not j.me.lost and not j.me.did_finish and closer(j.me.p,s,q,z):return true
	if j.get("crew")!=null:
		for who in j.players:
			if who==j.id:continue
			var a=j.players[who]
			if not a.lost and not a.done and closer(a.p,s,q,z):return true
	var field=j.get("wildlings")
	if field!=null:
		for other in field.sites:
			if not other.animal or other.slot==s.slot:continue
			var gap=q.distance_squared_to(other.at)
			if gap<4.*R[z]*R[z] and gap<s.at.distance_squared_to(other.at):return true
	return false
