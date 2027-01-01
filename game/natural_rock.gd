extends RefCounted
## Windpost • field guide to the formations. Each region binds only its
## own two numerical fields. GB holds the slopes, never colour data.
const Region=preload("res://natural_region.gd")
const Options=preload("res://field_quality.gd")
# Bedrock, debris, broken edge, exposed metal/salt, biology/oxide, wind angle.
const FORMATIONS=[
	["salt","sand","455062","ffe8bd","719453",.26],
	["sandstone","dune","773732","ffca62","c06331",.11],
	["slate","moss","263959","d9b4fc","49aa83",-.22],
	["ice","rime","306d95","ceffff","8ae4ed",.34],
	["porcelain","loam","373158","fcbf68","7491b1",-.28],
	["porcelain","rime","925167","ffdf9b","bfb397",-.24],
	["salt","sand","205660","ffffd0","439579",-.37],
	["sandstone","dune","853d38","fff4cd","a0482b",.17],
	["slate","moss","1c3451","f9b14c","95bd54",.47],
	["cinder","loam","251936","ff912e","ab5140",.08],
	["slate","rime","28314d","cffafc","6993a2",-.16]
]
var quality=-1
var grains=preload("res://natural_grains.gd").new()
# A pair of half-float elevations. Both come from the chart's existing
# sample grid. This adds no further terrain queries, even on long routes.
static func foothold(mat,r,summit:PackedFloat32Array):
	if not mat is ShaderMaterial or r.values.size()!=summit.size() or summit.is_empty():return
	if mat.get_shader_parameter("formation")==null:return
	var w:int=r.STRIDE
	var h:int=r.NZ+1
	if w*h!=summit.size():return
	var both:PackedByteArray=r.values.to_byte_array()
	both.append_array(summit.to_byte_array())
	var map=Image.create_from_data(w,h*2,false,Image.FORMAT_RF,both)
	map.convert(Image.FORMAT_RH)
	mat.set_shader_parameter("profile",ImageTexture.create_from_image(map))
	mat.set_shader_parameter("profile_xz",Vector4(r.X0-r.CELL*.5,r.Z0+r.CELL*.5,1./(w*r.CELL),-.5/(h*r.CELL)))

