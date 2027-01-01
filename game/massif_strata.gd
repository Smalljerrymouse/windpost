extends RefCounted
## Relief details on a steep rim. The top never grows past the surveyed
## landing outline and the supporting faces end at the actual water level.
const U=Vector3.UP
const SUN=Vector3(.619,.55,-.546)
const IVORY=Color("edcc91")
const SLATE=Color("394555")
const LIME=Color("928771")
var rng=RandomNumberGenerator.new()
var vents=PackedVector3Array()

func cap(m,far,t,velvet:Color):
	var n=t.edge.size()
	rng.seed=t.idx*132017+157
	var tone=velvet.lerp(Color("e48444"),rng.randf_range(.0,.34))
	var cream=IVORY.lerp(Color("d19a63"),rng.randf_range(.12,.78))
	var amber=cream.lerp(Color("a8673e"),.43)
	var root=Color("664833")
	var bevel=PackedVector3Array()
	var chords=PackedVector3Array()
	var fold=PackedVector3Array()
	for k in n:
		var i=t.edge[k]
		var upper=t.top[i]
		var lower=t.bottom[i]
		var d=((upper-t.center)*Vector3(1,0,1)).normalized()
		var drop=clampf(upper.y-lower.y,.21,2.56)
		var wax=upper.lerp(lower,.27+rng.randf_range(-.145,.095))+d*minf(.19,drop*.21)
		var skirt=upper.lerp(lower,.66+rng.randf_range(-.129,.166))+d*minf(.23,drop*.32)
		bevel.append(wax)
		chords.append(skirt)
		fold.append(lower+d*.087-U*.073)
	for k in n:
		var j=(k+1)%n
		var ia=t.edge[k]
		var ib=t.edge[j]
		var a=t.top[ia]
		var b=t.top[ib]
		var right=((b-a)*Vector3(1,0,1)).normalized()
		var out=U.cross(right)
		if out.dot(a-t.center)<0.:out=-out
		var slope=.91+.19*out.dot(SUN)
		var rim=tone*slope
		var lip=tone.lerp(cream,.38)*slope
		var fin=cream*slope
		# A warm red, curled edge, cream spore fringe and a scalloped
		# skirt are separate faces, not glowing rings in the shader.
		m.band(a,b,bevel[j],bevel[k],rim*.96,rim*1.13)
		m.band(bevel[k],bevel[j],chords[j],chords[k],rim*1.12,lip)
		m.band(chords[k],chords[j],fold[j],fold[k],lip,fin)
		far.band(a,b,chords[j],chords[k],rim,lip)
		far.band(chords[k],chords[j],fold[j],fold[k],lip,fin)
		var cut=t.bottom[ia-n]-U*.137
		var next=t.bottom[ib-n]-U*.137
		var inner=t.bottom[ia-2*n]-U*.113
		var inner_n=t.bottom[ib-2*n]-U*.113
		var shade=amber*slope
		var apron=fold[k]
		var neck=cut
		var folds=4 if a.distance_squared_to(b)>4.61 else 2
		for h in folds:
			var f=(h+1.)/folds
			var outer=fold[k].lerp(fold[j],f)
			var lamella=cut.lerp(next,f)
			var bright=h%2==0
			if bright:
				outer-=U*.128
				lamella-=U*.208
			var sky=fin*(.91 if bright else .72)
			var dark=shade*(.79 if bright else .64)
			m.wash(apron,outer,lamella,sky*.79,sky,dark)
			m.wash(apron,lamella,neck,sky*.79,dark,dark*.94)
			apron=outer
			neck=lamella
		m.band(cut,next,inner_n,inner,shade*.68,root)
		far.band(fold[k],fold[j],next.lerp(inner_n,.42),cut.lerp(inner,.42),fin*.75,root)
		# A few ribbon-like spores cling to the cap. Use only faces of
		# the true triangles so these markings can't float above the tread.
		if k%3!=1:
			var center=bevel[k].lerp(bevel[j],.40)
			var q=center.lerp(chords[k].lerp(chords[j],.4),.5)+out*.026
			var width=minf(rng.randf_range(.04,.174),q.distance_to(center)*.8)
			m.wash(q-right*width,q+right*width,q+U*width*.78,fin,fin,cream)
			m.wash(q-right*width,q-U*width*.83,q+right*width,fin,cream,fin)
		var spot=k*21+3*rng.randi_range(0,4)
		_spore(m,t,spot,cream)
		if k%4==2:_spore(m,t,k*21,cream*.94)

