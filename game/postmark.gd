extends "res://controls.gd"
## WINDPOST / Nacre. Drawing only. All state, gestures and action routing are inherited.
const LETTERS=preload("res://windpost_type.png")
const METAL=preload("res://ormolu.png")
const BINDING=preload("res://morocco.png")
const CREAM=Color("d9e8f0")
const PEARL=Color("ddecf5")
const SILK=Color("acd9f0")
const STEEL=Color("43688d")
const BURN=Color("102837")
const DEPTH=Color("071a2b")
const SELECTED_FACE=Color("89bfe0")
const DORMANT_FACE=Color("c3beb6")
# Transparent gutters stay outside the UV windows. The first set is 1024x1536,
# the second 1254x1254. All coordinates below are in source texels.
const CROWN=Rect2(0,3,1024,500)
const GARNET=Rect2(2,512,1020,170)
const SAPPHIRE=Rect2(2,700,1020,170)
const EMERALD=Rect2(3,1156,338,338)
const COMPASS=Rect2(343,1156,337,338)
const RUBY=Rect2(682,1156,339,338)
const HIDE=Rect2(9,633,1236,365)
const PARCHMENT=Rect2(9,40,1236,547)
const ICE=Rect2(12,1052,1230,151)

func _fit(s,w,n):
	return maxi(12,mini(n,floori(n*w/maxf(text_width(s,n),1.))))

# The marker is consumed in vertex(), before multiplying the sampled artwork.
# Keep alpha separate for translucent controls and disable the press tint on text.
enum Finish {NATIVE,CREST,TITLE,SKY,BLUE,HEART,WATCH,AZURE,PAPER_GRAIN,LEATHER,CRYSTAL,RELIEF,DIAL,SELECTED,DISABLED}
func _finish(kind,down=false,alpha=1.):
	return Color(2./255.,7./255.,(kind+(16 if down else 0))/255.,alpha)

func _mount(src,x,y,w,h,kind,down=false,alpha=1.):
	draw_texture_rect_region(METAL,Rect2(x,y,w,h),src,_finish(kind,down,alpha))

# Keep the cabochons circular, even on the shorter subsidiary keys.
func _rail(src,x,y,w,h,down=false):
	var kind=Finish.SKY if src==GARNET else Finish.BLUE
	var cap=roundf(minf(h*.99,w*.224))
	var dx=162.
	var rects=[x,x+cap,x+w-cap,x+w]
	var cut=[src.position.x,src.position.x+dx,src.end.x-dx,src.end.x]
	for i in 3:
		_mount(Rect2(cut[i],src.position.y,cut[i+1]-cut[i],src.size.y),rects[i],y,rects[i+1]-rects[i],h,kind,down)

# Each side of the silver border retains independent inner and outer margins.
func _binding(src,x,y,w,h,source_cut,margin,tint=Color.WHITE):
	var kind=Finish.LEATHER if src==HIDE else Finish.PAPER_GRAIN
	if tint==SELECTED_FACE:kind=Finish.SELECTED
	if tint==DORMANT_FACE:kind=Finish.DISABLED
	var ink=_finish(kind,false,tint.a)
	var sx=minf(margin,w*.46)
	var sy=minf(margin,h*.46)
	var dstx=[x,x+sx,x+w-sx,x+w]
	var dsty=[y,y+sy,y+h-sy,y+h]
	var srcx=[src.position.x,src.position.x+source_cut,src.end.x-source_cut,src.end.x]
	var srcy=[src.position.y,src.position.y+source_cut,src.end.y-source_cut,src.end.y]
	for j in 3:
		for i in 3:
			var pos=Rect2(dstx[i],dsty[j],dstx[i+1]-dstx[i],dsty[j+1]-dsty[j])
			var region=Rect2(srcx[i],srcy[j],srcx[i+1]-srcx[i],srcy[j+1]-srcy[j])
			if src==PARCHMENT and w>420 and h>270 and i==1 and j==1:
				# Mirror-repeat neutral paper to preserve its grain across long pages.
				var dh=pos.size.x*region.size.y/region.size.x
				var span=pos.size.y/maxi(1,roundi(pos.size.y/dh))
				for k in maxi(1,roundi(pos.size.y/dh)):
					var panel=Rect2(pos.position.x,pos.position.y+span*k,pos.size.x,span)
					if k%2:panel.size.y=-span
					draw_texture_rect_region(BINDING,panel,region,ink)
			else:draw_texture_rect_region(BINDING,pos,region,ink)

