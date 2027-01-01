shader_type canvas_item;
render_mode unshaded;

// Astrolabe Gilt Shader: preserves rich burnished gold, cloisonne enamel,
// tooled teal leather, and warm vellum parchment, adding live metallic glint
// and tactile press burnish.
varying flat float mode_id;
varying flat float press_mul;

void vertex() {
	vec3 key = floor(COLOR.rgb * 255.0 + 0.5);
	bool marked = key.r == 3.0 && key.g == 9.0 && key.b >= 1.0 && key.b < 32.0;
	mode_id = marked ? mod(key.b, 16.0) : 0.0;
	press_mul = marked && key.b >= 16.0 ? 0.80 : 1.0;
	if (marked) {
		COLOR.rgb = vec3(1.0);
	}
}

void fragment() {
	vec4 tex = COLOR;
	if (mode_id > 0.5) {
		vec3 c = tex.rgb;
		float luma = dot(c, vec3(0.299, 0.587, 0.114));
		// Detect warm gold pixels (high R & G, lower B) for subtle animated sheen
		float gold_mask = smoothstep(0.08, 0.24, c.r - c.b) * smoothstep(0.25, 0.65, luma);

		if (mode_id == 1.0 || mode_id == 2.0) {
			// Crest & Primary/Secondary Rails: rich original colors + gentle sweeping gold glint
			float sweep = sin((UV.x * 3.8 + UV.y * 1.4) - TIME * 1.15);
			float glint = pow(max(0.0, sweep), 18.0) * gold_mask * (mode_id == 1.0 ? 0.28 : 0.18);
			c += vec3(1.0, 0.93, 0.72) * glint;
		} else if (mode_id == 3.0) {
			// Selected warm golden highlight on parchment card/tile
			c = mix(c, c * vec3(1.06, 0.96, 0.72) + vec3(0.07, 0.04, -0.02), 0.72);
		} else if (mode_id == 4.0) {
			// Dormant / disabled muted parchment
			c = mix(c, vec3(luma * 0.88, luma * 0.87, luma * 0.84), 0.65);
		} else if (mode_id == 5.0) {
			// Luminous animated sea-crystal stamina shimmer
			float wave = 0.5 + 0.5 * sin(UV.x * 16.0 - TIME * 2.6);
			c += vec3(0.10, 0.24, 0.22) * wave * smoothstep(0.3, 0.85, luma);
		} else if (mode_id == 6.0) {
			// Title typography golden gleam
			float sweep = sin(UV.x * 4.5 - TIME * 1.35);
			float glint = pow(max(0.0, sweep), 14.0) * 0.26;
			c = c * vec3(1.04, 1.00, 0.92) + vec3(1.0, 0.95, 0.78) * glint;
		}
		tex.rgb = clamp(c * press_mul, vec3(0.0), vec3(1.0));
	}
	COLOR = tex;
}
