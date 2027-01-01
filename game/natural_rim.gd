extends RefCounted
## Region-specific hanging gardens grow only from the surveyed underside
## of crags. Root positions never slide as the camera changes or wind turns.
const Batch=preload("res://alpine_mesh.gd")
const Flow=preload("res://natural_drip.gd")
const U=Vector3.UP
const H=Vector3(1.,0.,1.)
const VERT="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform vec3 daylight=vec3(1.);
uniform vec3 mist;
uniform vec2 haze;
uniform highp float sec;
uniform float gust;
uniform float wet;
uniform float quality;
uniform int zone;
uniform sampler2D strata : filter_linear_mipmap,repeat_enable;
varying vec3 here;
varying float group_id;
varying float rim;
void vertex(){
	float mark=COLOR.a;
	float bulbs=1.-step(.1,mark);
	group_id=bulbs;
	rim=smoothstep(.9,1.,mark);
	float bend=(1.-rim)*(1.-bulbs)*smoothstep(.12,.85,mark);
	highp float phase=sec*1.8+dot(VERTEX.xz,vec2(.954,.76));
	VERTEX.x+=bend*(.07+.042*gust)*sin(phase);
	VERTEX.z+=bend*.04*cos(phase*.42);
	here=VERTEX;
	COLOR.rgb*=mix(daylight,vec3(1.),bulbs*.77);
	if(bulbs>.5){
		float b=.5+.5*sin(sec*2.+dot(here,vec3(3.3,.21,.37)));
		COLOR.rgb*=.98+b*.18;
	}
	vec3 diff=here-CAMERA_POSITION_WORLD;
	COLOR.rgb=mix(COLOR.rgb,mist,.844*smoothstep(haze.x,haze.y,length(diff)));
}
void fragment(){
	vec3 n=normalize(cross(dFdx(here),dFdy(here))+vec3(.00000001));
	float l=abs(dot(n,vec3(.39,.77,-.51)));
	vec3 c=COLOR.rgb;
	if(quality>0. && rim>.5){
		vec4 grain=texture(strata,vec2(here.x+.63*here.z,here.y-.32*here.z)*1.23);
		c*=.814+.32*grain.r+.064*grain.a;
		if(zone==3){
			vec3 view=normalize(CAMERA_POSITION_WORLD-here);
			c+=vec3(.27,.32,.39)*pow(abs(dot(normalize(vec3(.45,.66,-.49)+view),n)),16.);
		}
	}
	c*=mix(.88+.17*l,1.,group_id);
	ALBEDO=c;
}
"""
const RUN="""
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never,fog_disabled;
uniform highp float sec;
uniform vec3 daylight=vec3(1.);
uniform vec3 mist;
uniform float flow;
uniform float quality;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
varying vec3 here;
varying float id;
varying float seam;
varying float dist;
varying vec2 section;
void vertex(){
	here=VERTEX;
	id=floor(COLOR.a*10.+.5);
	seam=COLOR.r;
	section=COLOR.gb;
	if(id<1.5){
		VERTEX.xz+=vec2(.014,.022)*sin(sec*2.3+VERTEX.y*.67+VERTEX.x*.13);
	}else if(id<2.5){
		float phase=fract(sec*1.38+seam);
		VERTEX.y+=phase*(1.-phase)*COLOR.g*1.33;
		VERTEX.xz+=vec2(cos(seam*45.),sin(seam*45.))*phase*COLOR.b*.57;
	}else if(id<3.5){
		VERTEX.y+=.015*sin(sec*3.+here.x*.513);
	}else if(id<4.5){
		float degree=smoothstep(.05,.23,section.y)*(1.-smoothstep(.68,.96,section.y));
		VERTEX.xz+=vec2(.023,.018)*degree*sin(sec*3.6+here.y*2.2+here.x*.38);
	}
	dist=length(VERTEX-CAMERA_POSITION_WORLD);
}
void fragment(){
	float alpha=.61;
	vec3 water=vec3(.68,.85,.85);
	if(id<1.5){
		highp vec2 uv=vec2(here.x+here.z*.81,here.y*.23+sec*.97);
		float sparkle=texture(grain,uv).r;
		float width=1.-abs(2.*seam-1.);
		float streak=smoothstep(.39,.72,sparkle+width*.12);
		float g=quality>.5?texture(grain,uv*vec2(2.61,1.33)+vec2(sec*.01,sec*.42)).a:.4;
		float fade=smoothstep(.0,.68,width);
		water=mix(vec3(.37,.687,.732),vec3(.92,.997,1.),streak*.83+g*.19);
		alpha=(.31+.48*streak)*fade*(.4+.6*flow);
	}else if(id<2.5){
		water=vec3(.823,.956,1.);
		alpha=(1.-fract(sec*1.38+seam))*.92;
	}else if(id<3.5){
		float foam=texture(grain,here.xz*1.5+sec*.084).r;
		water=mix(vec3(.31,.61,.68),vec3(.93,.995,.985),foam*.91);
		alpha=(1.-seam)*smoothstep(.28,.74,foam+.08)*.93;
	}else if(id<4.5){
		float splash=smoothstep(.63,.81,section.y);
		highp float v=here.y*.069+sec*.407;
		highp vec2 uv=vec2(seam*2.33+sin(v*3.22+seam*10.)*.027+here.y*.013,v);
		vec4 bands=texture(grain,uv);
		float misty=texture(grain,vec2(uv.x*2.69,here.y*.292+1.57*sec)).a;
		float light=quality>.5 ? texture(grain,vec2(seam*4.48+bands.g*.06,here.y*.117+sec*.64)).r : .46;
		float foam=clamp(.22*misty+.32*light+.5*bands.r+.395*(section.x-.53)+.21*splash,0.,1.);
		float spray=sin(here.y*1.41+sec*3.6+here.z*1.95);
		float fade=smoothstep(.0,.18,min(seam,1.-seam)+.17*(bands.r-.53)+.017*spray);
		fade*=1.-smoothstep(.78,.995,section.y);
		water=mix(vec3(.221,.562,.623),vec3(.969,.985,1.),smoothstep(.32,.85,foam));
		alpha=(.076+.853*smoothstep(.18,.77,foam))*(.69+.31*flow)*fade;
	}else{
		vec2 p=here.xz*1.24;
		vec4 sand=texture(grain,p+.052*sec);
		float trail=fract(.31*sec-seam+.22*sand.r);
		float whirl=texture(grain,p.yx*2.32+vec2(sec*.14,.05*sec)).a;
		float foam=smoothstep(.32,.84,.49*sand.r+.51*whirl+.141*trail);
		water=mix(vec3(.168,.371,.408),vec3(.95,1.,.964),foam*(1.-.57*seam));
		alpha=(.48+foam*.45)*(1.-smoothstep(.28,1.,seam));
	}
	ALBEDO=mix(water*daylight,mist,.7*smoothstep(12.,95.,dist));
	ALPHA=alpha*(1.-smoothstep(42.,quality<.5?56.:99.,dist));
}
"""
const ROOT=["2e4632","673128","16394a","5089a4","383052","704937","325963","603730","434330","301b23","333859"]
const TIPS=["91b952","ffbd59","54b989","d8ffff","ffdaa7","ffd690","7bd6b7","fb9e69","ff974f","e99959","94cbe3"]
var g=RandomNumberGenerator.new()
var r
var zone=0
var stem
var streams
var cells=[]
var winter=Color.WHITE
var bud=Color.WHITE
var foot=Color.WHITE
var mark_count=0
var triangles=0
var jmat
var smat
var last_quality=-1
var last_sun=Vector3(-1.,0.,0.)

func _unit(angle:float)->Vector3:
	return Vector3(cos(angle),0.,sin(angle))

func _ink(c:Color,b=.0)->Color:
	c.a=.18+.66*b
	return c

func _lamp(c:Color)->Color:
	c.a=.05
	return c

func _clump(q:Vector3,w:float,v:Vector3,low:Color,col:Color):
	var prev=q+Vector3.RIGHT*w
	for i in 5:
		var k=q+_unit((i+1)*TAU/5.)*w
		stem.wash(prev,k,q+v,low,col.darkened(g.randf_range(.09,.38)),col)
		prev=k

func _shoot(q:Vector3,angle:float,len_:float,wide:float,top:Color):
	var across=_unit(angle)*wide
	var tip=q-U*len_+across*.22
	var collar=q+U*.049
	var e=collar+_unit(angle)*wide*.84
	for j in 5:
		var a=angle+(j+1)*TAU/5.
		var h=collar+_unit(a)*wide*.84
		var mid=(e+tip)*.5+(_unit(a)-U*.5)*wide*.14
		var edge=(h+tip)*.5+(_unit(a)-U*.5)*wide*.14
		var c=foot.lerp(top,g.randf_range(.27,.72))
		stem.band(e,h,edge,mid,foot,c)
		stem.wash(mid,edge,tip,c,c.lightened(.17),top)
		e=h

func _moss(q:Vector3,angle:float,len_:float,col:Color,f:int):
	var tip=q
	var side=_unit(angle+PI*.5)
	var size=clampf(len_*.074,.016,.085)
	for i in f:
		var t=float(i+1)/f
		var old=tip
		var v=_unit(angle+.37*sin(t*PI))
		tip=q+v*len_*(.19*sin(t*2.4)+.061*t)-U*len_*t
		var w=side*size*(1.12-t*.44)
		var c=_ink(foot.lerp(col,t),t)
		stem.band(old-w*.19,old+w*.19,tip+w*.14,tip-w*.14,_ink(foot.lerp(col,t*.71),t-.11),c)
		for k in [-1.,1.]:
			var p=tip+size*v*(1.32+t)+k*w*g.randf_range(1.64,3.1)-U*size*(2.1-t)
			var ridge=tip+v*size*.57+k*w*1.5
			var shade=col.lerp(foot,t*.35)
			stem.wash(lerp(old,tip,.41),p,ridge,c,_ink(shade,t),_ink(col,t))
			stem.wash(ridge,p,tip-U*size*.59,_ink(col,t),_ink(shade,t),_ink(shade.darkened(.17),t))
	return tip

func _bloom(v,q:Vector3,amnt:float,dir_:float):
	var l=amnt
	var f=g.randf()
	var p=q+U*.014
	if zone in [3,10]:
		for j in (4 if zone==3 else 2):
			var n=p+_unit(dir_+j)*(.039*j)
			_shoot(n,dir_+j,l*g.randf_range(.37,1.11),.033+l*.072,bud.lerp(winter,g.randf()))
		return
	if zone in [1,7,9]:
		var tint=bud.lerp(foot,f*.67)
		_clump(p,l*.23,-U*l*.41,foot,tint)
		for j in 4:
			var end=p+_unit(dir_+j)*l*.11
			var size=l*g.randf_range(.36,.98)
			_shoot(end,dir_+j,size,size*.137,tint)
			if zone==1 and j==1:
				stem.stone(end-U*size,Vector3(.047,.086,.049),_lamp(bud),6)
		return
	if zone==6:
		for j in 3:
			var h=p+_unit(dir_+j)*.08
			var size=l*g.randf_range(.38,1.18)
			var tip=h-U*size*.38
			stem.pole(h,tip,size*.088,size*.076,foot,5)
			for k in 3:
				var shift=_unit(dir_+k*2.1)*size
				var cap=tip-U*size*.24+shift*.16
				stem.pole(tip,cap,size*.071,size*.047,bud,4)
				stem.stone(cap,Vector3.ONE*size*.067,winter,4)
		return
	var c=bud.lerp(foot,.49*f)
	var tip=_moss(p,dir_,l,c,5 if zone==2 else 4)
	if zone in [4,8]:
		var ink=_lamp(bud) if zone==4 else bud
		var width=clampf(l*.106,.042,.124)
		stem.stone(tip,Vector3(width,width*(.68 if zone==8 else 1.23),width),ink,6)
		if zone==8:_clump(tip,width,-U*width,foot,dye("f5cc8a"))
	elif zone==5 and f<.32:
		var end=tip-U*.087
		_clump(end,.046,-U*.15,c,winter)
	elif v.flow and f<.65:
		stem.stone(tip,Vector3(.021,.057,.021),winter,5)

func dye(s:String)->Color:
	return Color(s)

func _overhang(v):
	var t=r.tors.list[v.tor]
	var q=v.q
	var a=v.a
	var side=_unit(a+PI*.5)
	var spread=clampf(v.width,.32,1.83)
	var stalks=g.randi_range(4,8)
	if zone in [2,3,4,8]:stalks+=3
	var n=t.span(q)
	var base=foot.lerp(bud,g.randf_range(.04,.22))
	for k in stalks:
		var at=float(k)/stalks-.5
		var root=q+side*spread*at+_unit(a)*g.randf_range(-.16,.14)
		var h=t.span(root).x
		if absf(h-q.y)>1.64:continue
		root.y=h
		if absf(r.roof(root-U*.45)-h)>.035:continue
		var floor_y=maxf(r.height_at(root.x,root.z),r.upper_floor(root-U*.55))
		var length=clampf(minf(v.gap*.29,h-floor_y-1.78),.0,1.85)
		if length<.16:continue
		var len_=minf(length,g.randf_range(.19,1.09)*spread*.9)
		if zone==3:len_*=.79
		if zone in [1,6,7,9]:len_*=.54
		var size=clampf(len_*.186,.076,.246)
		stem.stone(root,Vector3(size,size*.63,size*1.11),base,6,a)
		_bloom(v,root,len_,a+g.randf_range(-1.16,1.16))

func _fall(v):
	var top=v.q-U*.033
	var width=g.randf_range(.067,.134)
	var side=_unit(v.a+PI*.5)
	var fwd=_unit(v.a)
	var h=v.gap
	for j in 4:
		var spread=(side if j<2 else fwd)*width*(1. if j%2==0 else .62)
		var q=top+side*[.0,-.085,.031,.13][j]
		var e=q-U*h
		var left=Color(0.,.4,.52,.1)
		var right=Color(1.,.3,.43,.1)
		streams.wash(q-spread,q+spread,e+spread*.68,left,right,right)
		streams.wash(e+spread*.68,e-spread*.68,q-spread,right,left,left)
	var bed=v.p+U*.056
	var up=r.footing(v.p)
	var center=Color(.0,.3,.65,.3)
	var edge=Color(1.,.3,.23,.3)
	for i in 17:
		var aa=i*TAU/17.
		var bb=(i+1)*TAU/17.
		var p=bed+_unit(aa).slide(up)*.64
		var q=bed+_unit(bb).slide(up)*.64
		streams.wash(bed,p,q,center,edge,edge)
	for i in 26:
		var p=bed+_unit(2.39*i)*g.randf_range(.0,.13)
		var w=g.randf_range(.009,.022)
		var tint=Color(g.randf(),g.randf_range(.31,1.),g.randf_range(.36,1.),.2)
		streams.tri(p+side*w,p-side*w,p+U*w*3.,tint)
		streams.tri(p+fwd*w,p-fwd*w,p+U*w*3.,tint)
	for i in 9:
		var a=i*2.39
		var p=bed+_unit(a).slide(up)*g.randf_range(.25,.61)-U*.05
		var w=g.randf_range(.049,.124)
		stem.stone(p,Vector3(w,w*.92,w*.87),foot.lerp(bud,g.randf()*.49),6,a)

func _make(code:String)->ShaderMaterial:
	var source=preload("res://shader_depot.gd").take(code)
	var mat=ShaderMaterial.new()
	mat.shader=source
	return mat

func build(w):
	r=w.route
	if r.living==null:return
	var plan=r.living.springs
	if plan.lips.is_empty() and plan.fault.sectors.is_empty():return
	zone=r.zone
	bud=dye(TIPS[zone])
	foot=dye(ROOT[zone])
	winter=dye("fffcea") if zone!=6 else dye("9ce0d9")
	smat=_make(VERT)
	jmat=_make(RUN)
	smat.set_shader_parameter("zone",zone)
	var info=preload("res://natural_rock.gd").FORMATIONS[w.zone]
	w.natural.grains.bind(smat,"strata",info[0])
	w.natural.grains.bind(jmat,"grain",info[1])
	var sectors={}
	for v in plan.lips:
		var key=_bucket(v.q)
		if not sectors.has(key):sectors[key]=[Batch.new(),Batch.new()]
		stem=sectors[key][0]
		streams=sectors[key][1]
		g.seed=v.key
		_overhang(v)
		if v.flow:_fall(v)
		mark_count+=1
	var detail=preload("res://natural_wall.gd").new()
	for facet in plan.fault.sectors:
		var bin_id=_bucket(facet.at)
		if not sectors.has(bin_id):sectors[bin_id]=[Batch.new(),Batch.new()]
		detail.grow(r,facet,sectors[bin_id])
		mark_count+=1
	for key in sectors:
		for i in 2:
			var part=sectors[key][i]
			var mesh=part.emit(w,smat if i==0 else jmat,"HangingGardens" if i==0 else "CliffSpring")
			if mesh==null:continue
			mesh.extra_cull_margin=.81
			cells.append([mesh,i,mesh.get_aabb().size.length()*.5])
			triangles+=int(part.vertices.size()/3)
	stem=null
	streams=null
	r=null

func _bucket(p:Vector3)->Vector3i:
	return Vector3i(floori(p.x/54.),floori(p.y/44.),floori(p.z/54.))

func tick(w,t:float,gust:float):
	if cells.is_empty():return
	var grade=w.natural.quality
	if grade!=last_quality:
		last_quality=grade
		for pair in cells:
			# Godot measures from the mesh centre. Include its half diagonal
			# so a nearby leaf or waterfall never vanishes at a cell corner.
			pair[0].visibility_range_end=pair[2]+([21.,34.,58.,83.][grade] if pair[1]==0 else [43.,57.,76.,96.][grade])
		smat.set_shader_parameter("haze",w.haze_span(grade<2))
		for mat in [smat,jmat]:mat.set_shader_parameter("quality",float(grade))
	var tint=w.pm.get_shader_parameter("daylight")
	if tint!=null and tint!=last_sun:
		last_sun=tint
		for mat in [smat,jmat]:
			mat.set_shader_parameter("daylight",tint)
			mat.set_shader_parameter("mist",w.pm.get_shader_parameter("mist"))
	var sec=t # Trigonometric and texture clocks share no short period.
	smat.set_shader_parameter("gust",gust)
	smat.set_shader_parameter("sec",sec)
	jmat.set_shader_parameter("sec",sec)
	jmat.set_shader_parameter("flow",Flow.flux(zone,w.route.weather))
