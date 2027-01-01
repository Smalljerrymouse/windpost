shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// UV2.x  0 natural fibres, 1 twig, 2 pinnate frond, 3 untextured accent.
// UV2.y  amount of local pigment retained. Color alpha is wind weight.
// Never write ALPHA. Cutouts share the opaque depth buffer with the cliffs.
uniform sampler2D fibres : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D sprays : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D feather : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 mist;
uniform vec3 daylight = vec3(1.0);
uniform vec2 haze;
uniform float phase;
uniform float push;
uniform float flex = .075;
uniform float limit = 245.;
uniform vec3 key_direction = vec3(.5,.78,-.27);
uniform bool grouped = false;
uniform bool woody = false;
uniform float season = .0;
uniform float wind_scale = 1.;
varying mediump float veil;

void vertex(){
	vec3 place = MODEL_MATRIX[3].xyz;
	vec3 q = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float weight = COLOR.a;
	float noise = fract(dot(place.xz,vec2(.337,.651))) - .5;
	float wave = sin(q.x*.36+q.z*.27+phase*1.53) + .39*cos(q.z*.57+phase*2.46);
	if (grouped) {
		float falloff = smoothstep(.8*limit,limit,length(place-CAMERA_POSITION_WORLD));
		float growth = clamp(VERTEX.y,0.,1.);
		// Coherent variation within a stand. Keep feet and the central stem fixed.
		if(woody){
			// Branch junctions move as one. Height and sun exposure vary the
			// amount of leaf fall without changing the collider's foot.
			float crown = smoothstep(.24,.96,growth);
			float seed = fract(dot(place.xz,vec2(.6573,.2189))+.119*place.y);
			float slope = .11*(seed-.5);
			VERTEX.xz *= 1.+(noise*.366+slope)*crown;
			VERTEX.xz += crown*vec2(.17*noise,slope);
			VERTEX.y += .113*(seed-.48)*crown;
			float weather = smoothstep(.65,1.,seed)*season*smoothstep(.1,.55,growth);
			COLOR.rgb *= mix(vec3(1.),vec3(1.29,.86,.738),weather);
		}
		VERTEX.x += weight*flex*(wave*.72+push)*wind_scale;
		VERTEX.y -= max(0.,VERTEX.y)*falloff;
		COLOR.rgb *= vec3(1.)+noise*vec3(.205,.085,-.11)*(.41+.59*weight);
		COLOR.rgb *= .95+.085*growth;
	} else {
		VERTEX.xz += vec2(1.,.29)*weight*flex*wave*wind_scale;
		VERTEX.y += .26*weight*flex*wave*wind_scale;
	}
	float diffuse = dot(normalize(mat3(MODEL_MATRIX)*NORMAL),key_direction);
	COLOR.rgb *= .970+.195*diffuse;
	vec3 view = (MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	veil = .93*smoothstep(haze.x,haze.y,length(view));
}

void fragment(){
	float z = -VERTEX.z;
	if (z < 3.95 && (grouped || UV2.x > -.5)){
		float open = (1.-smoothstep(.21,.82,length(VERTEX.xy)))*(1.-smoothstep(1.24,grouped ? 3.95 : 2.35,z));
		open = max(open,1.-smoothstep(.41,.75,z));
		if (fract(dot(floor(FRAGCOORD.xy),vec2(.75487766,.5698403)))<open) discard;
	}
	vec3 c = COLOR.rgb;
	if (UV2.x < 2.5) {
		vec4 ink;
		if (UV2.x < .5){
			ink = texture(fibres,UV);
		} else {
			if (UV2.x < 1.5) ink = texture(sprays,UV);
			else ink = texture(feather,UV);
			if (ink.a < .42) discard;
		}
		// A value wash lets the same venation carry a different local hue,
		// while the specimen still retains its sun-flecks and dark veins.
		float luma = dot(ink.rgb,vec3(.245,.635,.120));
		vec3 tint = c*clamp(.28+1.41*luma,.43,1.47);
		c = mix(tint,ink.rgb*(vec3(.49)+.83*c),UV2.y);
	}
	ALBEDO = mix(c*daylight,mist,veil);
}
