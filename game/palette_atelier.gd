extends RefCounted
## Royal Nautical Astrolabe & Cloisonne Pigment Atelier (皇家航海调色星盘 · 珍宝矿彩匣)
## Pure visual craft layer for the wardrobe's "肤色" tab. Preserves 100% of hud.gd / controls.gd
## hitboxes, touch-drag mechanics, pigment packing, and save/network compatibility.

const ATELIER_TEX=preload("res://astro_atelier.png")

# Exact pixel coordinates measured from astro_atelier.png (1024x1051)
const CANVAS_SRC=Rect2(32, 12, 960, 513)
const RAIL_SRC  =Rect2(32, 541, 960, 154)
const POT_SRC   =Rect2(32, 733, 280, 279)
const CROWN_SRC =Rect2(348, 713, 273, 320)
const LOUPE_SRC =Rect2(704, 733, 279, 280)

# Exact normalized inner aperture fractions (x0, y0, w, h)
const CANVAS_HOLE=Rect2(0.0719, 0.1345, 0.8562, 0.7310)
const RAIL_HOLE  =Rect2(0.0698, 0.2727, 0.8604, 0.4545)
# Crown bezel center of circular aperture inside CROWN_SRC:
# hole=(53, 97, 166, 173) on 273x320 -> center=(136/273, 183.5/320) = (0.4982, 0.5734)
const CROWN_CTR=Vector2(0.4982, 0.5734)

# Poetic Chinese nautical-mineral names matching hud.gd TINT_TRAY order 1:1
const MINERAL_NAMES=[
	"琥珀金", "珊瑚绯",
	"嫩苔青", "碧海釉",
	"晴空琉", "紫晶岚",
	"樱贝粉", "珍珠乳",
]

static func canvas_frame_rect(x:float, y:float)->Rect2:
	return Rect2(x+10.0, y+182.0, 358.0, 191.0)

static func rail_frame_rect(x:float, y:float)->Rect2:
	return Rect2(x+10.0, y+380.0, 358.0, 58.0)

static func inner_rect(outer:Rect2, hole_frac:Rect2)->Rect2:
	return Rect2(
		outer.position.x+outer.size.x*hole_frac.position.x,
		outer.position.y+outer.size.y*hole_frac.position.y,
		outer.size.x*hole_frac.size.x,
		outer.size.y*hole_frac.size.y
	)

static func _quad_grad(ui:CanvasItem, box:Rect2, tl:Color, tr:Color, br:Color, bl:Color):
	ui.draw_polygon(
		PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]),
		PackedColorArray([tl, tr, br, bl])
	)

static func _draw_glossy_gem(ui:CanvasItem, ctr:Vector2, r:float, col:Color, sheen:float=1.0):
	# Deep bezel shadow recess
	ui.draw_circle(ctr+Vector2(0, 1.5), r+1.6, Color(0.03, 0.08, 0.12, 0.65))
	# Rich dark enamel rim + main mineral body
	ui.draw_circle(ctr, r, col.darkened(0.32))
	ui.draw_circle(ctr-Vector2(0.4, 0.6), r*0.89, col)
	# Internal lower-right caustic bounce light (translucent cabochon depth)
	var caustic=col.lightened(0.42)
	caustic.a=0.45*sheen
	ui.draw_circle(ctr+Vector2(r*0.20, r*0.26), r*0.48, caustic)
	var caustic2=Color(1.0, 0.98, 0.92, 0.24*sheen)
	ui.draw_circle(ctr+Vector2(r*0.22, r*0.32), r*0.26, caustic2)
	# Upper-left curved porcelain/glass specular reflection
	var hi_soft=Color(1.0, 0.99, 0.95, 0.34*sheen)
	ui.draw_circle(ctr+Vector2(-r*0.24, -r*0.28), r*0.40, hi_soft)
	var hi_crisp=Color(1.0, 1.0, 1.0, 0.78*sheen)
	ui.draw_circle(ctr+Vector2(-r*0.32, -r*0.34), r*0.18, hi_crisp)
	ui.draw_circle(ctr+Vector2(-r*0.12, -r*0.46), r*0.09, Color(1.0, 1.0, 1.0, 0.55*sheen))

