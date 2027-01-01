extends Control
const R=preload("res://ridge.gd")
const RELEASE_BUILD=138
const RELEASE_NAME="1.2.5"
var helm=preload("res://helm_driver.gd").new()
var lexicon=preload("res://windpost_locale.gd").new()

func local_text(s)->String:
	return lexicon.render(str(s)) if lexicon.english else str(s)

# Measure with the same glyphs we actually draw, including translated labels.
func fit_copy(s,limit:float,n:int,minimum:=12)->int:
	if not lexicon.english:return n
	while n>minimum and text_width(s,n)>limit:n-=1
	return n

func copy_line(x,y,s,n,c,limit,align:=0):
	txt(x,y,s,fit_copy(s,limit,n),c,align)

const J=preload("res://journey.gd")
const INK=Color("153247")
const NAVY=Color("13374c")
const AQUA=Color("37c5ad")
const GREEN=Color("188777")
const TEAL=Color("1f716e")
const GOLD=Color("ffbd4e")
const RED=Color("ee6346")
const PAPER=Color("fff4d9")
const LIGHT=Color("fffcf1")
const MID=Color("57707a")
const SHADE=Color("081d2ed9")
const GLASS=Color("102f41b5")
const SUN=Color("ffdf84")
const LOCK=Color("c1c9c4")
const CLEAR=Color.TRANSPARENT
var font=preload("res://RidgeSans.otf")
var loot
var heads
var badge_art
var badge_queue=[]
var badge_idx=-1
var hits=[]
var pressed={}
var masks={}
var W=1280.0
var H=720.0
var X=640.0
var Y=360.0
var left=40.0
var right=1240.0
var top=22.0
var bottom=698.0
var tide_ui=preload("res://tide_ui.gd").new()
var page="home"
var panel=""
var book
var sim
var lan
var view
var mode=1
var host=false
var seed_mode=0
var code=0
var numeric=""
var back_to=""
var focus_item=1
var help_page=0
var award_page=0
var settings_page=0
var dress_tab=0
var wardrobe=0
var selected=0
var joining=0.0
var address=[]
var age=0.0
var timer=0.0
var line=""
var badge=""
var badge_time=0.0
var stick=Vector2.ZERO
var origin=Vector2.ZERO
var thumb=Vector2.ZERO
var joy=-1
var look=-1
var jump=-1
var grip=-1
var tap=false
var labels={}
var label_boxes=[]
var loot_position=0.0
var hovering=""
var locked=false
var new_ip=false
var guide_mode=0
var signpost=true
var flashes=[]
var photo=false

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://loot.png"): loot=load("res://loot.png")
	if ResourceLoader.exists("res://heads.png"): heads=load("res://heads.png")

	if ResourceLoader.exists("res://badge_art.png"): badge_art=load("res://badge_art.png")

func measure():
	W=size.x
	H=size.y
	X=W*0.5
	Y=H*0.5
	left=38
	right=W-38
	top=20
	bottom=H-20
	if OS.has_feature("android") and DisplayServer.screen_get_size().x>0:
		var screen=DisplayServer.screen_get_size()
		var safe=DisplayServer.get_display_safe_area()
		if safe.size.x>screen.x*0.65 and safe.size.y>screen.y*0.65:
			left=maxf(left,W*(safe.position.x/float(screen.x))+12)
			right=minf(right,W*safe.end.x/screen.x-12)
			top=maxf(top,H*safe.position.y/screen.y+8)
			bottom=minf(bottom,H*safe.end.y/screen.y-10)
	hits.clear()
	label_boxes.clear()
