extends RefCounted
## One weathered block. Every foot point has a matching rock ceiling and
## tread, and the exact same triangulation on the two faces. No height map.
const OUTSIDE=Vector2(10000.,-10000.)
const RINGS=4
const SLICE=7
var center:Vector3
var bound:float=0.
var idx:int=-1
var top:=PackedVector3Array()
var bottom:=PackedVector3Array()
var tri:=PackedInt32Array()
var edge:=PackedInt32Array()
var normal:Vector3=Vector3.UP
var low_normal:Vector3=Vector3.DOWN
var outward:Vector3=Vector3.FORWARD
var sill:float=0.
var _plane:=PackedVector2Array()
var _face_up:=PackedVector3Array()
var _face_down:=PackedVector3Array()
var _solve:=PackedFloat64Array()
const STRIDE=12
var _origin:Vector2
var _cached=Vector2.INF
var _range=OUTSIDE

# Clip shallow or inward corners in unit space first. The final affine
# stretch and yaw preserve convexity for long narrow blocks as well.
static func _outline(rng:RandomNumberGenerator)->PackedVector2Array:
	var count:=rng.randi_range(12,15)
	var phase:=rng.randf_range(0.,TAU)
	var flank:=rng.randf_range(0.,TAU)
	var fracture:=rng.randf_range(0.,TAU)
	var power:=rng.randf_range(1.8,3.75)
	var skew:=rng.randf_range(-.21,.21)
	var crush:=rng.randf_range(.055,.14)
	var rim_points:=PackedVector2Array()
	for i in count:
		var a:=phase+TAU*(i+rng.randf_range(-.185,.185))/count
		var x:=cos(a)
		var z:=-sin(a)
		var m:=pow(pow(absf(x),power)+pow(absf(z),power),-1./power)
		m*=1.+crush*sin(a*3.+flank)+.069*cos(a*4.+fracture)+rng.randf_range(-.041,.041)
		rim_points.append(Vector2((x+skew*z)*m,z*m))
	while rim_points.size()>3:
		var n:=rim_points.size()
		var cut:=-1
		var weakest:=INF
		for i in n:
			var a:=rim_points[i]-rim_points[i-1]
			var b:=rim_points[(i+1)%n]-rim_points[i]
			var strength:=-a.cross(b)/maxf(.00001,a.length()+b.length())
			if strength<weakest:
				weakest=strength
				cut=i
		if weakest>.018 and n<=12: break
		rim_points.remove_at(cut)
	# A severely split wedge can lose several corners at once. Trim its
	# longest shoulder in two to recover silhouette detail, retaining convexity.
	while rim_points.size()<8:
		var best:=-1.
		var at:=0
		for i in rim_points.size():
			var v:=rim_points[i]
			var gap:=minf(v.distance_squared_to(rim_points[i-1]),v.distance_squared_to(rim_points[(i+1)%rim_points.size()]))
			if gap>best:
				best=gap
				at=i
		var tip:=rim_points[at]
		var after:=tip.lerp(rim_points[(at+1)%rim_points.size()],.23)
		rim_points[at]=tip.lerp(rim_points[at-1],.18)
		rim_points.insert(at+1,after)
	var bounds:=Rect2(rim_points[0],Vector2.ZERO)
	for point in rim_points: bounds=bounds.expand(point)
	var c:=bounds.get_center()
	for i in rim_points.size(): rim_points[i]=(rim_points[i]-c)*2./bounds.size
	return rim_points

