extends "res://controls.gd"
## WINDPOST / Sunlit Coastal Airmail UI Theme (晴海邮局 · 航空邮票与航海手账风)
## Drawing-only theme layer. All state, gestures, hitboxes, and action routing are inherited.

# Palette harmonized with the warm sunlit 3D deck, turquoise sea, and yellow courier.
const VELLUM=Color("fff8eb")
const VELLUM_CARD=Color("f5ebd8")
const VELLUM_EDGE=Color("dfd0b5")
const VELLUM_MUTED=Color("ded8cb")
const HARBOR=Color("163b4e")
const HARBOR_DARK=Color("0e2838")
const HARBOR_GLASS=Color("133447b8")
const HARBOR_SHELF=Color("133345f0")
const AMBER=Color("ffb946")
const AMBER_HI=Color("ffdf88")
const AMBER_SHADE=Color("d6871f")
const SEAFOAM=Color("2ec2a8")
const SEAFOAM_HI=Color("6ee0cc")
const SEAFOAM_SHADE=Color("198878")
const CORAL=Color("e65a48")
const CORAL_HI=Color("f28272")
const BRASS=Color("e8bc6a")
const BRASS_SOFT=Color("f4d99b")
const INK_DEEP=Color("143144")
const INK_SUB=Color("536f7d")
const CREAM_TXT=Color("fffdf6")
const SHADOW_SOFT=Color("0b202e4d")
const SHADOW_DEEP=Color("0a1e2ca8")

func _fit(s,w,n):
	return maxi(12,mini(n,floori(n*w/maxf(text_width(s,n),1.))))

func _ready():
	super._ready()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

# --- Decorative Postal & Nautical Primitives ---

func _airmail_band(x:float,y:float,w:float,h:float=6.0):
	var step=26.0
	var slant=7.0
	var i=0
	var cx=x
	while cx<x+w:
		var seg=minf(15.0,x+w-cx)
		var col=CORAL if i%2==0 else SEAFOAM
		var x0=cx
		var x1=minf(x+w,cx+seg)
		var x2=minf(x+w,cx+seg+slant)
		var x3=minf(x+w,cx+slant)
		poly([x0,y+h,x3,y,x2,y,x1,y+h],col)
		cx+=step
		i+=1

func _stamp_perfs(x:float,y:float,w:float,h:float,r:float,bg:Color):
	# Crisp postage-stamp scalloped perforations along left and right edges.
	var step=r*3.1
	var count=maxi(2,int((h-r*3.0)/step))
	var start_y=y+(h-(count-1)*step)*0.5
	for i in count:
		var py=start_y+i*step
		circle(x,py,r,bg)
		circle(x+w,py,r,bg)

func _tactile_box(x:float,y:float,w:float,h:float,fill:Color,hi:Color,shade:Color,border:Color,r:float=14.0,down:bool=false):
	var shift=3.0 if down else 0.0
	var drop=1.5 if down else 4.5
	# Grounded soft shadow
	super.rect(x,y+drop,w,h,Color("0b202e55"),r)
	# Bottom bevel lip
	super.rect(x,y+shift+2.0,w,h,shade,r)
	# Main face
	super.rect(x,y+shift,w,h,fill,r,2,border)
	# Top sunlit sheen strip
	if w>24 and h>16:
		var pad=minf(r*0.65,10.0)
		sl(x+pad,y+shift+3.2,x+w-pad,y+shift+3.2,hi,2.2)

func _wax_seal(x:float,y:float,r:float,fill:Color,ring:Color,down:bool=false):
	var rr=r*(0.94 if down else 1.0)
	circle(x,y+(1.5 if down else 3.5),rr,Color("091d2b52"))
	circle(x,y,rr,fill)
	rim(x,y,rr-1.0,ring,2.2)
	rim(x,y,rr-5.0,Color(ring,0.35),1.1)

# --- Title Screen ---

