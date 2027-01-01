extends RefCounted
## A walk is a spline in the horizontal plane. Its separate progress measure
## is distance walked, not the world Z axis, so a climb can double back.
## Fit only the places that need a handhold, leaving the surrounding rock.
var g=RandomNumberGenerator.new()
var plans=[]
var distances=[]
var elevations=[]
var through=[]
var widths=[]
var tunes=[]

func sketch(r):
	g.seed=r.terrain_seed*65187+13277
	r.notches.resize(r.NZ+1)
	r.contour.resize(r.NZ+1)
	r.safe_line.clear()
	for k in 4:
		var a=Vector2(r._bend[k],r.segment_z[k])
		var b=Vector2(r._bend[k+1],r.segment_z[k+1])
		var w=r.walls[k]
		var span=b.y-a.y
		var shore=r.biome==0 and k==0
		var cave=null
		for arch in r.passages:
			if arch.area==k: cave=arch
		var outer=shore and r.terrain_seed%3==1
		var crosses=cave!=null and ((shore and not outer) or (not shore and span>80. and g.randf()<0.3))
		var anchors=[a]
		var step=g.randf_range(0.13,0.35)
		var side=w.side
		var end_x=w.ledge
		# A long sweep around the nose. Offset the approach and exit
		# independently; the direction is not determined by the camp sign.
		var nose=w.d
		var depart=lerpf(a.x,end_x,step)
		var arrive=lerpf(b.x,end_x,g.randf_range(.18,.53))
		var flip=g.randf()<0.47
		var bend=g.randf_range(11.,32.)*side
		var turnback=span>78. and g.randf()<0.42
		if k==r.citadel:
			anchors=preload("res://citadel.gd").bends(r,w,g)
		elif outer:
			var cliff=-signf(cave.x)*(cave.rim+g.randf_range(1.,6.5))
			anchors.append(Vector2(cliff*.72,g.randf_range(7.,12.)))
			anchors.append(Vector2(cliff,g.randf_range(16.,23.)))
			anchors.append(Vector2(cliff*.78,34.))
			anchors.append(Vector2(cliff+signf(cliff)*g.randf_range(3.,12.),g.randf_range(43.,51.)))
			anchors.append(Vector2(lerpf(cliff,end_x,.37),g.randf_range(62.,74.)))
			anchors.append(Vector2(end_x,clampf(nose,82.,span-25.)))
			anchors.append(Vector2(lerpf(end_x,b.x,.38)+bend*.4,span-12.))
		elif crosses:
			if not shore:
				var lateral=lerpf(a.x,b.x,0.52)-side*clampf(span*g.randf_range(0.18,0.46),18.,42.)
				cave.x=clampf(lateral,-81.,81.)
			var low=-cave.z-cave.l
			var high=-cave.z+cave.l
			var entrance=Vector2(cave.x+g.randf_range(-1.4,1.4),low-3.0)
			var exit=Vector2(cave.x+g.randf_range(-1.2,1.2),high+3.5)
			if low>a.y+33. and not shore:
				anchors.append(Vector2(a.x+bend*g.randf_range(-0.42,0.6),lerpf(a.y,low,.45)))
			anchors.append(entrance)
			anchors.append(Vector2(cave.x,-cave.z))
			anchors.append(exit)
			var distance=b.y-exit.y
			var x=clampf(end_x,-89.,89.)
			if absf(x-exit.x)<20.:x=clampf(x+side*25.,-94.,94.)
			if distance>41.:
				anchors.append(Vector2(lerpf(exit.x,x,.45)-bend*.32,exit.y+distance*.31))
			anchors.append(Vector2(x,exit.y+distance*g.randf_range(.47,.74)))
			if distance>62.:
				anchors.append(Vector2(lerpf(x,b.x,.52)+bend*g.randf_range(-.65,.44),b.y-distance*.17))
		else:
			var low=maxf(a.y+14.,minf(nose-7.,b.y-28.))
			var high=minf(b.y-12.,maxf(nose+8.,a.y+27.))
			var create_spur=g.randf()<0.5
			var elbow=clampf(lerpf(end_x,a.x,0.45)+bend*0.1,-101.,101.)
			var end=clampf(end_x-bend*0.42,-105.,105.)
			if low-a.y>17.:
				anchors.append(Vector2(depart-(bend if flip else -0.64*bend),lerpf(a.y,low,g.randf_range(.36,.63))))
			var pt=Vector2(elbow-bend*.64,low)
			anchors.append(pt)
			if turnback and absf(pt.x-end_x)>25.0:
				anchors.append(Vector2(lerpf(pt.x,end_x,.61),low-g.randf_range(1.7,6.4)))
				w["fold"]=true
			elif high-low>21.:
				anchors.append(Vector2(lerpf(pt.x,end_x,.35),lerpf(low,high,.32)))
			anchors.append(Vector2(end_x,g.randf_range(low+(high-low)*.35,high-3.)))
			if high<b.y-16.:
				anchors.append(Vector2(end+(bend if create_spur else -bend*.72),high+g.randf_range(.4,5.2)))
			if b.y-high>23.:
				anchors.append(Vector2(arrive+bend*(-.83 if create_spur else .77),lerpf(high,b.y,g.randf_range(.36,.67))))
			if high-a.y>28. and b.y-high<24.:
				anchors.append(Vector2(lerpf(end_x,b.x,.57)-.31*bend,b.y-g.randf_range(9.,14.)))
		anchors.append(b)
		# Pick nearby natural patches before altering any rock. Preserve
		# the mouth of a cave and hairpins whose vertical projection folds.
		for i in range(1,anchors.size()-1):
			var p=anchors[i]
			p.x=clampf(p.x,-105.,105.)
			p.y=clampf(p.y,a.y+8.,b.y-8.)
			if k==r.citadel or (crosses and absf(p.y+cave.z)<cave.l+6.) or (outer and p.y<53.):
				anchors[i]=p
				continue
			var fraction=(p.y-a.y)/span
			var target=lerpf(r._camp_y[k],r._camp_y[k+1],fraction)
			if shore: target=lerpf(1.3,r._camp_y[1],clampf((p.y-52.)/(b.y-52.),0.,1.))
			var score=-INF
			var best=p
			for shift in [0.,-2.6,2.6,-5.3,5.3,-8.4,8.4]:
				var alt=Vector2(clampf(p.x+shift,-111.,111.),p.y)
				var height=r.height_at(alt.x,-alt.y)
				var f=r.normal_at(alt.x,-alt.y).y
				var match_=-absf(height-target)*.34+f*4.9-absf(shift)*.27
				if match_>score:
					best=alt
					score=match_
			anchors[i]=best
		if cave!=null and not crosses and not shore:
			var start=INF
			var stop=-INF
			for p in anchors:
				if absf(p.y+cave.z)<cave.l+32:
					start=minf(start,p.x)
					stop=maxf(stop,p.x)
			if start<INF:
				if (start+stop)*.5>=0.0: cave.x=maxf(-114.,minf(start-cave.w*2.1-10.,cave.x))
				else: cave.x=minf(114.,maxf(stop+cave.w*2.1+10.,cave.x))
		through.append(cave if crosses else null)
		var src=_curve(anchors,cave if crosses else null)
		var dist=PackedFloat32Array([0.])
		for i in range(1,src.size()):dist.append(dist[-1]+src[i-1].distance_to(src[i]))
		plans.append(src)
		distances.append(dist)
		tunes.append(g.randf_range(.0,6.28))
		widths.append(g.randf_range(1.53,2.67))
		_height(r,k)

