extends "res://controls.gd"
## WINDPOST / Royal Nautical Astrolabe & Cloisonne UI Theme
## (皇家航海星盘 · 鎏金景泰蓝与珍宝邮局)
## Drawing-only theme layer. All state, gestures, hitboxes, and action routing are inherited.

const LETTERS=preload("res://windpost_type.png")
const LETTERS_EN=preload("res://windpost_type_en.png")
const CREST_TEX=preload("res://astro_crest.png")
const RAILS_TEX=preload("res://astro_rails.png")
const DIALS_TEX=preload("res://astro_dials.png")
const FOLIO_TEX=preload("res://astro_folio.png")
const Jewels=preload("res://astro_jewels.gd")
const Atelier=preload("res://palette_atelier.gd")
const Sacred=preload("res://sacred_frog.gd")
var intro_t:=0.0
var intro_done:=false

# Warm royal nautical palette
const IVORY=Color("fff6e3")
const GILT=Color("f5d284")
const GILT_SOFT=Color("e6be6c")
const INK_WARM=Color("1a2d3a")
const INK_SEPIA=Color("4e5d66")
const DEEP_SEA=Color("0a1d2a")
const BRONZE_SHADOW=Color("221609")
const SELECTED_FACE=Color("f5d892")
const DORMANT_FACE=Color("c7c1b6")

# Exact pixel bounding boxes from our generated bespoke RGBA sheets
const CREST=Rect2(79,65,1186,630)
const CORAL_RAIL=Rect2(68,129,888,196)
const TEAL_RAIL=Rect2(68,415,888,196)
const VITAL_BAR=Rect2(68,702,889,199)
const EMERALD=Rect2(73,144,362,459)
const COMPASS=Rect2(486,231,372,370)
const RUBY=Rect2(909,144,362,459)
const PARCHMENT=Rect2(31,35,802,420)
const HIDE=Rect2(32,571,800,289)
const CRYSTAL=Rect2(36,968,792,112)

enum Mode {NATIVE,CREST_GLINT,RAIL_GLINT,SELECTED,DISABLED,CRYSTAL_GLOW,TITLE_GLOW}

func _mark(mode:int,down:bool=false,alpha:float=1.0)->Color:
	return Color(3.0/255.0,9.0/255.0,(mode+(16 if down else 0))/255.0,alpha)

func _fit(s,w,n):
	return maxi(12,mini(n,floori(n*w/maxf(text_width(s,n),1.0))))

func _ready():
	super._ready()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://astrolabe_gilt.gdshader")
	material=mat
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func jewel(key,x,y,d,tint=Color.WHITE):
	Jewels.paint(self,key,x,y,d,tint)

# --- Ornate 3-Slice Gilded Rails & 9-Slice Leather/Vellum Folios ---

func _rail(src:Rect2,x:float,y:float,w:float,h:float,down:bool=false):
	var cap=roundf(minf(h*0.92,w*0.23))
	var dx=165.0
	var dstx=[x,x+cap,x+w-cap,x+w]
	var srcx=[src.position.x,src.position.x+dx,src.end.x-dx,src.end.x]
	var mod=_mark(Mode.RAIL_GLINT,down,1.0)
	for i in 3:
		draw_texture_rect_region(
			RAILS_TEX,
			Rect2(dstx[i],y,dstx[i+1]-dstx[i],h),
			Rect2(srcx[i],src.position.y,srcx[i+1]-srcx[i],src.size.y),
			mod)

func _binding(src:Rect2,x:float,y:float,w:float,h:float,source_cut:float,margin:float,tint:Color=Color.WHITE):
	var mode=Mode.NATIVE
	if tint==SELECTED_FACE: mode=Mode.SELECTED
	elif tint==DORMANT_FACE: mode=Mode.DISABLED
	var mod=_mark(mode,false,tint.a) if mode!=Mode.NATIVE else Color(1,1,1,tint.a)
	var sx=minf(margin,w*0.45)
	var sy=minf(margin,h*0.45)
	var dstx=[x,x+sx,x+w-sx,x+w]
	var dsty=[y,y+sy,y+h-sy,y+h]
	var srcx=[src.position.x,src.position.x+source_cut,src.end.x-source_cut,src.end.x]
	var srcy=[src.position.y,src.position.y+source_cut,src.end.y-source_cut,src.end.y]
	for j in 3:
		for i in 3:
			var pos=Rect2(dstx[i],dsty[j],dstx[i+1]-dstx[i],dsty[j+1]-dsty[j])
			var region=Rect2(srcx[i],srcy[j],srcx[i+1]-srcx[i],srcy[j+1]-srcy[j])
			if src==PARCHMENT and w>420 and h>270 and i==1 and j==1:
				var dh=pos.size.x*region.size.y/region.size.x
				var count=maxi(1,roundi(pos.size.y/dh))
				var span=pos.size.y/count
				for k in count:
					var panel=Rect2(pos.position.x,pos.position.y+span*k,pos.size.x,span)
					if k%2: panel.size.y=-span
					draw_texture_rect_region(FOLIO_TEX,panel,region,mod)
			else:
				draw_texture_rect_region(FOLIO_TEX,pos,region,mod)