func _title_plaque(x:float,y:float):
	# A jaunty, sunlit postage-stamp emblem for WINDPOST / 云脊邮差.
	draw_set_transform(Vector2(x-6,y+6),-0.032)
	var pw=394.0
	var ph=148.0
	# Soft warm shadow behind stamp card
	super.rect(4,10,pw,ph,Color("0b21305c"),18)
	# Outer cream postal card
	super.rect(0,0,pw,ph,VELLUM,18,2.5,HARBOR)
	# Subtle airmail trim along top & bottom inside
	_airmail_band(16,8,pw-32,6)
	_airmail_band(16,ph-14,pw-32,6)
	# Inner stitched hairline
	super.rect(11,18,pw-22,ph-36,Color.TRANSPARENT,10,1.2,Color("d8c5a3"))
	# Main title typography — warm embossed maritime navy (sized to sit cleanly left of postmark)
	var title="云脊邮差"
	txt(24,62,title,64,Color("d8c4a4"),0)
	txt(22,59,title,64,HARBOR,0,2,HARBOR)
	# Coral airmail ribbon badge
	super.rect(22,98,248,30,CORAL,8,1.5,HARBOR)
	ct(146,113,"WINDPOST  ·  晴海号",15,CREAM_TXT)
	# Mini circular postmark stamp on right of plaque (drawn in local space without resetting transform)
	var sx=332.0
	var sy=75.0
	circle(sx,sy,36,Color("fff2d8"))
	rim(sx,sy,36,Color(CORAL,0.78),2.2)
	rim(sx,sy,30,Color(CORAL,0.45),1.2)
	# Wavy cancellation lines to the left of the seal
	for k in 3:
		sl(sx-45,sy-8+k*8,sx-34,sy-8+k*8,Color(CORAL,0.48),1.6)
	# Crisp golden mini-envelope inside the postmark
	super.rect(sx-15,sy-13,30,20,AMBER,3,1.8,HARBOR)
	sl(sx-14,sy-12,sx,sy-2,HARBOR,1.8)
	sl(sx+14,sy-12,sx,sy-2,HARBOR,1.8)
	circle(sx,sy-1,3.2,CORAL)
	ct(sx,sy+18,"AIRMAIL",9,CORAL)
	draw_set_transform(Vector2.ZERO)

func home():
	# Gentle maritime gradient on the left so the menu breathes while the sunlit ship & frog shine.
	var end=maxf(W*0.50,left+520)
	var shadow=Color("0e2738c4")
	var mid_c=Color("0e273848")
	var clear=Color("0e273800")
	draw_polygon(
		PackedVector2Array([Vector2.ZERO,Vector2(end*0.62,0),Vector2(end*0.62,H),Vector2(0,H)]),
		PackedColorArray([shadow,mid_c,mid_c,shadow]))
	draw_polygon(
		PackedVector2Array([Vector2(end*0.62,0),Vector2(end,0),Vector2(end,H),Vector2(end*0.62,H)]),
		PackedColorArray([mid_c,clear,clear,mid_c]))

	var x=left+66
	var y=Y-245
	var w=378.0
	var resume=not book.slot.is_empty()
	var shift=-14.0 if resume else 0.0

	_title_plaque(x,y+shift-6.0)

	var b=y+183+shift
	if resume:
		var rlabel="单人续玩  ·  第 %d 站"%(book.run_for(false).stage+1) if book.has_run(false) else "从组队营地单人续玩"
		button("resume",x,b,w,64,rlabel,GOLD,INK,24,"go")
		b+=80
	button("solo",x,b,w,66,"独自登船",GOLD if not resume else PAPER,INK,25,"mount")
	button("lan",x,b+82,w,66,"局域网结伴",AQUA,INK,25,"team")
	button("passport",x,b+166,w*0.49,56,"航海护照",PAPER,INK,20,"stamp")
	button("help",x+w*0.51,b+166,w*0.49,56,"玩法",PAPER,INK,20,"book")

	round_button("settings",right-31,top+34,29,"settings",NAVY)

	rt(right,bottom-8,"WINDPOST  1.2.1",14,Color(CREAM_TXT,0.92),3,HARBOR_DARK)

