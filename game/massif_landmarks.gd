extends "res://alpine_places.gd"
## Landmarks specific to the continuous height field. Build the silhouette
## into the large batch; small joinery is culled independently close to it.
const FALL="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform vec3 haze;
uniform float elapsed;
varying vec3 at;
varying float fog;
void vertex(){
	at=VERTEX;
	fog=smoothstep(31.0,231.0,length(VERTEX-CAMERA_POSITION_WORLD));
}
void fragment(){
	float stream=at.z*7.2+0.91*cos(at.z*9.6);
	float w=sin(at.y*2.99+elapsed*8.15+stream)+0.51*cos(at.y*1.61+elapsed*4.42+stream);
	float pulse=smoothstep(0.68,1.33,w);
	vec3 c=mix(COLOR.rgb,vec3(0.75,1.0,1.0),0.59*pulse);
	ALBEDO=mix(c,haze,0.92*fog);
}
"""
var jets=MeshBatch.new()
var near=MeshBatch.new()
var waterfall:ShaderMaterial
var accents

func _finish_cascade(w):
	if jets.vertices.is_empty(): return
	var source=preload("res://shader_depot.gd").take(FALL)
	waterfall=ShaderMaterial.new()
	waterfall.shader=source
	waterfall.set_shader_parameter("haze",w._rgb(palette[2]))
	jets.emit(scene,waterfall,"SpringWater")
	jets=null

func _finish_ornament():
	if near.vertices.is_empty(): return
	var trim=near.emit(scene,mat,"CloseDetail")
	trim.visibility_range_end=131.0
	near=MeshBatch.new()

func _planks(m,p:Vector3,s:float,body:Color,roof:Color):
	super._planks(m,p,s,body,roof)
	# The floating post office of the menu is only seen from the front.
	# On an open map the rear gable, eaves, doors and sills are visible too.
	m.tri(p+Vector3(-1.02,1.26,-0.68)*s,p+Vector3(1.02,1.26,-0.68)*s,p+Vector3(0,2.037,-0.68)*s,body*0.82)
	m.pole(p+Vector3(0,2.032,0.87)*s,p+Vector3(0,2.032,-0.87)*s,0.054*s,0.056*s,roof*0.78,6)
	for sign_ in [-1,1]:
		m.box(p+Vector3(sign_*0.89,0.14,0)*s,Vector3(0.053,0.18,1.4)*s,WOOD)
		near.box(p+Vector3(sign_*0.53,0.67,0.73)*s,Vector3(0.47,0.057,0.13)*s,WOOD)
		near.box(p+Vector3(sign_*0.53,0.87,0.72)*s,Vector3(0.024,0.32,0.035)*s,INK)
		near.box(p+Vector3(sign_*0.905,0.81,0.03)*s,Vector3(0.034,0.38,0.038)*s,INK)
		near.box(p+Vector3(sign_*0.90,0.56,0.05)*s,Vector3(0.11,0.093,0.53)*s,WOOD)
		near.box(p+Vector3(sign_*0.84,0.67,-0.702)*s,Vector3(0.095,1.29,0.11)*s,WOOD)
		near.pole(p+Vector3(sign_*0.92,1.29,-0.686)*s,p+Vector3(0,1.99,-0.686)*s,s*0.056,s*0.035,WOOD,4)
	near.box(p+Vector3(0,0.059,0.83)*s,Vector3(0.63,0.118,0.32)*s,WOOD)
	near.box(p+Vector3(0,0.93,0.74)*s,Vector3(0.56,0.075,0.23)*s,roof)
	near.stone(p+Vector3(0.13,0.46,0.72)*s,Vector3.ONE*0.037*s,GOLD)
	near.box(p+Vector3(0,0.9,-0.693)*s,Vector3(0.59,0.34,0.062)*s,Color("ffd266"))
	near.box(p+Vector3(0,0.9,-0.728)*s,Vector3(0.043,0.38,0.06)*s,WOOD)
	if biome==4:
		for sign_ in [-1,1]: accents.lantern(p+Vector3(0.51*sign_,0.89,0.764)*s,GOLD)

func _arch(m,p:Vector3,side:int):
	var axis=Vector3(0.46*side,0,-0.91).normalized()
	var across=Vector3(-axis.z,0,axis.x)
	var c=p+U*2.87
	var sandstone=Color("d17642")
	var vein=Color("f9cb8b")
	for sign_ in [-1,1]:
		var root=c+axis*sign_*5.38
		var foot=route.point(root.x,root.z)-U*2.77
		foot.y=minf(foot.y,root.y-4.3)
		m.pole(foot,root-U*2.08,2.43,1.96,palette[5],8,false,0.59)
		m.pole(root-U*2.08,root,1.96,1.70,sandstone,8)
		for rise in [1.83,0.59]:
			var width=1.76+0.14*rise
			m.pole(root-U*rise,root-U*(rise-0.15),width,width-0.038,vein,8)
	var last=[]
	for i in range(14):
		var a=i*PI/13
		var v=axis*cos(a)+U*sin(a)
		var outer=5.95+0.92*absf(cos(a*2.61))
		var inside=3.97+0.11*sin(4.53*a)
		var wide=1.19+0.126*cos(a*5.73)
		var ring=[]
		for sign_ in [-1,1]:
			ring.append(c+v*inside+across*wide*sign_)
			ring.append(c+v*(inside+0.47)+across*(wide+0.13)*sign_)
			ring.append(c+v*outer+across*wide*sign_)
		if last:
			var tone=sandstone.lerp(vein,0.29+sin(2.68*i)*0.21)
			for d in [0,3]:
				var col=tone*(1.05 if d==3 else 0.83)
				m.band(last[d],ring[d],ring[d+1],last[d+1],col*0.83,col)
				m.band(last[d+1],ring[d+1],ring[d+2],last[d+2],col*0.88,col*1.09)
			m.quad(last[0],ring[0],ring[3],last[3],tone*0.63)
			m.quad(last[2],ring[2],ring[5],last[5],vein*1.07)
		last=ring
	for i in range(5):
		var a=PI*(0.26+0.12*i)
		var hook=c+(axis*cos(a)+U*sin(a))*4.06
		var tip=hook-U*(0.52+0.11*(i%2))
		near.pole(hook,tip,0.035,0.035,WOOD,4,false)
		near.pole(tip,tip-U*0.29,0.13,0.086,GOLD,5)
		near.tri(tip-U*0.29-R*0.098,tip-U*0.29+R*0.098,tip-U*0.87+R*0.21,CHALK)

func _mill(m,p:Vector3,side:int,h:float):
	super._mill(m,p,side,h)
	m.pole(p,p+U*0.58,2.35,2.29,BRASS,8)
	m.pole(p+U*(h-0.39),p+U*h,1.63,1.73,WOOD,8)
	m.pole(p+U*(h+2.08),p+U*(h+2.72),0.17,0.078,GOLD,5)
	for i in range(4):
		var a=i*PI/2
		var axis=Vector3(sin(a),0,cos(a))
		var door=p+axis*2.05+U*1.27
		near.box(door,Vector3(1.22,2.57,0.36),WOOD,a)
		near.box(door+axis*0.19+U*0.38,Vector3(0.56,0.61,0.059),GOLD,a)
		near.box(door+axis*0.23+U*0.39,Vector3(0.067,0.61,0.08),INK,a)
		var high=p+axis*1.65+U*h*0.697
		near.box(high,Vector3(0.85,1.24,0.29),WOOD,a)
		near.box(high+axis*0.18,Vector3(0.59,1.03,0.094),Color("ffe682"),a)
		near.box(high+axis*0.21,Vector3(0.065,1.13,0.098),INK,a)
		near.box(high+axis*0.21,Vector3(0.65,0.056,0.098),INK,a)

func _lode(m,p:Vector3,side:int):
	_pillar(m,p,3.42)
	for k in range(7):
		var a=k*2.39996
		var off=Vector3(cos(a),0,sin(a))
		var start=p+off*(0.45+0.24*k)-U*0.64
		var high=9.9-k*0.99+0.41*sin(a)
		var q=start+off*0.99+U*high
		var color=[Color("ae75ec"),Color("64dce0"),Color("7e6be1")][k%3]
		m.pole(start,q,1.04-k*0.047,0.77-k*0.043,color,5,false,0.34)
		m.pole(q,q+U*(1.92-k*0.16),0.77-k*0.043,0,color.lerp(CHALK,0.69),5,false)
		if k<4: accents.lantern(q,color)
	# Water is bounded by the sampled ground, including small shelves along
	# the cliff face. The ribbons share their endpoints along the flume.
	var axis=-R*side
	var crown=p+axis*3.38
	var bank=p+axis*5.68
	var low=route.height_at(bank.x,bank.z)
	for k in range(4):
		var probe=p+axis*(4.6+k*0.62)
		var y=route.height_at(probe.x,probe.z)
		if y<low:
			bank=probe
			low=y
	if low>p.y-0.73: return
	var last=[]
	for k in range(9):
		var t=k/8.0
		var flow=0.14*sin(1.83*k)
		var a=crown+B*(t-0.5)*2.84+U*0.09
		var b=a+axis*0.54-U*(0.22+flow*0.53)
		var q=bank+B*(t-0.5)*3.33+axis*flow
		q.y=route.height_at(q.x,q.z)
		var c=q-U*0.41
		var cold=Color("7ae4fb") if k%2 else Color("50b3e5")
		var white=Color("dafcff")
		var deep=palette[6].lerp(cold,0.51)
		if last:
			jets.band(last[0],a,b,last[1],white,cold)
			jets.band(last[1],b,c,last[2],cold,deep)
			m.band(last[0]-axis*1.08,a-axis*1.08,a,last[0],cold,white)
		m.stone(b,Vector3(0.29,0.19,0.38),white,5,k)
		m.stone(q,Vector3(0.69,0.39,0.54),cold,5,k)
		near.stone(q+U*0.26,Vector3(0.37,0.23,0.39),white,4,k)
		last=[a,b,c]

func _observatory(m,p:Vector3,side:int):
	_pillar(m,p,3.58)
	m.pole(p,p+U*4.85,2.47,2.17,BLUE,10)
	m.pole(p+U*3.13,p+U*4.39,2.34,2.27,Color("80d3e7"),10)
	for j in 10:
		var axis=Vector3(cos(j*PI/5),0,sin(j*PI/5))
		m.pole(p+axis*2.34+U*3.07,p+axis*2.26+U*4.47,0.073,0.064,BLUE,4,false)
	m.pole(p+U*4.36,p+U*4.82,2.67,2.68,RED,10)
	m.pole(p+U*4.82,p+U*5.92,2.64,2.34,CHALK,10)
	m.pole(p+U*5.92,p+U*6.88,2.34,1.72,Color("e3f4ff"),10)
	m.pole(p+U*6.88,p+U*7.47,1.72,0.35,Color("faffff"),10)
	var axis=Vector3(-0.59*side,0.44,0.71).normalized()
	var pivot=p+U*5.62
	m.pole(pivot+axis*1.88,pivot+axis*4.19,0.74,0.58,INK,9)
	m.pole(pivot+axis*3.72,pivot+axis*4.12,0.69,0.69,RED,9)
	m.pole(pivot+axis*4.11,pivot+axis*4.24,0.44,0.44,Color("82fafa"),9)
	near.box(p+U*1.22+B*2.32,Vector3(1.63,2.44,0.39),INK)
	near.box(p+U*1.14+B*2.56,Vector3(1.28,2.25,0.12),RED)
	near.box(p+U*1.64+B*2.63,Vector3(0.92,0.47,0.08),GOLD)

func _town(m,p:Vector3,side:int):
	_pillar(m,p,4.38)
	for j in range(3):
		var pt=p+Vector3((-2.36+j*2.36)*side,0,(j-1)*1.83)
		var s=1.46 if j!=1 else 2.08
		_planks(m,pt,s,[Color("9b5a6b"),Color("483b6d"),Color("346c87")][j],Color("34284d"))
	var mast=p+U*6.55
	m.pole(p,mast,0.16,0.112,WOOD)
	m.stone(mast,Vector3.ONE*0.51,Color("ffd460"),7)
	accents.lantern(mast,GOLD)
	for j in range(2):
		var rise=4.34+j*0.86
		m.pole(p+U*rise,p+U*(rise+0.53),1.24-j*0.44,0.09,RED,7)