func _curve(anchors,cave):
	var raw=PackedVector2Array()
	raw.append(anchors[0])
	for i in anchors.size()-1:
		var a=anchors[i]
		var b=anchors[i+1]
		var delta=a.distance_to(b)
		var parent=anchors[maxi(0,i-1)]
		var child=anchors[mini(anchors.size()-1,i+2)]
		var forward=(b-parent).normalized()
		var back=(a-child).normalized()
		var c=a+forward*minf(12.6,delta*.293)
		var d=b+back*minf(12.6,delta*.307)
		if cave!=null:
			if absf(a.y+cave.z)<cave.l+5.: c.x=a.x
			if absf(b.y+cave.z)<cave.l+5.: d.x=b.x
		var count=maxi(3,ceili(delta/.94))
		for n in range(1,count+1):
			var p=a.bezier_interpolate(c,d,b,n/float(count))
			if raw[-1].distance_squared_to(p)>.05 or n==count:raw.append(p)
	return raw

func _height(r,k:int):
	var pts=plans[k]
	var dist=distances[k]
	var cave=through[k]
	var lo=0
	var hi=0
	var y0=r._camp_y[k]
	var y1=r._camp_y[k+1]
	var calcs=PackedFloat32Array()
	calcs.resize(pts.size())
	if k==r.citadel:
		var w=r.walls[k]
		var gain=y1-y0
		while lo+1<pts.size() and dist[lo]<w.d-r.segment_z[k]-12.:lo+=1
		hi=pts.size()-1
		while hi>lo+10 and dist[-1]-dist[hi]<r.segment_z[k+1]-w.d-12.:hi-=1
		var enter=y0+gain*g.randf_range(.09,.17)
		var exit=y0+gain*g.randf_range(.902,.958)
		_gradient(r,k,calcs,0,lo,y0,enter)
		_gradient(r,k,calcs,lo,hi,enter,exit)
		_gradient(r,k,calcs,hi,pts.size()-1,exit,y1)
	elif cave!=null:
		while lo+1<pts.size() and pts[lo].y< -cave.z-cave.l-2.6:lo+=1
		hi=lo
		while hi+1<pts.size() and pts[hi].y< -cave.z+cave.l+2.4:hi+=1
		if k!=0 or r.biome!=0:
			var part=(dist[lo]+dist[hi])/(dist[-1]*2.)
			cave.y=lerpf(y0,y1,clampf(part,.24,.74))
		var entry=cave.y+(pts[lo].y+cave.z)*cave.grade
		var exit=cave.y+(pts[hi].y+cave.z)*cave.grade
		_gradient(r,k,calcs,0,lo,y0,entry)
		for i in range(lo,hi+1):calcs[i]=cave.y+(pts[i].y+cave.z)*cave.grade
		_gradient(r,k,calcs,hi,pts.size()-1,exit,y1)
	else:_gradient(r,k,calcs,0,pts.size()-1,y0,y1)
	elevations.append(calcs)