func install(w):
	var mat=w.terrain_mat
	var key:DirectionalLight3D=w.sun_light
	# The sun and the shadows agree, including a glancing light at dawn.
	key.basis=Basis.looking_at(-w.sun_position,Vector3.UP)
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_split_1=.245
	key.directional_shadow_blend_splits=true
	key.directional_shadow_fade_start=.75
	key.shadow_bias=.32
	key.shadow_normal_bias=1.46
	key.shadow_blur=1.4
	for node in w.foliage.draws:
		if node[1] in [0,1,2,3,6]:
			node[0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	var r=w.route
	var info=FORMATIONS[w.zone]
	grains.bind(mat,"formation",info[0])
	grains.bind(mat,"debris",info[1])
	mat.set_shader_parameter("shadow_chip",w._rgb(Color(info[2])))
	mat.set_shader_parameter("seam_colour",w._rgb(Color(info[3])))
	mat.set_shader_parameter("growth",w._rgb(Color(info[4])))
	var angle=info[5]+float(r.terrain_seed%11-5)*.033
	mat.set_shader_parameter("turn",Vector2(cos(angle),sin(angle)))
	mat.set_shader_parameter("drift",Vector3(r.terrain_seed%373,r.terrain_seed%241,r.terrain_seed%163)*.0697)
	mat.set_shader_parameter("season",float(Region.variant(r)))
	if w.tide:
		grains.bind(w.tide.material,"swell","swell")
		w.tide.material.set_shader_parameter("light_dir",w.sun_position)
		w.tide.material.set_shader_parameter("season",float(Region.variant(r)))
	quality=-1

func tick(w,low:bool):
	var next=Options.level_from_low(low)
	if next==quality:return
	quality=next
	grains.apply(low)
	w.sun_light.shadow_enabled=next>=2
	w.sun_light.directional_shadow_max_distance=52. if next==2 else 81.
	w.terrain_mat.set_shader_parameter("grade",float(next))
	if w.tide:w.tide.material.set_shader_parameter("grade",float(next))

const SKIN="""
uniform sampler2D formation : filter_linear_mipmap, repeat_enable;
uniform sampler2D debris : filter_linear_mipmap, repeat_enable;
uniform vec3 shadow_chip;
uniform vec3 seam_colour;
uniform vec3 growth;
uniform vec3 drift;
uniform vec2 turn;
uniform float season;
uniform float grade=2.;
uniform sampler2D profile : filter_linear, repeat_disable;
uniform highp vec4 profile_xz;

float pocket(vec3 pos,float face,vec3 n,float distance_m) {
	// The row under a cliff is a separate mesh. Keep the seam in shade
	// only where the exposed wall actually descends to the ground.
	float falloff=grade<.5 ? 16. : (grade<1.5 ? 26. : 47.);
	if(profile_xz.z==0. || distance_m>=falloff) return 0.;
	vec2 uv=(pos.xz-profile_xz.xy)*profile_xz.zw;
	uv=clamp(uv,vec2(.0015),vec2(.9985,.4985));
	float floor_y=texture(profile,uv).r;
	float crest=texture(profile,uv+vec2(.0,.5)).r;
	float shelf=smoothstep(.71,3.93,crest-floor_y);
	float seam=1.-smoothstep(.021,.75,abs(pos.y-floor_y));
	float outline=1.-smoothstep(.52,1.46,abs(pos.y-floor_y));
	float vertical=face*(1.-smoothstep(.3,.79,n.y));
	float shade=(.088*outline+.16*seam*smoothstep(.23,1.,vertical))*shelf;
	return shade*(1.-smoothstep(falloff*.71,falloff,distance_m));
}

float formation_range(){
	return grade<.5 ? 38. : (grade<1.5 ? 83. : (grade<2.5 ? 157. : 224.));
}

vec2 whirl(vec2 p){
	return vec2(p.x*turn.x-p.y*turn.y,p.x*turn.y+p.y*turn.x);
}
vec3 rotate_back(vec3 p){
	return vec3(dot(p.xz,turn),p.y,dot(p.xz,vec2(-turn.y,turn.x)));
}
// Triplanar rather than screen-space: at a vertical turn the rock does not
// smear, crawl, or mirror the camera. Project gradients back to the same axes.
vec4 strata(vec3 uvw,vec3 axis, out vec3 gradient){
	vec4 px=texture(formation,uvw.zy);
	vec4 py=texture(formation,uvw.xz);
	vec4 pz=texture(formation,uvw.xy);
	gradient=vec3(0.,px.b-.5,px.g-.5)*axis.x+
		vec3(py.g-.5,0.,py.b-.5)*axis.y+vec3(pz.g-.5,pz.b-.5,0.)*axis.z;
	return px*axis.x+py*axis.y+pz*axis.z;
}
vec3 weather_face(vec3 color, inout vec3 normal,vec3 pos,float cut,float distance_m,
				   float occlusion,float wet,float season_id,float route_wear){
	float range=formation_range();
	float fade=1.-smoothstep(range*.31,range,distance_m);
	vec3 original=normal;
	vec3 p=pos+drift;
	p.xz=whirl(p.xz);
	vec3 norm=original;
	norm.xz=whirl(norm.xz);
	vec3 axis=norm*norm;
	axis*=axis;
	axis/=max(.001,dot(axis,vec3(1.)));
	float y=smoothstep(.21,.87,normal.y);
	float rock=max(1.-smoothstep(.41,.87,normal.y),cut*(.95-.28*y));
	float upper=1.-rock;
	float soil=smoothstep(.58,.93,normal.y);
	float light=clamp(dot(color,vec3(.27,.61,.12)),.043,1.);
	float dawn=max(0.,dot(key_direction,original));
	float sun=dawn*(1.-occlusion*.75)*(1.-gloom);
	float intensity=.75+.25*sun;
	float value=.126+light*.92;
	float gain=1.-smoothstep(.65,grade>2.5 ? 13. : 6.75,distance_m);
	// Few broad islands of interrupted joints. Kept in the mid-distance
	// so that players can recognise their own outcrop when they look back.
	vec2 coord=p.xz+vec2(.631,.387)*p.y;
	vec4 macro=texture(formation,coord*.0361);
	// The grain on a cliff must run across the plane of the face. A
	// top projection here would stretch the moss down every overhang.
	vec2 planar=axis.x>axis.y && axis.x>axis.z ? p.zy : (axis.z>axis.y ? p.xy : p.xz);
	vec4 ground=texture(debris,planar*.28);
	vec4 sample_rock;
	vec3 slope=vec3(0.);
	if(grade<.5){
		sample_rock=texture(formation,planar*.146);
		slope=vec3(0.,sample_rock.b-.5,sample_rock.g-.5)*axis.x+
			vec3(sample_rock.g-.5,0.,sample_rock.b-.5)*axis.y+
			vec3(sample_rock.g-.5,sample_rock.b-.5,0.)*axis.z;
	}else{
		vec3 st=p*vec3(.108,.126,.108);
		st.y+=.021*p.z-.012*p.x;
		sample_rock=strata(st,axis,slope);
	}
	float beach=coastal*step(-99.,pos.z)*(1.-smoothstep(.58,4.71,pos.y));
	float oxide=macro.a-.5;
	float mineral=sample_rock.a-.5;
	float flakes=ground.r-.5;
	float relief_value=sample_rock.r-.5;
	vec3 grit=vec3(ground.g-.5,0.,ground.b-.5);
	if(grade>1.5 && gain>.003){
		vec3 grad;
		vec4 vein=strata((p.zxy*vec3(.783,.791,1.007))+vec3(.14,.31,.19),axis.zxy,grad);
		relief_value+=gain*(vein.r-.5)*.48;
		mineral+=gain*(vein.a-.5)*.26;
		slope+=grad.yzx*gain*.47;
		vec4 detail=texture(debris,planar.yx*1.508);
		ground.a+=gain*(detail.a-.5)*.32;
		flakes+=(detail.r-.5)*gain*.49;
		grit.xz+=gain*(detail.bg-.5)*.57;
		if(grade>2.5){
			vec4 fine=texture(debris,(p.xz+.48*p.y)*3.28);
			relief_value+=(fine.r-.5)*gain*.135;
			flakes+=(fine.r-.5)*gain*.188;
		}
	}
	vec3 gradient=rotate_back(mix(grit,slope,rock));
	vec3 disturbed=normalize(original-.93*gradient);
	normal=normalize(mix(original,disturbed,fade*(.87-gloom*.11)));
	float lamp=dot(normal-original,key_direction);
	float layer=rock*(relief_value*.59+.34*(macro.r-.5))+upper*(.51*flakes+.17*(macro.r-.5));
	layer+=lamp*.57*(1.-gloom*.59);
	// Millimetre-sized facets and the lit rim beside a fissure. The grain
	// stays still under the fingers, even on the smallest display preset.
	float hand_range=1.-smoothstep(.63,2.9,distance_m);
	float flecks=.0;
	if(hand_range>.0){
		vec2 grain_uv=vec2(planar.x*.849+planar.y*.529,planar.y*.849-planar.x*.529);
		vec4 fleck=texture(formation,grain_uv*2.73);
		float salt=dot(fleck.gb-.5,vec2(-.46,.85));
		float lip_line=smoothstep(.57,.79,fleck.a)*smoothstep(.49,.69,fleck.r);
		float edge=1.-smoothstep(.13,.32,fleck.r);
		flecks=hand_range*(.24*(fleck.r-.5)+.37*salt+.091*lip_line-.146*edge);
		layer+=flecks*(.52+.68*rock);
		if(grade>1.5){
			vec4 sand=texture(debris,planar.yx*6.87+grain_uv*.55);
			layer+=hand_range*(.21*(sand.r-.5)+dot(sand.gb-.5,vec2(-.25,.334)));
		}
	}
	float cave=rock*smoothstep(.085,.35,-relief_value);
	float terrace=y*(.56+.23*soil+.15*dawn);
	float deposit=.46*oxide+.51*mineral+.19*(ground.a-.5)+.085*relief_value;
	float lip=smoothstep(.157,.229,deposit+.10*relief_value)*rock;
	float growth_mask=smoothstep(.09,.215,-deposit+terrace*.073+.06*wet);
	float pad=smoothstep(.736,.933,ground.a+.035*oxide)*upper;
	float patina=.25;
	float white=.27;
	float sea_beard=0.;
	vec3 base=color;
	if(province==0. || province==6.){
		// Salt and barnacle shelves are richest above the water line.
		float waterline=pos.y-sea+.31*oxide+.073*mineral;
		float wrack=beach*(1.-smoothstep(.3,1.34,waterline));
		float salt=1.-smoothstep(.018,.132,abs(waterline-.61-.09*ground.a));
		float dotting=smoothstep(.462,.744,sample_rock.a);
		lip+=beach*salt*(.13+.87*dotting)*.98;
		sea_beard=wrack*rock*(.36+dotting*.57);
		growth_mask*=smoothstep(.26,.78,normal.y+.11*oxide)+.22*dotting;
		base*=mix(vec3(1.),vec3(.69,.71,.64),wrack*(.26+.74*ground.a));
		base+=vec3(.026,.023,.025)*upper*beach*(1.-wrack)*ground.a;
		growth_mask*=1.-beach*upper*.94;
		float fine_sand=sin(p.z*16.25+3.83*p.x+4.8*oxide+.34*ground.a);
		base*=1.+(.061*fine_sand+.036*flakes)*upper*beach*(1.-wrack*.8)*smoothstep(.23,.76,macro.a)*(1.-smoothstep(5.,16.,distance_m));
		patina=.31+(season_id==2. ? .131 : .0);
		white=.36;
		if(province==6.){
			base=mix(base,vec3(.53,.894,.824)*value,.15*rock+.23*wrack);
			// Tide pools leave pale overlapping lime rims above older algae.
			float nacre=waterline+.13*relief_value-.26*oxide;
			float crest=smoothstep(.61,.995,cos(nacre*10.91+.62*mineral));
			float crust=(.47+.39*crest)*rock*(1.-smoothstep(1.06,2.41,nacre));
			lip+=crust*smoothstep(-.18,.12,deposit);
			growth_mask+=crust*(1.-crest);
			patina+=.19*rock;
			white=.57;
		}
	}else if(province==1. || province==7.){
		// Iron wash follows the tilt of the bed rather than the camera.
		float fold=sin(dot(p,vec3(.43,2.83,-.237))+1.57*oxide+mineral*.31);
		float iron=smoothstep(.11,.82,fold)*rock;
		lip=lip*.71+smoothstep(.71,.98,-fold)*smoothstep(-.19,.25,mineral)*.38*rock;
		growth_mask=iron*.72+growth_mask*.41;
		patina=.48;
		white=province==7. ? .47 : .41;
		layer+=.055*iron;
	}else if(province==3.){
		float frost=clamp(.63*normal.y+deposit+.23*soil+.11-.106*sun-.09*wet,0.,1.);
		float pack=smoothstep(.44,.54,frost);
		vec3 snowcap=mix(vec3(.53,.756,.81),vec3(1.,.984,.904),intensity*.86)*(.28+.74*light);
		base=mix(base,snowcap,pack*.79);
		base=mix(base,vec3(.33,.723,.79)*value,(1.-pack)*(.24+.29*dawn));
		base*=1.-.17*(smoothstep(.28,.43,frost)-pack);
		lip=smoothstep(.128,.36,relief_value+.147*mineral)*rock;
		white=.83;
		patina=.14;
		layer*=.77;
	}else if(province==2. || province==8.){
		growth_mask=smoothstep(.04,.185,.063+deposit+.112*normal.y-.059*sun+.042*wet);
		lip*=smoothstep(.345,.75,ground.a-.32*oxide);
		patina=province==8. ? .54 : .62;
		white=.29;
		if(province==2.){
			// Cool zenith bounce along the damp slate walls beneath the canopy.
			// A wash of mineral colour breaks up the flat, shaded side.
			float shade=1.-smoothstep(.12,.41,light);
			float river=rock*(.51+.49*sample_rock.a);
			vec3 minerals=mix(vec3(.061,.122,.132),vec3(.17,.109,.219),smoothstep(.28,.73,macro.a+mineral*.16));
			base+=minerals*river*(.33+.79*shade);
			value+=river*(.066+.153*shade);
			vec2 seep=vec2(p.x+p.z*.813,p.y*.174+p.z*.105);
			seep+=vec2(.082*relief_value,.12*mineral);
			float drip=texture(formation,seep*.68).r+.53*flecks;
			base*=1.-.164*smoothstep(.55,.73,drip)*rock*wet;
			base+=vec3(.049,.124,.153)*smoothstep(.57,.82,drip+.093*relief_value)*river*wet;
			lip+=smoothstep(.71,.83,sample_rock.r+mineral*.31)*river*.59;
		}
	}else if(province==5.){
		// Wind-polished schist with discontinuous mica and peach-coloured
		// feldspar. The tilt changes across the formation, not per facet.
		float turn_bed=sin(.193*p.x+.099*p.z+3.07*oxide);
		float plane=.73*p.y+.264*p.x-.34*p.z+1.31*turn_bed+1.48*mineral;
		float folds=sin(plane*1.83+relief_value*2.7+oxide);
		float folia=mix(2.*mineral+.31*turn_bed,folds,.52*smoothstep(.26,.72,macro.r));
		float blush=smoothstep(-.22,.63,turn_bed*.35+.23*folia+.77*deposit+.197);
		float glint=rock*smoothstep(.77,.957,folds)*smoothstep(.016,.23,.5*oxide+mineral+.02)*macro.r;
		float bounce=(.42+.38*blush+.15*y)*rock;
		vec3 sky_rose=mix(vec3(.126,.128,.173),vec3(.264,.104,.057),blush);
		base+=sky_rose*bounce+vec3(.035,.024,.009)*upper;
		base*=1.+rock*(.097*folia+.116*oxide);
		value+=.163*rock;
		white=.67;
		lip=(.67*glint+.43*lip+.21*smoothstep(.194,.415,relief_value))*rock;
		growth_mask*=upper+.48*rock;
		patina=.21;
	}else if(province==4.){
		// Cobalt ceramic wash and interrupted moonlit silver hairlines.
		float band=smoothstep(.69,.95,cos(.72*p.x+.82*p.z+.71*p.y+2.37*oxide));
		float silver=band*smoothstep(-.02,.167,deposit+.26*relief_value);
		base+=vec3(.032,.055,.087)*rock*(.72+.44*macro.a);
		value+=.087*rock;
		base+=vec3(.18,.184,.221)*silver*rock;
		lip=smoothstep(.142,.321,relief_value+.23*mineral)*rock;
		white=.47;
		growth_mask*=.78;
	}else if(province==9.){
		float charred=smoothstep(.44,.8,sample_rock.a+.035*sin(1.85*pulse+pos.y*.47));
		base+=vec3(.593,.145,.011)*charred*(.56+.44*macro.a)*rock;
		base*=vec3(.916,.903,.959);
		lip=0.;
		patina=.23;
	}else{
		lip=smoothstep(.14,.36,relief_value+.23*mineral)*rock;
		white=.58;
	}
	vec3 result=mix(base,shadow_chip*(.14+value),.31*cave);
	result=mix(result,growth*(value*1.036+.045),clamp(patina*growth_mask+.72*sea_beard,0.,.83));
	result=mix(result,seam_colour*min(1.,value+.167),clamp(white*lip+.153*pad,0.,.71));
	result*=1.+clamp(layer,-.46,.43);
	return mix(color,result,fade);
}
"""