func _intaglio(x,y,caption,n):
	ct(x,y+1.,caption,n,Color(PEARL,.68))
	ct(x,y,caption,n,Color("0a2d46"),1,Color("0a2d46"))

func _foil(xx,yy,caption,n,c=PEARL):
	ct(xx+1,yy+2,caption,n,DEPTH,2,DEPTH)
	ct(xx,yy+1,caption,n,STEEL)
	ct(xx,yy,caption,n,c)

func _title(x,y):
	var mid=x+189
	var yy=y-42
	_mount(CROWN,mid-252,yy,504,230,Finish.CREST)
	draw_texture_rect(LETTERS,Rect2(mid-146,yy+87,292,69),false,_finish(Finish.TITLE))
	if not book.prefs.low:
		# A short soft glint follows the light caught in two facets.
		_fire(mid-3,yy+54,age*.26)
		_fire(mid+4,yy+195,age*.26+.54)

func _fire(x,y,phase):
	var shine=pow(maxf(0.,cos(phase*TAU)),23.)
	if shine<.018:return
	for i in [9,5,2]:
		draw_circle(Vector2(x,y),i,Color(.82,.915,.948,shine*.45/i),true,-1,true)

func _ticket(id,x,y,w,h,caption,primary):
	hit(id,x,y,w,h+4)
	var down=active(id)
	var mid=x+w*.5
	var center=y+h*.5+(3 if down else 0)
	var wide=w>250.
	var width=w+(40 if wide else 9)
	var high=78. if wide else 62.
	var face=GARNET if primary else SAPPHIRE
	_rail(face,mid-width*.5,center-high*.5,width,high,down)
	var n=_fit(caption,width*(.61 if wide else .53),27 if wide else 22)
	if primary:_intaglio(mid,center-1,caption,n)
	else:_foil(mid,center-1,caption,n,PEARL)

func home():
	var end=maxf(W*.52,left+540)
	var shadow=Color("0c2134df")
	var clear=Color("0c213400")
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(end,0),Vector2(end,H),Vector2(0,H)]),PackedColorArray([shadow,clear,clear,shadow]))
	var x=left+66
	var y=Y-245
	var w=378.
	var resume=not book.slot.is_empty()
	var shift=-14. if resume else 0.
	_title(x,y+shift-8.)
	var b=y+183+shift
	if resume:
		_ticket("resume",x,b,w,64,"单人续玩  ·  第 %d 站"%(book.run_for(false).stage+1) if book.has_run(false) else "从组队营地单人续玩",true)
		b+=80
	_ticket("solo",x,b,w,66,"独自登船",not resume)
	_ticket("lan",x,b+82,w,66,"局域网结伴",false)
	_ticket("passport",x,b+166,w*.49,56,"航海护照",false)
	_ticket("help",x+w*.51,b+166,w*.49,56,"玩法",false)
	round_button("settings",right-31,top+34,29,"settings",NAVY)
	rt(right,bottom-8,"WINDPOST   1.2.1",15,CREAM,2,DEPTH)

# Wide controls have enamel insets. Compact options use leather and vellum.
func _keyface(x,y,w,h,chosen,muted=false):
	if chosen:
		_binding(HIDE,x,y,w,h,93,clampf(h*.25,9,16))
	else:
		_binding(PARCHMENT,x,y,w,h,183,clampf(h*.33,10,24),DORMANT_FACE if muted else Color.WHITE)

func button(key,x,y,w,h,label,bg=PAPER,fg=INK,n=23,icon=""):
	var down=active(key) and key!=""
	if key!="":hit(key,x,y,w,h+4)
	var muted=key=="" or bg==LOCK
	var primary=bg==GOLD or bg==SUN
	var yy=y+(3. if down else 0.)
	var hot=not muted and (w>=185 or primary or down or bg==GREEN or bg==AQUA or bg==TEAL or bg==NAVY)
	var pad=0.
	if hot and w>=196 and (primary or w>246):
		_rail(GARNET if primary else SAPPHIRE,x-2,yy-4,w+4,h+10,down)
		pad=minf(h+6,w*.21)
	else:
		_keyface(x,yy,w,h+3,hot,muted)
		pad=11
	var pale=primary and hot and w>=196
	var color=INK if pale else PEARL if hot else (Color("4d4b45") if muted else INK)
	var space=29 if icon!="" and w>=132 else 0
	var size_=_fit(label,w-2*pad-space-5,n)
	var center=x+w*.5+space*.5
	if space>0:glyph(icon,center-text_width(label,size_)*.5-18,yy+h*.5,12,SILK if hot and not pale else color)
	if pale:_intaglio(center,yy+h*.5,label,size_)
	else:ct(center,yy+h*.5,label,size_,color)