func _gradient(r,k,out,first,last,start_y,end_y):
	var dist=distances[k]
	var pts=plans[k]
	var length=dist[last]-dist[first]
	var low=4.9 if first==0 else 2.5
	var high=length-(5.4 if last==pts.size()-1 else 2.5)
	if high<low+2.0:
		low=.0
		high=maxf(.5,length)
	var rise=end_y-start_y
	var total=0.
	var surges=[]
	var used=[]
	var count=clampi(roundi(rise/g.randf_range(6.7,9.8)),0,ceili((high-low)/11.))
	var ranks=[]
	# Independently locate steep pulls where the unmodified rock already
	# rises. The travel between them stays free to descend through a saddle.
	for i in range(first+2,last-2,2):
		var s=dist[i]-dist[first]
		if s<low+3. or s>high-3.:continue
		var a=pts[i-2]
		var b=pts[i+2]
		var gain=r.height_at(b.x,-b.y)-r.height_at(a.x,-a.y)
		var score=clampf(gain,-8.,13.)+g.randf_range(0.,9.)
		ranks.append(Vector2(score,s))
	ranks.sort_custom(func(a,b):return a.x>b.x)
	for pair in ranks:
		if surges.size()>=count:break
		var at=pair.y
		var clear=true
		for prev in used:
			if absf(prev-at)<10.1:clear=false
		if not clear:continue
		var gain=g.randf_range(3.9,7.75)
		var half=g.randf_range(.71,2.36)
		total+=gain
		surges.append(Vector3(at-half,at+half,gain))
		used.append(at)
	var tune=tunes[k]
	var ripple=g.randf_range(.082,.171)
	var dip=g.randf_range(0.13,0.83)
	var hollow=clampf(g.randf_range(4.5,11.5),.7,length*.072)
	var avg=(rise-total)/(high-low)
	for i in range(first,last+1):
		var s=dist[i]-dist[first]
		var t=clampf((s-low)/(high-low),.0,1.)
		var value=start_y+t*(rise-total)
		for cliff in surges:value+=cliff.z*smoothstep(cliff.x,cliff.y,s)
		var falloff=smoothstep(0.0,10.,s-low)*smoothstep(0.0,10.,high-s)
		var ripples=1.98*sin(s*ripple+tune)+1.04*sin(s*.243+tune*.7)
		var q=pts[i]
		var landscape=4.3*r.terrain_noise.get_noise_2d(q.x,-q.y)+2.85*r.hill_noise.get_noise_2d(q.x,-q.y)
		var notch=hollow*(1.0-smoothstep(.0,clampf(length*.15,7.,21.),absf(s-length*dip)))
		if rise<4.:falloff*=0.16
		out[i]=value+(ripples+landscape-notch)*falloff*clampf((.84-avg)*1.85,.26,1.06)

