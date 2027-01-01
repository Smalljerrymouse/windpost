extends RefCounted
## One major cliff has its own watershed. On the approach the plain is
## deliberately low, leaving a view of the scarps that actually stop a climb.
## Other passes are folds, coves or broken islands with a different cadence.
static func layout(r,spans,rises):
	var gen=RandomNumberGenerator.new()
	gen.seed=r.terrain_seed*560467+61781
	var first=1 if r.biome==0 else 0
	var largest=first
	for i in range(first+1,4):
		if spans[i]>spans[largest]:largest=i
	var cliff=gen.randi_range(first,3)
	if r.biome==3 or (r.biome in [1,2,5] and gen.randf()<0.57):cliff=0
	if r.biome==0 and gen.randf()<.68:cliff=1
	for seq in [spans,rises]:
		var swap=seq[cliff]
		seq[cliff]=seq[largest]
		seq[largest]=swap
	for i in 4:
		if spans[cliff]>=127.5:break
		if i==cliff or (i==0 and first==1):continue
		var give=clampf(127.5-spans[cliff],0.,spans[i]-61.5)
		spans[cliff]+=give
		spans[i]-=give
	var scale=[.84,.99,1.,1.13,.98,1.14][r.biome]
	rises[cliff]=clampf(gen.randf_range(87.,109.)*scale,72.,minf(spans[cliff]*.94,126.))
	r.citadel=cliff

static func prepare(r,w,gen):
	w["citadel"]=true
	var k=r.citadel
	w.d=r.segment_z[k]+r.dry_span(k)*gen.randf_range(.547,.642)
	w.direct=lerpf(r._bend[k],r._bend[k+1],.49)
	w.x=w.direct
	w.height=r.segment_y[k]*.82
	w.y=r._camp_y[k]+r.segment_y[k]*.105
	w.tilt=gen.randf_range(-.137,.137)
	w.ledge=clampf(w.direct+w.side*gen.randf_range(16.,40.),-84.,84.)
	w["fang"]=gen.randf_range(11.,18.)
	w["period"]=gen.randf_range(.045,.093)
	w["core"]=gen.randf_range(-24.,24.)
	w["split"]=gen.randf_range(4.4,10.5)
	w["jag"]=gen.randf_range(0.65,1.24)
	w["crown"]=gen.randf_range(5.,16.)

static func profile(w,x:float,rock:float,m:float,bow:float)->float:
	var ax=x-w.direct
	var bay=1.-smoothstep(2.6,w.split+13.,absf(ax-w.core+9.*bow))
	var rib=sin(ax*w.period+w.bias)*w.fang*.76
	var fore=sin(ax*.194-w.bias*1.86)*4.7+ax*w.tilt
	return w.d+clampf(rib+fore+(bay-.16)*18.+4.*rock+1.08*m+7.*bow,-34.,33.)

