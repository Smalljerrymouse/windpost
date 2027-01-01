shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Only the coastal palm's flexible blades carry a zero alpha tag. The trunk,
// blossoms, attached coconut and landing positions keep their own transforms.
uniform vec3 eye = vec3(0.0, -1000.0, 0.0);
const vec3 JOINT = vec3(-.04, 1.12, -.078);

void vertex() {
	vec3 head = eye - (MODEL_MATRIX * vec4(JOINT,1.0)).xyz;
	float touch = (1.0 - smoothstep(.55,1.94,length(head.xz)))
		* (1.0-smoothstep(.55,1.1,abs(head.y)));
	float w = touch * (1.0 - step(.35,COLOR.a));
	vec3 p = VERTEX-JOINT;
	float reach = length(p.xz);
	float bend = w * smoothstep(.002,.143,reach);
	p.y = mix(p.y,-.84*reach + .19*p.y,bend);
	p.xz *= (1.0-.46*bend);
	VERTEX=p+JOINT;
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb=mix(pow((COLOR.rgb+vec3(.055))/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThan(COLOR.rgb,vec3(.04045)));
	}
}
void fragment() {
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.85;
}