func fit(r):
	var total=r.values.size()
	var weights=PackedFloat32Array()
	var target=PackedFloat32Array()
	var cross=PackedFloat32Array()
	var spread=PackedFloat32Array()
	var channel=PackedFloat32Array()
	for array in [weights,target,cross,spread,channel]:array.resize(total)
	weights.fill(INF)
	# A cell is projected onto the closest trail segment, including on the
	# sideways crossings. A single function of depth cannot do this.
	for k in 4:
		var pts=plans[k]
		var dist=distances[k]
		var ys=elevations[k]
		var tune=tunes[k]
		var marks=[]
		var previous=0
		var next_mark=g.randf_range(2.15,3.72)
		var last_steep=-12.
		var w=r.walls[k]
		for i in range(1,pts.size()):
			var a=pts[i-1]
			var b=pts[i]
			var s=dist[i]
			var vec=b-a
			var tangent=vec.normalized()
			var size=maxf(.01,vec.length())
			var normal=Vector2(-tangent.y,tangent.x)
			var ypos=ys[i-1]
			var dy=(ys[i]-ypos)/size
			if dy>1.23 and s>last_steep+8.5:
				w.cuts.append(b.y)
				last_steep=s
				r.shelf_spots.append(Vector3(b.x,ypos,-b.y))
			var span=10.3+3.4*sin(s*.057+tune)+2.34*cos(s*.177+tune)
			var track_width=widths[k]+.72*sin(s*.134+tune)+.45*cos(.23*s+.28)
			var steep=absf(dy)
			if steep>.85:track_width+=.51
			var fall=.49*sin(s*.072+tune)+.23*cos(s*.21+tune)
			if steep>.65:fall*=.7
			var allow=g.randf_range(2.15,3.44)
			if (s-dist[previous]>=next_mark or i==pts.size()-1) and pts[-1].distance_squared_to(b)>3.8:
				marks.append(Vector2(b.x,-b.y))
				next_mark=allow
				previous=i
			var range_=span+1.
			var x0=maxi(0,floori((b.x-range_-r.X0)/r.CELL))
			var x1=mini(r.NX,ceili((b.x+range_-r.X0)/r.CELL))
			var z0=maxi(0,floori((b.y-range_+r.Z0)/r.CELL))
			var z1=mini(r.NZ,ceili((b.y+range_+r.Z0)/r.CELL))
			for iz in range(z0,z1+1):
				var dz=iz*r.CELL-r.Z0-a.y
				var line=iz*r.STRIDE
				for ix in range(x0,x1+1):
					var xx=r.X0+ix*r.CELL-a.x
					var along=clampf(xx*tangent.x+dz*tangent.y,0.,size)
					var nx=xx-tangent.x*along
					var nz=dz-tangent.y*along
					var metric=nx*nx+nz*nz
					var idx=line+ix
					if metric>=weights[idx] or metric>span*span:continue
					var altitude=ypos+dy*along
					var horiz=xx*normal.x+dz*normal.y
					weights[idx]=metric
					target[idx]=altitude
					cross[idx]=horiz*fall
					spread[idx]=span
					channel[idx]=maxf(1.68,track_width)
		w.steps=w.cuts.size()
		w["course"]=marks
		w["span_m"]=snappedf(dist[-1],.1)
		w["tunnel"]=through[k]!=null
	var whole=[]
	for k in 4:
		for i in plans[k].size():
			var at=plans[k][i]
			whole.append(Vector3(at.x,elevations[k][i],at.y))
	for iz in r.NZ+1:
		var d=iz*r.CELL-r.Z0
		var line=iz*r.STRIDE
		var best=INF
		var best_id=0
		for i in whole.size():
			var offset=absf(whole[i].z-d)
			if offset<best:
				best=offset
				best_id=i
		var focus=whole[best_id]
		r.notches[iz]=focus.x
		r.contour[iz]=focus.y
		if d<0 or d>r.DEPTH:continue
		for ix in r.STRIDE:
			var n=line+ix
			if weights[n]==INF:continue
			var x=r.X0+ix*r.CELL
			var difference=sqrt(weights[n])
			var mix_=1.0-smoothstep(channel[n],spread[n],difference)
			if r.biome==0:mix_*=smoothstep(51.,60.,d) if through[0]!=null else smoothstep(4.,14.,d)
			var fine=r.local_noise.get_noise_2d(x,d)
			var knot=r.terrain_noise.get_noise_2d(x-91.,d+17.)
			var contact=target[n]+cross[n]+fine*.62+knot*1.25
			# Small existing deviations are kept. Larger corrections break up
			# gradually across the fall line rather than cutting vertical rails.
			var offset=r.values[n]-contact
			var keep=tanh(offset*0.36)*(.46+.55*clampf(knot+.33,.0,1.))
			r.values[n]=lerpf(r.values[n],contact+keep,mix_)