func text_width(s,n):
	return font.get_string_size(local_text(s),HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
func txt(x,y,s,n=22,c=INK,align=0,outline=0,stroke=INK):
	var t=local_text(s)
	var pos=Vector2(roundf(x-font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x*align*0.5),roundf(y+(font.get_ascent(n)-font.get_descent(n))*0.5))
	if outline>0: draw_string_outline(font,pos,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,outline,stroke)
	draw_string(font,pos,t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)
func ct(x,y,s,n=22,c=INK,outline=0,stroke=INK): txt(x,y,s,n,c,1,outline,stroke)
func rt(x,y,s,n=22,c=INK,outline=0,stroke=INK): txt(x,y,s,n,c,2,outline,stroke)

func rect(x,y,w,h,c,r=12,border=0,col=INK):
	if w<=0 or h<=0: return
	var key=[c,r,border,col]
	if not masks.has(key):
		var st=StyleBoxFlat.new()
		st.bg_color=c
		st.set_corner_radius_all(r)
		st.set_border_width_all(border)
		st.border_color=col
		st.anti_aliasing=true
		masks[key]=st
	draw_style_box(masks[key],Rect2(x,y,w,h))
func sl(x,y,u,v,c,width=2): draw_line(Vector2(x,y),Vector2(u,v),c,width,true)
func circle(x,y,r,c): draw_circle(Vector2(x,y),r,c,true,-1,true)
func rim(x,y,r,c,w=2): draw_arc(Vector2(x,y),r,0,TAU,52,c,w,true)
func poly(points,c):
	var list=PackedVector2Array()
	for i in range(0,points.size(),2): list.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(list,c)
func stripes(x,y,w):
	var n=int(w/34)
	for i in n:
		var a=x+i*34
		poly([a,y+6,a+5,y,a+25,y,a+20,y+6],RED if i%2==0 else TEAL)
func hit(key,x,y,w,h):
	hits.append([Rect2(x,y,w,h),key])
func active(k): return pressed.values().has(k)
func button(key,x,y,w,h,label,bg=PAPER,fg=INK,n=23,icon=""):
	var down=active(key)
	var shift=4 if down else 0
	if key!="": hit(key,x,y,w,h+4)
	rect(x,y+5,w,h,Color("0e263dd9"),minf(18,h*0.4))
	rect(x,y+shift,w,h,bg,minf(18,h*0.4),2,INK)
	if icon!="": glyph(icon,x+29,y+h*0.5+shift,13,fg)
	ct(x+w*0.5+(10 if icon!="" else 0),y+h*0.5+shift,label,n,fg)
func chip(k,x,y,w,h,label,on=false):
	var c=GOLD if on else Color("ece8d5")
	if active(k): c=SUN
	rect(x,y,w,h,c,13,2,INK if on else Color("dacdb2"))
	ct(x+w*0.5,y+h*0.5,label,21,INK)
	hit(k,x,y,w,h)
# A low, translucent shelf for objects that stay in the scene.
const SLATE=Color("112b39ef")
const LINE=Color("c7f5f047")
func shelf(width,height,title,back_key="back"):
	var x=X-width*.5
	var y=bottom-height-7
	rect(x,y,width,height,SLATE,25,1,LINE)
	txt(x+24,y+33,title,22,SUN)
	sl(x+21,y+64,x+width-21,y+64,LINE,1)
	if back_key!="":action_chip(back_key,x+width-112,y+7,97,"收起",false,49)
	return Vector2(x,y)

func action_chip(key,x,y,w,label,primary=false,h=54):
	var down=key!="" and active(key)
	var bg=GOLD if primary and key!="" else Color("284956ee") if key!="" else Color("1e3946db")
	var fg=INK if primary and key!="" else LIGHT if key!="" else Color("b4cbd2")
	rect(x,y,w,h,SUN if down else bg,16,1,LINE)
	var n=clampi(floori(20*(w-18)/maxf(1,text_width(label,20))),14,20)
	ct(x+w*.5,y+h*.5,label,n,INK if down else fg)
	if key!="":hit(key,x,y,w,h)

func round_button(key,x,y,r,icon,bg=GLASS,fg=LIGHT,title=""):
	if page=="play":
		# A larger touch target than the visible disc, especially on phones.
		var down=active(key) or (key=="jump" and jump>=0) or (key=="grip" and grip>=0)
		var size_=r*(.9 if down else .82)
		var accent=bg==GOLD
		var fill=Color(INK,.42 if r<=35 else .52)
		if accent:fill=Color(GOLD,.93)
		elif bg==TEAL:fill=Color(TEAL,.75)
		if down:fill=AQUA
		circle(x,y,size_,fill)
		rim(x,y,size_,Color(LIGHT,.75 if down or accent else .42),2)
		if icon!="":glyph(icon,x,y,r*(.48 if r>=52 else .51),INK if accent or down else LIGHT)
		if title and book.prefs.assist:ct(x,y+size_+10,title,16,LIGHT,3,INK)
	else:
		var c=TEAL if active(key) else bg
		circle(x,y+3,r,Color("091f335c"))
		circle(x,y,r,c)
		rim(x,y,r,Color(LIGHT,.8),2)
		if icon!="":glyph(icon,x,y,r*.42,fg)
	hit(key,x-r-3,y-r-3,r*2+6,r*2+6)

func glyph(name,x,y,s,c):
	var w=maxf(2.2,s*0.21)
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*s/16.0)
	w=3.0
	match name:
		"pause":
			rect(-10,-12,7,24,c,2)
			rect(3,-12,7,24,c,2)
		"close":
			sl(-10,-10,10,10,c,4)
			sl(-10,10,10,-10,c,4)
		"back":
			sl(-13,0,12,0,c,3)
			sl(-13,1,-2,-10,c,3)
			sl(-13,-1,-2,10,c,3)
		"go":
			poly([-6,-12,10,0,-6,12],c)
		"heart":
			circle(-5,-4,7,c)
			circle(5,-4,7,c)
			poly([-11,0,11,0,0,12],c)
		"bolt":
			poly([1,-16,-11,2,-2,2,-4,16,11,-3,3,-3,7,-16],c)
		"cross":
			rect(-5,-13,10,26,c,1)
			rect(-13,-5,26,10,c,1)
		"fruit":
			circle(-4,3,8,c)
			circle(4,3,8,c)
			poly([-2,-4,0,-11,10,-14,7,-7],c)
		"snow":
			for k in 3:
				var v=Vector2.UP.rotated(k*PI/3)*15
				draw_line(-v,v,c,3.5,true)
		"flame":
			poly([-11,1,-8,-9,-5,-5,1,-15,10,-1,11,8,0,14,-10,9],c)
		"spores":
			for v in [Vector2(-7,6),Vector2(7,6),Vector2(0,-7)]:circle(v.x,v.y,5.5,c)
		"weight":
			rim(0,-8,5,c,3)
			poly([-9,-5,9,-5,14,11,-14,11],c)
		"drop":
			poly([0,-15,-9,1,9,1],c)
			circle(0,4,10,c)
		"guard":
			poly([-12,-10,0,-14,12,-10,10,5,0,15,-10,5],c)
		"glide":
			poly([-16,-3,0,-12,16,-3,3,1,0,13,-3,1],c)
		"reach":
			poly([-16,1,-7,-7,2,2,-6,11],c)
			poly([16,-1,7,7,-2,-2,6,-11],c)
			sl(-8,-2,1,-8,c,4)
			sl(8,2,-1,8,c,4)
		"jump":
			poly([-14,1,0,-14,14,1,6,1,6,9,-6,9,-6,1],c)
			sl(-11,14,11,14,c,2)
		"grip":
			rect(-10,-1,20,15,c,5)
			for i in 4: rect(-10+i*5.4,-10-3*(i%2),4.1,15,c,2)
			sl(-7,8,-16,-1,c,5)
		"view":
			rim(0,0,11,c,2.5)
			poly([-5,5,0,-8,5,5,0,2],c)
			for i in 4:
				var v=Vector2.UP.rotated(i*PI/2)
				draw_line(v*11,v*16,c,2.4,true)
		"ping":
			rim(0,-3,9,c,3.5)
			circle(0,-3,3,c)
			poly([-8,3,0,15,8,3],c)
		"bag":
			rim(0,-9,5,c,3)
			rect(-11,-9,22,23,c,5)
			sl(-7,2,7,2,NAVY,2.5)
			rect(-3,0,6,6,GOLD,1)
		"settings":
			rim(0,0,9,c,4.2)
			for i in 8:
				var v=Vector2.UP.rotated(i*PI/4)
				draw_line(v*9,v*14,c,4,true)
		"book":
			rect(-14,-10,12.5,21,c,2)
			rect(1.5,-10,12.5,21,c,2)
			sl(-9,-5,-5,-5,NAVY,1.6)
			sl(4,-5,10,-5,NAVY,1.6)
		"team":
			circle(-5,-6,6,c)
			circle(7,-5,5,c)
			rect(-14,2,17,10,c,4)
			rect(5,2,10,10,c,4)
		"mount":
			poly([-17,10,-4,-13,2,-2,7,-8,17,10],c)
			poly([-10,-2,-4,-12,1,-2,-4,-5],LIGHT)
		"stamp":
			for i in 5:
				circle(-11,-12+i*6,2.8,c)
				circle(11,-12+i*6,2.8,c)
			rect(-11,-14,22,28,c,2)
			rect(-8,-10,16,20,RED,2)
			poly([-7,6,0,-6,7,6],LIGHT)
		"star":
			var star=PackedVector2Array()
			for i in 10: star.append(Vector2.UP.rotated(i*PI/5)*(15.0 if i%2==0 else 7.5))
			draw_colored_polygon(star,c)
		"mail":
			rect(-16,-11,32,22,c,3)
			var lining=LIGHT if c.get_luminance()<.32 else NAVY
			sl(-15,-8,0,3,lining,2.5)
			sl(0,3,15,-8,lining,2.5)
		"rope":
			rim(-1,-3,9,c,3)
			rim(-1,-3,4,c,1.8)
			sl(-1,5,-2,15,c,3)
			sl(6,2,9,12,c,3)
	draw_set_transform(Vector2.ZERO)

