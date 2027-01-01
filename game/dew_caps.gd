extends RefCounted
## Wet moss and dry pores share the real cap surface. The player can cross
## without supplies by letting the puff settle before pushing off again.
const U=Vector3.UP
const X=Vector3.RIGHT
const H=Vector3(1.,0.,1.)
const QUIET=.47
const CHAIN=3.05
const Shapes=preload("res://hazard_shapes.gd")

static func _spot(r,t,point:Vector3,radius:float)->bool:
	for i in 9:
		var probe=point if not i else point+X.rotated(U,TAU*i/8.)*radius
		var band=t.span(probe)
		if band.y< -8000 or t.normal.y<.82:return false
		probe.y=band.y
		if r.tors.underfoot(probe)!=t or r.roof(probe)<probe.y+1.89:return false
		if r.height_at(probe.x,probe.z)>probe.y-.16:return false
	return true

static func grow(r):
	if r.special!=8 or r.crossings==null or not r.get_meta("solo_field",false):return
	var caps={}
	for w in r.crossings.ranges:
		for stone in w.islands:
			if stone.tag!="cap":continue
			var t=r.tors.list[stone.tor]
			var damp=Vector3.INF
			var rad=minf(stone.rx,stone.rz)
			var size=clampf(rad*.329,1.04,2.16)
			# Gold pollen is a trampoline. Keep the mint plants on other caps.
			if stone.hub or (rad>2.64 and stone.seed%3==0 and not r.crossings.bloom(t.top[0])):
				for n in 7:
					var turn=stone.seed*.07+n*2.4
					var test=t.top[0]+X.rotated(U,turn)*(rad*(.18 if stone.hub else .23) if n<6 else .0)
					if not _spot(r,t,test,size):continue
					test.y=t.span(test).y
					damp=test
					break
			caps[stone.tor]={"dew":damp,"radius":size,"seed":stone.seed,"bound":rad}
	r.set_meta("dew_caps",caps)

static func contact(r,rock,pos:Vector3)->int:
	if rock==null or not r.has_meta("dew_caps"):return 0
	var s=r.get_meta("dew_caps").get(rock.idx)
	if s==null or absf(rock.span(pos).y-pos.y)>.22:return 0
	if s.dew.is_finite() and ((s.dew-pos)*H).length_squared()<=s.radius*s.radius:return 2
	return 1

static func recover(a,r,rock,dt:float,moving:bool,base:float)->float:
	var kind=contact(r,rock,a.p)
	if kind==0:return base
	if kind==2:
		if not a.dew_touch:a.action.emit("dew",a.p)
		a.dew_touch=true
		a.spore_rush=0.
		a.bloom=maxf(0.,a.bloom-dt*(8. if moving else 18.))
		return base+(5. if moving else 10.)
	a.dew_touch=false
	if a.quiet_stance>=QUIET:
		a.spore_rush=0.
		a.bloom=maxf(0.,a.bloom-dt*4.25)
	if not moving or a.mode==0 or a.climate_guard>0. or a.antidote>0.:return base
	# No extra tax on waiting, eating or walking the dry stretch slowly.
	return base*.21 if a.v.length_squared()>6.25 else base

static func takeoff(a,r):
	if a.ground<0 or r.tors==null or not r.has_meta("dew_caps"):return
	var kind=contact(r,r.tors.underfoot(a.p),a.p)
	if kind!=1 or a.cap_power or a.spring or a.antidote>0. or a.climate_guard>0.:
		a.spore_rush=0.
		return
	if a.spore_rush>0.:
		var extra=2. if a.mode==0 else 5.
		# A fresh jump never removes the last usable point on its own.
		if a.bloom<72. and a.max_stam()>5.:
			a.bloom=minf(72.,a.bloom+(4. if a.mode==0 else 11.))
		a.spend(minf(extra,maxf(0.,a.stam-8.)))
		a.action.emit("spore_step",a.p)
	a.spore_rush=CHAIN

static func _touch(t,at:Vector3,raise_by:float=.031)->Vector3:
	var h=t.span(at).y
	at.y=h+raise_by if h> -8000. else at.y
	return at