static func _draw_crown_bezel(ui, ctr:Vector2, hole_r:float, glint:Color):
	# Scale CROWN_SRC so its inner hole radius (83px out of 273w) matches hole_r exactly
	var scale=hole_r/83.0
	var dw=CROWN_SRC.size.x*scale
	var dh=CROWN_SRC.size.y*scale
	var top_left=Vector2(ctr.x-dw*CROWN_CTR.x, ctr.y-dh*CROWN_CTR.y)
	ui.draw_texture_rect_region(ATELIER_TEX, Rect2(top_left+Vector2(0, 2.0), Vector2(dw, dh)), CROWN_SRC, Color(0.04, 0.09, 0.14, 0.40))
	ui.draw_texture_rect_region(ATELIER_TEX, Rect2(top_left, Vector2(dw, dh)), CROWN_SRC, glint)

static func _draw_pot_bezel(ui, ctr:Vector2, hole_r:float, glint:Color):
	# POT_SRC inner hole radius is 90px out of 280w
	var scale=hole_r/90.0
	var dw=POT_SRC.size.x*scale
	var dh=POT_SRC.size.y*scale
	var top_left=ctr-Vector2(dw*0.5, dh*0.5)
	ui.draw_texture_rect_region(ATELIER_TEX, Rect2(top_left+Vector2(0, 1.8), Vector2(dw, dh)), POT_SRC, Color(0.04, 0.09, 0.14, 0.36))
	ui.draw_texture_rect_region(ATELIER_TEX, Rect2(top_left, Vector2(dw, dh)), POT_SRC, glint)

static func _draw_loupe_reticle(ui, ctr:Vector2, hole_r:float, tint:Color, active_drag:bool):
	var s=1.14 if active_drag else 1.0
	var r=hole_r*s
	# Outer soft glow when dragging
	if active_drag:
		ui.draw_circle(ctr, r*1.75, Color(1.0, 0.90, 0.56, 0.22))
	# Drop shadow + live crystal lens showing exact pigment color inside the sighting loupe
	ui.draw_circle(ctr+Vector2(0, 2.2), r*1.12, Color(0.03, 0.08, 0.12, 0.48))
	_draw_glossy_gem(ui, ctr, r*1.04, tint, 0.95)
	# LOUPE_SRC inner hole radius is 85px out of 279w
	var scale=r/85.0
	var dw=LOUPE_SRC.size.x*scale
	var dh=LOUPE_SRC.size.y*scale
	var top_left=ctr-Vector2(dw*0.5, dh*0.5)
	ui.draw_texture_rect_region(ATELIER_TEX, Rect2(top_left+Vector2(0, 1.5), Vector2(dw, dh)), LOUPE_SRC, Color(0.04, 0.09, 0.14, 0.40))
	ui.draw_texture_rect_region(ATELIER_TEX, Rect2(top_left, Vector2(dw, dh)), LOUPE_SRC, ui._mark(ui.Mode.RAIL_GLINT, active_drag))

static func _draw_mini_frog_cameo(ui:CanvasItem, ctr:Vector2, r:float, coat:Color):
	# Deep nautical cloisonne backdrop inside locket
	ui.draw_circle(ctr, r*1.06, Color(0.06, 0.19, 0.28))
	ui.draw_circle(ctr+Vector2(0, -r*0.18), r*0.72, Color(0.14, 0.36, 0.48, 0.55))
	# Iconic pear-shaped 奶蛙 silhouette tinted with the EXACT live chosen pigment!
	var body=PackedVector2Array()
	for i in 28:
		var a=TAU*float(i)/28.0
		var ca=cos(a); var sa=sin(a)
		var rx=r*(0.62 if sa>0.0 else (0.42+0.20*(1.0+sa)))
		var ry=r*0.74
		body.append(ctr+Vector2(ca*rx, r*0.24+sa*ry))
	ui.draw_colored_polygon(body, coat)
	ui.draw_polyline(body, coat.darkened(0.42), 1.3, true)
	# Warm cream belly
	var belly=PackedVector2Array()
	for i in 20:
		var a=TAU*float(i)/20.0
		belly.append(ctr+Vector2(cos(a)*r*0.44, r*0.44+sin(a)*r*0.36))
	ui.draw_colored_polygon(belly, Color(0.99, 0.96, 0.88))
	# Signature big round green-rimmed 奶蛙 eyes + gentle smile
	for s in [-1.0, 1.0]:
		var ep=ctr+Vector2(s*r*0.24, -r*0.22)
		ui.draw_circle(ep, r*0.16, Color(0.36, 0.72, 0.34))
		ui.draw_circle(ep, r*0.10, Color(0.08, 0.14, 0.12))
		ui.draw_circle(ep+Vector2(-r*0.03, -r*0.03), r*0.038, Color.WHITE)
	var sm=PackedVector2Array()
	for i in 9:
		var u=lerpf(-1.0, 1.0, float(i)/8.0)
		sm.append(ctr+Vector2(u*r*0.24, -r*0.04+r*0.06*(1.0-u*u)))
	ui.draw_polyline(sm, Color(0.24, 0.16, 0.11), 1.5, true)
	# Curved glass cameo dome reflection
	ui.draw_circle(ctr+Vector2(-r*0.30, -r*0.34), r*0.26, Color(1.0, 0.99, 0.94, 0.28))