var photo_strip
func crew_portrait(idx:int,profile:Dictionary,x,y,diameter):
	if DisplayServer.get_name()=="headless":
		atlas(heads,profile.style,x,y,diameter)
		return
	if not is_instance_valid(photo_strip):
		photo_strip=preload("res://crew_portraits.gd").new()
		add_child(photo_strip)
	var picture=photo_strip.portrait(idx,profile)
	if picture==null:return
	var points=PackedVector2Array()
	var coords=PackedVector2Array()
	for i in 40:
		var norm=Vector2.from_angle(i*TAU/40.)
		points.append(Vector2(x,y)+norm*diameter*.5)
		coords.append(Vector2((idx+.5)*.25,.5)+norm*Vector2(.10,.50))
	draw_circle(Vector2(x,y),diameter*.5,Color("ffedbc"),true,-1.,true)
	draw_polygon(points,PackedColorArray([Color.WHITE]),coords,picture)
	draw_circle(Vector2(x,y),diameter*.5,Color("d2a254"),false,2,true)

func atlas(img,idx,x,y,s):
	if img!=null and idx>=0:
		draw_texture_rect_region(img,Rect2(x-s*0.5,y-s*0.5,s,s),Rect2((idx%4)*128,(idx/4)*128,128,128))
	else: glyph("star",x,y,s*0.26,GOLD)