func chip(k,x,y,w,h,label,on=false):
	var chosen=on or active(k)
	_keyface(x,y,w,h,chosen)
	ct(x+w*.5,y+h*.5,label,_fit(label,w-23.,21),PEARL if chosen else INK)
	hit(k,x,y,w,h)

func _folio(x,y,w,h):
	super.rect(x-1,y+6,w+2,h+2,Color("080b10b0"),20)
	_binding(PARCHMENT,x,y,w,h,186,48.)
	_binding(HIDE,x-1,y-2,w+2,85,100.,26.)

func modal(w,h,title,close="back"):
	draw_rect(Rect2(0,0,W,H),Color("081018ac"))
	var x=X-w*.5
	var y=Y-h*.5
	_folio(x,y,w,h)
	var allowed=w-143.
	if page in ["settings","summary"]:allowed-=185.
	if page=="passport":allowed-=265.
	if page in ["settings","summary","passport"]:
		txt(x+45,y+45,title,_fit(title,allowed,28),CREAM)
	else:
		_foil(X,y+43,title,_fit(title,w-206.,28))
	if close:round_button(close,x+w-48,y+50,23,"close",NAVY)

func action_chip(key,x,y,w,label,primary=false,h=54):
	var valid=key!=""
	var down=valid and active(key)
	var hot=valid and primary
	var yy=y+(2 if down else 0)
	if hot and w>=135:
		_rail(GARNET,x-3,yy-4,w+6,h+7,down)
		_intaglio(x+w*.5,yy+h*.5-1,label,_fit(label,w*.57,20))
	else:
		_keyface(x,yy,w,h,valid and not hot,not valid)
		ct(x+w*.5,yy+h*.5,label,_fit(label,w-21,20),CREAM if valid and not hot else INK)
	if valid:hit(key,x,y,w,h)

func shelf(width,height,title,back_key="back"):
	var x=X-width*.5
	var y=bottom-height-7
	_binding(HIDE,x,y,width,height,100,39.,Color(1,1,1,.96))
	txt(x+26,y+33,title,22,CREAM)
	sl(x+24,y+64,x+width-24,y+64,Color(SILK,.54),1.5)
	if back_key!="":action_chip(back_key,x+width-112,y+7,97,"收起",false,49)
	return Vector2(x,y)

func rect(x,y,w,h,c,r=12,border=0,col=INK):
	if page=="wardrobe" and c==PAPER and border==3:
		_binding(PARCHMENT,x,y,w,h,186,43.)
		_binding(HIDE,x,y,w,72,96.,23.)
		return
	if page=="wardrobe" and border==2 and r in [14,16]:
		_binding(PARCHMENT,x,y,w,h,183,21.,SELECTED_FACE if c==GOLD else Color.WHITE)
		return
	if c in [Color("18475a"),Color("194157")]:
		_binding(HIDE,x,y,w,h,101.,35.)
		return
	if w>100 and c in [Color("e9e4d1"),Color("d7e6d9"),Color("d9ecd6"),Color("eae8d7"),Color("e6ebdf"),Color("e4e9d9"),Color("e5eadb"),Color("e5ebd8"),Color("e9edd8"),Color("e4ead6"),Color("e6ecda"),Color("e7ebd9"),Color("f3e5c5"),Color("fce3a6")]:
		_binding(PARCHMENT,x,y,w,h,183.,16.,SELECTED_FACE if c==Color("fce3a6") else Color.WHITE)
		return
	if c in [GOLD,SUN] and page in ["ecology","ranks"] and w>125:
		_binding(PARCHMENT,x,y,w,h,183.,16.,SELECTED_FACE)
		return
	super.rect(x,y,w,h,c,r,border,col)

func stripes(x,y,w):
	if page!="passport":
		super.stripes(x,y,w)
		return
	sl(x+16,y+1,x+w-16,y+1,Color(SILK,.76),1.5)
	_mount(Rect2(2,512,163,170),x+w*.5-14,y-12,26,27,Finish.BLUE)

