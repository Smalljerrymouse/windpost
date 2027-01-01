extends RefCounted
## Sacred & Thunder 奶蛙 Motif (100% original procedural 3D & 2D art, open-source safe).
## 1) 3D Baroque Golden Astrolabe Halo + periodic Thunder Arcs behind 奶蛙 on the Home deck.
## 2) 2.65s Ceremonial "雷霆神圣" Opening Loading Animation (tap/key skips cleanly).
## 3) Interactive Home Screen Easter Egg: tap 奶蛙 to trigger a golden thunder burst!

const Batch=preload("res://alpine_mesh.gd")
const KEY_ART=preload("res://sacred_loading_art.jpg")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK

const INTRO_DURATION=3.80

const MOTTOS=[
	"圣 蛙 降 临  ·  雷 霆 邮 路",
	"你 不 觉 得 这 很 神 圣 吗",
	"晴 海 号  ·  六 封 信 ， 一 座 山",
	"雷 霆 大 顺 风  ·  邮 包 必 达"
]

const HALO_SHADER="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_add, depth_draw_never;
uniform float phase=0.0;
uniform float thunder=0.0;
uniform float burst=0.0;
varying float v_role;
varying float v_ang;

void vertex(){
	float role=COLOR.a;
	v_role=role;
	v_ang=atan(VERTEX.y,VERTEX.x);
	if(role<0.35){
		// Slowly rotating gilded Baroque cathedral sunburst halo
		float rot=phase*0.24+burst*1.1;
		float c=cos(rot); float s=sin(rot);
		float pulse=1.0+0.035*sin(phase*2.4+v_ang*4.0)+burst*0.14;
		vec2 xy=vec2(VERTEX.x*c-VERTEX.y*s, VERTEX.x*s+VERTEX.y*c)*pulse;
		VERTEX.xy=xy;
	}else if(role<0.70){
		// Counter-rotating sacred astrolabe inner star ring
		float rot=-phase*0.38-burst*1.6;
		float c=cos(rot); float s=sin(rot);
		vec2 xy=vec2(VERTEX.x*c-VERTEX.y*s, VERTEX.x*s+VERTEX.y*c)*(1.0+burst*0.09);
		VERTEX.xy=xy;
	}else{
		// Crackling cyan-gold thunderbolt arcs (visible during periodic shimmer or burst!)
		float active=max(thunder, burst);
		float jit=sin(floor(phase*28.0)*12.7+VERTEX.x*19.0+VERTEX.y*23.0)*0.035*active;
		VERTEX.x+=jit;
		VERTEX.y+=jit*0.7;
		VERTEX*=step(0.04, active)*(0.94+0.12*active);
	}
}