# --- Buttons, Chips & Modals ---

func button(key,x,y,w,h,label,bg=PAPER,fg=INK,n=23,icon=""):
	var down=active(key) and key!=""
	if key!="": hit(key,x,y,w,h+4)
	var muted=key=="" or bg==LOCK
	var r=minf(17.0,h*0.38)
	var fill=VELLUM
	var hi=Color(1,1,1,0.75)
	var shade=VELLUM_EDGE
	var border=HARBOR
	var text_col=INK_DEEP
	var icon_col=HARBOR

	if muted:
		fill=VELLUM_MUTED
		hi=Color(1,1,1,0.25)
		shade=Color("c5bfb2")
		border=Color("9ba6ad")
		text_col=Color("6e7b82")
		icon_col=text_col
	elif bg==GOLD or bg==SUN:
		fill=AMBER_HI if down else AMBER
		hi=Color(1,0.96,0.82,0.75)
		shade=AMBER_SHADE
		border=HARBOR
		text_col=INK_DEEP
		icon_col=INK_DEEP
	elif bg==AQUA or bg==GREEN:
		fill=SEAFOAM_HI if down else SEAFOAM
		hi=Color(0.85,1,0.96,0.58)
		shade=SEAFOAM_SHADE
		border=HARBOR
		text_col=INK_DEEP
		icon_col=INK_DEEP
	elif bg==TEAL or bg==NAVY:
		fill=Color("22536b") if down else HARBOR
		hi=Color(0.75,0.92,0.98,0.32)
		shade=HARBOR_DARK
		border=Color("2a5f78")
		text_col=CREAM_TXT
		icon_col=BRASS_SOFT
	elif bg==RED:
		fill=CORAL_HI if down else CORAL
		hi=Color(1,0.88,0.85,0.5)
		shade=Color("b83f30")
		border=HARBOR
		text_col=CREAM_TXT
		icon_col=CREAM_TXT
	else:
		# PAPER / LIGHT warm postal cardstock
		fill=Color("fff3d9") if down else VELLUM
		hi=Color(1,1,1,0.85)
		shade=VELLUM_EDGE
		border=Color("b9a789") if h<52 else HARBOR
		text_col=INK_DEEP
		icon_col=CORAL if icon in ["stamp","mail"] else HARBOR

	_tactile_box(x,y,w,h,fill,hi,shade,border,r,down)
	var shift=3.0 if down else 0.0
	var has_icon=icon!="" and w>=116
	var pad=18.0
	var icon_space=26.0 if has_icon else 0.0
	var sz=_fit(label,w-pad*2-icon_space,n)
	var cx=x+w*0.5+(12.0 if has_icon else 0.0)
	var cy=y+h*0.5+shift
	if has_icon:
		var tw=text_width(label,sz)
		var ix=maxf(x+24.0,cx-tw*0.5-18.0)
		glyph(icon,ix,cy,minf(13.0,h*0.24),icon_col)
	ct(cx,cy,label,sz,text_col)

func chip(k,x,y,w,h,label,on=false):
	var down=active(k)
	var chosen=on or down
	var fill=AMBER if chosen else VELLUM_CARD
	var hi=Color(1,0.95,0.80,0.7) if chosen else Color(1,1,1,0.65)
	var shade=AMBER_SHADE if chosen else Color("dfd2bc")
	var border=HARBOR if chosen else Color("cbbba0")
	_tactile_box(x,y,w,h,fill,hi,shade,border,13.0,down)
	var shift=2.0 if down else 0.0
	ct(x+w*0.5,y+h*0.5+shift,label,_fit(label,w-20.0,20),INK_DEEP if chosen else Color("34505e"))
	hit(k,x,y,w,h)