func _gilt_text(xx:float,yy:float,caption,n:int,c:Color=IVORY):
	ct(xx+1.0,yy+2.0,caption,n,DEEP_SEA,2,DEEP_SEA)
	ct(xx,yy+1.0,caption,n,BRONZE_SHADOW)
	ct(xx,yy,caption,n,c)

func _fire(x:float,y:float,phase:float):
	var shine=pow(maxf(0.0,cos(phase*TAU)),22.0)
	if shine<0.02: return
	for i in [10,5,2]:
		draw_circle(Vector2(x,y),i,Color(1.0,0.93,0.72,shine*0.55/i),true,-1,true)

# --- Title Screen ---

func _title(x:float,y:float):
	var mid=x+189.0
	var yy=y-44.0
	var cw=512.0
	var ch=cw*(CREST.size.y/CREST.size.x)
	draw_texture_rect_region(CREST_TEX,Rect2(mid-cw*0.5,yy,cw,ch),CREST,_mark(Mode.CREST_GLINT))
	# Warm beveled golden title lettering centered cleanly inside the teal cloisonne cartouche
	var plate=Rect2(mid-142,yy+ch*0.39,284,68)
	draw_texture_rect(LETTERS_EN if lexicon.english else LETTERS,plate,false,_mark(Mode.TITLE_GLOW))
	if not book.prefs.low:
		_fire(mid,yy+ch*0.24,age*0.26)
		_fire(mid,yy+ch*0.79,age*0.26+0.52)

func _ticket(id:String,x:float,y:float,w:float,h:float,caption:String,primary:bool):
	hit(id,x,y,w,h+4)
	var down=active(id)
	var mid=x+w*0.5
	var center=y+h*0.5+(3.0 if down else 0.0)
	var wide=w>250.0
	var width=w+(38.0 if wide else 10.0)
	var high=78.0 if wide else 62.0
	var face=CORAL_RAIL if primary else TEAL_RAIL
	_rail(face,mid-width*0.5,center-high*0.5,width,high,down)
	var n=_fit(caption,width*(0.60 if wide else 0.52),26 if wide else 21)
	_gilt_text(mid,center-1.0,caption,n,IVORY)

func home():
	var end=maxf(W*0.52,left+540)
	var shadow=Color("0b1d2bd6")
	var clear=Color("0b1d2b00")
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(end,0),Vector2(end,H),Vector2(0,H)]),PackedColorArray([shadow,clear,clear,shadow]))
	var x=left+66
	var y=Y-245
	var w=378.0
	var resume=not book.slot.is_empty()
	var shift=-14.0 if resume else 0.0
	_title(x,y+shift-8.0)
	var b=y+183+shift
	if resume:
		_ticket("resume",x,b,w,64,"单人续玩  ·  第 %d 站"%(book.run_for(false).stage+1) if book.has_run(false) else "从组队营地单人续玩",true)
		b+=80
	_ticket("solo",x,b,w,66,"独自登船",not resume)
	_ticket("lan",x,b+82,w,66,"局域网结伴",false)
	_ticket("passport",x,b+166,w*0.49,56,"航海护照",false)
	_ticket("help",x+w*0.51,b+166,w*0.49,56,"玩法",false)
	round_button("settings",right-31,top+34,29,"settings",NAVY)
	rt(right,bottom-8,"WINDPOST  ·  "+str(RELEASE_BUILD),15,GILT,2,DEEP_SEA)

# --- Buttons, Chips, Modals & Shelves ---