func txt(x,y,s,n=22,c=INK,align=0,outline=0,stroke=INK):
	if page=="wardrobe" and n==27 and c==NAVY:c=CREAM
	if page!="play" and c==SUN:c=CREAM
	if page!="play" and c==MID:c=Color("425c70")
	super.txt(x,y,s,n,c,align,outline,stroke)

const Jewels=preload("res://jewels.gd")

func jewel(key,x,y,d,tint=Color.WHITE):
	Jewels.paint(self,key,x,y,d,tint)

func dispatch_face(x,y,down):
	_watch(RUBY,x,y,34. if down else 36.,down,1.)
	jewel("send",x,y+(1 if down else 0),49. if down else 53.)

func manual_pages()->Array:
	# Match the live actions in the two onboard pages. Never edit the shared
	# text or the multiplayer pages, including when switching modes at sea.
	var pages=super.manual_pages()
	if pages.size()==DECK_MAIL.size()+MANUAL.size():
		pages=pages.duplicate()
		for i in DECK_MAIL.size():
			var row=pages[i].duplicate(true)
			for k in range(1,row.size()):
				if row[k][0]=="jump":row[k][0]="send"
				elif row[k][0]=="glide":row[k][0]="bird"
				elif row[k][0]=="mail" and i==1:row[k][0]="gull"
			pages[i]=row
	return pages

func _ready():
	super._ready()
	var surface=ShaderMaterial.new()
	surface.shader=preload("res://nacre.gdshader")
	material=surface
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _watch(face,x,y,r,lit,alpha):
	if lit:rim(x,y,r,PEARL,2.2)
	var kind=Finish.DIAL if face==COMPASS else Finish.AZURE if face==RUBY else Finish.WATCH
	_mount(face,x-r,y-r,r*2,r*2,kind,lit,alpha)

func _seal_face(x,y,ink,selected,down):
	_watch(RUBY if selected else EMERALD,x,y,24. if down else 26.,down,.68 if ink==MID else 1.)
	if selected:rim(x,y,26,TEAL,1.6)

func round_button(key,x,y,r,icon,bg=GLASS,fg=LIGHT,title=""):
	var down=active(key) or (key=="jump" and jump>=0) or (key=="grip" and grip>=0)
	var radius=r*(.91 if page=="play" else 1.06)
	if down:radius*=.95
	var face=RUBY if bg==GOLD or icon=="close" else EMERALD
	var opacity=1. if down or page!="play" else (.95 if bg==GOLD else .86)
	_watch(face,x,y,radius,down,opacity)
	if Jewels.PARTS.has(icon):
		var span=1.35 if icon in ["jump","grip","team","view","glide"] else 1.21
		if icon in ["close","bag"]:span=1.12
		jewel(icon,x,y,radius*span)
	elif icon!="":glyph(icon,x,y,radius*.5,fg)
	if title and book.prefs.assist:ct(x,y+radius+10,title,16,LIGHT,3,INK)
	hit(key,x-r-3,y-r-3,r*2+6,r*2+6)

func draw_pad(a,sign):
	var hub=origin if joy>=0 else Vector2(a-sign*124,bottom-132)
	var engaged=joy>=0 or stick.length_squared()>=.01
	var r=83 if engaged else 64
	var knob=hub+stick*48
	_watch(COMPASS,hub.x,hub.y,r,false,.72 if engaged else .56)
	rim(hub.x,hub.y,r-.7,Color(DEPTH,.58),2.8)
	rim(hub.x,hub.y,r+.5,Color(SILK,.82),1.4)
	_watch(EMERALD,knob.x,knob.y,32 if engaged else 24,false,.97)
	jewel("star",knob.x,knob.y,32. if engaged else 23.,Color(PEARL,.94))

func glyph(name,x,y,s,c):
	if not Jewels.PARTS.has(name):
		super.glyph(name,x,y,s,c)
		return
	var key=name
	# Reserve damage has an amethyst drop, the parcel and manual have a rain drop.
	if name=="drop" and c!=INKS[Reserve.POISON]:key="rain"
	var tint=Color(1,1,1,c.a)
	if c==MID or c==LOCK:tint=Color(.58,.65,.69,c.a*.76)
	if name=="guard" and c==SUN:tint=Color(1.,.84,.55)
	if name=="guard" and c==AQUA:tint=Color(.61,1.,.98)
	if name=="close" and c==RED:tint=Color(1.,.22,.18,c.a)
	jewel(key,x,y,s*2.,tint)