func modal(w,h,title,close="back"):
	# Soft maritime backdrop
	draw_rect(Rect2(0,0,W,H),Color("0b202ea8"))
	var x=X-w*0.5
	var y=Y-h*0.5
	# Drop shadow
	super.rect(x+2,y+10,w,h,Color("07172266"),22)
	# Warm cream journal folio body
	super.rect(x,y,w,h,VELLUM,22,2.5,HARBOR)
	# Deep maritime navy header bar
	var hh=82.0
	super.rect(x,y,w,hh,HARBOR,22)
	# Square off bottom of header so it meets the airmail band cleanly
	draw_rect(Rect2(x+2,y+hh-20,w-4,20),HARBOR)
	# Signature red-and-teal airmail stripe band under header
	_airmail_band(x+2,y+hh,w-4,6.0)
	# Subtle stitched inner frame on the paper body
	super.rect(x+12,y+hh+14,w-24,h-hh-26,Color.TRANSPARENT,14,1.2,Color("e4d6bd"))

	# Title placement (keep room for header action buttons on settings/summary/passport)
	var allowed=w-145.0
	if page in ["settings","summary"]: allowed-=185.0
	if page=="passport": allowed-=265.0
	if page in ["settings","summary","passport"]:
		txt(x+32,y+44,title,_fit(title,allowed,26),CREAM_TXT)
	else:
		ct(X,y+44,title,_fit(title,w-190.0,26),CREAM_TXT)
	if close!="":
		round_button(close,x+w-48,y+50,23,"close",CORAL,CREAM_TXT)

func shelf(width,height,title,back_key="back"):
	var x=X-width*0.5
	var y=bottom-height-7
	# Grounded harbor-navy shelf tray with warm brass accent trim
	super.rect(x,y+5,width,height,Color("07182470"),22)
	super.rect(x,y,width,height,HARBOR_SHELF,22,2,Color("2e5f77"))
	# Warm brass highlight line at the very top
	sl(x+24,y+2.5,x+width-24,y+2.5,Color(BRASS,0.85),2.5)
	txt(x+26,y+33,title,22,BRASS_SOFT)
	sl(x+22,y+63,x+width-22,y+63,Color(BRASS,0.28),1.4)
	if back_key!="": action_chip(back_key,x+width-112,y+7,97,"收起",false,49)
	return Vector2(x,y)

func action_chip(key,x,y,w,label,primary=false,h=54):
	var valid=key!=""
	var down=valid and active(key)
	var r=15.0
	var fill=AMBER if (valid and primary) else (Color("245066") if valid else Color("1c3d4f"))
	if down: fill=AMBER_HI if primary else SEAFOAM
	var hi=Color(1,0.95,0.8,0.65) if (valid and primary) else Color(0.8,0.95,1,0.22)
	var shade=AMBER_SHADE if (valid and primary) else HARBOR_DARK
	var border=HARBOR if (valid and primary) else Color("43768f" if valid else "294d60")
	var fg=INK_DEEP if (down or (valid and primary)) else (CREAM_TXT if valid else Color("8aa8b5"))
	_tactile_box(x,y,w,h,fill,hi,shade,border,r,down)
	var shift=2.0 if down else 0.0
	ct(x+w*0.5,y+h*0.5+shift,label,_fit(label,w-18.0,19),fg)
	if valid: hit(key,x,y,w,h)

# --- Refined Surface Styling for Sub-Panels & Cards ---