func _keyface(x:float,y:float,w:float,h:float,chosen:bool,muted:bool=false):
	if chosen:
		_binding(HIDE,x,y,w,h,80.0,clampf(h*0.26,9.0,16.0))
	else:
		_binding(PARCHMENT,x,y,w,h,110.0,clampf(h*0.30,10.0,22.0),DORMANT_FACE if muted else Color.WHITE)

func button(key,x,y,w,h,label,bg=PAPER,fg=INK,n=23,icon=""):
	var down=active(key) and key!=""
	if key!="": hit(key,x,y,w,h+4)
	var muted=key=="" or bg==LOCK
	var primary=bg==GOLD or bg==SUN
	var yy=y+(3.0 if down else 0.0)
	var hot=not muted and (w>=185 or primary or down or bg==GREEN or bg==AQUA or bg==TEAL or bg==NAVY)
	var pad=0.0
	if hot and w>=196 and (primary or w>246):
		_rail(CORAL_RAIL if primary else TEAL_RAIL,x-2,yy-4,w+4,h+10,down)
		pad=minf(h+6,w*0.21)
	else:
		_keyface(x,yy,w,h+3,hot,muted)
		pad=11.0
	var color=IVORY if hot else (Color("5a564f") if muted else INK_WARM)
	var space=29.0 if icon!="" and w>=132 else 0.0
	var size_=_fit(label,w-2*pad-space-5.0,n)
	var center=x+w*0.5+space*0.5
	if space>0:
		var ix=center-text_width(label,size_)*0.5-18.0
		if Jewels.PARTS.has(icon):
			jewel(icon,ix,yy+h*0.5,24.0)
		else:
			glyph(icon,ix,yy+h*0.5,12,GILT if hot else color)
	if hot:
		_gilt_text(center,yy+h*0.5,label,size_,color)
	else:
		ct(center,yy+h*0.5,label,size_,color)

func chip(k,x,y,w,h,label,on=false):
	var chosen=on or active(k)
	_keyface(x,y,w,h,chosen)
	var col=GILT if chosen else INK_WARM
	if chosen:
		_gilt_text(x+w*0.5,y+h*0.5,label,_fit(label,w-22.0,21),IVORY)
	else:
		ct(x+w*0.5,y+h*0.5,label,_fit(label,w-22.0,21),col)
	hit(k,x,y,w,h)

func _folio(x:float,y:float,w:float,h:float):
	super.rect(x-1,y+7,w+2,h+2,Color("060d14b0"),20)
	_binding(PARCHMENT,x,y,w,h,126.0,44.0)
	_binding(HIDE,x-1,y-2,w+2,86,92.0,26.0)

func modal(w,h,title,close="back"):
	draw_rect(Rect2(0,0,W,H),Color("07131db2"))
	var x=X-w*0.5
	var y=Y-h*0.5
	_folio(x,y,w,h)
	var allowed=w-143.0
	if page in ["settings","summary"]: allowed-=185.0
	if page=="passport": allowed-=265.0
	if page in ["settings","summary","passport"]:
		txt(x+44,y+45,title,_fit(title,allowed,28),IVORY,0,2,DEEP_SEA)
	else:
		_gilt_text(X,y+43,title,_fit(title,w-206.0,28),IVORY)
	if close:
		round_button(close,x+w-48,y+50,23,"close",NAVY)

func action_chip(key,x,y,w,label,primary=false,h=54):
	# A cooking action uses the verb. Its status tag uses the past participle.
	if lexicon.english and label=="收汁":label=local_text("继续收汁")
	var valid=key!=""
	var down=valid and active(key)
	var hot=valid and primary
	var yy=y+(2.0 if down else 0.0)
	if hot and w>=135:
		_rail(CORAL_RAIL,x-3,yy-4,w+6,h+7,down)
		_gilt_text(x+w*0.5,yy+h*0.5-1,label,_fit(label,w*0.57,20),IVORY)
	else:
		_keyface(x,yy,w,h,valid and not hot,not valid)
		if valid and not hot:
			_gilt_text(x+w*0.5,yy+h*0.5,label,_fit(label,w-21.0,20),IVORY)
		else:
			ct(x+w*0.5,yy+h*0.5,label,_fit(label,w-21.0,20),Color("5c574f") if not valid else INK_WARM)
	if valid: hit(key,x,y,w,h)

