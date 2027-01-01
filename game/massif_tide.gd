extends RefCounted
## Every vertex holds the actual terrain height in Y before the water vertex
## shader runs. Copied grid diagonals keep the foam line on the collision beach.
const LEVELS="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D ripple : repeat_enable, filter_linear_mipmap;
uniform sampler2D swell : repeat_enable, filter_linear_mipmap;
uniform float grade;
uniform float rain_mix=0.0;
uniform float season;
uniform vec3 light_dir;
uniform highp float clock;
uniform highp vec4 keel;
uniform highp vec4 trail_a;
uniform highp vec4 trail_b;
uniform highp vec4 trail_c;
uniform highp float wash_clock;
uniform float shore;
uniform vec4 shoreline;
uniform float simple;
uniform vec3 daylight=vec3(1.0);
uniform float island;
varying highp vec2 at;
varying float depth;
varying float foam;
void vertex(){
	float bed=VERTEX.y;
	at=VERTEX.xz;
	float d=shore-bed;
	float a=sin(at.x*0.31+at.y*1.41+clock*1.86);
	float b=sin(-at.x*0.42+at.y*0.67+clock*1.33);
	float amp=smoothstep(0.0,0.70,d)*(1.0-smoothstep(0.73,1.03,d));
	vec2 along=min(abs(at-shoreline.xy),abs(at-shoreline.zw));
	float rim=min(along.x,along.y);
	VERTEX.y=shore+min(1.0,rim*0.7)*amp*(a*0.037+b*0.052);
	depth=VERTEX.y-bed;
	foam=(a+b*0.45)*amp*min(1.0,rim*0.7);
}
// Shadow and a broken reflection of the stranded liner. Intersect with a
// horizontal ellipse about the waterline. No reflection camera on mobile.
vec3 leeside(vec3 colour,vec3 eye,vec2 slope,float fleck){
	vec2 rel=at-keel.xy;
	if(dot(rel,rel)>17000. || dot(keel.zw,keel.zw)<.5 || eye.y<=.0)return colour;
	mat2 basis=mat2(vec2(-keel.w,keel.z),keel.zw);
	// Side axis and longitudinal axis of the liner in the sea plane.
	vec2 ship=rel*basis;
	ship.y+=11.4;
	vec2 radii=vec2(.0803,.0311);
	vec2 h=ship*radii;
	float field=length(h);
	float shadow=1.-smoothstep(.89,1.36,field+.08*fleck);
	colour*=mix(vec3(1.),vec3(.48,.637,.724),shadow);
	if(simple>.5 || field<.88)return colour;
	vec2 dir=(-eye.xz+.21*slope)*basis*radii;
	float dotp=dot(h,dir);
	if(dotp>=0.)return colour;
	float d2=max(.000001,dot(dir,dir));
	float disc=dotp*dotp-d2*(dot(h,h)-1.);
	if(disc<=.0)return colour;
	float hit=(-dotp-sqrt(disc))/d2;
	float height=hit*max(.019,eye.y+clamp(.4*slope.y,-.15,.15));
	vec3 refl=mix(vec3(.297,.198,.212),vec3(.076,.183,.261),smoothstep(.02,1.17,height));
	refl=mix(refl,vec3(.726,.863,.864),smoothstep(2.8,5.4,height));
	float weight=.58*(1.-smoothstep(24.,85.,hit))*(1.-smoothstep(7.,19.,height));
	weight*=smoothstep(.0,.28,disc/d2)*clamp(.86+.75*fleck,.23,1.);
	return mix(colour,refl,weight);
}
float ring(highp vec4 mark, float n){
	if(mark.w<=.0)return .0;
	highp float age=wash_clock-mark.z;
	if(age<-.1)age+=96.;
	if(age<.0 || age>1.48)return .0;
	vec2 delta=at-mark.xy;
	if(dot(delta,delta)>9.)return .0;
	float d=length(delta)+.06*n;
	float head=d-.09-(1.-exp(-1.16*age))*1.96*min(1.23,mark.w);
	float line=1.-smoothstep(.008,.056+.057*age,abs(head));
	float tail=1.-smoothstep(.004,.034+.034*age,abs(head+.21));
	return (.83*line+.48*tail)*(1.-smoothstep(.18,1.48,age))*mark.w;
}
void fragment(){
	vec3 p=vec3(at.x,shore,at.y)-CAMERA_POSITION_WORLD;
	float distance_to_eye=length(p);
	vec3 eye=normalize(-p);
	float sun=smoothstep(0.867,1.0,dot(-eye,reflect(light_dir,vec3(0.,1.,0.))));
	float rain=rain_mix;
	sun*=1.-rain*.8;
	float far_sea=smoothstep(44.,458.,distance_to_eye);
	vec2 uv=at*vec2(0.029,0.087);
	float f=texture(ripple,uv+vec2(clock*0.006,clock*0.028)).r;
	float g=f;
	if(simple<0.5){
		g=texture(ripple,uv.yx*vec2(2.94,2.11)+vec2(-clock*0.024,clock*0.012)).r;
	}
	float depth_tone=max(0.0,depth+(g-0.5)*0.16);
	vec3 beach=vec3(0.65,0.90,0.79);
	vec3 lagoon=vec3(0.083,0.782,0.756);
	vec3 channel=vec3(0.072,0.519,0.698);
	vec3 blue=vec3(0.053,0.416,0.676);
	if(island>0.5){
		beach=vec3(0.85,0.99,0.82);
		lagoon=vec3(0.26,0.89,0.73);
		channel=vec3(0.03,0.51,0.58);
		blue=vec3(0.03,0.32,0.53);
	}
	vec3 water=mix(beach,lagoon,smoothstep(0.0,1.07,depth_tone));
	water=mix(water,channel,smoothstep(0.82,5.65,depth_tone));
	water=mix(water,blue,smoothstep(3.81,8.8,depth_tone));
	water+=vec3(0.076,0.113,0.141)*(foam*0.52+f+g-1.0);
	float edge=1.0-smoothstep(0.032,0.092,depth_tone+0.011*foam);
	float crest=sin(depth_tone*12.4-clock*2.10+g*5.4+f*1.6);
	float surf=smoothstep(0.78,0.96,crest)*(1.0-smoothstep(0.08,0.97,depth_tone));
	float wavelet=smoothstep(0.68,0.80,g+foam*0.09)*(1.0-smoothstep(0.28,1.04,depth_tone));
	float glint=smoothstep(0.68,0.87,f*0.4+g*0.65+0.087*foam);
	water=mix(water,vec3(0.985,1.0,0.93),clamp(max(edge,0.86*surf)+wavelet*0.62+glint*(0.35+sun*0.53),0.,1.));
	// Reflect the pale horizon at grazing angles. Shoreline depth
	// and foam are still evaluated from the live tide height.
	float grazing=clamp(1.-abs(p.y)/max(.06,distance_to_eye),0.,1.);
	float fresnel=grazing*grazing*grazing;
	vec3 shimmer=mix(vec3(.38,.681,.84),vec3(.853,.964,.974),smoothstep(.37,.71,f+foam*.22));
	float lens=smoothstep(.38,4.16,depth_tone);
	water=mix(water,shimmer,fresnel*(.17+.43*max(0.,g-.48))*lens);
	// Fine ripples ride the same tide that rocks the boats and wets the sand.
	// No screen-colour lookup or second scene render on mobile.
	float gale=season==3. ? 1. : 0.;
	highp vec2 drift=vec2(clock*.015,clock*.034)*(1.+gale*.38);
	vec4 swell0=texture(swell,at*.083+drift);
	vec4 swell1=swell0;
	if(grade>.5)swell1=texture(swell,at*vec2(-.173,.187)+drift*vec2(.74,-.96));
	vec2 slope=(swell0.gb-.5)+(swell1.gb-.5)*.62;
	if(grade>1.5){
		slope+=(texture(swell,at.yx*.371+drift.yx*2.09).bg-.5)*.48;
	}
	float shallow=1.-smoothstep(.0,3.4,depth_tone);
	vec3 water_n=normalize(vec3(-slope.x*1.65,1.,-slope.y*(1.09+gale*.59)));
	vec3 beam=reflect(-eye,water_n);
	float sparkle=pow(max(dot(beam,light_dir),0.),256.)*(1.-rain*.87);
	float horizon=1.-smoothstep(.02,.63,beam.y);
	float reflection=.12+.55*pow(clamp(1.-dot(eye,water_n),0.,1.),4.);
	vec3 bluesky=mix(vec3(.285,.712,.824),vec3(.819,.936,.924),horizon);
	water=mix(water,bluesky,reflection*(1.-shallow*.56));
	water+=sun*vec3(.145,.172,.121)+vec3(.87,.82,.69)*sparkle;
	water+=shallow*(swell0.r+swell1.r-1.)*vec3(.14,.213,.143);
	float web=smoothstep(.24,.81,swell0.a*.62+swell1.a*.58);
	float contour=abs(depth_tone-.237-.12*sin(clock*1.4+f*4.2)-.173*(swell0.r-.5));
	float lace=(1.-smoothstep(.051,.225,contour))*(.28+.72*web)+web*shallow*.248;
	// Small breaking whitecaps in gusts. High water is still at 'shore'.
	float cresting=smoothstep(.57,.87,swell0.r+.22*foam+.21*(swell1.r-.5));
	cresting*=smoothstep(.58,.89,g+.069*gale);
	water=mix(water,vec3(.975,1.,.953),clamp(lace+cresting*(.23+.58*gale),0.,.95));
	// A thin moving wash should show the colour of the shore. Keep the
	// wave and impact contours readable under overcast light, with the
	// existing depth/ripple samples (no depth texture or extra pass).
	float edge_mix=1.-smoothstep(.025,.44,max(.0,depth));
	float froth=clamp(.14+surf*.26+cresting*.37+glint*.18,.12,.78);
	vec3 sand_wash=mix(vec3(.632,.683,.565),vec3(.469,.501,.453),rain);
	water=mix(water,sand_wash,edge_mix*(1.-froth)*.71);
	vec3 storm_blue=mix(vec3(.25,.48,.51),vec3(.37,.488,.53),far_sea);
	water=mix(water,water*vec3(.78,.80,.84)*.61+storm_blue*.39,rain*(.8+.13*shallow));
	water=mix(water,vec3(0.599,0.847,0.886),far_sea);
	water=leeside(water,eye,slope,swell0.r+swell1.r-1.);
	if(distance_to_eye<27. && wash_clock>=.0){
		float disturb=ring(trail_a,g-.5)+ring(trail_b,g-.5)+ring(trail_c,g-.5);
		water=mix(water,vec3(.979,1.,.98),clamp(disturb,0.,.88));
	}
	ALBEDO=water*daylight;
}
"""
var material:ShaderMaterial
var water:MeshInstance3D
var detail:MeshInstance3D
var level=-1.8
var geometry_triangles=0
var ocean_box:AABB
var wake_slot=0
var last_impact=-1.
var fading=false
const WAKES=["trail_a","trail_b","trail_c"]

func mount(hull:Node3D):
	var a=hull.position
	var b=Vector2(hull.basis.z.x,hull.basis.z.z).normalized()
	material.set_shader_parameter("keel",Vector4(a.x,a.z,b.x,b.y))

func contact(at:Vector3,t:float,factor:float):
	material.set_shader_parameter(WAKES[wake_slot],Vector4(at.x,at.z,fposmod(t,96.),factor))
	material.set_shader_parameter("wash_clock",fposmod(t,96.))
	wake_slot=(wake_slot+1)%WAKES.size()
	last_impact=t
	fading=true

func build(w):
	var r=w.route
	var source=preload("res://shader_depot.gd").take(LEVELS)
	material=ShaderMaterial.new()
	material.shader=source
	material.set_shader_parameter("wash_clock",-1.)
	var n=FastNoiseLite.new()
	n.seed=r.terrain_seed
	n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency=0.078
	n.fractal_octaves=3
	var im=n.get_seamless_image(96,96,false,false,0.22)
	im.generate_mipmaps()
	material.set_shader_parameter("ripple",ImageTexture.create_from_image(im))
	var left=r.X0
	var right=left+r.CELL*r.NX
	var front=r.Z0
	var back=front-r.CELL*r.NZ
	material.set_shader_parameter("shoreline",Vector4(left,back,right,front))
	ocean_box=AABB(Vector3(left-636.,-4.2,back-357.),Vector3(right-left+1272.,4.28,front-back+999.))
	material.set_shader_parameter("shore",r.sea_level(0.0))
	material.set_shader_parameter("clock",0.0)
	material.set_shader_parameter("simple",0.0)
	material.set_shader_parameter("island",1.0 if w.zone==6 else 0.0)
	# Inland cells can be skipped entirely once all corners clear high tide.
	var verts=PackedVector3Array()
	var indices=PackedInt32Array()
	var used=PackedInt32Array()
	used.resize(r.values.size())
	used.fill(-1)
	# Below the lowest possible breaking wave, four-by-four cells can use
	# one static quad. It keeps the actual corner depths. Shore cells retain
	# the exact grid, so tide crests never cut across dry sand.
	var blocks=r.NX/4
	var skip=PackedByteArray()
	skip.resize(blocks*(r.NZ/4))
	for block_z in range(r.NZ/4):
		for block_x in range(blocks):
			var start=block_z*4*r.STRIDE+block_x*4
			if r.values[start]> -4.0: continue
			var submerged=true
			for j in range(5):
				var ix=start+j*r.STRIDE
				for k in range(ix,ix+5):
					if r.values[k]> -4.0:
						submerged=false
						break
				if not submerged: break
			if submerged:
				skip[block_z*blocks+block_x]=1
				var x=r.X0+r.CELL*block_x*4
				var z=r.Z0-r.CELL*block_z*4
				var a=start+4*r.STRIDE
				_waterfield(verts,indices,x,x+4*r.CELL,z-4*r.CELL,z,r.values[a],r.values[a+4],r.values[start],r.values[start+4])
	for row in range(r.NZ):
		var z=r.Z0-row*r.CELL
		for col in range(r.NX):
			if skip[(row/4)*blocks+col/4]!=0: continue
			var j=row*r.STRIDE+col
			var a:float=r.values[j]
			var b:float=r.values[j+1]
			var c:float=r.values[j+r.STRIDE]
			var d:float=r.values[j+r.STRIDE+1]
			if minf(minf(a,b),minf(c,d))> -0.37: continue
			var x=r.X0+r.CELL*col
			if used[j]<0:
				used[j]=verts.size()
				verts.append(Vector3(x,a,z))
			if used[j+1]<0:
				used[j+1]=verts.size()
				verts.append(Vector3(x+r.CELL,b,z))
			if used[j+r.STRIDE]<0:
				used[j+r.STRIDE]=verts.size()
				verts.append(Vector3(x,c,z-r.CELL))
			if used[j+r.STRIDE+1]<0:
				used[j+r.STRIDE+1]=verts.size()
				verts.append(Vector3(x+r.CELL,d,z-r.CELL))
			indices.append(used[j])
			indices.append(used[j+1])
			indices.append(used[j+r.STRIDE])
			indices.append(used[j+r.STRIDE+1])
			indices.append(used[j+r.STRIDE])
			indices.append(used[j+1])
	detail=_emit(w,verts,indices,"TidePools")
	var outer=PackedVector3Array()
	var edges=PackedInt32Array()
	_waterfield(outer,edges,left-630.,left,back-354.,front+634.)
	_waterfield(outer,edges,right,right+630.,back-354.,front+634.)
	_waterfield(outer,edges,left,right,front,front+634.)
	_waterfield(outer,edges,left,right,back-354.,back)
	water=_emit(w,outer,edges,"OuterSea")
	geometry_triangles=(indices.size()+edges.size())/3

func _waterfield(verts,triangles,x0,x1,z0,z1,a=-16.0,b=-16.0,c=-16.0,d=-16.0):
	var start=verts.size()
	verts.append(Vector3(x0,a,z0))
	verts.append(Vector3(x1,b,z0))
	verts.append(Vector3(x0,c,z1))
	verts.append(Vector3(x1,d,z1))
	triangles.append(start)
	triangles.append(start+1)
	triangles.append(start+2)
	triangles.append(start+1)
	triangles.append(start+2)
	triangles.append(start+3)

func _emit(w,v,idx,label):
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v
	arr[Mesh.ARRAY_INDEX]=idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	mesh.surface_set_material(0,material)
	var node=MeshInstance3D.new()
	node.name=label
	node.mesh=mesh
	node.custom_aabb=ocean_box
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(node)
	return node

func tick(t:float,sea:float,low:bool):
	level=sea
	if fading:
		if t<last_impact or t-last_impact>1.54:
			for uniform in WAKES:material.set_shader_parameter(uniform,Vector4.ZERO)
			material.set_shader_parameter("wash_clock",-1.)
			fading=false
		else:
			material.set_shader_parameter("wash_clock",fposmod(t,96.))
	material.set_shader_parameter("clock",t) # Chapter time, independent of the 96 s splash clock.
	material.set_shader_parameter("shore",sea)
	material.set_shader_parameter("simple",1.0 if low else 0.0)