func rect(x,y,w,h,c,r=12,border=0,col=INK):
	# Wardrobe main card -> warm cream folio with maritime navy header & airmail band
	if page=="wardrobe" and c==PAPER and border==3:
		super.rect(x+2,y+8,w,h,Color("07172260"),22)
		super.rect(x,y,w,h,VELLUM,22,2.5,HARBOR)
		super.rect(x,y,w,68,HARBOR,22)
		draw_rect(Rect2(x+2,y+48,w-4,20),HARBOR)
		_airmail_band(x+2,y+68,w-4,5.5)
		return
	# Wardrobe item tiles
	if page=="wardrobe" and border==2 and r in [14,16]:
		var chosen=(c==GOLD)
		_tactile_box(x,y,w,h,Color("ffe7ab") if chosen else VELLUM_CARD,Color(1,1,1,0.65),Color("e5a93b") if chosen else VELLUM_EDGE,HARBOR if chosen else VELLUM_EDGE,r,false)
		return
	# Dark info banners (Passport left card, About banner) -> maritime navy card with brass border
	if c in [Color("18475a"),Color("194157")]:
		super.rect(x,y+3,w,h,Color("091d2b40"),18)
		super.rect(x,y,w,h,HARBOR,18,2,BRASS)
		super.rect(x+8,y+8,w-16,h-16,Color.TRANSPARENT,12,1,Color(BRASS,0.32))
		return
	# List cards & badge rows -> warm cream cards with crisp subtle border
	if w>100 and c in [Color("e9e4d1"),Color("d7e6d9"),Color("d9ecd6"),Color("eae8d7"),Color("e6ebdf"),Color("e4e9d9"),Color("e5eadb"),Color("e5ebd8"),Color("e9edd8"),Color("e4ead6"),Color("e6ecda"),Color("e7ebd9"),Color("f3e5c5"),Color("fce3a6")]:
		var earned=(c==Color("fce3a6"))
		var fill=Color("fff0c2") if earned else VELLUM_CARD
		var bcol=BRASS if earned else VELLUM_EDGE
		super.rect(x,y,w,h,fill,r,1.5,bcol)
		return
	if c in [GOLD,SUN] and page in ["ecology","ranks"] and w>125:
		super.rect(x,y,w,h,Color("ffe7ab"),r,2,HARBOR)
		return
	super.rect(x,y,w,h,c,r,border,col)

func stripes(x,y,w):
	_airmail_band(x,y,w,6.0)

func txt(x,y,s,n=22,c=INK,align=0,outline=0,stroke=INK):
	if page=="wardrobe" and n==27 and c==NAVY: c=CREAM_TXT
	if page!="play" and c==MID: c=INK_SUB
	super.txt(x,y,s,n,c,align,outline,stroke)

func _seal_face(x,y,ink,selected,down):
	var fill=Color("fff4d6") if selected else VELLUM
	_wax_seal(x,y,23.0,fill,ink,down)
	if selected: rim(x,y,26.0,AMBER,2.0)

# --- In-Game HUD: Airy Nautical Brass & Warm Coastal Controls ---

func round_button(key,x,y,r,icon,bg=GLASS,fg=LIGHT,title=""):
	var down=active(key) or (key=="jump" and jump>=0) or (key=="grip" and grip>=0)
	if page=="play":
		var rr=r*(0.88 if down else 0.84)
		var fill=HARBOR_GLASS
		var rim_col=Color(VELLUM,0.82)
		var icon_col=CREAM_TXT
		if bg==GOLD:
			fill=AMBER_HI if down else Color(AMBER,0.95)
			rim_col=VELLUM
			icon_col=INK_DEEP
		elif bg==TEAL:
			fill=SEAFOAM_HI if down else Color(SEAFOAM,0.88)
			rim_col=VELLUM
			icon_col=INK_DEEP
		elif bg==CORAL or bg==RED:
			fill=CORAL_HI if down else Color(CORAL,0.94)
			rim_col=VELLUM
			icon_col=CREAM_TXT
		elif down:
			fill=Color(SEAFOAM,0.92)
			rim_col=VELLUM
			icon_col=INK_DEEP
		# Soft shadow + crisp disc + double nautical rim
		circle(x,y+(1.5 if down else 3.5),rr,Color("081a2758"))
		circle(x,y,rr,fill)
		rim(x,y,rr,rim_col,2.2)
		rim(x,y,rr-4.5,Color(rim_col,0.28),1.0)
		if icon!="":
			glyph(icon,x,y,r*(0.46 if r>=52 else 0.48),icon_col)
		if title and book.prefs.assist:
			ct(x,y+rr+11,title,16,CREAM_TXT,3,HARBOR_DARK)
	else:
		var rr=r*(0.94 if down else 1.0)
		var fill=SEAFOAM if down else (CORAL if icon=="close" else HARBOR)
		var rim_col=VELLUM if icon=="close" else BRASS_SOFT
		_wax_seal(x,y,rr,fill,rim_col,down)
		if icon!="":
			glyph(icon,x,y,rr*0.44,CREAM_TXT)
	hit(key,x-r-3,y-r-3,r*2+6,r*2+6)