func circle(x,y,r,c):
	if page=="play" and r in [27,31,32] and (c==GLASS or c==TEAL):
		_watch(EMERALD,x,y,r+2,c==TEAL,1. if c==TEAL else .89)
	elif page=="help" and r==21 and c==NAVY:
		_watch(EMERALD,x,y,23,false,1.)
	else:super.circle(x,y,r,c)

# Glass reservoir. Body, wings and tip are independent slices so the live scale
# of the fill stays exactly linear. Inventory uses a compact frame in its shelf.
func _vitals(me):
	var x=left+95
	var y=top+18
	_mount(Rect2(3,875,304,190),x-106,y-30,106,77,Finish.HEART)
	_mount(Rect2(307,875,585,190),x,y-30,285,77,Finish.HEART)
	_mount(Rect2(892,875,132,190),x+285,y-30,46,77,Finish.HEART)
	reserve_strip(me,x,y,296.,19.)
	var j=0
	for pair in [[me.boost>0.,"bolt",SUN],[me.shield,"guard",AQUA],[me.spring,"jump",LIGHT]]:
		if pair[0]:
			var xx=x+11+j*30
			_watch(EMERALD,xx,y+42,14,false,.98)
			glyph(pair[1],xx,y+42,8.4,pair[2])
			j+=1
	loot_position=top+90

func reserve_strip(me,x:float,y:float,w:float,h:float):
	var scale_=w/me.base_stamina()
	var edge=x+w
	var center=y+h*.5
	if page!="play":
		draw_rect(Rect2(x-3,y-3,w+6,h+6),STEEL)
		draw_rect(Rect2(x-2,y-2,w+4,h+4),SILK)
	draw_rect(Rect2(x,y,w,h),Color("041219"))
	for i in Reserve.COUNT:
		var a=maxf(x,edge-me.blocked_by(i)*scale_)
		if edge-a>=.65:
			var tint=INKS[i]
			draw_rect(Rect2(a,y,edge-a,h),DEPTH.lerp(tint,.48))
			var dash=a+2.
			while dash<edge-4.:
				var dx=minf(h*.42,edge-2.-dash)
				sl(dash,y+h-2.,dash+dx,y+h-2.-dx/.42,tint,2.4)
				dash+=9.
			if edge-a>=18.:
				var mid=(a+edge)*.5
				circle(mid,center,h*.48,DEPTH)
				glyph(MARKS[i],mid,center,h*.4,tint)
			sl(a,y,a,y+h,DEPTH,1.7)
		edge=a
		if edge<=x:break
	var fill=maxf(0.,minf(me.stam*scale_,edge-x))
	if fill>.01:
		var dst=Rect2(x,y,fill,h)
		if me.boost>0 or me.stam<18.:
			var paint=Color("e99051") if me.boost>0 else Color("ff542a")
			draw_rect(dst,paint)
			var src=Rect2(149,550,724*fill/w,94)
			draw_texture_rect_region(METAL,dst,src,Color(1,1,1,.28))
			draw_rect(Rect2(x,y,fill,h*.24),Color(PEARL,.29))
		else:
			draw_texture_rect_region(BINDING,dst,Rect2(ICE.position,Vector2(ICE.size.x*fill/w,ICE.size.y)),_finish(Finish.CRYSTAL))
		if fill>2.:sl(x+fill-1,y+1,x+fill-1,y+h-1,PEARL,1.7)
	for k in range(1,10):
		var xx=x+k*w*.1
		if xx<edge-2:sl(xx,y+h-.5,xx,y+h-(6 if k==5 else 3),CREAM,1.5)
	var warning=CLEAR
	if me.solo_footwork and not book.prefs.assist:
		if not me.field_warning.is_empty():
			warning=SUN.lerp(RED,clampf(1.-me.field_time/3.,0.,1.))
		if sim.r.voyage_live and not sim.wild.warning.is_empty():
			warning=SUN.lerp(RED,clampf(1.-sim.wild.warning_time/1.6,0.,1.))
		if me.ground>=0 and sim.cracked.has(me.ground):warning=RED
	if warning!=CLEAR:draw_rect(Rect2(x-2,y-2,w+4,h+4),warning,false,2.5)
	if me.stam<20. and me.wall>=0:
		draw_rect(Rect2(x-4,y-4,w+8,h+8),Color(RED,.67+.28*sin(9.*age)),false,3.)