func _spore(m,t,i:int,cream:Color):
	var a=t.top[t.tri[i]]
	var b=t.top[t.tri[i+1]]
	var c=t.top[t.tri[i+2]]
	var normal=(b-a).cross(c-a).normalized()
	if normal.y<.58:return
	var q=(a+b+c)/3.+normal*.012
	var scale=rng.randf_range(.124,.233)
	var x=(b-a)*scale
	var y=(c-b)*scale*.84
	var color=cream.lerp(Color("fff3d3"),rng.randf()*.37)
	var start=q+x
	for j in range(1,6):
		var angle=j*TAU/5.
		var end=q+x*cos(angle)+y*sin(angle)
		m.wash(q,start,end,color*1.08,color,color*.96)
		start=end

func carve(m,far,t,water:float,zone:int,tag:String):
	rng.seed=7919*t.idx+757
	var bulk=tag=="bulk"
	var n=t.edge.size()
	var center:Vector3=t.top[0]
	var h=center.y-water
	var count=rng.randi_range(3,5) if bulk else (2 if h>6. else 1)
	var start=rng.randi_range(0,n-1)
	if zone==9 and bulk and t.idx%3!=1:
		var smoke=t.top[t.edge[start]]
		smoke.y=water+.22
		var out=((smoke-center)*Vector3(1,0,1)).normalized()
		vents.append(smoke+out*.89)
	for i in count:
		var k=(start+i*n/count)%n
		var edge=t.top[t.edge[k]]
		var angle=((edge-center)*Vector3(1,0,1))
		var radius=angle.length()
		var direction=angle.normalized()
		if h<1.85:continue
		var clear=maxf(.62,edge.y-water)
		var breadth=minf(radius*.32,1.24) if bulk else minf(radius*.21,.67)
		var target=edge-U*clear*rng.randf_range(.18,.57)
		var foot=edge-U*(clear+1.47)
		if zone==9:
			_hex(m,far,foot,target,direction,breadth,bulk)
		else:
			_sail(m,far,foot,target,direction,breadth,bulk)
	if zone==10 or bulk:_seams(m,far,t,water,zone)

func _hex(m,far,root:Vector3,rim:Vector3,d:Vector3,width:float,bulk:bool):
	var side=U.cross(d)
	var w=width*rng.randf_range(.68,1.1)
	var lower=root-d*w*.96+side*rng.randf_range(-1.67,1.48)*w
	var above=rim+d*w*.38
	var direction=(above-lower).normalized()
	var x=direction.cross(side).normalized()
	var y=direction.cross(x)
	var phase=rng.randf_range(.0,TAU)
	var coal=Color("241e25").lerp(Color("51403a"),rng.randf_range(.07,.79))
	var slag=coal.lerp(Color("b95934"),rng.randf_range(.34,.61))
	var gap=coal.lerp(Color("f38a42"),.38)
	var a=Vector3.ZERO
	var b=Vector3.ZERO
	var h=Vector3.ZERO
	for k in range(7):
		var turn=k*TAU/6.+phase
		var axis=x*cos(turn)+y*sin(turn)
		# Sloping hexagonal ends are set back from the real lip. Several
		# leaning columns can end at different heights on one buttress.
		var edge=above+axis*w-U*w*(1.4-.82*axis.dot(d))
		var foot=lower+axis*w*1.28
		var mid=foot.lerp(edge,.46+.14*axis.dot(d))
		if k>0:
			var face=coal*(.89+.36*axis.dot(SUN))
			m.band(a,foot,mid,h,slag,face*.86)
			m.band(h,mid,edge,b,face*.83,face)
			m.wash(b,edge,above-U*w*1.4,face,face*1.24,face*1.44)
			if bulk:
				far.band(a,foot,edge,b,slag,face)
				far.tri(b,edge,above-U*w*1.4,face*1.22)
			if k%3==0:
				var lip=h.lerp(mid,.83)+axis*.029
				m.tri(h+axis*.02,lip,lip-U*.065,gap)
		a=foot
		b=edge
		h=mid