func build(p:Vector3,rx:float,rz:float,half_y:float,yaw:float,seed_id:int,root_y:float=INF,style:String="",reach_y:float=INF,substrate=null):
	center=p
	_origin=Vector2(p.x,p.z)
	bound=0.
	_cached=Vector2.INF
	_range=OUTSIDE
	normal=Vector3.UP
	low_normal=Vector3.DOWN
	outward=Vector3.FORWARD
	sill=p.y
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_id
	var outline:=_outline(rng)
	var n:=outline.size()
	if style=="isle" and seed_id%3!=0:
		# Crystal habit of columnar basalt. Use a single affine skew and
		# angularly irregular vertices on an ellipse to preserve convexity.
		n=6+(seed_id%2)
		outline.resize(n)
		var offset:=rng.randf_range(0.,TAU)
		var shear:=rng.randf_range(-.28,.28)
		for k in n:
			var theta:=offset+TAU*(k+rng.randf_range(-.165,.165))/n
			outline[k]=Vector2(cos(theta)-shear*sin(theta),-sin(theta))
	if substrate!=null and style!="talus":
		# Clip the front face by a common projective transform. Vary the
		# approach side and cap; every transformed hull remains convex.
		var plane:=Vector2.from_angle(posmod(seed_id*31,999)*.00629)
		var intensity:=.12+posmod(seed_id,17)*.008
		var bottom_left:=Vector2(99.,99.)
		var upper_right:=-bottom_left
		for j in n:
			var corner:=outline[j]
			var shifted:=corner/(1.+intensity*corner.dot(plane))
			outline[j]=shifted
			bottom_left=bottom_left.min(shifted)
			upper_right=upper_right.max(shifted)
		var centerline:=(bottom_left+upper_right)*.5
		for j in n:
			outline[j]=(outline[j]-centerline)*2./(upper_right-bottom_left)
	top.resize(1+n*RINGS)
	bottom.resize(top.size())
	edge.resize(n)
	_plane.resize(n)
	tri.resize(0)
	_face_up.resize(0)
	_face_down.resize(0)
	# Seven faces per outline vertex, including the deferred RockForm
	# pass. Reserve the same double-precision layout only once per stone.
	_solve.resize(n*SLICE*STRIDE)
	var w:=maxf(.1,absf(rx))
	var d:=maxf(.1,absf(rz))
	var h:=maxf(.1,absf(half_y))
	var right:=Vector2(cos(yaw),-sin(yaw))
	var back:=Vector2(-right.y,right.x)
	var slope:=Vector2.from_angle(rng.randf_range(0.,TAU))
	var lean:=rng.randf_range(-.91,.91)
	var fall:=rng.randf_range(0.,TAU)
	var chip:=rng.randf_range(0.,TAU)
	var crest:=rng.randf_range(.018,.083)
	var loft:=minf(minf(w,d)*.128,h*.081)
	var tier:=minf(h*.095,minf(w,d)*.142)
	top[0]=p+Vector3.UP*(h-loft*crest)
	bottom[0]=p-Vector3.UP*h
	if is_finite(root_y):bottom[0].y=root_y
	for i in n:
		var uv:=outline[i]
		var ray:=right*(uv.x*w)+back*(uv.y*d)
		var a:=atan2(uv.y,uv.x)
		var band:=sin(2.*a+fall)*.61+sin(3.*a+chip)*.39
		var heave:=cos(a-fall)*.60+cos(2.*a+chip)*.4
		var tilt:=clampf(uv.dot(slope)*lean,-1.,1.)
		var joint:=rng.randf_range(-1.,1.)
		var radii:=Vector4(.415+.057*band+.038*joint,.705+.055*heave+.042*joint,.898+.025*band+.019*joint,1.)
		if style=="cap":
			radii.x=.177+.024*joint
			radii.y=.308+.047*band
			radii.z=.796+.026*heave
		# The cap wears away preferentially along a joint. Keep its two
		# inner courses intact for landing, and let the shoulders differ
		# markedly on opposite sides, even in a stack of similar blocks.
		var ridge:=cos(a+chip)
		match posmod(seed_id,5):
			0: ridge=2.*smoothstep(-.61,.58,ridge)-1.
			1: ridge=1.8*pow(.5+.5*ridge,2.)-.80
			2: ridge=.5*ridge+.61*cos(2.*a-fall)
			3: ridge=.78-1.78*smoothstep(-.36,.82,ridge)
			4: ridge=clampf(1.04*ridge+.28*heave,-1.,1.)
		var shoulder:=clampf(.735+.202*ridge+.057*band+.042*joint-.028*tilt,.405,.985)
		var brow:=clampf(.437+.309*ridge+.124*band+.056*joint,.062,shoulder-.04)
		var toe:=clampf(.31-.11*ridge-.125*heave+.086*joint+.088*band,maxf(.135,.37-brow),.61)
		radii.z=clampf(.868+.065*ridge+.032*joint,radii.y+.082,.93)
		if style=="bulk":
			radii.x=.25+.049*band
			radii.y=.47+.076*ridge
			radii.z=.777+.119*joint
		if style=="spire":
			radii.x=.29+.035*heave
			radii.y=.65+.032*band
			radii.z=.83+.046*joint
		var high:=Vector4(
			h-loft*(.27+.14*tilt+.055*joint+.033*band),
			h-tier*(.65+.17*band+.085*joint)-loft*(.29+.27*tilt),
			h*shoulder,
			h*brow)
		if style=="shoulder":
			# A fractured seam has a shallow tread right up to its broken
			# edge. Keep the irregular overhang and the full underside.
			high.z=h-.095+.027*ridge
			high.w=h-.19+.045*ridge+.018*joint
		var low:=Vector4(
			-h*(.951-.021*heave+.023*joint),
			-h*(.818-.065*heave+.047*joint),
			-h*clampf(.576-.084*ridge-.12*heave+.055*joint,toe+.048,.783),
			-h*toe)
		# Large pieces from a jointed face tilt as a unit. The bottom fan
		# shares the shear, so the traversable gap has a real sloping roof.
		if style in ["fin","wedge","talus","eave","block","needle"]:
			var ramp:=h*clampf(.18*tilt+.11*heave+.16*uv.y*lean,-.31,.31)
			if style=="fin" or style=="needle":
				radii=Vector4(.29+.03*band,.55+.09*ridge,.82+.04*band,1.)
				high=h*Vector4(.94+.04*band,.81+.07*ridge,.56+.17*heave,.32+.21*ridge)
				low=-h*Vector4(.97,.92,.85+.13*band,.73+.16*ridge)
			elif style=="wedge":
				ramp+=h*uv.y*.46
				high=h*Vector4(.93+.06*band,.89+.065*band,.76+.15*ridge,.52+.19*ridge)
				low=-h*Vector4(.84,.79,.68+.09*heave,.42+.12*band)
			elif style=="eave":
				radii=Vector4(.395,.694+.03*ridge,.866+.032*joint,1.)
				high=h*Vector4(.94,.87,.65+.13*heave,.33+.22*ridge)
				low=-h*Vector4(.94,.76,.48+.23*band,.31+.14*ridge)
			elif style=="block":
				radii=Vector4(.47,.70+.04*band,.91+.03*band,1.)
				high=h*Vector4(.96,.94,.82+.12*ridge,.55+.19*ridge)
				low=-h*Vector4(.99,.90,.83+.07*band,.61+.18*band)
			elif style=="talus":
				high=h*Vector4(.94+.04*heave,.77+.13*ridge,.46+.18*heave,.16+.13*band)
				low=-h*Vector4(1.,.96,.84,.64+.22*ridge)
			high+=radii*ramp
			low+=radii*ramp
		# Split slabs tend to stay attached along one shoulder. Some end
		# directly in a spur, others leave part of the toe unsupported. The
		# underside of the actual solid is extended, not a separate mesh.
		if substrate!=null and style!="eave":
			var run:=clampf(.55+uv.dot(slope)*.53,0.,1.)
			var settled:=style in ["needle","fin","talus"] or seed_id%6<4
			if settled:
				var edge_world:=_origin+ray
				var ground:float=substrate.height_at(edge_world.x,edge_world.y)
				var stem:=clampf(p.y+low.w-ground+.66,0.,minf(7.6,1.38*h))
				var heel:=.98 if style in ["fin","needle"] else (.51 if style=="wedge" else .74)
				var shield:=smoothstep(.13,.67,run)*heel
				var dip:=stem*shield
				if dip>.08:
					low-=Vector4(.36,.71,.94,1.)*dip
					# More facets on the heavier buttress. A broken edge
					# carries enough of a tilt to be seen from underneath.
					high.w-=minf(.31*h,.25*dip)
		if substrate!=null:
			# Irregular snow crests, missing corners and split shoulders.
			# Correlate neighbouring sectors, with differing fracture lengths.
			# Maintain monotone radial bands and a positive core thickness.
			var shattered:=seed_id%9
			var strength:=.14 if style=="eave" else (.42 if style=="talus" else .31)
			var facet:=cos(a+fall*2.)+.32*sin(a*3.+chip)
			var chip_depth:=clampf(.38+.56*facet+.39*joint,0.,1.)
			var teeth:=clampf(ridge*.48+.45*band+.28*joint,-1.,1.)
			if shattered<4:
				# A raised point on a lower, sheer shoulder.
				radii.x=clampf(.34+.11*teeth,.21,.48)
				radii.y=clampf(.61+.14*band+.052*joint,radii.x+.14,.77)
				high+=h*strength*Vector4(.28*teeth-.19*chip_depth,.44*teeth-.42*chip_depth,.83*teeth-.76*chip_depth,.74*teeth-.81*chip_depth)
			elif shattered<7:
				# An oblique cleavage plane shears across the whole cap.
				var grade:=clampf(facet,-1.,1.)*minf(h*strength*1.78,minf(w,d)*.39)
				high+=radii*grade
				high.y-=chip_depth*h*strength*.23
				high.z-=chip_depth*h*strength*.43
			else:
				# A central boss sheds several broken flakes on the lee side.
				var ridge_loss:=strength*h*(.58+.34*heave+.33*chip_depth)
				high-=Vector4(.47,1.11,1.08,.18)*ridge_loss
				high.z+=.19*h*teeth
			radii.z=clampf(radii.z+.043*teeth,radii.y+.084,.947)
			high=high.max(low+Vector4(.72,.61,.31,.18)*h)
		for ring in RINGS:
			var q:=_origin+ray*radii[ring]
			var ix:=1+ring*n+i
			top[ix]=Vector3(q.x,p.y+high[ring],q.y)
			bottom[ix]=Vector3(q.x,p.y+low[ring],q.y)
			if is_finite(root_y):
				# Tall basalt and bark fill the vertical space, while the
				# underside of a cap only descends at its central stem.
				var mantle:=style in ["cap","isle","spire"]
				var depth_ratio:float=([1.,.074,.021,.0] if style=="cap" else ([1.,.98,.86,.59] if mantle else [1.,1.,.98,.89]))[ring]
				if style=="bulk":
					depth_ratio=[1.,.87+.12*joint,.56+.15*ridge+.14*heave,.21+.16*ridge+.035*joint][ring]
				elif style=="trunk":
					depth_ratio=[1.,1.,.76+.16*band,.42+.15*ridge+.04*joint][ring]
				elif style=="spire":
					depth_ratio=[1.,.68+.13*joint,.33+.13*ridge,.102+.091*ridge][ring]
				elif style=="isle":
					depth_ratio=[1.,.98,.83+.14*band,.23+.18*ridge+.031*joint][ring]
				bottom[ix].y=lerpf(bottom[ix].y,root_y,depth_ratio)
				if style=="cap":
					bottom[ix].y-=([0.,.54,.71,.44][ring]+.15*ridge)
				# Only islands with a surveyed approach can have this lower apron.
				# It is part of the collision geometry, including the underside.
				if is_finite(reach_y) and ring>=2:
					var shelf:=reach_y-.14*band-.23*ridge+.095*joint
					bottom[ix].y=minf(bottom[ix].y,shelf-(.78 if ring==2 else .0))
				if mantle:
					top[ix].y=lerpf(top[ix].y,p.y+h,[.22,.37,.41,.46][ring])
		edge[i]=1+(RINGS-1)*n+i
		var v:=top[edge[i]]-center
		bound=maxf(bound,Vector2(v.x,v.z).length())
	for i in n:
		var j:=(i+1)%n
		var p0:=top[edge[i]]
		var p1:=top[edge[j]]
		var tangent:=Vector2(p1.x-p0.x,p1.z-p0.z)
		var axis:=Vector2(-tangent.y,tangent.x)
		_plane[i]=axis/axis.dot(Vector2(p0.x,p0.z)-_origin)
		_triangle(0,1+i,1+j)
		for layer in RINGS-1:
			var a:=1+layer*n+i
			var b:=a+n
			var l:=1+layer*n+j
			var c:=l+n
			var ac:=top[a].distance_squared_to(top[c])+bottom[a].distance_squared_to(bottom[c])
			var bl:=top[b].distance_squared_to(top[l])+bottom[b].distance_squared_to(bottom[l])
			if ac<bl*rng.randf_range(.94,1.06):
				_triangle(a,b,c)
				_triangle(a,c,l)
			else:
				_triangle(a,b,l)
				_triangle(b,c,l)