func medal(idx,x,y,size_,earned=true):
	if badge_art==null or idx<0:
		glyph("star",x,y,size_*0.29,GOLD if earned else MID)
		return
	var dest=Rect2(x-size_*0.5,y-size_*0.5,size_,size_)
	var slot=Rect2((idx%8)*128,(idx/8)*128,128,128)
	var tone=Color.WHITE if earned else Color(0.64,0.72,0.77,0.51)
	draw_texture_rect_region(badge_art,dest,slot,tone)
	if not earned:
		var a=x+size_*0.32
		var b=y+size_*0.29
		circle(a,b,12,MID)
		rim(a,b-3,3.4,LIGHT,2)
		rect(a-6,b-2,12,9,LIGHT,2)
		circle(a,b+2,1.38,MID)

func modal(w,h,title,close="back"):
	draw_rect(Rect2(0,0,W,H),Color("061a2cb6"))
	var x=X-w*0.5
	var y=Y-h*0.5
	rect(x-2,y+7,w+4,h+4,Color("071a2ad9"),25)
	rect(x,y,w,h,PAPER,24,3,INK)
	stripes(x+30,y+9,w-45)
	txt(x+34,y+53,title,30,NAVY)
	sl(x+32,y+82,x+w-32,y+82,Color("decfb7"),2)
	if close: round_button(close,x+w-48,y+50,23,"close",NAVY)
func tag(x,y,s,c=SHADE,fg=LIGHT,n=19):
	var w=text_width(s,n)+28
	rect(x-w*0.5,y-19,w,38,c,14)
	ct(x,y,s,n,fg)
func clock_text(t):
	return "%02d:%02d" % [int(t)/60,int(t)%60]
func toasty():
	if timer>0 and line!="" and page not in ["rig","galley","pouch","tides"]:
		if page=="play":
			ct(X,top+90,line,fit_copy(line,right-left-165.,19),LIGHT,4,INK)
		else:
			tag(X,top+155 if page in ["bag","cook","perks"] else H-60,line,SHADE,LIGHT,fit_copy(line,right-left-62.,21))
	if badge_time>0 and badge_idx>=0 and page=="play" and book.prefs.assist:
		# Badge names and conditions live in the passport.
		medal(badge_idx,right-31,top+175,54.0)

func optional_note(t):
	if book.prefs.assist and timer<=0:say(t)

func say(t):
	line=t
	timer=1.8 if page=="play" else 2.35
func unlock(t):
	badge_queue.append(t)
	if badge_time<=0: next_badge()
func next_badge():
	if badge_queue.is_empty(): return
	badge=badge_queue.pop_front()
	badge_idx=-1
	for i in book.badges.size():
		if book.badges[i][1]==badge:
			badge_idx=i
			break
	badge_time=2.7
