extends RefCounted
## Continuous surface reconstructed from the player's three-view character drawing.
## y is measured from the crown down in drawing units. The sole is at 565.
## The arm and leg profiles include their hands and feet. Each limb bends on the
## GPU across a smooth weight ramp, so there are no seams at moving joints.
const S=1.55/469.0
const PELVIS=Vector3(0,414,421)
const NECK=Vector3(0,190,405)
const EYE=Vector3(0,128,460)
const HEAD_PROFILE=[
	[95.3,0.12,426.8,427.2],[96.2,13,414,440],[98,20,406,447],
	[101,26,399,453],[105,31.5,393,458],[110,36.4,389,462],
	[116,40.6,384,465],[122,43.5,379,467],[128,45,375,469],
	[134,46.4,372,473],[140,47.3,369,476],[146,48.7,367,477.7],
	[150,49.6,365,478.0],[154,50.6,363,477.1],[158,51.7,361,475.8],
	[164,53.6,358,473.6],[171,56.2,355,469.5],[178,59.0,352,466.2],
	[185,63.1,350,464],[192,68.5,347,463.4],[198,73.9,345,463.7],
	[205,80.2,343,464.8],[213,87.8,340,466.7],[222,92.4,338,470.2],
	[231,93.5,336,473.9],[241,91.1,334.8,478.4],[252,87.6,333.5,482.7],
	[262,86.8,332.8,486.5],[274,90.8,331.8,492.4],[286,95.8,330.7,498.5],
	[298,99.7,329.9,503.4],[310,102.1,329.2,507.7],[322,102.7,329,510.7],
	[334,102.4,329.4,512.2],[344,101.6,330.1,511.7],[355,100.7,331.8,509.7],
	[366,98.7,334.2,506.7],[376,96.1,337.1,502.6],[385,92.5,341.1,498.5],
	[393,88.6,345.5,493.7],[400,84.4,350.3,487.5],[407,78.2,356.4,480.6],
	[414,68.4,364.6,472.3],[420,58.4,374.3,462.1],[425,46.2,384.7,452.2],
	[429,35,394.7,441.2],[432,24,404.4,432.4],[433.5,12,412,425],
	[434.1,0.1,418.2,418.6]]
const BODY_GRADIENT=[
	[95,"f8e98a"],[108,"f6e262"],[128,"f0d753"],[150,"f0d551"],[175,"edcf47"],
	[201,"eccb40"],[220,"efce43"],[243,"efc638"],[278,"e9bd31"],[317,"e7b52e"],
	[340,"e6b02c"],[367,"dfa529"],[393,"d69425"],[412,"cc8221"],[427,"c4771d"],[435,"ae5b1a"]]
const ARM_GRADIENT=[
	[191,"efd047"],[216,"f1d54a"],[242,"efc141"],[268,"e5ae2c"],[294,"d89924"],
	[316,"edc43a"],[335,"eab936"],[350,"e2ad34"],[363,"d99a31"],
	[371,"b67f2e"],[378,"936737"],[386,"746143"],[396,"554835"],[408,"403327"],[414,"392d21"]]
const LEG_GRADIENT=[
	[380,"d79424"],[403,"d08c21"],[420,"cd8620"],[440,"d69c26"],[460,"d69d25"],
	[480,"d09723"],[500,"c17e19"],[516,"b16815"],[526,"a8601f"],[533,"aa7331"],
	[541,"b58b4b"],[547,"af8a57"],[554,"957448"],[559,"705433"],[565,"4e3821"]]