# The seven triangles of each angular sector are consecutive. Store the
# inverse projected basis once. All query heights are barycentric, including
# the lower surface. The cross product of a top triangle points upwards.
func _triangle(i:int,j:int,k:int):
	tri.append(i)
	tri.append(j)
	tri.append(k)
	var a:=top[i]
	var b:=top[j]-a
	var c:=top[k]-a
	var d:=bottom[i]
	var e:=bottom[j]-d
	var f:=bottom[k]-d
	_face_up.append(b.cross(c).normalized())
	_face_down.append(f.cross(e).normalized())
	var inv:=1./(b.x*c.z-b.z*c.x)
	# Match the normal just appended, regardless of who chose the diagonal.
	var pos:=(_face_up.size()-1)*STRIDE
	_solve[pos]=a.x
	_solve[pos+1]=a.z
	_solve[pos+2]=c.z*inv
	_solve[pos+3]=-c.x*inv
	_solve[pos+4]=-b.z*inv
	_solve[pos+5]=b.x*inv
	_solve[pos+6]=a.y
	_solve[pos+7]=b.y
	_solve[pos+8]=c.y
	_solve[pos+9]=d.y
	_solve[pos+10]=e.y
	_solve[pos+11]=f.y

func span(pos:Vector3)->Vector2:
	var at:=Vector2(pos.x,pos.z)
	if at==_cached: return _range
	_cached=at
	_range=OUTSIDE
	normal=Vector3.UP
	low_normal=Vector3.DOWN
	var q:=at-_origin
	if q.length_squared()>(bound+.00016)*(bound+.00016) or edge.is_empty(): return OUTSIDE
	var chosen:=0
	var ratio:=0.
	for i in _plane.size():
		var s:=q.dot(_plane[i])
		if s>1.000008: return OUTSIDE
		if s>ratio:
			ratio=s
			chosen=i
	var start:=chosen*SLICE
	var best:=-INF
	var picked:=start
	var u:=0.
	var v:=0.
	for face in range(start,start+SLICE):
		var off:int=face*STRIDE
		var dx:=at.x-_solve[off]
		var dz:=at.y-_solve[off+1]
		var a:=dx*_solve[off+2]+dz*_solve[off+3]
		var b:=dx*_solve[off+4]+dz*_solve[off+5]
		var margin:=minf(minf(a,b),1.-a-b)
		if margin>best:
			best=margin
			picked=face
			u=a
			v=b
			if margin>=-.0000001: break
	normal=_face_up[picked]
	low_normal=_face_down[picked]
	var base:=picked*STRIDE
	var y:=_solve[base+6]+_solve[base+7]*u+_solve[base+8]*v
	var low:=_solve[base+9]+_solve[base+10]*u+_solve[base+11]*v
	_range=Vector2(low,y)
	return _range

func rim(pos:Vector3)->Vector3:
	if edge.is_empty(): return center
	var q=Vector2(pos.x,pos.z)-_origin
	var chosen=0
	var ratio=0.
	if q.length_squared()<.000000000001:
		var mid=top[edge[0]].lerp(top[edge[1]],.5)
		q=Vector2(mid.x,mid.z)-_origin
	# The supporting line with greatest normalized projection is always
	# the ray's first exit on a convex polygon. Works from either side.
	for i in _plane.size():
		var s=q.dot(_plane[i])
		if s>ratio:
			ratio=s
			chosen=i
	var a=edge[chosen]
	var b=edge[(chosen+1)%edge.size()]
	var x=top[a]
	var z=top[b]
	var tangent=Vector2(z.x-x.x,z.z-x.z)
	var v=q/maxf(ratio,1.e-16)-(Vector2(x.x,x.z)-_origin)
	var t=clampf(v.dot(tangent)/tangent.length_squared(),0.,1.)
	outward=Vector3(-tangent.y,0.,tangent.x).normalized()
	sill=lerpf(bottom[a].y,bottom[b].y,t)
	return x.lerp(z,t)