void fragment(){
	vec3 col=COLOR.rgb;
	if(v_role<0.35){
		float sh=0.42+0.12*sin(phase*3.1+v_ang*6.0)+burst*0.58;
		ALBEDO=col*vec3(1.05,0.86,0.48)*sh;
		ALPHA=clamp(0.32+burst*0.50, 0.0, 0.92);
	}else if(v_role<0.70){
		float sh=0.56+0.14*cos(phase*4.2-v_ang*4.0)+burst*0.54;
		ALBEDO=col*vec3(1.05,0.90,0.55)*sh;
		ALPHA=clamp(0.46+burst*0.44, 0.0, 0.95);
	}else{
		float active=max(thunder, burst);
		float flick=0.72+0.28*sin(phase*46.0+v_ang*9.0);
		ALBEDO=col*(1.15+0.45*burst)*flick;
		ALPHA=clamp(active*0.92*flick, 0.0, 1.0);
	}
}
"""

static func _arc_band(m, r_in:float, r_out:float, a0:float, a1:float, c_in:Color, c_out:Color):
	var p0=Vector3(cos(a0)*r_in, sin(a0)*r_in, 0.0)
	var p1=Vector3(cos(a1)*r_in, sin(a1)*r_in, 0.0)
	var q0=Vector3(cos(a0)*r_out, sin(a0)*r_out, 0.0)
	var q1=Vector3(cos(a1)*r_out, sin(a1)*r_out, 0.0)
	m.band(p0, p1, q1, q0, c_in, c_out)

static func _bolt_3d(m, a:Vector3, b:Vector3, w:float, seed_v:float, col_core:Color, col_edge:Color):
	var pts=[a]
	var dir=(b-a)
	var perp=Vector3(-dir.y, dir.x, 0.0).normalized()
	for k in range(1, 5):
		var t=float(k)/5.0
		var jag=sin(seed_v*17.3+float(k)*9.1)*0.11*sin(t*PI)
		pts.append(a.lerp(b, t)+perp*jag)
	pts.append(b)
	for k in range(pts.size()-1):
		var p0:Vector3=pts[k]
		var p1:Vector3=pts[k+1]
		var seg=(p1-p0).normalized()
		var side=Vector3(-seg.y, seg.x, 0.0)*w*(1.0-0.35*float(k)/float(pts.size()))
		m.band(p0-side, p0+side, p1+side, p1-side, col_core, col_edge)

static func build_halo(parent:Node3D) -> MeshInstance3D:
	var m=Batch.new()
	var c_gold=Color(1.0, 0.84, 0.36, 0.18)
	var c_warm=Color(1.0, 0.94, 0.68, 0.18)
	var c_fade=Color(0.95, 0.72, 0.24, 0.18)
	var c_ring=Color(1.0, 0.88, 0.48, 0.52)
	var c_star=Color(1.0, 0.97, 0.82, 0.52)
	var c_bolt_c=Color(0.75, 0.97, 1.0, 0.88)
	var c_bolt_g=Color(1.0, 0.88, 0.45, 0.88)

	# 1. Baroque Cathedral Sunburst Rays (20 alternating long/short golden sunbeams, role=0.18)
	var rays=20
	for i in rays:
		var a=TAU*float(i)/rays
		var is_long=(i%2==0)
		var r0=0.38
		var r1=1.22 if is_long else 0.84
		var hw=0.055 if is_long else 0.036
		var side=Vector3(-sin(a), cos(a), 0.0)
		var dir=Vector3(cos(a), sin(a), 0.0)
		var base_l=dir*r0-side*hw
		var base_r=dir*r0+side*hw
		var mid_l=dir*(r0+(r1-r0)*0.45)-side*(hw*0.58)
		var mid_r=dir*(r0+(r1-r0)*0.45)+side*(hw*0.58)
		var tip=dir*r1
		m.band(base_l, base_r, mid_r, mid_l, c_warm, c_gold)
		m.wash(mid_l, mid_r, tip, c_gold, c_gold, c_fade)

	# 2. Concentric Sacred Astrolabe Halo Rings & 8-Pointed Stars (role=0.52)
	var segs=36
	for i in segs:
		var a0=TAU*float(i)/segs
		var a1=TAU*float(i+1)/segs
		_arc_band(m, 0.44, 0.49, a0, a1, c_ring, c_star)
		_arc_band(m, 0.66, 0.70, a0, a1, c_ring*0.85, c_ring)
	for i in 8:
		var a=TAU*float(i)/8.0
		var d=Vector3(cos(a), sin(a), 0.0)
		var s=Vector3(-sin(a), cos(a), 0.0)
		var ctr=d*0.57
		var sp=0.068 if i%2==0 else 0.044
		m.wash(ctr-s*0.022, ctr+s*0.022, ctr+d*sp, c_ring, c_ring, c_star)
		m.wash(ctr+s*0.022, ctr-s*0.022, ctr-d*sp, c_ring, c_ring, c_star)
		m.wash(ctr-d*0.022, ctr+d*0.022, ctr+s*sp, c_ring, c_ring, c_star)
		m.wash(ctr+d*0.022, ctr-d*0.022, ctr-s*sp, c_ring, c_ring, c_star)

	# 3. Six Crackling Cyan-Gold Thunderbolt Arcs radiating around the outer halo (role=0.88)
	for i in 6:
		var a=TAU*float(i)/6.0+0.28
		var a2=a+0.42
		var p0=Vector3(cos(a)*0.48, sin(a)*0.48, 0.02)
		var p1=Vector3(cos(a2)*1.18, sin(a2)*1.18, 0.02)
		_bolt_3d(m, p0, p1, 0.022, float(i)+1.3, c_bolt_c, c_bolt_g)
		# Small side fork
		var fork_a=p0.lerp(p1, 0.52)
		var fork_b=fork_a+Vector3(cos(a-0.35)*0.34, sin(a-0.35)*0.34, 0.02)
		_bolt_3d(m, fork_a, fork_b, 0.013, float(i)+5.7, c_bolt_c, c_bolt_g)

	var sh=Shader.new()
	sh.code=HALO_SHADER
	var mat=ShaderMaterial.new()
	mat.shader=sh
	var node=m.emit(parent, mat, "SacredHalo")
	# Positioned directly behind 奶蛙's head/shoulders on the sunlit home deck
	node.position=Vector3(0.0, 1.15, -0.36)
	node.set_meta("halo_mat", mat)
	return node

static func tick_halo(node:Node3D, age:float, burst:float, show:bool, low:bool):
	if not is_instance_valid(node): return
	node.visible=show
	if not show: return
	var mat:ShaderMaterial=node.get_meta("halo_mat")
	if mat==null: return
	# Subtle periodic 0.45s thunderbolt shimmer every 5.6s (disabled on low unless burst-tapped)
	var cyc=fposmod(age, 5.6)
	var thunder=0.0
	if not low and cyc>4.95 and cyc<5.42:
		thunder=sin((cyc-4.95)/0.47*PI)*0.85
	mat.set_shader_parameter("phase", age)
	mat.set_shader_parameter("thunder", thunder)
	mat.set_shader_parameter("burst", clampf(burst, 0.0, 1.0))

# --- 2D Ceremonial Opening Loading Animation ("雷霆启程 · 神圣送信") ---

static func _draw_bolt_2d(ui:CanvasItem, a:Vector2, b:Vector2, w:float, seed_v:float, alpha:float):
	if alpha<0.02: return
	var pts=PackedVector2Array()
	pts.append(a)
	var dir=b-a
	var perp=Vector2(-dir.y, dir.x).normalized()
	var segs=14
	for k in range(1, segs):
		var t=float(k)/float(segs)
		var env=sin(t*PI)
		var jag=(sin(seed_v*19.1+float(k)*7.3)*0.65+cos(seed_v*31.7+float(k)*17.9)*0.35)*dir.length()*0.065*env
		pts.append(a.lerp(b, t)+perp*jag)
	pts.append(b)
	var outer=Color(0.55, 0.86, 1.0, alpha*0.24)
	var mid=Color(0.76, 0.94, 1.0, alpha*0.62)
	var core=Color(0.98, 0.99, 1.0, alpha*0.95)
	for k in range(pts.size()-1):
		ui.draw_line(pts[k], pts[k+1], outer, w*4.2, true)
		ui.draw_line(pts[k], pts[k+1], mid, w*1.7, true)
		ui.draw_line(pts[k], pts[k+1], core, w*0.65, true)

static func _draw_soft_glow(ui:CanvasItem, ctr:Vector2, r:float, col:Color, rings:int=6):
	if col.a<0.004 or r<1.0: return
	for k in range(rings, 0, -1):
		var f=float(k)/float(rings)
		var falloff=(1.0-f)*(1.0-f)
		var c=Color(col.r, col.g, col.b, col.a*(0.18+0.82*falloff)/float(rings)*1.85)
		ui.draw_circle(ctr, r*f, c)

static func _draw_anamorphic_streak(ui:CanvasItem, ctr:Vector2, half_w:float, half_h:float, col:Color):
	if col.a<0.004: return
	var c0=Color(col.r, col.g, col.b, 0.0)
	var poly=PackedVector2Array([
		ctr+Vector2(-half_w, 0.0),
		ctr+Vector2(0.0, -half_h),
		ctr+Vector2(half_w, 0.0),
		ctr+Vector2(0.0, half_h),
	])
	ui.draw_polygon(poly, PackedColorArray([c0, col, c0, col]))

static func _draw_sacred_frog_medallion(ui:CanvasItem, ctr:Vector2, r:float, t:float, alpha:float):
	# 1. Outstretched twin angelic porcelain-gold wings behind the medallion
	var wing_open=smoothstep(0.45, 1.15, t)
	if wing_open>0.02:
		for s in [-1.0, 1.0]:
			for f_i in 5:
				var ang=lerpf(-0.42, 0.58, float(f_i)/4.0)
				var span=r*(1.35+0.42*(1.0-float(f_i)/4.0))*wing_open
				var p0=ctr+Vector2(s*r*0.58, r*0.04+float(f_i)*r*0.09)
				var tip=ctr+Vector2(s*(r*0.65+cos(ang)*span), -r*0.26+sin(ang)*span*0.68+float(f_i)*r*0.08)
				var mid=p0.lerp(tip, 0.55)+Vector2(0, -r*0.10)
				var fw=r*(0.15-float(f_i)*0.015)
				var poly=PackedVector2Array([p0, mid+Vector2(0, -fw), tip, mid+Vector2(0, fw*0.7)])
				var col=Color(1.0, 0.96, 0.85, alpha*0.88) if f_i%2==0 else Color(0.86, 0.95, 1.0, alpha*0.82)
				ui.draw_colored_polygon(poly, col)
				ui.draw_polyline(PackedVector2Array([p0, mid+Vector2(0, -fw), tip]), Color(0.96, 0.78, 0.36, alpha*0.9), 2.0, true)

	# 2. Cloisonne teal-navy circular stained-glass disc + double gilded bezel
	ui.draw_circle(ctr, r*1.08, Color(0.96, 0.78, 0.36, alpha*0.95))
	ui.draw_circle(ctr, r*1.01, Color(0.08, 0.25, 0.35, alpha*0.98))
	ui.draw_arc(ctr, r*0.92, 0.0, TAU, 48, Color(0.98, 0.85, 0.48, alpha*0.75), 2.0, true)

	# 3. Floating golden saintly halo ring above 奶蛙's head
	var halo_y=ctr.y-r*0.63+sin(t*4.5)*r*0.025
	var hpts=PackedVector2Array()
	for i in 25:
		var a=TAU*float(i)/24.0
		hpts.append(Vector2(ctr.x+cos(a)*r*0.38, halo_y+sin(a)*r*0.10))
	ui.draw_polyline(hpts, Color(1.0, 0.94, 0.62, alpha), 4.5, true)
	ui.draw_polyline(hpts, Color(1.0, 0.78, 0.24, alpha*0.75), 8.5, true)

	# 4. Iconic plump yellow 奶蛙 silhouette inside the sacred medallion!
	var body_pts=PackedVector2Array()
	for i in 32:
		var a=TAU*float(i)/32.0
		var ca=cos(a); var sa=sin(a)
		# Pear-shaped 奶蛙 profile (narrower head top, plump round belly below)
		var rx=r*(0.43 if sa>0.0 else (0.31+0.12*(1.0+sa)))
		var ry=r*0.58
		body_pts.append(ctr+Vector2(ca*rx, r*0.10+sa*ry))
	ui.draw_colored_polygon(body_pts, Color(0.96, 0.81, 0.22, alpha))
	ui.draw_polyline(body_pts, Color(0.66, 0.45, 0.12, alpha*0.85), 2.5, true)

	# Plump cream-white belly
	var belly_pts=PackedVector2Array()
	for i in 24:
		var a=TAU*float(i)/24.0
		belly_pts.append(ctr+Vector2(cos(a)*r*0.33, r*0.26+sin(a)*r*0.31))
	ui.draw_colored_polygon(belly_pts, Color(0.99, 0.96, 0.88, alpha))

	# Cute raised dark-brown 奶蛙 paws greeting the world!
	for s in [-1.0, 1.0]:
		var sh=ctr+Vector2(s*r*0.34, r*0.02)
		var paw=ctr+Vector2(s*r*0.58, -r*0.18+sin(t*6.0+s)*r*0.04)
		ui.draw_line(sh, paw, Color(0.94, 0.78, 0.20, alpha), r*0.13, true)
		ui.draw_circle(paw, r*0.085, Color(0.34, 0.26, 0.22, alpha))

	# Signature big round green-rimmed 奶蛙 eyes + happy smile
	for s in [-1.0, 1.0]:
		var ep=ctr+Vector2(s*r*0.17, -r*0.24)
		ui.draw_circle(ep, r*0.105, Color(0.36, 0.72, 0.34, alpha))
		ui.draw_circle(ep, r*0.068, Color(0.08, 0.14, 0.12, alpha))
		ui.draw_circle(ep+Vector2(-r*0.022, -r*0.024), r*0.022, Color(1.0, 1.0, 1.0, alpha))
	var sm=PackedVector2Array()
	for i in 11:
		var u=lerpf(-1.0, 1.0, float(i)/10.0)
		sm.append(ctr+Vector2(u*r*0.18, -r*0.10+r*0.055*(1.0-u*u)))
	ui.draw_polyline(sm, Color(0.28, 0.18, 0.12, alpha), 3.0, true)

static func _ease_out_cubic(x:float)->float:
	var u=1.0-clampf(x, 0.0, 1.0)
	return 1.0-u*u*u

static func _ease_in_out(x:float)->float:
	var u=clampf(x, 0.0, 1.0)
	return u*u*(3.0-2.0*u)

static func draw_intro(ui, t:float):
	var W:float=ui.W; var H:float=ui.H
	var fade_in=smoothstep(0.0, 0.34, t)
	var fade_out=1.0-smoothstep(INTRO_DURATION-0.78, INTRO_DURATION, t)
	var alpha=fade_in*fade_out
	if alpha<=0.005: return

	# --- 1. AAA Multi-Phase Cinema Camera Choreography ---
	# Act I  (0.00 -> 1.15s): Tight hero face reveal (1.54x) -> sweeping crane pull-out (1.10x) w/ clean headroom
	# Act II (1.15 -> 2.90s): Silky slow widescreen dolly settle (1.10x -> 1.03x) w/ gentle breathing drift
	# Act III(2.90 -> 3.80s): Match-cut glide (fx -> 0.425, zoom -> 1.16x) aligning 奶蛙 onto live 3D deck 奶蛙!
	var zoom:float
	var fx:float
	var fy:float
	var tilt:float
	if t<1.15:
		var u=_ease_out_cubic(t/1.15)
		zoom=lerpf(1.54, 1.10, u)
		fx=lerpf(0.61, 0.50, u)
		fy=lerpf(0.30, 0.43, u)
		tilt=lerpf(-0.020, 0.002, u)
	elif t<2.90:
		var u=_ease_in_out((t-1.15)/1.75)
		zoom=lerpf(1.10, 1.03, u)
		fx=lerpf(0.50, 0.505, u)+sin(t*1.15)*0.0035
		fy=lerpf(0.43, 0.47, u)+cos(t*0.92)*0.0025
		tilt=lerpf(0.002, -0.003, u)
	else:
		var u=_ease_in_out((t-2.90)/0.90)
		zoom=lerpf(1.03, 1.16, u)
		fx=lerpf(0.505, 0.425, u)
		fy=lerpf(0.47, 0.43, u)
		tilt=lerpf(-0.003, 0.0, u)

	# Crisp cinema camera micro-shake during the opening thunderbolt strike (0.12s..0.56s)
	var strike1=sin(clampf((t-0.12)/0.44, 0.0, 1.0)*PI)
	var strike2=sin(clampf((t-1.72)/0.36, 0.0, 1.0)*PI)*0.60
	var thunder=maxf(strike1, strike2)
	var shake=Vector2(sin(t*67.0)*4.8, cos(t*83.0)*3.2)*strike1

	# Fill screen seamlessly (cover aspect) + apply cinema camera transform
	ui.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.05, 0.09, clampf(fade_out*1.12, 0.0, 1.0)))
	var tex_sz=KEY_ART.get_size()
	var base_scale=maxf(W/tex_sz.x, H/tex_sz.y)
	var draw_w=tex_sz.x*base_scale*zoom
	var draw_h=tex_sz.y*base_scale*zoom
	var screen_ctr=Vector2(W*0.5, H*0.5)+shake
	var img_off=Vector2(-draw_w*fx, -draw_h*fy)
	# Clamp so edges never pull away from screen bounds during pan
	img_off.x=clampf(img_off.x, W*0.5-draw_w, -W*0.5)
	img_off.y=clampf(img_off.y, H*0.5-draw_h, -H*0.5)

	ui.draw_set_transform(screen_ctr, tilt, Vector2.ONE)
	var bright=1.0+thunder*0.14
	ui.draw_texture_rect(KEY_ART, Rect2(img_off, Vector2(draw_w, draw_h)), false, Color(bright, bright, bright*(1.0+thunder*0.04), alpha))

	# --- 2. Live Atmospheric Cinema VFX (Soft Volumetric Sun Glow + ARRI Anamorphic Streak + Storm Arcs) ---
	var sun_pos=img_off+Vector2(draw_w*0.64, draw_h*0.13)
	var flare_a=alpha*(0.24+0.09*sin(t*2.4))
	_draw_soft_glow(ui, sun_pos, draw_w*0.20, Color(1.0, 0.92, 0.66, flare_a*0.55), 8)
	_draw_anamorphic_streak(ui, sun_pos, W*0.52, 4.5, Color(1.0, 0.93, 0.72, flare_a*0.48))
	_draw_anamorphic_streak(ui, sun_pos, W*0.28, 1.8, Color(0.88, 0.97, 1.0, flare_a*0.58))

	# Live crackling electric storm lightning + cloud illumination synchronized with thunder strikes
	if thunder>0.04:
		var fl=0.68+0.32*sin(t*62.0)
		var b_top=img_off+Vector2(draw_w*0.195, draw_h*0.185)
		var b_bot=img_off+Vector2(draw_w*0.258, draw_h*0.56)
		_draw_soft_glow(ui, b_top, draw_w*0.12, Color(0.68, 0.90, 1.0, thunder*alpha*fl*0.36), 6)
		_draw_bolt_2d(ui, b_top, b_bot, 1.7, 2.3+floorf(t*9.0)*0.17, thunder*alpha*fl*0.90)
		_draw_bolt_2d(ui, b_top.lerp(b_bot, 0.36), img_off+Vector2(draw_w*0.145, draw_h*0.46), 1.05, 6.4, thunder*alpha*fl*0.65)
	ui.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 26 Floating Golden Dust Motes & Soft 35mm Cinema Bokeh (2 parallax depth layers)
	for i in 26:
		var seed_f=float(i)*3.713+0.8
		var near_layer=(i%4==0)
		var spd=0.22 if near_layer else 0.11
		var u_x=fposmod(0.12+sin(seed_f*2.3)*0.5+0.5+t*spd*0.65, 1.12)-0.06
		var u_y=fposmod(0.88-fposmod(seed_f*0.37, 0.85)-t*spd, 1.08)-0.04
		var p=Vector2(u_x*W, u_y*H+sin(t*2.6+seed_f)*12.0)
		var tw=0.55+0.45*sin(t*5.4+seed_f*3.1)
		if near_layer:
			var r=lerpf(8.0, 16.0, fposmod(seed_f, 1.0))
			_draw_soft_glow(ui, p, r, Color(1.0, 0.91, 0.62, alpha*tw*0.26), 4)
		else:
			var r=lerpf(1.6, 3.2, fposmod(seed_f*1.9, 1.0))
			ui.draw_circle(p, r, Color(1.0, 0.93, 0.68, alpha*tw*0.65))

	# Subtle left-bottom gradient scrim for razor-crisp title legibility
	var ui_fade_out=1.0-smoothstep(2.75, 3.16, t)
	var vig_c=Color(0.02, 0.06, 0.11, alpha*ui_fade_out*0.65)
	var vig_0=Color(0.02, 0.06, 0.11, 0.0)
	ui.draw_polygon(PackedVector2Array([Vector2(0, H*0.44), Vector2(W*0.54, H*0.44), Vector2(W*0.54, H), Vector2(0, H)]), PackedColorArray([vig_0, vig_0, vig_0, vig_c]))

	# --- 3. 2.39:1 Cinema Widescreen Letterbox Bars (smooth open/close) ---
	var bar_open=smoothstep(0.0, 0.45, t)*(1.0-smoothstep(INTRO_DURATION-0.82, INTRO_DURATION-0.18, t))
	var bar_h=roundf(H*0.090*bar_open)
	if bar_h>1.0:
		ui.draw_rect(Rect2(0, 0, W, bar_h), Color(0.02, 0.04, 0.07, 0.94*fade_out))
		ui.draw_rect(Rect2(0, H-bar_h, W, bar_h), Color(0.02, 0.04, 0.07, 0.94*fade_out))
		ui.draw_line(Vector2(0, bar_h), Vector2(W, bar_h), Color(0.95, 0.78, 0.40, 0.36*alpha), 1.2)
		ui.draw_line(Vector2(0, H-bar_h), Vector2(W, H-bar_h), Color(0.95, 0.78, 0.40, 0.45*alpha), 1.2)

	# --- 4. AAA Minimalist Gilded Title Lockup (clears cleanly BEFORE home-screen dissolve!) ---
	var ui_a=smoothstep(0.42, 1.05, t)*ui_fade_out
	if ui_a>0.01:
		var tx=ui.left+58.0
		var ty=H-bar_h-104.0
		var slide=(1.0-_ease_out_cubic((t-0.42)/0.65))*22.0
		ui.txt(tx+2.0, ty+3.0+slide, "云 脊 邮 差", 46, Color(0.02, 0.05, 0.09, ui_a*0.88))
		ui.txt(tx, ty+slide, "云 脊 邮 差", 46, Color(1.0, 0.95, 0.82, ui_a))
		var rule_w=236.0*_ease_out_cubic((t-0.55)/0.65)
		ui.draw_line(Vector2(tx, ty+34.0+slide), Vector2(tx+rule_w, ty+34.0+slide), Color(0.98, 0.82, 0.42, ui_a*0.88), 2.0)
		ui.txt(tx+1.0, ty+54.0+slide, "W I N D P O S T   ·   雷 霆 启 程  ·  神 圣 送 信", 16, Color(0.02, 0.05, 0.09, ui_a*0.82))
		ui.txt(tx, ty+53.0+slide, "W I N D P O S T   ·   雷 霆 启 程  ·  神 圣 送 信", 16, Color(0.98, 0.84, 0.48, ui_a*0.95))

	# --- 5. Razor-Sleek Cinema Loading Bar inside Lower Letterbox ---
	var prog=clampf(t/(INTRO_DURATION-0.85), 0.0, 1.0)
	var eased=_ease_in_out(prog)
	var lb_y=H-maxf(bar_h*0.5, 28.0)
	var bx=ui.left+58.0
	var bw=minf(W*0.44, 460.0)
	var track_a=fade_in*ui_fade_out*0.92
	if track_a>0.01:
		ui.draw_rect(Rect2(bx, lb_y-2.0, bw, 4.0), Color(0.18, 0.28, 0.36, track_a*0.75))
		ui.draw_rect(Rect2(bx, lb_y-2.0, bw*eased, 4.0), Color(1.0, 0.85, 0.42, track_a))
		ui.draw_rect(Rect2(bx, lb_y-1.0, bw*eased, 2.0), Color(0.85, 0.98, 1.0, track_a*0.75))
		var tip_x=bx+bw*eased
		var dm=PackedVector2Array([Vector2(tip_x, lb_y-6.5), Vector2(tip_x+6.5, lb_y), Vector2(tip_x, lb_y+6.5), Vector2(tip_x-6.5, lb_y)])
		ui.draw_colored_polygon(dm, Color(1.0, 0.97, 0.84, track_a))
		var stage_txt="正在唤醒晴海号星盘…" if prog<0.34 else ("正在给奶蛙抛光圣光…" if prog<0.74 else "圣蛙就位 · 晴海号启航！")
		ui.txt(bx+bw+18.0, lb_y+1.0, "%d%%   ·   %s"%[roundi(eased*100.0), stage_txt], 14, Color(0.88, 0.93, 0.97, track_a*0.9))
		ui.rt(ui.right-16.0, lb_y+1.0, "轻触跳过", 13, Color(0.76, 0.82, 0.86, track_a*0.62))

	# --- 6. Warm Golden Sunburst Exposure Dissolve into Live 3D Deck ---
	if t>INTRO_DURATION-0.78:
		var bloom=sin((t-(INTRO_DURATION-0.78))/0.78*PI)
		ui.draw_rect(Rect2(0, 0, W, H), Color(1.0, 0.95, 0.78, bloom*0.42))

static func draw_home_overlay(ui, age:float, burst:float, motto_idx:int):
	var W:float=ui.W; var H:float=ui.H
	var px=W*0.693
	# 1. Subtle diagonal cathedral god-ray light shafts pouring down onto 奶蛙 from upper right
	var ray_origin=Vector2(px+W*0.14, -40.0)
	for i in 3:
		var spread=W*(0.06+float(i)*0.045)
		var shift=sin(age*0.45+float(i)*1.7)*18.0
		var c_top=Color(1.0, 0.93, 0.68, (0.085+burst*0.14)/(1.0+float(i)*0.35))
		var c_bot=Color(1.0, 0.90, 0.55, 0.0)
		var poly=PackedVector2Array([
			ray_origin+Vector2(-spread*0.25+shift, 0.0),
			ray_origin+Vector2(spread*0.25+shift, 0.0),
			Vector2(px+spread*1.45+shift, H*0.88),
			Vector2(px-spread*1.15+shift, H*0.88)
		])
		ui.draw_polygon(poly, PackedColorArray([c_top, c_top, c_bot, c_bot]))

	# 2. Crackling 2D thunderbolt burst right around 奶蛙 when tapped!
	if burst>0.03:
		var fl=0.65+0.35*sin(age*58.0)
		_draw_bolt_2d(ui, Vector2(px-135.0, 0.0), Vector2(px-45.0, H*0.26), 2.8, 2.1, burst*fl)
		_draw_bolt_2d(ui, Vector2(px+145.0, 0.0), Vector2(px+52.0, H*0.28), 2.8, 5.4, burst*fl)
		ui.draw_circle(Vector2(px, H*0.38), 160.0*(1.2-burst*0.4), Color(1.0, 0.93, 0.62, burst*0.16))

	# The wardrobe no longer has a home rail. A tap triggers a single feedback line.
	if motto_idx<0: return
	var py=minf(roundf(H*0.87), ui.bottom-68.0)
	var txt_s="「 "+MOTTOS[motto_idx%MOTTOS.size()]+" 」"
	ui.ct(px+1.0, py-16.0, txt_s, 14, Color(0.04, 0.11, 0.17, 0.85))
	ui.ct(px, py-17.0, txt_s, 14, Color(1.0, 0.90, 0.56, 0.95))