static func height(r,w,x:float,d:float,h:float,macro:float,m:float,f:float,bow:float,rock:float,flank:float,lateral:float)->float:
	var k=w.k
	var y=r._camp_y[k]
	var depth=d-r.segment_z[k]
	var far=r.segment_z[k+1]-d
	var gain=r.segment_y[k]
	var front=clampf(profile(w,x,rock,m,bow),r.segment_z[k]+34.,r.segment_z[k+1]-29.)
	var side=x-w.direct
	var split=1.-smoothstep(2.8,w.split+8.,absf(side-w.core+1.65*m+4.*rock+11.*bow))
	var breakage=sin(side*.141+w.bias+macro*3.33)
	var span=clampf(20.7+5.65*rock+8.1*breakage+6.2*bow,7.3,34.5)
	var offset=(d-front+1.2*f)
	var fold=clampf(.56+.24*macro+.18*breakage,.3,.835)
	var a1=smoothstep(-span-6.,span*.44,offset)
	var b1=smoothstep(-span*.33,span+4.,offset)
	var rise=fold*a1+(1.-fold)*b1
	var lower=smoothstep(-span-18.,-span+2.,offset+breakage*10.)
	var upper=smoothstep(span-3.,span+22.,offset+7.*bow)
	var high=clampf(.82+.038*breakage,.77,.865)
	var slope=high*rise+.091*lower+(.912-high)*upper
	var humps=(.13+smoothstep(-48.,3.,offset)*.87)
	var ridge=w.jag*(20.*macro+11.*m+7.9*rock+3.7*f+10.*bow+breakage*6.3)
	var spire=14.*smoothstep(-.36,.46,breakage+f*.28)
	var fracture=split*gain*.46
	var grass=smoothstep(0.,maxf(42.,front-r.segment_z[k]-11.),depth)*(.086*gain)
	var a=y+grass+gain*slope
	# The fan is an inclined, eroded foreland, interlocked with the roots
	# of the great boulders well before the main rock rises vertically.
	var scree=smoothstep(-65.,-16.,offset)*(1.-smoothstep(-21.,15.,offset))
	a+=scree*(12.+7.2*bow+3.1*f+5.*m)
	a+=flank*(humps*(.8*ridge+.46*lateral)+(spire-fracture-w.crown*.42)*rise)
	# The side flanks fall towards the sea. The higher shoulder has a variable
	# skyline, and at a pass level it blends back into the following region.
	a-=smoothstep(64.,149.,absf(x)+20.*bow)*(32.+gain*.41)
	var apron=clampf(26.+12.*bow+10.*macro+6.*breakage,13.,47.)
	var back=clampf(29.-8.*bow+12.*rock+7.*breakage,17.,48.)
	var mix_=smoothstep(0.,apron,depth)*smoothstep(0.,back,far)
	return lerpf(h,a,mix_)

static func bends(r,w,g)->Array:
	var k=w.k
	var a=Vector2(r._bend[k],r.segment_z[k])
	var b=Vector2(r._bend[k+1],r.segment_z[k+1])
	var flip=w.side
	var run=g.randf_range(34.,54.)
	var pivot=clampf(w.direct+w.core*.38,-34.,34.)
	var front=w.d
	var nose=g.randf_range(17.,29.)
	var back=clampf(g.randf_range(14.,25.),13.,b.y-front-18.)
	var side=clampf(pivot+flip*run,-88.,88.)
	var entry=clampf(pivot-flip*g.randf_range(18.,46.),-83.,83.)
	var finish=clampf(pivot-flip*g.randf_range(15.,44.),-79.,79.)
	var reach=clampf(lerpf(a.x,entry,.46)+flip*g.randf_range(-10.,14.),-80.,80.)
	var anchors=[a,Vector2(reach,lerpf(a.y,front-nose,.53))]
	anchors.append(Vector2(entry,front-nose-g.randf_range(3.,8.)))
	anchors.append(Vector2(lerpf(entry,side,g.randf_range(.29,.61)),front-nose+g.randf_range(-3.,4.)))
	anchors.append(Vector2(side,front-nose*.70))
	anchors.append(Vector2(side+flip*g.randf_range(3.,11.),front+g.randf_range(-1.,3.)))
	anchors.append(Vector2(lerpf(side,finish,.44),front+g.randf_range(.3,5.5)))
	anchors.append(Vector2(finish,front+g.randf_range(1.,5.7)))
	anchors.append(Vector2(finish-flip*g.randf_range(4.,10.),front+back*.78))
	anchors.append(Vector2(lerpf(finish,b.x,g.randf_range(.40,.68))+flip*g.randf_range(2.,18.),front+back))
	if b.y-front-back>24.:anchors.append(Vector2(b.x-flip*g.randf_range(-6.,17.),lerpf(front+back,b.y,.57)))
	# Allow one of the buttresses to run towards the valley. A lobe blocks
	# the line of sight between the lower traverse and the ridge entrance.
	if g.randf()<.65:
		anchors[4].y-=g.randf_range(4.,12.)
		w["fold"]=true
	return anchors