func dispatch_face(x,y,down):
	var rr=33.0 if down else 36.0
	var fill=AMBER_SHADE if down else AMBER
	_wax_seal(x,y,rr,fill,VELLUM,down)
	# Upward throw chevron + mini parcel silhouette
	sl(x-13,y-2,x,y-15,INK_DEEP,3.8)
	sl(x,y-15,x+13,y-2,INK_DEEP,3.8)
	super.rect(x-11,y+1,22,15,VELLUM,3,1.8,INK_DEEP)
	sl(x,y+1,x,y+16,CORAL,2.6)
	sl(x-11,y+8,x+11,y+8,CORAL,2.0)

func draw_pad(a,sign):
	# Minimalist sunlit compass-ring joystick — ultra clean and airy.
	var hub=origin if joy>=0 else Vector2(a-sign*124,bottom-132)
	var engaged=joy>=0 or stick.length_squared()>=0.01
	var r=82.0 if engaged else 62.0
	var knob=hub+stick*48.0
	# Subtle translucent compass face
	circle(hub.x,hub.y,r,Color(HARBOR_DARK,0.34 if engaged else 0.22))
	rim(hub.x,hub.y,r,Color(VELLUM,0.78 if engaged else 0.56),2.4)
	rim(hub.x,hub.y,r-7.0,Color(BRASS_SOFT,0.34 if engaged else 0.20),1.1)
	# Cardinal compass ticks (N/E/S/W)
	for i in 4:
		var d=Vector2.UP.rotated(i*PI*0.5)
		var inner=r-11.0 if i==0 else r-8.0
		draw_line(hub+d*inner,hub+d*(r-1.0),BRASS_SOFT if i==0 else Color(VELLUM,0.72),2.6 if i==0 else 1.8,true)
	# Tactile cream thumb knob
	var kr=30.0 if engaged else 23.0
	circle(knob.x,knob.y+3.0,kr,Color("081a2752"))
	circle(knob.x,knob.y,kr,Color(VELLUM,0.92 if engaged else 0.78))
	rim(knob.x,knob.y,kr,HARBOR,2.2)
	circle(knob.x,knob.y,kr*0.32,AMBER if engaged else HARBOR)

# --- Stamina & Status Reserve Bar (Warm Nautical Brass Capsule) ---

func _vitals(me):
	var x=left+50.0
	var y=top+15.0
	var bar_w=296.0
	var bar_h=20.0
	# Outer warm cream-and-brass capsule frame
	super.rect(x-4,y-4,bar_w+8,bar_h+8,Color("0a1f2d55"),14)
	super.rect(x-3,y-5,bar_w+6,bar_h+10,HARBOR,14,2.2,VELLUM)
	reserve_strip(me,x,y,bar_w,bar_h)
	# Left circular postal-heart crest (clean, warm, zero gothic clutter)
	var hx=x-14.0
	var hy=y+bar_h*0.5
	var low_stam=me.stam<20.0 and me.boost<=0.0
	_wax_seal(hx,hy,21.0,CORAL if not low_stam else Color("ff4c36"),VELLUM,false)
	glyph("heart",hx,hy+1.0,10.5,CREAM_TXT)
	# Active buff pills below stamina bar
	var j=0
	for pair in [[me.boost>0.,"bolt",AMBER],[me.shield,"guard",SEAFOAM],[me.spring,"jump",CREAM_TXT]]:
		if pair[0]:
			var xx=x+14.0+j*32.0
			_wax_seal(xx,y+44.0,13.0,HARBOR,BRASS_SOFT,false)
			glyph(pair[1],xx,y+44.0,8.2,pair[2])
			j+=1
	loot_position=top+86.0