func shelf(width,height,title,back_key="back"):
	var x=X-width*0.5
	var y=bottom-height-7
	_binding(HIDE,x,y,width,height,92.0,36.0,Color(1,1,1,0.97))
	txt(x+28,y+33,title,22,GILT,0,2,DEEP_SEA)
	sl(x+24,y+64,x+width-24,y+64,Color(GILT,0.45),1.5)
	if back_key!="": action_chip(back_key,x+width-112,y+7,97,"收起",false,49)
	return Vector2(x,y)

func rect(x,y,w,h,c,r=12,border=0,col=INK):
	if page=="wardrobe" and c==PAPER and border==3:
		_binding(PARCHMENT,x,y,w,h,126.0,40.0)
		_binding(HIDE,x,y,w,74,90.0,24.0)
		return
	if page=="wardrobe" and border==2 and r in [14,16]:
		_binding(PARCHMENT,x,y,w,h,110.0,19.0,SELECTED_FACE if c==GOLD else Color.WHITE)
		return
	if c in [Color("18475a"),Color("194157")]:
		_binding(HIDE,x,y,w,h,92.0,32.0)
		return
	if w>100 and c in [Color("e9e4d1"),Color("d7e6d9"),Color("d9ecd6"),Color("eae8d7"),Color("e6ebdf"),Color("e4e9d9"),Color("e5eadb"),Color("e5ebd8"),Color("e9edd8"),Color("e4ead6"),Color("e6ecda"),Color("e7ebd9"),Color("f3e5c5"),Color("fce3a6")]:
		_binding(PARCHMENT,x,y,w,h,110.0,16.0,SELECTED_FACE if c==Color("fce3a6") else Color.WHITE)
		return
	if c in [GOLD,SUN] and page in ["ecology","ranks"] and w>125:
		_binding(PARCHMENT,x,y,w,h,110.0,16.0,SELECTED_FACE)
		return
	super.rect(x,y,w,h,c,r,border,col)

func stripes(x,y,w):
	if page!="passport":
		super.stripes(x,y,w)
		return
	sl(x+16,y+1,x+w-16,y+1,Color(GILT,0.78),1.6)
	draw_texture_rect_region(RAILS_TEX,Rect2(x+w*0.5-14,y-12,28,28),Rect2(68,129,165,196),Color.WHITE)

func txt(x,y,s,n=22,c=INK,align=0,outline=0,stroke=INK):
	if page=="wardrobe" and n==27 and c==NAVY: c=IVORY
	if page!="play" and c==SUN: c=GILT
	if page!="play" and c==MID: c=INK_SEPIA
	super.txt(x,y,s,n,c,align,outline,stroke)

# --- Ornate Pocket-Watch & Astrolabe HUD Controls ---

func _watch(face:Rect2,x:float,y:float,r:float,lit:bool,alpha:float):
	if lit: rim(x,y,r+1.5,GILT,2.4)
	var mod=_mark(Mode.RAIL_GLINT,lit,alpha) if face!=COMPASS else Color(1,1,1,alpha)
	if face==COMPASS:
		draw_texture_rect_region(DIALS_TEX,Rect2(x-r,y-r,r*2.0,r*2.0),face,mod)
	else:
		# Pocket-watch silhouette has crown loop above circular bezel (362x459 -> bezel centered at y=278)
		var total_w=r*2.0
		var total_h=total_w*(face.size.y/face.size.x)
		var top_y=y-total_h*(278.0/459.0)
		draw_texture_rect_region(DIALS_TEX,Rect2(x-r,top_y,total_w,total_h),face,mod)

func dispatch_face(x,y,down):
	_watch(RUBY,x,y,34.0 if down else 36.0,down,1.0)
	jewel("send",x,y+(1.0 if down else 0.0),48.0 if down else 52.0)

func _seal_face(x,y,ink,selected,down):
	_watch(RUBY if selected else EMERALD,x,y,24.0 if down else 26.0,down,0.72 if ink==MID else 1.0)
	if selected: rim(x,y,27.0,GILT,1.8)