const CODE="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform mat3 joint=mat3(1.0);
uniform mat3 ankle=mat3(1.0);
uniform vec3 offset=vec3(0.0);
uniform vec3 pivot=vec3(0.0);
uniform bool is_body=false;
uniform bool is_eye=false;
uniform vec4 pigment=vec4(0.);
uniform bool wave_hand=false;
uniform bool line_grip=false;
uniform bool braced=false;
uniform vec4 elbow_turn=vec4(0.,0.,0.,1.);
uniform float greeting=0.;
uniform float smile=0.;
// Only the first-person copy of a planted arm may have a shoulder tuck.
// The shared solver, third person and the planted palm keep their pose.
instance uniform vec3 tucked_shoulder=vec3(0.);
instance uniform float palm_dust=0.;
varying vec3 world_n;
void vertex() {
	float k=UV.x;
	if(smile>0.){
		float delta=UV.y*smile;
		VERTEX.y-=delta;
		VERTEX.z+=delta*.265;
	}
	// The resting grasp and the fan share one palm. Keep the visible gaps
	// in the fingers at every distance, including the mobile detail levels.
	if(line_grip){
		if(UV2.x>0.63){
			VERTEX=offset+ankle*(VERTEX-offset);
			NORMAL=normalize(ankle*NORMAL);
		}
	}else if(wave_hand){
		float row=UV2.x*600.;
		float unit=-offset.y/147.;
		float soft=greeting*smoothstep(223.,270.,row)*(1.-smoothstep(314.,374.,row));
		float centerZ=unit*(-8.*smoothstep(255.,305.,row)-33.*smoothstep(305.,375.,row));
		VERTEX.z=mix(VERTEX.z,centerZ,soft*.054);
		float heel=greeting*smoothstep(318.,375.,row)*(1.-smoothstep(375.,386.,row));
		VERTEX.x+=heel*.235*(VERTEX.x-offset.x);
		VERTEX.z+=heel*.404*(VERTEX.z-centerZ);
		if(row>351.){
			float taper=smoothstep(351.,388.,row);
			float h=max(0.,row-375.);
			float fold=smoothstep(373.,401.,row)*(1.-greeting);
			vec3 local=VERTEX-offset;
			local.x-=fold*unit*(.13*h+1.2);
			local.z-=fold*(local.z*.65+2.6*unit);
			local.y+=fold*unit*.35*h;
			VERTEX=offset+mix(local,ankle*local,taper);
			NORMAL=normalize(mix(NORMAL,ankle*NORMAL,taper));
		}
	}
	if(UV2.x>0.855){
		float taper=smoothstep(513.0,543.0,UV2.x*600.0);
		VERTEX=mix(VERTEX,offset+ankle*(VERTEX-offset),taper);
		NORMAL=normalize(mix(NORMAL,ankle*NORMAL,taper));
	}
	vec3 rel=VERTEX-pivot;
	VERTEX=pivot+mix(rel,joint*rel,k);
	// Ordinary linear blending flattens a sharply bent elbow. Interpolate
	// the rotation around the hinge in the small band that actually bends.
	if(greeting>0. && k>0. && k<1.){
		vec4 q=normalize(mix(vec4(0.,0.,0.,1.),elbow_turn,k));
		vec3 curved=rel+2.*cross(q.xyz,cross(q.xyz,rel)+q.w*rel);
		VERTEX=mix(VERTEX,pivot+curved,greeting*.94);
	}
	NORMAL=normalize(mix(NORMAL,joint*NORMAL,k));
	VERTEX+=tucked_shoulder*(1.-smoothstep(239.,351.,UV2.x*600.));
	world_n=normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment(){
	vec3 n=normalize(world_n);
	vec3 c=COLOR.rgb;
	float y=UV2.x*600.0;
	float front=UV.y;
	if(greeting>0.0){
		// Restore skylight to the raised side, normally shaded by the belly.
		float lift=greeting*smoothstep(224.,276.,y)*(1.-smoothstep(347.,379.,y));
		c=mix(c,vec3(.935,.734,.185),lift*.56);
		c=mix(c,vec3(.365,.30,.215),greeting*smoothstep(356.,385.,y)*.65);
	}
	if(is_body&&front>0.28&&y>106.0&&y<162.0){
		vec2 v=vec2((abs(UV2.y)*103.8-28.4)/11.0,(y-128.7)/12.4);
		float socket=1.0-smoothstep(0.85,1.39,length(v));
		c=mix(c,vec3(0.52,0.59,0.20),0.31*socket*smoothstep(0.29,0.76,front));
		float lip=(1.0-smoothstep(0.0,6.0,abs(y-153.0)))*(1.0-smoothstep(0.15,0.25,abs(UV2.y)));
		c=mix(c,vec3(0.93,0.75,0.29),0.45*lip);
	}
	// Remap the painted gold shading only. The cream chest, smile, eyes,
	// fingertips, toe pads and climbing chalk keep their original materials.
	if(pigment.a>0.5 && !is_eye){
		float lit=dot(c,vec3(.56,.38,.06));
		float value=clamp(lit*1.23,.22,1.);
		float gloss=smoothstep(.79,.96,lit);
		float tint=is_body?1.:smoothstep(.09,.36,c.r-c.b);
		vec3 base=mix(pigment.rgb,vec3(1.),.035)*value;
		vec3 hue=base+(.027+.13*gloss)*(vec3(1.)-base)*value;
		c=mix(c,hue,tint);
	}
	if(is_body&&y>224.0&&y<376.0&&front>0.01){
		float q=(y-328.0)/(y<328.0?97.0:42.0);
		float r2=UV2.y*UV2.y+q*q;
		float edge=(1.0-smoothstep(0.906,1.086,r2))*smoothstep(0.08,0.31,front);
		vec3 cream=mix(vec3(0.917,0.858,0.756),vec3(0.817,0.713,0.551),smoothstep(265.0,372.0,y));
		cream=mix(cream,vec3(0.70,0.49,0.32),0.18*(1.0-front));
		c=mix(c,cream,edge);
	}
	float key=dot(n,normalize(vec3(-0.38,0.92,0.1)));
	float blend=(1.0-smoothstep(224.0,274.0,y))*smoothstep(181.0,211.0,y);
	key=mix(key,0.38,blend*0.96);
	key=mix(key,-0.23,smoothstep(381.0,411.0,y)*(1.0-smoothstep(411.0,434.0,y)));
	float fill=1.0-clamp(dot(normalize(NORMAL),VIEW),0.0,1.0);
	vec3 rgb=c*(0.991+0.048*key)+vec3(0.011,0.016,0.007)*max(key,0.0);
	rgb+=pow(fill,4.0)*vec3(0.033,0.041,0.031)*(1.0-blend);
	if(!is_eye){
		float edge=pow(fill,2.1);
		rgb+=vec3(-0.005,0.003,0.019)+vec3(-0.013,-0.013,0.032)*edge;
	}
	if(braced || line_grip){
		// Soft skylight keeps the dark digits legible against volcanic rock.
		float pad=smoothstep(355.,385.,y);
		rgb+=pad*(.42+.44*max(0.,n.y)+.43*fill)*vec3(.165,.125,.081);
	}
	if(is_eye){rgb=c;}
	if(!is_body&&!is_eye&&y>240.0&&y<384.0){
		float band=smoothstep(244.0,281.0,y)*(1.0-smoothstep(349.0,380.0,y));
		rgb+=band*vec3(0.023,0.061,0.011)*max(0.0,n.z);
	}
	if(palm_dust>0.0){
		// Wears from the wrist towards the finger pads. No extra pass.
		float powder=smoothstep(370.-palm_dust*24.,391.-palm_dust*15.,y);
		float dust=powder*palm_dust*(.69+.10*front+.08*n.y);
		rgb=mix(rgb,vec3(.88,.85,.72)*(.82+.18*max(0.,n.y)),dust);
	}
	if(!OUTPUT_IS_SRGB){rgb=pow(max(rgb,vec3(0.0)),vec3(2.2));}
	ALBEDO=rgb;
}
"""
static func dye_vector(packed:int)->Vector4:
	if packed<0 or packed>0xffffff:return Vector4.ZERO
	return Vector4(float((packed>>16)&255)/255.,float((packed>>8)&255)/255.,float(packed&255)/255.,1.)

static var shader:Shader
static var library={}
var resolution=0
var points=PackedVector3Array()
var normals=PackedVector3Array()
var shades=PackedColorArray()
var weights=PackedVector2Array()
var aux=PackedVector2Array()
var cells=PackedInt32Array()

static func to_scene(v:Vector3) -> Vector3:
	return Vector3(v.x,-v.y,-v.z)*S

static func hip(s:int) -> Vector3:
	return Vector3(49*s,413,424)

static func knee(s:int) -> Vector3:
	return Vector3(55*s,476,413)

static func ankle(s:int) -> Vector3:
	return Vector3(65*s,528,404)

static func shoulder(s:int) -> Vector3:
	return Vector3(83*s,228,409)

static func elbow(s:int) -> Vector3:
	return Vector3(120*s,305,417)

static func palm(s:int) -> Vector3:
	return Vector3(122*s,375,450)

static func paint(stops:Array,y:float) -> Color:
	for i in range(1,stops.size()):
		if y<=stops[i][0]:
			return Color(stops[i-1][1]).lerp(Color(stops[i][1]),clampf(inverse_lerp(stops[i-1][0],stops[i][0],y),0,1))
	return Color(stops[-1][1])

func geometry(part:String,side:int,detail:=0)->ArrayMesh:
	resolution=clampi(detail,0,3)
	var key=part+str(side)+":"+str(resolution)
	if not library.has(key):
		match part:
			"body": _body()
			"lap": _body(true)
			"eyes": _eyes()
			"mouth": _mouth()
			"laugh_face": _laugh_face()
			"laugh_eyes": _laugh_eyes()
			"laugh_arm":
				_arm(1)
				for i in points.size():
					points[i].x=-points[i].x
					normals[i].x=-normals[i].x
					aux[i].y=-aux[i].y
				cells.reverse()
			"arm": _arm(side)
			"rope_arm": _arm(side,true)
			"leg": _leg(side)
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=points
		a[Mesh.ARRAY_NORMAL]=normals
		a[Mesh.ARRAY_COLOR]=shades
		a[Mesh.ARRAY_TEX_UV]=weights
		a[Mesh.ARRAY_TEX_UV2]=aux
		a[Mesh.ARRAY_INDEX]=cells
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		library[key]=mesh
	return library[key]

func create(part:String,side:int,pivot:Vector3) -> MeshInstance3D:
	if not shader:
		shader=Shader.new()
		shader.code=CODE
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("pivot",pivot)
	if part=="arm": mat.set_shader_parameter("offset",to_scene(palm(side)-shoulder(side)))
	if part=="leg": mat.set_shader_parameter("offset",to_scene(ankle(side)-hip(side)))
	mat.set_shader_parameter("wave_hand",part=="arm" and side==1)
	mat.set_shader_parameter("is_body",part=="body")
	mat.set_shader_parameter("is_eye",part in ["eyes","mouth","laugh_face","laugh_eyes"])
	var node=MeshInstance3D.new()
	node.name=part+str(side)
	node.mesh=geometry(part,side)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override=mat
	node.extra_cull_margin=0.65
	return node

func _vertex(p:Vector3,c:Color,k:float,f:float,y:float):
	points.append(p)
	shades.append(c)
	weights.append(Vector2(k,f))
	aux.append(Vector2(y/600.0,p.x/(S*103.8)))
	normals.append(Vector3.UP)

# A closed ring has one vertex per sample. Normals are taken across neighbouring
# rings in both directions instead of interpolating hard cylinder facets.
func _finish_grid(base:int,rows:int,cols:int,close:bool=true):
	for j in rows:
		var lower=base+mini(j+1,rows-1)*cols
		var upper=base+maxi(j-1,0)*cols
		var row=base+j*cols
		for i in cols:
			var left=(i-1+cols)%cols if close else maxi(0,i-1)
			var right=(i+1)%cols if close else mini(i+1,cols-1)
			var u=points[row+right]-points[row+left]
			var v=points[lower+i]-points[upper+i]
			var n=u.cross(v).normalized()
			if n.length_squared()<0.2: n=Vector3.FORWARD
			normals[row+i]=n
			if j<rows-1 and (close or i<cols-1):
				cells.append_array([row+i,lower+right,row+right,row+i,lower+i,lower+right])

func _samples(rows:Array):
	if resolution==0 or rows.size()<6: return rows
	var steps=[1,2,3,4][resolution]
	var kept=[]
	for i in rows.size():
		# Preserve the shoulders, heel, upper lip and extremities at every LOD.
		var y=int(rows[i][0])
		if i%steps==0 or i==1 or i>=rows.size()-2 or y in [110,128,150,158,231,285,291,296,301,307,312,318,329,334,375,376,393,403,414,530,545,550,553,557,559,561]:
			kept.append(rows[i])
	return kept

func _body(first_person:=false):
	var seg=[48,26,16,10][resolution]
	var profile=_samples(HEAD_PROFILE)
	if first_person:
		# The view mesh ends inside the collar, so the head cannot cover the lens.
		profile=profile.filter(func(row):return row[0]>=226.)
		profile.push_front([205.,.1,380.,380.2])
	for row in profile:
		var y=float(row[0])
		var w=float(row[1])
		var z=(row[3]+row[2])*0.5
		var rz=(row[3]-row[2])*0.5
		var col=paint(BODY_GRADIENT,y)
		for i in seg:
			var t=TAU*i/seg
			var dx=sin(t)
			var front=cos(t)
			var p=Vector3(w*dx,y,z+rz*front)
			if first_person:
				# Taper the near side into the collar while preserving the hip seam.
				var k=1.-smoothstep(316.,426.,y)
				p.z-=k*(29.+.58*rz*front)
				p.x*=1.-k*.10
			var ch=smoothstep(123.0,169.0,y)*(1.0-smoothstep(169.0,222.0,y))*pow(maxf(0.0,front),1.5)
			var c=col.lerp(Color("d99027"),ch*0.87)
			var ao=smoothstep(225.0,281.0,y)*(1.0-smoothstep(326.0,393.0,y))*pow(absf(dx),8)
			c=c.lerp(Color("a74e10"),0.58*ao)
			if y<156:
				var cheek=exp(-pow((y-143)/15.0,2))*smoothstep(0.07,0.69,absf(dx))*maxf(0,front)
				c=c.lerp(Color("df962b"),cheek*0.74)
			_vertex(to_scene(p-PELVIS),c,1.0-smoothstep(158,226,y),front,y)
	_finish_grid(0,profile.size(),seg)

static func _face(x:float,y:float) -> Vector3:
	for i in range(1,HEAD_PROFILE.size()):
		var a=HEAD_PROFILE[i-1]
		var b=HEAD_PROFILE[i]
		if y>b[0]: continue
		var t=clampf(inverse_lerp(a[0],b[0],y),0,1)
		var w=lerpf(a[1],b[1],t)
		var back=lerpf(a[2],b[2],t)
		var tip=lerpf(a[3],b[3],t)
		var front=0.5*(tip+back)+0.5*(tip-back)*sqrt(maxf(0,1.0-x*x/(w*w)))
		return Vector3(x,y,front)
	return Vector3(x,y,420)

func _eyes():
	var seg=[32,16,10,7][resolution]
	for side in [-1,1]:
		var base=points.size()
		var axis=Vector3(side*0.331,0.155,0.931).normalized()
		var dx=Vector3(axis.z,0,-axis.x).normalized()
		var dy=axis.cross(dx).normalized()
		var center=Vector3(side*27.0,128.48,459.57)
		var curves=[0.002,0.26,0.45,0.535,0.567,0.67,0.84,1.04,1.26,1.49,1.72,1.96,2.23,2.57,2.91,3.137]
		if resolution>0:
			curves=[.002,.243,.448,.535,.572,1.23,1.71,2.26,3.137]
		for j in curves.size():
			var a=curves[j]
			for i in seg:
				var t=TAU*i/seg
				var p=center+dx*(12.70*sin(a)*cos(t))+dy*(13.48*sin(a)*sin(t))+axis*(9.55*cos(a))
				p.z+=0.184*(p.y-128.0)
				p.z+=2.14*(1.0-smoothstep(23.4,29.0,absf(p.x)))*smoothstep(125.0,136.0,p.y)
				var g=clampf((p.y-115.5)/25.0,0.0,1.0)
				var c=Color("9bd871").lerp(Color("507f2d"),g)
				if j<4: c=Color("0b2116").lerp(Color("030e05"),g)
				elif j==4: c=Color("77b74f").lerp(Color("507a35"),g)
				elif j>7: c=c.darkened((j-7)*0.046)
				_vertex(to_scene(p-EYE),c,0,1,p.y)
		_finish_grid(base,curves.size(),seg)

# The lip, teeth and tongue hug the curved face even in side view.
func _laugh_face():
	var bands=[[0.,"69301b"],[.048,"5d1e12"],[.060,"fff4d8"],[.178,"fff9e5"],[.194,"301521"],[.5,"1f1020"],[.74,"421729"],[.77,"a73836"],[.927,"da6950"],[.942,"52241b"],[1.,"8c4525"]]
	for row in bands:
		for i in 25:
			var t=(i-12.)/12.
			var x=t*34.2
			var arch=pow(maxf(.001,1.-t*t),.68)
			var y=143.8-1.2*t*t+row[0]*(3.9+40.6*arch)
			var p=_face(x,y)
			p.z+=1.8+1.3*arch
			_vertex(to_scene(p-NECK),Color(row[1]),0,0,y)
	_finish_grid(0,bands.size(),25,false)

func _laugh_eyes():
	for side in [-1,1]:
		var first=points.size()
		for rim in [-1.,0.,1.]:
			for i in 15:
				var t=(i-7.)/7.
				var x=side*25.+t*12.
				var y=123.5+5.7*t*t+rim*(1.68-1.13*t*t)
				var p=_face(x,y)
				p.z+=2.-absf(rim)*.66
				_vertex(to_scene(p-NECK),Color("322518"),0,0,y)
		_finish_grid(first,3,15,false)

func _mouth():
	var seg=[25,13,8,5][resolution]
	var bands=[[-2.2,0.2,"e5bf4d"],[-1.82,0.42,"b78c34"],[-0.98,0.65,"87561a"],[0.92,0.86,"8e611e"],[1.18,1.34,"efbf5d"],[2.33,0.1,"d8a333"]]
	var row_id=0
	for row in bands:
		for i in seg:
			var t=2.0*i/(seg-1)-1.0
			var x=t*22
			var y=154.05-2.5*t*t+row[0]*(1.02-0.89*t*t)
			var p=_face(x,y)
			p.z+=row[1]+0.41
			var opening=float([-.9,-.6,-.1,9.3,9.9,10.][row_id])*(1.-t*t)*S
			var c=Color("522717") if row_id==2 else (Color("702f24") if row_id==3 else Color(row[2]))
			_vertex(to_scene(p-NECK),c,0,opening,y)
		row_id+=1
	_finish_grid(0,bands.size(),seg,false)

# Each row gives vertical position, lateral centre, transverse radius,
# forward centre and depth radius. Limbs taper continuously into hands/toes.
func _limb(rows:Array,side:int,origin:Vector3,count:int,arm:bool,shade:=1.0):
	if resolution>0:
		count=mini(count,[18,10,8,6][resolution] if count>=18 else [16,8,6,5][resolution])
		rows=_samples(rows)
	var base=points.size()
	for r in rows:
		var y=float(r[0])
		var color=paint(ARM_GRADIENT if arm else LEG_GRADIENT,y)
		var k=smoothstep(276,335,y) if arm else smoothstep(451,501,y)
		for i in count:
			var t=TAU*i/count
			var x=sin(t)
			var front=cos(t)
			var p=Vector3(side*r[1]+r[2]*x,y,r[3]+r[4]*front)
			var c=color
			if arm:
				var ao=smoothstep(227,278,y)*(1.0-smoothstep(343,383,y))
				c=c.lerp(Color("ab4c12"),ao*0.66*pow(maxf(0,-side*x),1.4))
				c=c.lerp(Color("b55c17"),ao*0.44*maxf(0,-front))
				if y<=311: c=c.lerp(Color("fbdc58"),maxf(0,side*x)*0.36)
				c=c.lerp(Color("eec83b"),(1.0-smoothstep(220.0,261.0,y))*0.91)
				c=c.lerp(Color("a9430a"),maxf(0,-side*x)*0.68*ao)
				c=c.lerp(Color("c5690e"),maxf(0,-front)*0.35*ao)
				c=c.lerp(paint(BODY_GRADIENT,y),1.0-smoothstep(229.0,256.0,y))
				c=c.lerp(Color("dd8426"),maxf(0,-front)*0.31*smoothstep(238.0,269.0,y)*(1.0-smoothstep(295.0,343.0,y)))
			else:
				c=c.lerp(Color("b85812"),(1.0-smoothstep(428,504,y))*maxf(0,-side*x)*0.37)
				c=c.lerp(paint(BODY_GRADIENT,y),1.0-smoothstep(409.0,438.0,y))
				if y>=530.:
					var a=.695*smoothstep(529.,539.,y)
					var u=side*p.x-65.
					var v=p.z-404.
					p.x=side*(65.+u*cos(a)+v*sin(a))
					p.z=404.-u*sin(a)+v*cos(a)
					c=c.lerp(Color("493e32"),smoothstep(43.,70.,v)*.78)
			_vertex(to_scene(p-origin),c.darkened(1.0-shade),k,front,y)
	_finish_grid(base,rows.size(),count)
	# Small caps on fingers, ankles and toe pads remain visible from below in flight.
	var end=base+(rows.size()-1)*count
	for i in range(1,count-1):
		cells.append_array([base,base+i,base+i+1,end,end+i+1,end+i])

# Build the four pads in the plane of the open palm. Their roots overlap
# the palm, but the ends are separate even when the forearm turns.
func _fan_digit(origin:Vector3,a:Vector2,b:Vector2,radius:float,bow:float):
	var base=points.size()
	var sides=[10,8,6,5][resolution]
	var axis=(b-a).normalized()
	var normal=Vector2(axis.y,-axis.x)
	var rings=[[0.,-.25,.72],[.12,0.,1.14],[.54,0.,.96],[.89,0.,.99],[1.,0.,1.],[1.,.59,.8],[1.,.92,.394],[1.,.99,.13]]
	if resolution>1: rings=[rings[0],rings[1],rings[3],rings[5],rings[7]]
	for ring in rings:
		var t=float(ring[0])
		var mid=a.lerp(b,t)+axis*float(ring[1])*radius
		var center=122.+bow*sin(PI*t)-1.3*t
		var r=radius*float(ring[2])
		for i in sides:
			var phi=TAU*i/sides
			var at=mid+normal*(r*cos(phi))
			var p=Vector3(center+r*sin(phi),375.+at.y,450.+at.x)
			_vertex(to_scene(p-origin),paint(ARM_GRADIENT,p.y),1.,cos(phi),p.y)
	_finish_grid(base,rings.size(),sides)
	var end=points.size()-sides
	for i in range(1,sides-1):
		cells.append_array([base,base+i,base+i+1,end,end+i+1,end+i])

# The grip axis is vertical, with three pads curled around the far side
# and the opposed thumb closing over the near side. Distances are metres.
# The end rings overlap so that the hand stays closed even at low detail.
func _grip_arc(s:int,y:float,start:float,stop:float,radius:float,thick:float,wide:float,fall:float):
	var base=points.size()
	var seg=[10,8,6,5][resolution]
	var steps=[12,9,7,6][resolution]
	var offset=to_scene(palm(s)-shoulder(s))-Vector3.RIGHT*(s*.017)
	for i in steps+1:
		var t=float(i)/steps
		var angle=lerpf(start,stop,t)
		var taper=sqrt(maxf(.008,1.-pow(maxf(0.,(t-.82)/.18),2)))
		var ray=Vector3(s*cos(angle),0.,sin(angle))
		var center=ray*radius+Vector3.UP*(y+fall*t)
		var col=Color("907046").lerp(Color("514338"),smoothstep(0.,.85,t))
		for k in seg:
			var phi=TAU*k/seg
			var pos=center+(Vector3.UP*(wide*sin(phi))+ray*(cos(phi)*thick))*taper
			_vertex(offset+pos,col.darkened(.11*(1.-sin(phi))),1.,0.,385.+t*23.)
	_finish_grid(base,steps+1,seg)
	var tip=base+steps*seg
	for k in range(1,seg-1):cells.append_array([base,base+k,base+k+1,tip,tip+k+1,tip+k])

func _arm(s:int,rope_grip:=false):
	var rows=[
		[196,62,1,406,4],[203,65,10,407,18],[210,70,16,408,27],
		[218,75,21,409,33],[227,81,24,409,35],[238,88,24.5,409,36],
		[249,94.5,24.5,409,35.7],[261,101,23.5,410,34.5],[273,107,22.8,411,32.4],
		[285,112,22.4,413,30.4],[296,116.4,21.2,416,28.1],[307,119.8,20.1,419,26.1],
		[318,121.6,19.4,423,24.1],[329,122.1,18.9,427,22.4],[340,122.6,17.6,432,20.3],
		[350,122.8,15.8,437,18.9],[359,122.2,14.3,442,16.4],[369,122.1,12.2,447,14.0],
		[376,121.9,11.3,450,12.7],[383,121.4,11.2,452,12.2],[389,121,10.7,453,11.5],
		[395,120.5,9.9,453,11.1],[399,119.7,9.1,453,10.1],[403,118.8,6.9,452.7,8.4],[405,118.2,4.2,452.2,6.2],[406,118,0.2,452,0.6]]
	var origin=shoulder(s)
	if rope_grip:
		rows.resize(17)
		rows.append_array([[363,122.,13.,444.,15.],[369,122.,10.,448.,12.],[372,122.,5.,449.,7.]])
		_limb(rows,s,origin,18,true)
		_grip_arc(s,0.,1.27,-.94,.049,.029,.048,0.)
		for i in 3:
			_grip_arc(s,(1-i)*.030,-.23,-2.81+.14*absf(i-1),.038,.016,.016,.003*(i-1))
		_grip_arc(s,.025,.48,2.56,.040,.018,.020,-.023)
		return
	if s==1:
		rows.resize(18)
		rows.insert(10,[291,114.3,21.8,414.5,29.2])
		rows.insert(12,[301,118,20.5,417.5,27.1])
		rows.insert(14,[312,120.7,19.7,421.,25.2])
		rows.append_array([[375,122,11.9,450,13.],[382,122,11.,450,18.],[393,122,10.,450,21.9],
			[400,122,9.,450,20.2],[405,122,7.,450,17.],[410,122,3.,450,9.],[411,122,.4,450,1.]])
		_limb(rows,s,origin,18,true)
		_fan_digit(origin,Vector2(-14,22),Vector2(-21,47),5.15,1.)
		_fan_digit(origin,Vector2(-6,29),Vector2(-8,58),5.25,1.15)
		_fan_digit(origin,Vector2(6,29),Vector2(6,60),5.25,1.30)
		_fan_digit(origin,Vector2(13,14),Vector2(27,36),5.05,1.45)
		return
	_limb(rows,s,origin,18,true)
	if resolution>1: return
	_limb([[379,116,1,455,1],[383,112.7,4.0,455,5],[388,108.8,4.4,456,5.2],
		[393,105.7,4.1,456.5,4.6],[398,104.2,3.6,456.6,4.0],[401,104.3,2.2,456.2,2.5],[402,104.8,0.24,456,0.5]],s,origin,10,true,0.91)
	for i in 3:
		var x=121.6-i*1.11
		var z=445.1+7.4*i
		var y=[411.2,413.6,410.4][i]
		_limb([[392,x,2,z,2],[396,x,6.6,z,4.8],[402,x-1,6.6,z,4.4],
			[y-4.8,x-4.8,6.3,z,4.1],[y-2,x-7.9,5.35,z,3.47],[y,x-10.8,0.78,z,1.15]],s,origin,10,true,0.94+i*0.027)

func _leg(s:int):
	var rows=[
		[373,43,0.4,423,1],[380,45,17,424,18],[391,47,26,424,32],[403,48,30.8,424,36.6],
		[414,49.7,31,424,36.4],[424,50.6,30.1,423,34.7],[435,51.6,29.0,421,32.2],
		[446,52.6,27.5,420,30.1],[458,53.9,25.1,418.7,28.1],[470,55.3,22.3,415.5,25.1],
		[482,56.8,19.1,412.8,22.5],[494,58.5,16.2,410.3,19.6],[505,60.5,13.5,407.7,16.3],
		[516,62.8,10.9,405.2,13.3],[524,64.6,8.9,404.1,11.0],]
	# Flatten the heel and shape the web in local ankle space.
	rows.append_array([[530, 65.0, 8.35, 404.0, 10.2],
		[535, 65.2, 9.2, 404.8, 11.5],
		[540, 65.38, 12.3, 406.1, 14.9],
		[545, 65.25, 14.01, 409.9, 20.8],
		[549, 65.0, 15.8, 414.6, 26.2],
		[552, 64.72, 17.2, 418.9, 31.0],
		[555, 64.42, 18.9, 421.7, 34.55],
		[558, 64.32, 19.7, 422.8, 35.5],
		[561, 64.23, 19.3, 423.8, 35.7],
		[563, 64.17, 18.3, 424.0, 34.8],
		[564.3, 64.23, 16.3, 424.0, 33.5],
		[565, 64.4, 11.0, 424.0, 30.0]])
	var origin=hip(s)
	_limb(rows,s,origin,18,false)
	_limb([[548, 58.8, 2, 427.0, 5],
		[551, 56.7, 6.25, 436.0, 14.5],
		[553, 55.5, 7.7, 445.05, 20.1],
		[556, 54.2, 8.67, 449.03, 22.5],
		[559, 53.43, 8.88, 449.85, 23.1],
		[561.4, 53.24, 8.69, 449.97, 22.3],
		[563.0, 53.25, 8.13, 449.75, 21.6],
		[564.25, 53.26, 6.8, 449.51, 20.2],
		[565.0, 53.37, 4.0, 448.95, 16.5]],s,origin,14,false)
	_limb([[548, 71.2, 2, 427.0, 5],
		[551, 73.3, 6.25, 436.0, 14.5],
		[553, 74.5, 7.7, 441.55, 20.1],
		[556, 75.8, 8.67, 445.53, 22.5],
		[559, 76.57, 8.88, 446.35, 23.1],
		[561.4, 76.76, 8.69, 446.47, 22.3],
		[563.0, 76.75, 8.13, 446.25, 21.6],
		[564.25, 76.74, 6.8, 446.01, 20.2],
		[565.0, 76.63, 4.0, 445.45, 16.5]],s,origin,14,false)