func reserve_strip(me,x:float,y:float,w:float,h:float):
	var scale_=w/me.base_stamina()
	var edge=x+w
	var center=y+h*0.5
	if page!="play":
		super.rect(x-3,y-3,w+6,h+6,HARBOR,8,1.6,BRASS_SOFT)
	super.rect(x,y,w,h,HARBOR_DARK,7)
	# Blocked/negative reserve segments on the right
	for i in Reserve.COUNT:
		var a=maxf(x,edge-me.blocked_by(i)*scale_)
		if edge-a>=0.65:
			var tint=INKS[i]
			super.rect(a,y,edge-a,h,HARBOR_DARK.lerp(tint,0.52),3.0)
			var dash=a+2.0
			while dash<edge-4.0:
				var dx=minf(h*0.42,edge-2.0-dash)
				sl(dash,y+h-2.0,dash+dx,y+h-2.0-dx/0.42,tint,2.3)
				dash+=9.0
			if edge-a>=18.0:
				var mid=(a+edge)*0.5
				circle(mid,center,h*0.46,HARBOR_DARK)
				glyph(MARKS[i],mid,center,h*0.38,tint)
			sl(a,y,a,y+h,HARBOR_DARK,1.7)
		edge=a
		if edge<=x: break
	# Active stamina fill
	var fill=maxf(0.0,minf(me.stam*scale_,edge-x))
	if fill>0.01:
		var bar_col=AMBER if me.boost>0.0 else (CORAL if me.stam<18.0 else SEAFOAM)
		var bar_hi=AMBER_HI if me.boost>0.0 else (CORAL_HI if me.stam<18.0 else SEAFOAM_HI)
		super.rect(x,y,fill,h,bar_col,minf(6.0,fill*0.5))
		if fill>8.0:
			sl(x+4.0,y+3.5,x+fill-4.0,y+3.5,Color(bar_hi,0.65),2.4)
		if fill>3.0:
			sl(x+fill-1.0,y+2.0,x+fill-1.0,y+h-2.0,Color(CREAM_TXT,0.85),1.6)
	# Subtle 10% gauge ticks
	for k in range(1,10):
		var xx=x+k*w*0.1
		if xx<edge-2.0:
			sl(xx,y+h-1.0,xx,y+h-(6.0 if k==5 else 3.5),Color(VELLUM,0.45),1.3)
	# Footwork / environmental warnings
	var warning=CLEAR
	if me.solo_footwork and not book.prefs.assist:
		if not me.field_warning.is_empty():
			warning=AMBER.lerp(CORAL,clampf(1.0-me.field_time/3.0,0.0,1.0))
		if sim.r.voyage_live and not sim.wild.warning.is_empty():
			warning=AMBER.lerp(CORAL,clampf(1.0-sim.wild.warning_time/1.6,0.0,1.0))
		if me.ground>=0 and sim.cracked.has(me.ground): warning=CORAL
	if warning!=CLEAR:
		super.rect(x-4,y-4,w+8,h+8,CLEAR,10,2.6,warning)
	if me.stam<20.0 and me.wall>=0:
		super.rect(x-6,y-6,w+12,h+12,CLEAR,12,3.0,Color(CORAL,0.62+0.32*sin(9.0*age)))

func manual_pages()->Array:
	# Preserve the exact manual pages behavior from the main project.
	return super.manual_pages()