static func paint(ui, x:float, y:float):
	ui._dye_bounds()
	var chart:Rect2=ui._chart
	var rainbow:Rect2=ui._rainbow
	var c_frame=canvas_frame_rect(x, y)
	var r_frame=rail_frame_rect(x, y)
	var glint=ui._mark(ui.Mode.RAIL_GLINT)
	var current:int=ui.view.preview_dye if ui.view.preview_dye>=-1 else ui.book.prefs.get("pigment", -1)
	var live_hue_col=Color.from_hsv(ui._hue, 1.0, 1.0)
	var sample_col=Color.hex(((current if current>=0 else 0xffd038)<<8)+255)
	var dragging_field:bool=ui._dye_finger>=0 and not ui._dye_hue
	var dragging_hue:bool=ui._dye_finger>=0 and ui._dye_hue

	# ============================================================
	# 1. ORNATE GILDED ASTROLABE 2D PIGMENT CANVAS (LEFT TOP)
	# ============================================================
	# Soft drop shadow under carved frame
	ui.draw_rect(c_frame.grow(-5.0), Color(0.05, 0.12, 0.18, 0.36))
	# Bleed live HSV field 2.5px under the carved brass inner bevel (zero 1px seams!)
	var c_bleed=chart.grow(2.5)
	_quad_grad(ui, c_bleed, Color.WHITE, live_hue_col, live_hue_col, Color.WHITE)
	_quad_grad(ui, c_bleed, Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color.BLACK, Color.BLACK)

	# Delicate engraved golden astrolabe meridian arcs & subtle inner recess shadow inside canvas
	var c_mid=chart.get_center()
	ui.draw_arc(c_mid, chart.size.y*0.44, 0.0, TAU, 48, Color(1.0, 0.94, 0.76, 0.13), 1.0, true)
	ui.draw_arc(c_mid, chart.size.y*0.74, -0.58, 0.58, 24, Color(1.0, 0.94, 0.76, 0.12), 1.0, true)
	ui.draw_arc(c_mid, chart.size.y*0.74, PI-0.58, PI+0.58, 24, Color(1.0, 0.94, 0.76, 0.12), 1.0, true)
	ui.draw_line(Vector2(chart.position.x+8.0, c_mid.y), Vector2(chart.end.x-8.0, c_mid.y), Color(1.0, 0.95, 0.80, 0.10), 1.0)
	ui.draw_line(Vector2(c_mid.x, chart.position.y+8.0), Vector2(c_mid.x, chart.end.y-8.0), Color(1.0, 0.95, 0.80, 0.10), 1.0)
	# Subtle recessed top & left inner ledge shadow
	_quad_grad(ui, Rect2(chart.position, Vector2(chart.size.x, 9.0)), Color(0.03, 0.08, 0.12, 0.34), Color(0.03, 0.08, 0.12, 0.34), Color(0, 0, 0, 0), Color(0, 0, 0, 0))
	_quad_grad(ui, Rect2(chart.position, Vector2(9.0, chart.size.y)), Color(0.03, 0.08, 0.12, 0.28), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.03, 0.08, 0.12, 0.28))

	# Bespoke sculpted brass, seashell & turquoise cloisonne canvas frame on top
	ui.draw_texture_rect_region(ATELIER_TEX, Rect2(c_frame.position+Vector2(0, 2.5), c_frame.size), CANVAS_SRC, Color(0.04, 0.09, 0.14, 0.32))
	ui.draw_texture_rect_region(ATELIER_TEX, c_frame, CANVAS_SRC, glint)

	# Astrolabe Sighting Loupe Reticle at active (chroma, light) point
	var dot=chart.position+chart.size*Vector2(ui._chroma, 1.0-ui._light)
	# Fine hairline cross-guide connecting reticle to frame vernier scales when dragging
	if dragging_field:
		ui.draw_line(Vector2(dot.x, chart.position.y), Vector2(dot.x, chart.end.y), Color(1.0, 0.95, 0.76, 0.35), 1.1)
		ui.draw_line(Vector2(chart.position.x, dot.y), Vector2(chart.end.x, dot.y), Color(1.0, 0.95, 0.76, 0.35), 1.1)
	_draw_loupe_reticle(ui, dot, 10.5, Color.from_hsv(ui._hue, ui._chroma, ui._light), dragging_field)

	# ============================================================
	# 2. ORNATE CARVED BRASS SPECTRUM PRISM RAIL (LEFT MIDDLE)
	# ============================================================
	ui.draw_rect(r_frame.grow(-4.0), Color(0.05, 0.12, 0.18, 0.30))
	var r_bleed=rainbow.grow(2.0)
	# Smooth 24-segment spectral prism fill
	var segs=24
	var step_w=r_bleed.size.x/float(segs)
	for i in segs:
		var sx=r_bleed.position.x+float(i)*step_w
		var strip=Rect2(sx, r_bleed.position.y, step_w+0.6, r_bleed.size.y)
		var c0=Color.from_hsv(float(i)/float(segs), 1.0, 1.0)
		var c1=Color.from_hsv(float(i+1)/float(segs), 1.0, 1.0)
		_quad_grad(ui, strip, c0, c1, c1, c0)
	# Curved glass tube prism sheen & bottom refraction shade
	_quad_grad(ui, Rect2(r_bleed.position, Vector2(r_bleed.size.x, r_bleed.size.y*0.42)), Color(1.0, 0.99, 0.95, 0.36), Color(1.0, 0.99, 0.95, 0.36), Color(1, 1, 1, 0), Color(1, 1, 1, 0))
	_quad_grad(ui, Rect2(r_bleed.position.x, r_bleed.position.y+r_bleed.size.y*0.64, r_bleed.size.x, r_bleed.size.y*0.36), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.04, 0.09, 0.14, 0.28), Color(0.04, 0.09, 0.14, 0.28))

	# Bespoke carved conch-endcap brass prism frame on top
	ui.draw_texture_rect_region(ATELIER_TEX, Rect2(r_frame.position+Vector2(0, 2.0), r_frame.size), RAIL_SRC, Color(0.04, 0.09, 0.14, 0.30))
	ui.draw_texture_rect_region(ATELIER_TEX, r_frame, RAIL_SRC, glint)

	# Jeweled Hue Shuttle Knob riding along the spectrum prism
	var pos=rainbow.position+rainbow.size*Vector2(ui._hue, 0.5)
	_draw_loupe_reticle(ui, pos, 11.2, live_hue_col, dragging_hue)

	# Engraved HSV telemetry readout nestled cleanly beneath the prism rail
	var h_deg=roundi(ui._hue*360.0)%360
	var s_pct=roundi(ui._chroma*100.0)
	var v_pct=roundi(ui._light*100.0)
	var readout="色相 %03d°   ·   饱和 %d%%   ·   明度 %d%%"%[h_deg, s_pct, v_pct]
	ui.ct(c_frame.get_center().x, y+447.0, readout, 13, ui.INK_SEPIA)

	# Exact hitboxes matching controls.gd ("dye_field", "dye_hue")
	ui.hit("dye_field", chart.position.x-10.0, chart.position.y-10.0, chart.size.x+20.0, chart.size.y+20.0)
	ui.hit("dye_hue", rainbow.position.x-10.0, rainbow.position.y-14.0, rainbow.size.x+20.0, rainbow.size.y+28.0)

	# ============================================================
	# 3. ROYAL CLOISONNE 8-POT MINERAL APOTHECARY TRAY (RIGHT)
	# ============================================================
	var tray_x=x+374.0
	var tray_y=y+182.0
	var tray_w=156.0
	var tray_h=270.0
	ui._binding(ui.HIDE, tray_x, tray_y, tray_w, tray_h, 80.0, 18.0)
	# Gilded header inside the apothecary jewel case
	ui.ct(tray_x+tray_w*0.5, tray_y+18.0, "◆  矿 彩 珍 匣  ◆", 13, ui.GILT)
	ui.sl(tray_x+16.0, tray_y+30.0, tray_x+tray_w-16.0, tray_y+30.0, Color(ui.GILT, 0.42), 1.2)

	var matched_name=""
	for i in ui.TINT_TRAY.size():
		var col_i=i%2
		var row_i=int(i/2)
		var at=Vector2(tray_x+42.0+float(col_i)*72.0, tray_y+53.0+float(row_i)*57.0)
		var hex_val:int=ui.TINT_TRAY[i]
		var swatch=Color.hex((hex_val<<8)+255)
		var chosen=(current==hex_val)
		if chosen and i<MINERAL_NAMES.size():
			matched_name=MINERAL_NAMES[i]
		if chosen:
			# Warm breathing sacred aura behind the crowned selected mineral gem
			var pulse=0.88+0.12*sin(ui.age*3.6)
			ui.draw_circle(at, 24.5*pulse, Color(1.0, 0.86, 0.44, 0.24))
			_draw_glossy_gem(ui, at, 14.0, swatch, 1.1)
			_draw_crown_bezel(ui, at, 13.0, glint)
			# Crisp tiny ivory-bordered gold checkmark at lower-right rim
			var ck=at+Vector2(12.0, 10.5)
			ui.draw_circle(ck, 6.8, ui.DEEP_SEA)
			ui.draw_circle(ck, 5.4, ui.GILT)
			ui.sl(ck.x-2.6, ck.y+0.2, ck.x-0.5, ck.y+2.3, ui.DEEP_SEA, 1.7)
			ui.sl(ck.x-0.5, ck.y+2.3, ck.x+2.9, ck.y-2.0, ui.DEEP_SEA, 1.7)
		else:
			_draw_glossy_gem(ui, at, 14.2, swatch, 0.95)
			_draw_pot_bezel(ui, at, 13.3, glint)
		if i<MINERAL_NAMES.size():
			ui.ct(at.x, at.y+26.0, MINERAL_NAMES[i], 11, ui.GILT if chosen else Color(0.88, 0.92, 0.93, 0.84))
		ui.hit("pigment|"+str(i), at.x-33.0, at.y-24.0, 66.0, 56.0)

	# ============================================================
	# 4. BOTTOM-LEFT RESET & LIVE MINI-奶蛙 CAMEO LOCKET PLATE
	# ============================================================
	ui.button("original", x+10.0, y+461.0, 112.0, 54.0, "恢复原色", ui.LIGHT, ui.INK, 18)

	var lk_x=x+129.0
	var lk_y=y+460.0
	var lk_w=176.0
	var lk_h=56.0
	ui._binding(ui.HIDE, lk_x, lk_y, lk_w, lk_h, 80.0, 15.0)
	# Live tinted miniature 奶蛙 cameo sealed inside a royal crown bezel!
	var cameo_ctr=Vector2(lk_x+32.0, lk_y+32.0)
	_draw_mini_frog_cameo(ui, cameo_ctr, 14.5, sample_col)
	_draw_crown_bezel(ui, cameo_ctr, 13.6, glint)

	var hex_code=current if current>=0 else 0xffd038
	var title_tag="奶蛙原色" if current<0 else (matched_name if matched_name!="" else "定制釉彩")
	ui.txt(lk_x+61.0, lk_y+21.0, title_tag, 15, ui.GILT)
	ui.txt(lk_x+61.0, lk_y+41.0, "#%06X"%hex_code, 14, ui.IVORY)
