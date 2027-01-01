extends RefCounted
## The terrain already contains baked sky occlusion and mountain shadows.
## One forward pass adds dielectric highlights from the sun and sky, local
## wetness, trail wear and chipped edges. No screen copy or reflection camera.
const Relief=preload("res://natural_rock.gd")
const Seasons=preload("res://seasons_surface.gd")
const GROUND="""
shader_type spatial;
render_mode cull_disabled, fog_disabled, ambient_light_disabled, specular_disabled;
uniform vec3 mist;
uniform vec3 daylight=vec3(1.0);
uniform vec3 sky_edge;
uniform vec3 sky_top;
uniform vec3 beam;
uniform vec3 key_direction;
uniform float gloom;
uniform vec2 haze;
uniform float clouding=0.;
uniform vec4 ground_bounds;
uniform sampler2D cover : filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D warmth : filter_linear_mipmap, repeat_disable;
uniform float coastal;
uniform float nocturne;
uniform float details;
uniform float sea;
uniform float pulse;
uniform float province;
uniform float scattered;
uniform vec3 weathering;
uniform vec4 postlight;
uniform highp vec4 left_palm;
uniform highp vec4 right_palm;
uniform vec3 bay_a;
uniform vec3 bay_b;
uniform vec3 bay_c;
varying float torch;
varying float cliff;
varying highp vec3 land;
varying vec2 coverage;
varying float aerial;
varying float near_scale;
varying float wet_bank;
varying vec3 vapour;
"""+Seasons.UNIFORMS+Relief.SKIN+Seasons.FUNCTIONS+"""
float lift(vec3 bay,vec3 p){
	float valid=step(bay.x,-p.z)*step(-p.z,bay.y);
	return mix(120.,p.y-bay.z,valid);
}
void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	land=world;
	cliff=1.0-COLOR.a;
	vec3 offset=world-postlight.xyz;
	torch=postlight.w*(1.0-smoothstep(2.0,47.0,dot(offset,offset)));
	coverage=(world.xz-ground_bounds.xy)/ground_bounds.zw;
	vec3 reach=world-CAMERA_POSITION_WORLD;
	float d=max(.01,length(reach));
	float horizon=1.0-smoothstep(-38.,92.,reach.y);
	float toward=max(0.,dot(reach/d,key_direction));
	toward*=toward;
	toward*=toward;
	vapour=mix(mist,sky_edge,.21*horizon);
	vapour=mix(vapour,beam,toward*toward*.27*(1.-gloom));
	aerial=smoothstep(haze.x,haze.y,d)*.87;
	near_scale=1.0-smoothstep(16.,84.,d);
	if(coastal>0.5) aerial=.185*smoothstep(17.,123.,d)+.547*smoothstep(19.,ground_bounds.w+9.,d);
	aerial+=smoothstep(4.,147.,d)*(.038+.066*horizon+.033*toward)*(1.-aerial);
	if(clouding>0.){
		if(coastal>.5) aerial=max(aerial,.86*clouding*smoothstep(4.,mix(94.,37.,clouding),d));
		vapour=mix(vapour,vec3(.84,.63,.68)*daylight,.39*clouding);
	}
	wet_bank=120.;
	if(province>=8.0 && abs(world.x)<128.){
		wet_bank=min(lift(bay_a,world),min(lift(bay_b,world),lift(bay_c,world)));
	}
}
float fifth(float a){float b=a*a;return b*b*a;}
// Microfacet BRDF for dielectric surfaces. The term includes N.L, using
// the Schlick approximation to Smith visibility, and a finite sun radius.
float highlight(vec3 n,vec3 view,vec3 light,float ndv,float roughness,float f0){
	vec3 half_dir=normalize(view+light+vec3(.00001));
	float ndh=max(0.,dot(n,half_dir));
	float ndl=max(0.,dot(n,light));
	float alpha=roughness*roughness;
	float a2=max(.0036,alpha*alpha);
	float d=ndh*ndh*(a2-1.)+1.;
	float k=(roughness+1.)*(roughness+1.)*.125;
	float vis=(ndv*(1.-k)+k)*(ndl*(1.-k)+k);
	float f=f0+(1.-f0)*fifth(1.-clamp(dot(view,half_dir),0.,1.));
	return min(.69,ndl*f*a2/max(.00001,12.56637*d*d*vis));
}
void fragment(){
	float face=clamp(cliff,0.,1.);
	float bank=1.-smoothstep(57.,113.,wet_bank);
	float shadow=texture(cover,coverage).r*(1.-.87*face)*(1.-bank);
	vec2 contact=texture(warmth,coverage).rg;
	float road=contact.g*(1.-face)*(1.-bank);
	vec3 ink=COLOR.rgb*(vec3(1.)-shadow*vec3(.56,.437,.32));
	ink+=nocturne*contact.r*vec3(.46,.148,.043);
	float grain_value=.5;
	float tread=1.-face;
	float snow=province==3.?1.:0.;
	float sea_wet=coastal*(1.-smoothstep(sea-.05,sea+.83,land.y))*step(-89.,land.z);
	float ceiling=seasons_ceiling(land,length(VERTEX));
	float damp=max(sea_wet,weathering.x*(1.0-.95*ceiling));
	float track=road;
	vec3 specular=vec3(0.);
	vec3 view=normalize(CAMERA_POSITION_WORLD-land);
	vec3 n=mat3(INV_VIEW_MATRIX)*normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(dot(view,n)<0.)n=-n;
	float range_m=length(VERTEX);
	if(range_m<formation_range())ink=weather_face(ink,n,land,face,range_m,shadow,damp,season,road);
	if(details>.5){
		// Use the true facet orientation on the underside of bridges too.
		float up=smoothstep(.24,.83,n.y);
		float sun=max(0.,dot(n,key_direction));
		float sky=smoothstep(-.6,.78,n.y);
		ink*=mix(vec3(.86,.875,.89),vec3(1.045,1.03,1.012),sky);
		ink+=ink*beam*(sun*.119+.024*up)*(1.-gloom)*(1.-shadow);
		if(near_scale>.001){
			// Project grain across the cliff, and a separate field on the
			// less steep side. Texture filtering limits shimmer in motion.
			vec2 uv=(land.xz+land.y*vec2(.59,-.56))*vec2(.097,.137);
			vec2 wall=vec2(land.x*.72+land.z*.67,land.y+land.x*.28-land.z*.14);
			vec4 a=texture(grain,uv);
			vec4 b=texture(grain,wall*vec2(.115,.191));
			vec4 c=texture(grain,uv*.149+wall*.006);
			float s=mix(a.r,b.r,(1.-up)*.61);
			grain_value=s;
			float rough=smoothstep(.237,.32,s)+smoothstep(.643,.729,s)-1.;
			float stipple=(s-.5)*.094+rough*.019;
			float mineral=c.r+(s-.5)*.063;
			float mottled=smoothstep(.37,.628,mineral+.052*rough);
			float seam=1.-smoothstep(.012,.065,c.a+.036*(s-.5));
			float fracture=(1.-smoothstep(.003,.029,abs(mineral-.558)))*smoothstep(.44,.7,b.r);
			float scar=fracture*.062+seam*.082;
			float weather=(.34+face*.66)*near_scale;
			ink*=1.+near_scale*stipple+weather*((mottled-.5)*.17-scar);
			// One extra tap in arm's reach. The coarse layer is a few pixels
			// across at eye distance. Give short hand movements a reference
			// with small tilted grains, shadowed fissures and a mineral lip.
			// Same world field across adjacent triangles, no extra atlas.
			float close_gain=.42*(1.-smoothstep(1.45,6.3,range_m));
			if(close_gain>.001 && face>.03){
				vec2 fine=vec2(land.x*.778-land.z*.474+land.y*.122,
							land.y*1.063+land.x*.243+land.z*.462);
				fine+=vec2(.047,-.082)*(s-.5)+vec2(.027,.01)*(b.r-.5);
				vec4 fleck=texture(grain,fine);
				float line=abs(fleck.a+.19*(fleck.r-.5)-.049);
				float bank_edge=1.-smoothstep(.026,.078,line);
				float shadow_edge=1.-smoothstep(.0,.032,line);
				float broken=smoothstep(.475,.75,a.r+.22*(fleck.r-.5));
				float chip=dot(fleck.gb-.5,vec2(-.69,.92));
				float fine_rock=(fleck.r-.5)*.169+chip*.184+
						broken*(bank_edge*.078-shadow_edge*.246)+
						smoothstep(.61,.72,fleck.r)*.043-.007;
				ink*=1.+face*close_gain*fine_rock;
			}
			// Cooling bands, layers of bedrock and ice. Follow the same
			// folded field across neighbouring triangles. The mineral noise
			// already sampled above breaks the line into short exposures.
			if(face>.05){
				float bedding=dot(land,vec3(.042,.255,-.053));
				bedding+=.39*sin(land.x*.086+land.z*.158+land.y*.104)
						+.132*sin(land.y*.56+land.z*.31+land.x*.13)
						+.69*(mineral-.5)+.089*(s-.5)+.031*rough;
				float section=fract(bedding);
				float ledge=1.-smoothstep(.016,.084,abs(section-.465));
				float bank_lip=1.-smoothstep(.02,.111,abs(section-.555));
				float stratum=smoothstep(.43,.63,section)*(1.-smoothstep(.63,.98,section));
				float reveal=smoothstep(.185,.55,.7*b.r+.3*c.r);
				float deep=.55*face*near_scale*(.13+.87*reveal);
				deep*=1.-smoothstep(.055,.19,fwidth(bedding));
				ink*=1.+deep*(bank_lip*.084+stratum*.132-ledge*.296-.03);
				vec3 seam_col=mix(vec3(.098,.074,.048),vec3(.063,.124,.166),snow);
				ink+=deep*seam_col*bank_lip*mottled*.57;
			}
			if(scattered>.5){
				// Sun-facing cuts shed frost. A rough margin follows the
				// exposed lip and breaks up the edges of the valley glaciers.
				if(province==3.){
					float pack=.52*mineral+.29*b.r+.19*s+.38*n.y-.083*sun-.08*scar;
					float edge=smoothstep(.665,.72,pack);
					float lay=smoothstep(.29,.79,n.y);
					float veil=near_scale*(.21+.79*lay)*edge*(.96-.47*shadow);
					float value=clamp(.16+dot(ink,vec3(.23,.53,.24))*.87+.08*up,.31,1.);
					ink=mix(ink,mix(vec3(.73,.91,.96),vec3(1.,.976,.927),.3+.57*sun)*value,veil*.76);
					ink*=1.-.128*near_scale*(smoothstep(.59,.68,pack)-edge);
				}
				if(province==2.){
					float fern=smoothstep(.455,.67,.43*mineral+.37*b.r+.2*s+.154*n.y-.071*face);
					float lichen=clamp(fern*(.72+.21*n.y)+.59*seam*fern,0.,.78);
					float drop=smoothstep(.58,.82,b.r-.19*scar+.053*rough);
					float value=clamp(.08+dot(ink,vec3(.38,.92,.28)),.19,.79);
					vec3 moss=mix(vec3(.22,.65,.61),vec3(.58,.88,.62),mottled*.69);
					ink=mix(ink,moss*value,near_scale*lichen);
					ink*=1.-drop*near_scale*(1.-up)*.16;
				}
			}
			// Irregular granular tracks, darker wash collecting in the ruts.
			track=road*smoothstep(.12,.69,.74+1.2*(s-.51)-.28*mottled);
			if(coastal>.5 && face>.01){
				// Inclined chalk seams, broken by the existing mineral field.
				float bed=sin(land.y*2.7+land.x*.48-land.z*.71+mineral*4.5);
				float chalk=smoothstep(.76,.98,bed)*mottled;
				ink*=1.+(chalk*.12+.055*bed-.032)*face*near_scale;
			}
			if(coastal>.5 && land.z> -92. && land.y<8.){
				float wave=sin(dot(land.xz,vec2(5.72,15.1))+s*4.5);
				// The retreating tide leaves a dark wash and a broken salt rim.
				float mark=land.y-sea+(.5-mineral)*.34+.033*wave;
				float wash=1.-smoothstep(.42,.87,mark);
				float salt=1.-smoothstep(.012,.094,abs(mark-.68));
				ink*=1.+(.034*smoothstep(.74,.99,wave)-.016+(.5-mottled)*.065+salt*.165-wash*.13)*near_scale;
			}
			if(province==7. && face<.64){
				float dune=sin(dot(land.xz,vec2(10.9,8.2))+s*5.);
				ink*=1.+(.081*smoothstep(.2,.95,dune)-.04)*near_scale;
			}
			if(province==8.){
				// Rain streaks in rough bark and damp sheltered moss.
				vec2 grain_uv=vec2(land.x*.38+land.z*.34+mineral*.061,land.y*.043);
				float bark=texture(grain,grain_uv).r;
				float moss=smoothstep(.58,.739,bark*.49+mineral*.51+.052*up);
				float wood=face*(1.-up);
				ink*=1.+(bark-.5)*.47*wood*near_scale;
				ink=mix(ink,vec3(.25,.37,.132),moss*weather*.33*wood);
			}
			if(province==9. || province==10. || province==1. || province==7.){
				float layer=sin(land.y*.87+land.x*.23+land.z*.16+mineral*3.51);
				float vein=smoothstep(.67,.92,layer)*face*near_scale;
				ink*=1.-.19*vein;
				ink+=vec3(.088,.079,.056)*vein*mottled;
				if(province==9.){
					float glow=(seam+.35*fracture)*face*near_scale*smoothstep(.31,.58,s);
					ink+=vec3(.39,.111,.012)*glow*(.86+.125*sin(pulse*2.+land.y));
				}
			}
			// Snow absorbs skylight; wind-scoured ice and wet soil reveal a
			// reflected sky. A single packed height derivative field provides
			// normal and roughness variation at the player's feet.
			float polish=smoothstep(.42,.64,.41*s+.59*mineral+track*.097);
			float ice=snow*clamp(.09+.64*polish+.31*face,0.,1.);
			float wet=damp*(.36+.48*polish+.16*track);
			float film=max(ice,wet);
			if(snow>.5){
				ink=mix(ink,ink*vec3(.687,.834,.943)+vec3(.042,.061,.077),ice*near_scale);
				ink+=vec3(.16,.244,.282)*(seam+.53*fracture)*ice*near_scale;
			}
			vec2 bump=mix(a.gb,b.gb,(1.-up)*.72)-vec2(.5);
			vec3 slope=vec3(bump.x,bump.y*(1.-up),bump.y*up-bump.x*.32);
			n=normalize(n+slope*(.55-.29*film));
			float facing=clamp(dot(n,view),.01,1.);
			float roughness=clamp(.79-.57*film+.16*(s-.5),.225,.92);
			float f0=mix(.037,.022,max(wet,ice));
			float shine=highlight(n,view,key_direction,facing,roughness,f0);
			float visibility=(1.-.84*shadow)*(.25+.75*sky);
			specular=beam*shine*visibility*(1.-gloom);
			if(film>.09){
				vec3 reflection=reflect(-view,n);
				float altitude=smoothstep(.01,.76,reflection.y);
				vec3 sky_col=mix(sky_edge,sky_top,sqrt(altitude));
				float clouds=texture(grain,reflection.xz*vec2(.49,.53)+reflection.y*.31).r;
				float edge=smoothstep(.015,.086,reflection.y-.28*(clouds-.36));
				vec3 reflected=mix(mist*.61,sky_col,edge);
				reflected=mix(reflected,sky_edge,smoothstep(.52,.68,clouds)*.39*edge);
				float fresnel=f0+(1.-f0)*fifth(1.-facing);
				float strength=film*(.068+.68*fresnel)*near_scale*visibility;
				ink=mix(ink,reflected,strength);
			}
			specular*=near_scale;
		}
	}
	ink*=mix(vec3(1.),vec3(.76,.79,.86),sea_wet*.9);
	ink*=mix(vec3(1.),vec3(.815,.865,.933),weathering.x*(1.0-.92*ceiling));
	vec3 stain=mix(vec3(.57,.383,.219),vec3(.39,.615,.751),snow);
	float worn=.19+.17*damp+.076*(1.-grain_value);
	ink=mix(ink,stain,track*worn);
	ink*=daylight;
	ink*=vec3(1.)-vec3(1.,.893,.736)*pocket(land,face,n,range_m);
	ink=mix(ink,vec3(.82,.91,.99)*(1.-shadow*.44),weathering.y*(.18+grain_value*.22)*tread*(1.-ceiling));
	if(bank>.5){
		float bottom=1.-smoothstep(-.31,province==10.?12.:2.69,wet_bank);
		if(province==10.)ink=mix(ink,vec3(.676,.749,.812),bottom*.69);
		if(province==9.)ink+=vec3(.34,.10,.027)*bottom*bottom;
		if(province==8.)ink*=1.-.41*bottom;
	}
	ink+=vec3(.45,.27,.085)*torch;
	// Gently roll off sunlit snow without bleaching adjacent rock.
	float peak=max(max(ink.r,ink.g),ink.b);
	ink*=1.-smoothstep(.88,1.34,peak)*.092;
	if(details>.5)ink=sqrt(max(ink*ink+specular,vec3(0.)));
	if(range_m<2. && left_palm.w+right_palm.w>.0){
		vec3 l=land-left_palm.xyz;
		vec3 r=land-right_palm.xyz;
		l.y*=.82;
		r.y*=.82;
		float d2=min(dot(l,l)+1.-left_palm.w,dot(r,r)+1.-right_palm.w);
		float contact_shadow=.194*(1.-smoothstep(.002,.019,d2))+.117*(1.-smoothstep(.007,.051,d2));
		ink*=1.-contact_shadow;
	}
	ink=seasons_surface_pass(ink,n,land,face,range_m,shadow,ceiling,tread,sea,pulse,grade,province,grain,weathering,sky_edge,key_direction);
	vec3 colour=mix(ink,vapour,aerial);
	vec3 direct=vec3(.234,.197,.118)*(grade>1.5 ? (1.-gloom*.83) : .0);
	direct*=1.-smoothstep(19.,76.,range_m);
	EMISSION=colour*(1.-direct);
	ALBEDO=colour*direct;
}
void light(){
	if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT+=vec3(ATTENUATION);
}
"""