static func _moss(b,t,s):
	var radius=s.radius
	var at=s.dew
	var c=_touch(t,at,.036)
	var edge=[]
	var middle=[]
	var shade=[]
	var leaf=[]
	var spin=s.seed*.0012
	for i in 23:
		var phase=spin+TAU*i/23.
		var d=X.rotated(U,phase)
		var rad=radius*(.915+.083*sin(5.*phase)+.045*cos(9.*phase)+.052*sin(phase*3.))
		edge.append(_touch(t,at+d*rad,.022))
		middle.append(_touch(t,at+d*rad*(.66+.106*sin(phase*7.)),.041))
		shade.append(Color("35786a").lerp(Color("386141"),.46+.4*cos(phase*3.)))
		leaf.append(Color("afae46").lerp(Color("6e9e56"),.5+.48*sin(i*3.39)))
	for i in 23:
		var k2=(i+1)%23
		var a=edge[i]
		var z=edge[k2]
		var s1=middle[i]
		var s2=middle[k2]
		b.wash(a,z,s2,leaf[i],leaf[k2],shade[k2])
		b.wash(s2,s1,a,shade[k2],shade[i],leaf[i])
		b.wash(s1,s2,c,shade[i],shade[k2],Color("71a57b"))
		var blade=(z-a)*.26
		var fringe=s1.lerp(a,.75)+U*.019
		b.wash(fringe-blade,fringe+blade,_touch(t,a.lerp(c,-.14),.033),shade[i],leaf[i],Color("849246"))
		if i%4==0 or i==14:
			var out=(a-c).normalized()
			var right=U.cross(out)
			var base=_touch(t,c.lerp(a,.76+.137*cos(i*4.)),.044)
			for k in 4:
				var arm=right.rotated(U,k*1.57+.51*sin(k+i))
				var tip=base+U*(.144+.096*sin(k+i))+arm*(.102+.108*radius)
				b.leaf(base,tip,U.cross(arm)*.094,U*.054,Color("99d577") if k%2 else Color("59baa1"))
			b.egg(base+U*.135,Vector3(.057,.08,.057),Color("a1f6e3"),5)
	for m in 12:
		var d=X.rotated(U,spin+m*1.65)
		var side=d.cross(U)
		var start=_touch(t,c+d*(.14+.47*sin(m*3.4)**2)*radius,.061)
		b.leaf(start,start+d*.102+side*.13,side*.044,U*.022,Color("afd783") if m%3 else Color("83d9ad"))
	for j in 3:
		var tip=_touch(t,c+X.rotated(U,s.seed*.3+j*2.36)*radius*(.19+.16*j),.124)
		var q=.125 if j==0 else .072
		b.egg(tip,Vector3(q,q*.94,q),Color("67ded4"),6)
		b.egg(tip+Vector3(q*.4,q*.69,q*.28),Vector3.ONE*q*.28,Color("f2fff1"),4)

static func _flecks(b,t,s):
	var c=t.top[0]
	for i in 9:
		var d=X.rotated(U,s.seed*.171+i*2.398)
		var right=U.cross(d)
		var p=c+s.bound*(.39+.19*sin(i*4.87))*d
		if s.dew.is_finite() and ((p-s.dew)*H).length()<s.radius+.29:continue
		if t.span(p).y< -8000.:continue
		var q=_touch(t,p,.024)
		if t.normal.y<.85:continue
		for k in 3:
			var o=q+(k-1)*right*.117+d*(.1*cos(i+k))
			var size=.059+.048*sin(k*.68+i*2.8)**2
			var a=_touch(t,o,.022)
			b.wash(a+right*size,a-d*(size*1.82),a-right*size,Color("e59a54"),Color("fff1ba"),Color("e79e50"))
			b.wash(a-right*size,a+d*size,a+right*size,Color("e59a54"),Color("ffe5a2"),Color("e79e50"))

static func draw(parent,r,mat):
	if not r.has_meta("dew_caps"):return
	var caps=r.get_meta("dew_caps")
	var groups={}
	for id in caps:
		var data=caps[id]
		var rock=r.tors.list[id]
		var key=Vector3i((rock.center/13.).floor())
		if not groups.has(key):groups[key]=[rock.center,Shapes.new()]
		var batch=groups[key][1]
		if data.dew.is_finite():_moss(batch,rock,data)
		_flecks(batch,rock,data)
	for g in groups.values():
		var model=g[1].emit(parent,mat,"DewAndPores")
		if model!=null:parent.quiet.append([g[0],model])
