extends RefCounted
## Seasons Pack A: Triplanar anti-stretch rock strata, tread-vs-cliff legibility,
## close-range hand-reach wear/fissures, and 11-zone surface craft (0 extra textures, 0 extra passes).
## Safe to install standalone (defaults seasons_tier=-1.0 -> falls back to grade, seasons_env=vec4(0.)).

const UNIFORMS="""
uniform vec4 seasons_env=vec4(0.0, 0.0, 0.0, 0.0);
uniform float seasons_tier=-1.0;
uniform sampler2D seasons_roof : filter_linear, repeat_disable;
uniform highp vec4 seasons_grid;
float seasons_ceiling(highp vec3 pt,float dist){
	if(seasons_env.w<0.5 || dist>=94.0 || max(seasons_env.x,seasons_env.y)<0.003)return 0.0;
	highp vec2 uv=(pt.xz-seasons_grid.xy)*seasons_grid.zw;
	if(any(lessThan(uv,vec2(0.0))) || any(greaterThan(uv,vec2(1.0))))return 0.0;
	float top_y=textureLod(seasons_roof,uv,0.0).r;
	return smoothstep(.63,1.71,top_y-pt.y)*(1.0-smoothstep(56.,94.,dist));
}
"""

const FUNCTIONS="""
vec3 seasons_surface_pass(
	vec3 p_ink, vec3 p_n, vec3 p_pos, float p_face, float p_range_m, float p_shadow,
	float p_roof, float p_tread, float p_sea_h,
	float p_pulse, float p_grade, float p_province, sampler2D p_grain_tex,
	vec3 p_weathering, vec3 p_sky_edge, vec3 p_key_dir
){
	vec3 s_col = p_ink;
	float s_tier = seasons_tier >= 0.0 ? seasons_tier : p_grade;
	float s_up = smoothstep(0.32, 0.80, p_n.y);

	// 1. Mid-range tread vs steep-cliff silhouette separation (NEVER draws fake climbable ledges!)
	float s_mid_w = smoothstep(2.0, 14.0, p_range_m) * (1.0 - smoothstep(55.0, 130.0, p_range_m));
	float s_tread_lift = p_tread * s_up * 0.065;
	float s_wall_depth = p_face * (1.0 - s_up) * 0.085;
	s_col *= 1.0 + s_mid_w * (s_tread_lift - s_wall_depth);

	// 2. World-space triplanar anti-stretch & anti-tiling (Tier >= 1 full 3-axis; single tap on Tier 0)
	float s_near_w = 1.0 - smoothstep(8.0, s_tier<0.5 ? 26.0 : (s_tier<1.5 ? 42.0 : 68.0), p_range_m);
	if(s_near_w > 0.005){
		vec3 s_tri = p_n * p_n;
		s_tri *= s_tri;
		s_tri /= max(0.001, s_tri.x + s_tri.y + s_tri.z);
		// Golden-angle rotated macro coords break tile repetition across long cliffs
		vec2 s_pxy = vec2(p_pos.x * 0.113 + p_pos.y * 0.041, p_pos.y * 0.147 - p_pos.x * 0.037);
		vec2 s_pzy = vec2(p_pos.z * 0.117 - p_pos.y * 0.039, p_pos.y * 0.143 + p_pos.z * 0.043);
		vec2 s_pxz = vec2(p_pos.x * 0.094 - p_pos.z * 0.052, p_pos.z * 0.098 + p_pos.x * 0.049);
		float s_macro;
		if(s_tier >= 0.5){
			s_macro = texture(p_grain_tex, s_pxz).r * s_tri.y + texture(p_grain_tex, s_pxy).r * s_tri.z + texture(p_grain_tex, s_pzy).r * s_tri.x;
		} else {
			s_macro = texture(p_grain_tex, s_pxz + vec2(p_pos.y * .034, p_pos.y * .13)).r;
		}

		// Close-range hand-reach micro-fissures & mineral wear (Tier >= 2, < 8.5m)
		float s_hand_w = (1.0 - smoothstep(1.2, 8.5, p_range_m)) * step(1.5, s_tier);
		float s_micro = 0.0;
		if(s_hand_w > 0.005){
			vec2 s_muv = (s_tri.y > 0.5) ? (p_pos.xz * 0.68) : vec2((p_pos.x + p_pos.z) * 0.52, p_pos.y * 0.74);
			vec4 s_mf = texture(p_grain_tex, s_muv + vec2(s_macro * 0.14, -s_macro * 0.11));
			float s_crack = 1.0 - smoothstep(0.015, 0.075, abs(s_mf.a - 0.5));
			s_micro = ((s_mf.r - 0.5) * 0.13 - s_crack * 0.15 * p_face) * s_hand_w;
		}

		// Subtle irregular natural strata tilt (broken by s_macro so it never reads as fake footholds)
		float s_ang = (p_province == 1.0 || p_province == 7.0) ? 0.19 : 0.08;
		float s_bed = sin(p_pos.y * 1.45 + p_pos.x * s_ang + p_pos.z * (0.11 - s_ang) + s_macro * 4.2);
		float s_mod = (s_bed * 0.048 + (s_macro - 0.5) * 0.11) * s_near_w * (0.45 + 0.55 * p_face);
		s_col *= 1.0 + s_mod + s_micro;

		// 3. Per-zone physical surface craft (11 biomes)
		float s_rain = max(p_weathering.x, seasons_env.x);
		float s_shelter = p_roof;

		if(p_province < 0.5 || p_province == 6.0){
			// 0 晴潮海岸 / 6 海蚀群岛: wet shoreline band below tide + crisp salt crust just above
			float s_ry = p_pos.y - p_sea_h;
			float s_wetb = (1.0 - smoothstep(-0.15, 0.75, s_ry)) * step(-96.0, p_pos.z);
			float s_saltb = (1.0 - smoothstep(0.05, 0.34, abs(s_ry - 0.82))) * smoothstep(0.42, 0.72, s_macro);
			s_col = mix(s_col, s_col * vec3(0.74, 0.80, 0.86), s_wetb * 0.50 * s_near_w);
			s_col = mix(s_col, vec3(0.87, 0.85, 0.78), s_saltb * 0.28 * s_near_w * (1.0 - p_shadow * 0.5));
		} else if(p_province == 1.0){
			// 1 琥珀断崖: warm ochre strata + deep dark cleavage shadow in crevices
			float s_cut = smoothstep(0.56, 0.84, -s_bed) * p_face * s_near_w;
			s_col = mix(s_col, s_col * vec3(0.70, 0.56, 0.50), s_cut * 0.40);
		} else if(p_province == 2.0){
			// 2 紫晶雨谷: dry matte sheltered zones vs vertical rain streaks on exposed walls
			float s_dry = clamp(max(p_shadow * 0.54, s_shelter), 0.0, 1.0);
			float s_expr = s_rain * (1.0 - s_dry) * s_near_w;
			if(s_tier >= 1.5 && s_expr > 0.05 && p_face > 0.25){
				float s_st = texture(p_grain_tex, vec2((p_pos.x + p_pos.z) * 0.55 + seasons_env.z * .04 * p_pos.y, p_pos.y * 0.14 + p_pulse * 0.18)).r;
				float s_run = smoothstep(0.58, 0.82, s_st) * s_expr * p_face;
				s_col = mix(s_col, s_col * vec3(0.80, 0.87, 0.95) + p_sky_edge * 0.08, s_run * 0.42);
			}
		} else if(p_province == 3.0){
			// 3 白鲸冰脊: warm-white snow on flat tops, translucent cyan-blue ice & cellular Voronoi cracks on steep walls
			float s_tsnow = smoothstep(0.58, 0.86, p_n.y) * p_tread * (1.0 - p_shadow * 0.35);
			float s_wice = p_face * (1.0 - s_tsnow);
			s_col = mix(s_col, vec3(0.93, 0.96, 0.99) * (0.86 + 0.14 * max(0.0, dot(p_n, p_key_dir))), s_tsnow * 0.34 * s_near_w);
			// Low-cost views reuse the macro taps on the wall.
			float s_cell = abs(s_macro - 0.52) * 0.58;
			if (s_tier >= 0.5) {
				s_cell = texture(p_grain_tex, s_pxy * 1.35 + s_pzy * 0.65).a;
			}
			float s_icrk = (1.0 - smoothstep(0.008, 0.055, s_cell)) * s_wice * s_near_w;
			s_col = mix(s_col, vec3(0.18, 0.46, 0.68), s_icrk * 0.42);
			s_col += vec3(0.06, 0.12, 0.16) * smoothstep(0.55, 0.90, s_macro) * s_wice * s_near_w * (1.0 - p_shadow * 0.5);
		} else if(p_province == 4.0){
			// 4 夜灯天阶: gentle lift on dark foothold rims so hands & ledges stay legible at night
			float s_luma = dot(s_col, vec3(0.299, 0.587, 0.114));
			float s_rim = p_tread * (1.0 - smoothstep(0.04, 0.24, s_luma)) * s_near_w;
			s_col += vec3(0.045, 0.068, 0.098) * s_rim;
		} else if(p_province == 5.0){
			// 5 朝阳之巅: gentle highlight rolloff so bright summit rock & frog faces never blow out
			float s_pk = max(max(s_col.r, s_col.g), s_col.b);
			s_col *= 1.0 - smoothstep(0.84, 1.24, s_pk) * 0.14;
		} else if(p_province == 7.0){
			// 7 赤岩荒漠: crisp wind ripples on sand + clean cool shadow alignment
			float s_rip = sin(dot(p_pos.xz, vec2(8.5, 6.2)) + s_macro * 3.5) * p_tread * s_near_w;
			s_col *= 1.0 + s_rip * 0.042;
			s_col = mix(s_col, s_col * vec3(0.84, 0.86, 0.93), p_shadow * 0.26);
		} else if(p_province == 8.0){
			// 8 巨菌密林: moist moss & damp bark depth on shaded slopes
			float s_moist = smoothstep(0.46, 0.76, s_macro) * s_near_w * (0.35 + 0.65 * p_shadow);
			s_col = mix(s_col, s_col * vec3(0.85, 0.94, 0.82), s_moist * 0.28);
		} else if(p_province == 9.0){
			// 9 熔火山谷: cool charcoal basalt & ashy cooled crust (prevents full-screen orange wash!)
			float s_ash = smoothstep(0.56, 0.82, s_macro) * p_tread * s_near_w;
			s_col = mix(s_col, vec3(0.32, 0.30, 0.34), s_ash * 0.36);
			float s_cool = (1.0 - smoothstep(0.18, 0.45, s_col.r - s_col.b)) * s_near_w;
			s_col *= mix(vec3(1.0), vec3(0.86, 0.89, 0.96), s_cool * 0.24);
		} else if(p_province == 10.0){
			// 10 雷暴浮峰: storm-darkened slate with cool sky edge on upward facets (no flicker)
			float s_rup = s_up * s_near_w * (1.0 - p_shadow * 0.6);
			s_col = mix(s_col, s_col * 0.88 + p_sky_edge * 0.14, s_rup * 0.30);
		}

		// Live dynamic rain wetness & snow accumulation sync (Pack C driven via seasons_env)
		float s_ewet = clamp(seasons_env.x * (1.0 - s_shelter * 0.88), 0.0, 1.0);
		if(s_ewet > 0.02){
			s_col *= mix(vec3(1.0), vec3(0.82, 0.87, 0.93), s_ewet * 0.40 * s_near_w);
		}
		float s_esnow = clamp(seasons_env.y * p_tread * (1.0 - s_shelter * 0.90), 0.0, 1.0);
		if(s_esnow > 0.02){
			s_col = mix(s_col, vec3(0.89, 0.94, 0.98) * (1.0 - p_shadow * 0.32), s_esnow * 0.42 * s_near_w);
		}
	}
	return s_col;
}
"""