func round_button(key,x,y,r,icon,bg=GLASS,fg=LIGHT,title=""):
	var down=active(key) or (key=="jump" and jump>=0) or (key=="grip" and grip>=0)
	var radius=r*(0.92 if page=="play" else 1.04)
	if down: radius*=0.95
	var face=RUBY if bg==GOLD or icon=="close" else EMERALD
	var opacity=1.0 if down or page!="play" else (0.97 if bg==GOLD else 0.90)
	_watch(face,x,y,radius,down,opacity)
	if Jewels.PARTS.has(icon):
		var span=1.32 if icon in ["jump","grip","team","view","glide"] else 1.18
		if icon in ["close","bag"]: span=1.10
		jewel(icon,x,y,radius*span)
	elif icon!="":
		glyph(icon,x,y,radius*0.48,fg)
	if title and book.prefs.assist:
		ct(x,y+radius+10,title,16,IVORY,3,DEEP_SEA)
	hit(key,x-r-3,y-r-3,r*2+6,r*2+6)

func draw_pad(a,sign):
	var hub=origin if joy>=0 else Vector2(a-sign*124,bottom-132)
	var engaged=joy>=0 or stick.length_squared()>=0.01
	var r=84.0 if engaged else 66.0
	var knob=hub+stick*48.0
	_watch(COMPASS,hub.x,hub.y,r,false,0.82 if engaged else 0.68)
	_watch(EMERALD,knob.x,knob.y,31.0 if engaged else 23.0,false,0.98)
	jewel("star",knob.x,knob.y,30.0 if engaged else 22.0,Color(1,0.98,0.9,0.96))

func glyph(name,x,y,s,c):
	if not Jewels.PARTS.has(name):
		super.glyph(name,x,y,s,c)
		return
	var key=name
	if name=="drop" and c!=INKS[Reserve.POISON]: key="rain"
	var tint=Color(1,1,1,c.a)
	if c==MID or c==LOCK: tint=Color(0.62,0.65,0.67,c.a*0.78)
	if name=="guard" and c==SUN: tint=Color(1.0,0.88,0.60)
	if name=="guard" and c==AQUA: tint=Color(0.68,1.0,0.96)
	if name=="close" and c==RED: tint=Color(1.0,0.32,0.24,c.a)
	jewel(key,x,y,s*2.0,tint)

func circle(x,y,r,c):
	if page=="play" and r in [27,31,32] and (c==GLASS or c==TEAL):
		_watch(EMERALD,x,y,r+2,c==TEAL,1.0 if c==TEAL else 0.92)
	elif page=="help" and r==21 and c==NAVY:
		_watch(EMERALD,x,y,23,false,1.0)
	else:
		super.circle(x,y,r,c)

# --- Winged Ruby-Heart & Gilded Sea-Crystal Stamina Reservoir ---

func _vitals(me):
	var x=left+96.0
	var y=top+20.0
	# Slice VITAL_BAR (68..957, y=702..901) into winged heart (230px), tube (537px), finial (122px)
	var h_draw=82.0
	var top_y=y-31.0
	var mod=_mark(Mode.RAIL_GLINT)
	draw_texture_rect_region(RAILS_TEX,Rect2(x-94.0,top_y,94.0,h_draw),Rect2(68,702,230,199),mod)
	draw_texture_rect_region(RAILS_TEX,Rect2(x,top_y,296.0,h_draw),Rect2(298,702,537,199),mod)
	draw_texture_rect_region(RAILS_TEX,Rect2(x+296.0,top_y,50.0,h_draw),Rect2(835,702,122,199),mod)
	reserve_strip(me,x,y,296.0,20.0)
	var j=0
	for pair in [[me.boost>0.0,"bolt",SUN],[me.shield,"guard",AQUA],[me.spring,"jump",LIGHT]]:
		if pair[0]:
			var xx=x+12.0+j*32.0
			_watch(EMERALD,xx,y+44.0,14.0,false,0.98)
			glyph(pair[1],xx,y+44.0,8.4,pair[2])
			j+=1
	loot_position=top+92.0

