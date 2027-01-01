extends RefCounted
## Handcrafted Camp Ground Flora, Multi-Tier Wildflowers & Sculpted Snow Drifts.
## Replaces flat 1-triangle grass spikes, pinwheel flowers, and white icosahedron snow dice
## with curved 2-segment blades, cupped double-layer blossoms, and smooth wind-sculpted drifts.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const GOLDEN=2.39996323
const PALE=Color("fff4c9")
const GOLD=Color("ffc054")

const FLORA_SWAY_SHADER="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 mist;
uniform vec3 daylight=vec3(1.0);
uniform vec2 haze;
uniform float phase=0.0;
uniform float gust=0.0;
uniform float sway_amp=1.0;

void vertex(){
	vec3 wpos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	// Gentle breeze sway only on tips above ground (keeps roots, pebbles & low snow drifts anchored!)
	float lift=clamp((VERTEX.y-0.06)/0.45,0.0,1.0);
	float wave=sin(phase*2.35+wpos.x*1.7+wpos.z*1.3)+0.45*sin(phase*3.8-wpos.x*2.4+wpos.z*1.9);
	float bend=lift*lift*0.038*sway_amp*(wave+gust*0.55);
	VERTEX.x+=bend;
	VERTEX.z+=bend*0.42;
	float d=length((MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz);
	COLOR.rgb=mix(COLOR.rgb*daylight,mist,smoothstep(haze.x,haze.y,d)*0.91);
}
void fragment(){
	ALBEDO=COLOR.rgb;
}
"""

static func flora_material(w, zone:int)->ShaderMaterial:
	var sh=preload("res://shader_depot.gd").take(FLORA_SWAY_SHADER)
	var mat=ShaderMaterial.new()
	mat.shader=sh
	mat.set_shader_parameter("mist", w._rgb(w.pal[2]))
	mat.set_shader_parameter("daylight", Vector3.ONE)
	mat.set_shader_parameter("haze", w.high_range)
	mat.set_shader_parameter("sway_amp", 0.15 if zone==3 else 1.0)
	return mat

static func _curved_blade(m, base:Vector3, dir:Vector3, h:float, reach:float, w_base:float, c_root:Color, c_mid:Color, c_tip:Color):
	var side=dir.cross(U)
	var mid_p=base+dir*(reach*0.46)+U*(h*0.64)
	var tip_p=base+dir*reach+U*(h*0.92)
	var w0=side*w_base
	var w1=side*(w_base*0.68)
	# Subtle 3D ridge fold along center rib so blades catch light cleanly from every side
	var fold=U*(w_base*0.35)
	m.band(base-w0, base+w0, mid_p+w1+fold, mid_p-w1+fold, c_root, c_mid)
	m.wash(mid_p-w1+fold, mid_p+w1+fold, tip_p, c_mid, c_mid*1.04, c_tip)

static func _wildflower(m, q:Vector3, s:float, stem_col:Color, leaf_col:Color, petal_out:Color, petal_in:Color, center_col:Color, f:RandomNumberGenerator):
	var lean_a=f.randf()*TAU
	var lean=Vector3(cos(lean_a), 0.0, sin(lean_a))
	var h=f.randf_range(0.28, 0.42)*s
	var mid_p=q+lean*(0.045*s)+U*(h*0.56)
	var head=q+lean*(0.095*s)+U*h
	# Slender curved 2-segment stem
	m.pole(q-U*0.01, mid_p, 0.014*s, 0.011*s, stem_col.darkened(0.18), 4, false, 0.85)
	m.pole(mid_p, head, 0.011*s, 0.008*s, stem_col, 4, false, 0.90)
	# Two tiny basal leaves framing the stem
	for side_i in 2:
		var ld=Vector3(cos(lean_a+1.3+side_i*PI), 0.0, sin(lean_a+1.3+side_i*PI))
		_curved_blade(m, q+U*0.01, ld, 0.11*s, 0.14*s, 0.026*s, stem_col*0.72, leaf_col, leaf_col*1.12)
	# Tiny green calyx cup under petals
	m.pole(head-U*(0.024*s), head+U*(0.005*s), 0.012*s, 0.028*s, stem_col, 5, false, 0.82)
	# Double-tier cupped petals (5 outer shaded petals + 5 upturned bright inner petals)
	var tilt_up=(U+lean*0.22).normalized()
	var ax=tilt_up.cross(X if absf(tilt_up.x)<0.8 else Z).normalized()
	var az=tilt_up.cross(ax)
	var base_a=f.randf()*TAU
	for k in 5:
		var a=base_a+k*TAU*0.2
		var d=ax*cos(a)+az*sin(a)
		var side=tilt_up.cross(d)
		var pr=0.095*s
		var pw=0.036*s
		# Outer cupped 2-segment petal
		var p_mid=head+d*(pr*0.56)+tilt_up*(0.018*s)
		var p_tip=head+d*pr+tilt_up*(0.010*s)
		m.band(head-side*(pw*0.42), head+side*(pw*0.42), p_mid+side*pw, p_mid-side*pw, petal_out*0.86, petal_out)
		m.wash(p_mid-side*pw, p_mid+side*pw, p_tip, petal_out, petal_out, petal_out.lerp(PALE, 0.25))
		# Inner upturned petal staggered by half step
		var ai=a+TAU*0.1
		var di=ax*cos(ai)+az*sin(ai)
		var sidei=tilt_up.cross(di)
		var pri=0.068*s
		var pwi=0.025*s
		var im=head+di*(pri*0.55)+tilt_up*(0.034*s)
		var it=head+di*pri+tilt_up*(0.044*s)
		m.wash(head-sidei*(pwi*0.4), head+sidei*(pwi*0.4), im, petal_in*0.92, petal_in*0.92, petal_in)
		m.wash(im-sidei*pwi, im+sidei*pwi, it, petal_in, petal_in, petal_in.lerp(PALE, 0.35))
	# Warm domed pollen center
	m.stone(head+tilt_up*(0.024*s), Vector3(0.029, 0.021, 0.029)*s, center_col, 6, base_a, 0.92)

static func _mushroom_cluster(m, q:Vector3, s:float, f:RandomNumberGenerator):
	# Zone 8 巨菌密林: curved bioluminescent mushroom trio with ribbed gills & spotted caps
	for k in 3:
		var a=k*2.1+f.randf_range(-0.3, 0.3)
		var sc=s*(1.0 if k==0 else f.randf_range(0.55, 0.78))
		var off=Vector3.ZERO if k==0 else Vector3(cos(a)*0.11*s, 0.0, sin(a)*0.11*s)
		var base=q+off
		var mid=base+Vector3(cos(a)*0.03*sc, 0.16*sc, sin(a)*0.03*sc)
		var top=mid+Vector3(cos(a)*0.04*sc, 0.15*sc, sin(a)*0.04*sc)
		m.pole(base-U*0.01, mid, 0.036*sc, 0.026*sc, Color("8a6ca8"), 6, false, 0.78)
		m.pole(mid, top, 0.026*sc, 0.021*sc, Color("b9a4cf"), 6, false, 0.88)
		# Glowing teal gill underside + domed turquoise cap
		m.pole(top-U*(0.022*sc), top+U*(0.015*sc), 0.025*sc, 0.155*sc, Color("3ea6a8"), 8, false, 0.85)
		m.pole(top+U*(0.015*sc), top+U*(0.088*sc), 0.155*sc, 0.085*sc, Color("56d9d1"), 8, false, 0.92)
		m.pole(top+U*(0.088*sc), top+U*(0.125*sc), 0.085*sc, 0.0, Color("a6fff5"), 8, false, 0.98)

static func _snow_pillow(m, center:Vector3, rx:float, ry:float, rz:float, yaw:float, segs:int, c_edge:Color, c_mid:Color, c_top:Color):
	# Smooth 3-ring wind-sculpted dome that blends seamlessly into the snow ground (no blocky rock facets!)
	var ca=cos(yaw); var sa=sin(yaw)
	var crest=center+Vector3(-rx*0.12*ca, ry, -rx*0.12*sa)
	var r1=0.48
	var r2=0.82
	var y1=ry*0.76
	var y2=ry*0.26
	for i in segs:
		var t0=TAU*float(i)/segs
		var t1=TAU*float(i+1)/segs
		var p0=Vector2(cos(t0), sin(t0))
		var p1=Vector2(cos(t1), sin(t1))
		var v0=Vector3(p0.x*rx*ca-p0.y*rz*sa, 0.0, p0.x*rx*sa+p0.y*rz*ca)
		var v1=Vector3(p1.x*rx*ca-p1.y*rz*sa, 0.0, p1.x*rx*sa+p1.y*rz*ca)
		# Gentle sunlit directional shading across the smooth snow drift
		var s0=0.94+0.08*cos(t0-0.8)
		var s1=0.94+0.08*cos(t1-0.8)
		var a1=center+v0*r1+U*y1; var b1=center+v1*r1+U*y1
		var a2=center+v0*r2+U*y2; var b2=center+v1*r2+U*y2
		var a3=center+v0-U*0.025; var b3=center+v1-U*0.025
		m.wash(crest, a1, b1, c_top, c_top*s0, c_top*s1)
		m.band(a1, b1, b2, a2, c_top*s0, c_mid*s1)
		m.band(a2, b2, b3, a3, c_mid*s0, c_edge)

static func _snow_drift(m, q:Vector3, s:float, pal:Array, f:RandomNumberGenerator):
	# Zone 3 白鲸冰脊: smooth wind-sculpted multi-lobe snow pillow (replaces raw geometric dice!)
	var a=f.randf()*TAU
	var d=Vector3(cos(a), 0.0, sin(a))
	var side=d.cross(U)
	var snow_edge=Color("a4c3da")
	var snow_mid=Color("d5e9f7")
	var snow_top=Color("f4fbff")
	# Main smooth wind-carved snow pillow + soft tapering windward tail
	_snow_pillow(m, q, 0.44*s, 0.11*s, 0.28*s, a, 10, snow_edge, snow_mid, snow_top)
	_snow_pillow(m, q+d*(0.24*s), 0.30*s, 0.068*s, 0.18*s, a+0.18, 8, snow_edge, snow_mid, snow_top*0.97)
	# Occasional frost crystal sprig emerging beside the snow drift
	if f.randf()<0.46:
		var cq=q+side*(0.16*s)+U*(0.02*s)
		for k in 3:
			var ca=a+k*2.1
			var tilt=Vector3(cos(ca)*0.055, 0.16+0.07*(2-k), sin(ca)*0.055)*s
			var rad=(0.032-0.006*k)*s
			m.pole(cq-U*0.02, cq+tilt*0.72, rad, rad*0.72, Color("5bb8d9").lerp(pal[11], 0.45), 6, false, 0.84)
			m.pole(cq+tilt*0.72, cq+tilt, rad*0.72, 0.0, Color("e6fbff"), 6, false, 0.96)

static func camp_grounds(m, p:Vector3, ground:Color, zone:int, biome:int, pal:Array, rng:RandomNumberGenerator):
	# Deterministic local art RNG so main camp rng stays untouched
	var f=RandomNumberGenerator.new()
	f.seed=int(roundf(p.x*137.0+p.z*263.0))+zone*13107+5519
	for j in range(68):
		var x=rng.randf_range(1.63, 4.39)*(1 if j%2 else -1)
		var z=rng.randf_range(-3.54, 2.39)
		if -1.98<z and z<1.0 and x<0.0: continue
		if Vector2(x+1.81, z-1.48).length_squared()<0.78: continue
		if Vector2(x-2.44, z-0.41).length_squared()<0.72: continue
		var q=p+Vector3(x, 0.008, z)
		var s=rng.randf_range(0.52, 1.24)
		if zone==3:
			if j%3==0:
				_snow_drift(m, q, s, pal, f)
			elif j%4==0:
				# Crisp multi-prism cyan frost crystal cluster + frosted twig
				for k in 3:
					var ca=f.randf()*TAU
					var h=f.randf_range(0.14, 0.28)*s
					var tilt=Vector3(cos(ca)*0.06, h, sin(ca)*0.06)
					m.pole(q-U*0.02, q+tilt*0.7, 0.036*s, 0.024*s, Color("4fa7cc"), 6, false, 0.80)
					m.pole(q+tilt*0.7, q+tilt, 0.024*s, 0.0, Color("dcf7ff"), 6, false, 0.96)
			continue

		# Lush curved 2-segment grass & fern clump (7-9 arching blades + root anchor)
		var blade_n=f.randi_range(7, 9)
		var base_a=f.randf()*TAU
		var root_col=ground.darkened(0.32)
		var mid_base=pal[10].lerp(pal[7], f.randf_range(0.15, 0.65))
		var tip_col=pal[8].lerp(pal[10], 0.25)
		if zone==2:
			mid_base=Color("29736b").lerp(Color("6c5ea8"), f.randf_range(0.0, 0.55))
			tip_col=Color("7bd4b8").lerp(Color("c6a2f2"), f.randf_range(0.0, 0.5))
		elif zone==4:
			mid_base=Color("275970").lerp(Color("458094"), f.randf())
			tip_col=Color("8ccbe0")
		elif zone==5:
			mid_base=Color("a36350").lerp(Color("d68a63"), f.randf())
			tip_col=Color("ffd7a6")
		elif zone==9:
			mid_base=Color("593534").lerp(Color("8a4836"), f.randf())
			tip_col=Color("c47550")
		for i in blade_n:
			var a=base_a+i*GOLDEN+f.randf_range(-0.24, 0.24)
			var d=Vector3(cos(a), 0.0, sin(a))
			var inner=(i<3)
			var bh=f.randf_range(0.24, 0.40)*s if inner else f.randf_range(0.13, 0.26)*s
			var br=f.randf_range(0.13, 0.21)*s if inner else f.randf_range(0.19, 0.30)*s
			var bw=f.randf_range(0.024, 0.038)*s
			var b_off=d*f.randf_range(0.01, 0.045)*s
			var c_m=mid_base*f.randf_range(0.86, 1.12)
			var c_t=tip_col*f.randf_range(0.92, 1.08)
			_curved_blade(m, q+b_off-U*0.012, d, bh, br, bw, root_col, c_m, c_t)

		# Small grounded pebble tucked at the root of every 3rd clump
		if j%3==0:
			var pa=base_a+1.1
			var pq=q+Vector3(cos(pa)*0.11*s, 0.012, sin(pa)*0.11*s)
			m.stone(pq, Vector3(0.068, 0.032, 0.055)*s, pal[6].lerp(ground, 0.45), 6, pa, 0.78)

		# Multi-tier wildflowers / zone-signature accents
		if j%3==1:
			if zone==8:
				_mushroom_cluster(m, q, s, f)
			else:
				var p_out=GOLD if j%2 else Color("f7e4b0")
				var p_in=PALE if j%2 else Color("fffaf0")
				var c_mid=Color("e07b28")
				if zone==2:
					p_out=Color("a376eb"); p_in=Color("e2ccff"); c_mid=Color("7af5e8")
				elif zone==4:
					p_out=Color("f2b749"); p_in=Color("fff0a8"); c_mid=Color("ff7e36")
				elif biome==5 or zone==5:
					p_out=Color("e86f5c"); p_in=Color("ffc8ad"); c_mid=Color("ffe078")
				elif zone==9:
					p_out=Color("c9502c"); p_in=Color("ff9b4a"); c_mid=Color("ffe17d")
				elif zone==10:
					p_out=Color("6fa8db"); p_in=Color("cceeff"); c_mid=Color("fff2a6")
				_wildflower(m, q, s, pal[9].lerp(mid_base, 0.4), mid_base, p_out, p_in, c_mid, f)