static func texture_field(seed_id:int)->Texture2D:
	var detail=FastNoiseLite.new()
	detail.seed=seed_id+41544
	detail.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	detail.frequency=.119
	detail.fractal_octaves=3
	detail.fractal_gain=.59
	var h=detail.get_seamless_image(128,128,false,false,.21,true).get_data()
	detail.noise_type=FastNoiseLite.TYPE_CELLULAR
	detail.cellular_return_type=FastNoiseLite.RETURN_DISTANCE2_SUB
	detail.cellular_distance_function=FastNoiseLite.DISTANCE_EUCLIDEAN
	detail.frequency=.081
	detail.fractal_type=FastNoiseLite.FRACTAL_NONE
	var fissure=detail.get_seamless_image(128,128,false,false,.21,true).get_data()
	var data=PackedByteArray()
	data.resize(128*128*4)
	for i in range(128*128):
		var col=i%128
		var row=i-col
		data[4*i]=h[i]
		data[4*i+1]=128+int((h[row+(col+1)%128]-h[row+(col+127)%128])*.5)
		data[4*i+2]=128+int((h[(i+128)%16384]-h[(i+16256)%16384])*.5)
		data[4*i+3]=fissure[i]
	var img=Image.create_from_data(128,128,false,Image.FORMAT_RGBA8,data)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