func reserve_strip(me,x:float,y:float,w:float,h:float):
	var scale_=w/me.base_stamina()
	var edge=x+w
	var center=y+h*0.5
	if page!="play":
		draw_rect(Rect2(x-3,y-3,w+6,h+6),Color("6e4e1e"))
		draw_rect(Rect2(x-2,y-2,w+4,h+4),GILT_SOFT)
	draw_rect(Rect2(x,y,w,h),Color("071520"))
	for i in Reserve.COUNT:
		var a=maxf(x,edge-me.blocked_by(i)*scale_)
		if edge-a>=0.65:
			var tint=INKS[i]
			draw_rect(Rect2(a,y,edge-a,h),DEEP_SEA.lerp(tint,0.48))
			var dash=a+2.0
			while dash<edge-4.0:
				var dx=minf(h*0.42,edge-2.0-dash)
				sl(dash,y+h-2.0,dash+dx,y+h-2.0-dx/0.42,tint,2.4)
				dash+=9.0
			if edge-a>=18.0:
				var mid=(a+edge)*0.5
				circle(mid,center,h*0.48,DEEP_SEA)
				glyph(MARKS[i],mid,center,h*0.4,tint)
			sl(a,y,a,y+h,DEEP_SEA,1.7)
		edge=a
		if edge<=x: break
	var fill=maxf(0.0,minf(me.stam*scale_,edge-x))
	if fill>0.01:
		var dst=Rect2(x,y,fill,h)
		if me.boost>0.0 or me.stam<18.0:
			var paint=Color("f2a03d") if me.boost>0.0 else Color("e84a33")
			draw_rect(dst,paint)
			draw_texture_rect_region(RAILS_TEX,dst,Rect2(240,165,540.0*fill/w,120),Color(1,1,1,0.35))
			draw_rect(Rect2(x,y,fill,h*0.26),Color(IVORY,0.32))
		else:
			draw_texture_rect_region(FOLIO_TEX,dst,Rect2(CRYSTAL.position,Vector2(CRYSTAL.size.x*fill/w,CRYSTAL.size.y)),_mark(Mode.CRYSTAL_GLOW))
		if fill>2.0: sl(x+fill-1,y+1,x+fill-1,y+h-1,IVORY,1.8)
	for k in range(1,10):
		var xx=x+k*w*0.1
		if xx<edge-2: sl(xx,y+h-0.5,xx,y+h-(6 if k==5 else 3),Color(IVORY,0.65),1.5)
	var warning=CLEAR
	if me.solo_footwork and not book.prefs.assist:
		if not me.field_warning.is_empty():
			warning=SUN.lerp(RED,clampf(1.0-me.field_time/3.0,0.0,1.0))
		if sim.r.voyage_live and not sim.wild.warning.is_empty():
			warning=SUN.lerp(RED,clampf(1.0-sim.wild.warning_time/1.6,0.0,1.0))
		if me.ground>=0 and sim.cracked.has(me.ground): warning=RED
	if warning!=CLEAR: draw_rect(Rect2(x-2,y-2,w+4,h+4),warning,false,2.5)
	if me.stam<20.0 and me.wall>=0:
		draw_rect(Rect2(x-4,y-4,w+8,h+8),Color(RED,0.67+0.28*sin(9.0*age)),false,3.0)

func _process(dt):
	super._process(dt)
	if not intro_done:
		if page!="home":
			intro_done=true
			intro_t=Sacred.INTRO_DURATION
		else:
			intro_t+=minf(dt,0.08)
			if intro_t>=Sacred.INTRO_DURATION:
				intro_done=true
			queue_redraw()

func _input(e):
	if not intro_done and page=="home":
		if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed) or (e is InputEventKey and e.pressed):
			intro_done=true
			intro_t=Sacred.INTRO_DURATION
			queue_redraw()
			get_viewport().set_input_as_handled()
			return
	super._input(e)

func _draw():
	super._draw()
	if not intro_done and page=="home":
		Sacred.draw_intro(self,intro_t)

func manual_pages()->Array:
	var pages=super.manual_pages()
	if pages.size()==DECK_MAIL.size()+MANUAL.size():
		pages=pages.duplicate()
		for i in DECK_MAIL.size():
			var row=pages[i].duplicate(true)
			for k in range(1,row.size()):
				if row[k][0]=="jump": row[k][0]="send"
				elif row[k][0]=="glide": row[k][0]="bird"
				elif row[k][0]=="mail" and i==1: row[k][0]="gull"
			pages[i]=row
	if helm.desktop:pages=helm.hud.manual(self,pages.duplicate(true))
	return pages

func _dye_bounds():
	var x=left+36.0
	var y=Y-266.0
	_chart=Atelier.inner_rect(Atelier.canvas_frame_rect(x,y),Atelier.CANVAS_HOLE)
	_rainbow=Atelier.inner_rect(Atelier.rail_frame_rect(x,y),Atelier.RAIL_HOLE)

func _paint_palette(x,y):
	Atelier.paint(self,x,y)