func _sail(m,far,foot:Vector3,tip:Vector3,d:Vector3,w:float,bulk:bool):
	var side=U.cross(d)
	var turn=rng.randf_range(-1.18,1.18)
	var v=foot-d*w*1.63+side*w*turn
	var waist=foot.lerp(tip,.41)+d*w*.46-side*w*turn
	var elbow=foot.lerp(tip,.72)+d*w*.96+side*w*turn*.34
	var cap=tip-d*.21+side*w*turn*.85
	var levels=[v,waist,elbow,cap]
	var tint=SLATE.lerp(LIME,rng.randf_range(.014,.38))
	var shades=[Color("a0b2c0"),tint*.79,tint,tint*1.3]
	var last=[]
	for i in levels.size():
		var r=[1.07,.87,.58,.019][i]*w
		var p=levels[i]
		var inward=d*w*(1.42-.18*i)
		var row=[p-side*r*.86-inward,p+d*r*.64,p+side*r-inward]
		if i>0:
			m.band(last[0],last[1],row[1],row[0],shades[i-1],shades[i])
			m.band(last[1],last[2],row[2],row[1],shades[i-1]*.73,shades[i]*.8)
			if bulk:
				far.band(last[0],last[1],row[1],row[0],shades[i-1],shades[i])
				far.band(last[1],last[2],row[2],row[1],shades[i-1]*.73,shades[i]*.8)
		last=row

func _seams(m,far,t,water:float,zone:int):
	var n=t.edge.size()
	var sky=zone==10
	var shadow=Color("263244") if sky else Color("251825")
	var band=Color("80919a") if sky else Color("87462b")
	var start=rng.randi_range(0,n-1)
	var delta=rng.randf_range(.115,.71)
	for i in range(0,n,2):
		if i>0 and rng.randf()>.42:continue
		var a=t.edge[(start+i)%n]
		var b=t.edge[(start+i+1)%n]
		var c=t.edge[(start+i+2)%n]
		var height=delta+.065*sin(i*1.37)
		var x=t.top[a].lerp(t.bottom[a],height)
		var y=t.top[b].lerp(t.bottom[b],height+.037)
		var z=t.top[c].lerp(t.bottom[c],height+.09)
		if y.y<water+1.:continue
		var d=((y-t.center)*Vector3(1,0,1)).normalized()
		var reach=minf(.68,t.bound*.107)
		var spur=y+d*reach-U*.32
		var point=y.lerp(z,.27)+d*reach*.93-U*.34
		var root=y-U*rng.randf_range(.46,1.79)
		m.wash(x,y,spur,shadow,band,band)
		m.wash(y,point,spur,band*.91,band,band*.84)
		m.wash(y,z,point,band,band*.86,band)
		m.wash(x,spur,root,shadow,band*.72,shadow)
		m.wash(root,spur,point,shadow,band*.56,band*.61)
		m.wash(point,z,root,band*.64,band*.63,shadow)
		if i%4==0:
			far.wash(x,spur,z,shadow,band,band)
			far.wash(x,root,spur,shadow,shadow,band*.73)

const FUMES="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_mix, depth_draw_never;
varying vec2 uv;
varying float density;
void vertex(){
	float age=fract(TIME*(500./3600.)+COLOR.r); // Whole cycles at the one-hour TIME reset.
	vec3 rise=vec3(age*age*3.78,age*(5.2+COLOR.g*3.),sin(age*5.+COLOR.b*6.)*.44);
	vec4 center=MODELVIEW_MATRIX*vec4(VERTEX+rise,1.);
	float width=(.45+age*1.76)*(.7+.4*COLOR.g);
	center.xy+=UV*width;
	uv=UV;
	density=(1.-smoothstep(51.,124.,-center.z))*smoothstep(3.,9.,-center.z)*age*(1.-age)*.92;
	POSITION=PROJECTION_MATRIX*center;
}
void fragment(){
	float r=dot(uv,uv);
	ALBEDO=mix(vec3(.21,.165,.177),vec3(.57,.35,.32),uv.y*.5+.5);
	ALPHA=density*(1.-smoothstep(.0,1.,r));
}
"""
func smoke(parent:Node3D)->MeshInstance3D:
	if vents.is_empty():return null
	var coords=PackedVector2Array()
	var vertices=PackedVector3Array()
	var colors=PackedColorArray()
	var points=[Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]
	for p in vents:
		var phase=rng.randf()
		for j in 5:
			var col=Color(fposmod(phase+j*.2,1.),rng.randf(),rng.randf())
			for q in points:
				coords.append(q)
				vertices.append(p)
				colors.append(col)
	var shape=ArrayMesh.new()
	var fields=[]
	fields.resize(Mesh.ARRAY_MAX)
	fields[Mesh.ARRAY_VERTEX]=vertices
	fields[Mesh.ARRAY_COLOR]=colors
	fields[Mesh.ARRAY_TEX_UV]=coords
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,fields)
	var mat=ShaderMaterial.new()
	var source=preload("res://shader_depot.gd").take(FUMES)
	mat.shader=source
	shape.surface_set_material(0,mat)
	var node=MeshInstance3D.new()
	node.mesh=shape
	node.extra_cull_margin=10.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.name="Vapour"
	parent.add_child(node)
	return node
