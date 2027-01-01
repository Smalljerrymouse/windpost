extends RefCounted
## Coarse rejection test on the *finished* solids. No path, waypoints,
## directions or player state leave this object. A passing result just
## means that a rest-to-rest crossing may exist, not that a pilot made it.
## The independent first-person runs remain the test of play.
const H=Vector3(1,0,1)
const U=Vector3.UP
const STEP=2.16
const TALL=1.72
const DX=[0,-1,1,1,-1,0,-1,1]
const DZ=[1,1,1,0,0,-1,-1,-1]
var r
var origin=Vector3.ZERO
var end=Vector3.ZERO
var depth=0
var across=0
var bins=[]
var cells=[]
var best=9999.
var visits=0
var index=0
var scanned=0
var limit=0.
var ball=Vector3.ZERO

# There can be a floor and a ledge in one column. Do not turn an
# underpass into a solid or connect the roof directly to its floor.
func _levels(id:int):
	if cells[id]!=null:return cells[id]
	var u=id%across
	var z=id/across
	var x=origin.x+u*STEP
	var y=origin.z-z*STEP
	var p=r.point(x,y)
	var top=p.y
	var layers=[]
	var caps=[]
	var ceiling=10000.
	for t in r.tors.nearby(p):
		var v=t.span(p)
		if v.y<top+.08:continue
		if v.x<ceiling:ceiling=v.x
		caps.append([v.y,v.x,t.normal.y,t])
	if r.grottes!=null or not r.passages.is_empty():
		ceiling=minf(ceiling,r._old_roof(p))
		var y2=r._old_cap(p+U*1200.)
		if y2>top+.07:
			caps.append([y2,r._old_roof(p),.97,null])
	if top+TALL<ceiling:
		layers.append([p,r.normal_at(x,y).y,ceiling,null,9999.])
	for v in caps:
		var air=10000.
		for other in caps:
			if other[0]>v[0]+.003:air=minf(air,other[1])
		if air-v[0]<TALL:continue
		layers.append([Vector3(x,v[0],y),v[2],air,v[3],9999.])
	cells[id]=layers
	scanned+=1
	return layers

func _update(id:int,a,b,gap:float):
	if b[4]<=.01:return
	var y=b[0].y
	var dy=y-a[0].y
	if dy>12.1 or dy< -6.2:return
	if minf(a[2],b[2])<maxf(a[0].y,y)+TALL and absf(dy)>1.1:return
	# The base of an overhanging block must be close enough to grab.
	if dy>1.41 and b[3]!=null and a[3]!=b[3]:
		var lip=b[3].rim(a[0])
		if b[3].sill>a[0].y+2.48 or ((lip-a[0])*H).length_squared()>10.56:return
	var foot=b[1]>.765
	var ascent=dy>gap*.77 or not foot
	var effort=a[4]
	if ascent:
		effort+=maxf(0.,dy)*7.18+gap*2.77+maxf(0.,-dy)*.97
	if effort>limit:return
	if foot:effort=0.
	if effort>b[4]-.51:return
	# Mid-span rejection on thin crests and the lips of low roofs.
	var mid=a[0].lerp(b[0],.5)
	if r.height_at(mid.x,mid.z)>maxf(y,a[0].y)+1.14:return
	var room=r.roof(mid)
	if room<mid.y+1.61:
		if room>mid.y+.02:return
		if b[3]==null and a[3]==null:return
	b[4]=effort
	var range_=((b[0]-end)*H).length()
	# Prefer dry rests with a view towards the far side, but never lock
	# out a detour that heads back across a wall.
	var score=clampi(int((range_+effort*.036+maxf(-4.,end.y-y)*.127)/1.21),0,bins.size()-1)
	bins[score].append([id,b])
	index=mini(index,score)

func inspect(route,k:int,width:float=37.,energy:float=78.)->Dictionary:
	r=route
	var start:Vector3=r.camps[k].p
	end=r.camps[k+1].p
	var left=maxf(r.X0+6.,minf(start.x,end.x)-width)
	var right=minf(-r.X0-6.,maxf(start.x,end.x)+width)
	across=ceili((right-left)/STEP)+1
	depth=ceili((start.z-end.z)/STEP)+7
	origin=Vector3(left,0,start.z+STEP*3.)
	cells.resize(across*depth)
	limit=energy
	bins.resize(across+depth+164)
	for i in bins.size():bins[i]=[]
	var first=across*3+roundi((start.x-left)/STEP)
	for a in _levels(first):
		if absf(a[0].y-start.y)>1.4:continue
		a[4]=0.
		bins[0].append([first,a])
	while index<bins.size() and visits<cells.size()*3:
		if bins[index].is_empty():
			index+=1
			continue
		var entry=bins[index].pop_back()
		var id=entry[0]
		var node=entry[1]
		visits+=1
		var d=end.distance_to(node[0])
		if d<best:
			best=d
			ball=node[0]
		if d<3.75:break
		var x=id%across
		for j in 8:
			if x+DX[j]<0 or x+DX[j]>=across:continue
			var next=id+DZ[j]*across+DX[j]
			if next<0 or next>=cells.size():continue
			for target in _levels(next):
				_update(next,node,target,STEP*(1.414 if DX[j]*DZ[j]!=0 else 1.))
	return {"ok":best<3.75,"scan":scanned,"visits":visits,"left":snappedf(best,.1)}
