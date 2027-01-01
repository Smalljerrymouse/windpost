extends RefCounted
# Editor owns only a draft. Nothing is written until Apply succeeds.
const BRASS=Color("ecc46f")
const SEA=Color("133747")
const MINT=Color("82f4dd")
const SOFT=Color("bee3e8")
const HAIR=Color("d8d49749")
const GLINT=Color("c9e7da85")
const GRID=Color("a2dee723")
var draft={}
var keys={}
var selected="jump"
var field=Rect2()
var scale_=1.
var zones={}
var track=Rect2()
var _drag=-1
var _intent=""
var _finger_offset=Vector2.ZERO
var _screen=[]
var _src=""
var _settings_page=0
var _start={}
var _old={}
var _home=Vector2.ZERO
var _seeking=false
var _cursor=Vector2.ZERO
var _order=[]
var _dragged=false

func open(layout,u,initial):
	cancel(u)
	draft=initial
	_src=u.guide_return
	_settings_page=u.settings_page
	selected="jump"
	_screen=[]
	_order=[]
	_order.assign(layout.IDS)
	zones.clear()
	_refresh(layout,u)
	u.queue_redraw()

func _refresh(layout,u):
	var stamp=layout._screen_key(u)
	if stamp==_screen:return
	cancel(u)
	_screen=stamp
	layout._geometry(u)
	keys=layout._arrange(draft)
	var top_edge=u.top+82.
	var margin=12.
	var available=Vector2(u.right-u.left-margin*2.,u.bottom-101.-top_edge)
	var screen=Vector2(u.W,u.H)
	scale_=clampf(minf(available.x/screen.x,available.y/screen.y),.15,1.)
	var size_=screen*scale_
	field=Rect2(Vector2((u.right+u.left-size_.x)*.5,top_edge+(available.y-size_.y)*.5),size_)
	zones.clear()

func _word(u,zh:String,en:String):
	return en if u.lexicon.english else zh

func _box(u,id,area:Rect2):
	zones[id]=area
	u.hit("touch|"+id,area.position.x,area.position.y,area.size.x,area.size.y)

func _heading(u):
	var x=u.left
	var y=u.top
	var w=u.right-x
	u._binding(u.HIDE,x,y,w,68.,80.,20.)
	u.jewel("settings",x+43,y+34,39.)
	u.txt(x+79,y+33,_word(u,"按键布局","Touch Layout"),25,u.IVORY)
	var start=u.right-423.
	if start-x>535.:
		u.sl(x+257,y+14,x+257,y+54,HAIR,1.5)
		u.copy_line(x+278,y+34,_word(u,"拖动按键调整位置","Drag a control to move it"),18,SOFT,start-x-284.)
	var labels=[_word(u,"重置","Reset"),_word(u,"取消","Cancel"),_word(u,"应用","Apply")]
	for i in 3:
		var name=["reset","cancel","apply"][i]
		var width=[113.,113.,151.][i]
		var pos=start+i*126.
		u.action_chip("touch|"+name,pos,y+10,width,labels[i],i==2,48.)
		zones[name]=Rect2(pos,y+10,width,48.)

func _guides(u):
	u.draw_rect(field,Color("092d3b7c"))
	u.draw_rect(field.grow(2.),GLINT,false,1.,true)
	var c=field.get_center()
	for k in range(-15,16):
		var x=c.x+float(k)*60.*scale_
		if x>field.position.x+1 and x<field.end.x-1:
			u.sl(x,field.position.y,x,field.end.y,GRID,1.)
	for k in range(-10,11):
		var y=c.y+float(k)*60.*scale_
		if y>field.position.y+1 and y<field.end.y-1:
			u.sl(field.position.x,y,field.end.x,y,GRID,1.)
	for h in [-1,1]:
		for v in [-1,1]:
			var p=c+field.size*Vector2(h,v)*.5
			u.sl(p.x,p.y,p.x-18*h,p.y,BRASS,2.)
			u.sl(p.x,p.y,p.x,p.y-18*v,BRASS,2.)
			u.circle(p.x,p.y,2.5,BRASS)
	for i in 4:
		var vec=Vector2.RIGHT.rotated(i*PI*.5)
		u.draw_line(c+vec*11.,c+vec*19.,GLINT,2.,true)
	u.draw_arc(c,25.,0.,TAU,40,GRID,1.,true)
	u.draw_circle(c,2.5,SOFT)
	var p=field.position+Vector2(u.left+1.,u.top+10.)*scale_
	u.rect(p.x,p.y,419.*scale_,30.*scale_,Color("0d2838b3"),9)
	u.rect(p.x+5.,p.y+4.,365.*scale_,30.*scale_-8.,Color("7eeed895"),7)
	u.jewel("heart",p.x+14.,p.y+15.*scale_,32.*scale_)

func _swatch(u,layout,id:String):
	var spec=layout.KEY[id]
	var v=keys[id]
	var p=field.position+Vector2(v.x,v.y)*scale_
	var s=v.z*scale_
	var r=spec[2]*s
	var area=Rect2(p-Vector2(spec[2],spec[3])*s,Vector2(spec[2],spec[3])*2.*s)
	var sel=selected==id
	var active=sel and _drag!=-1 and _intent.begins_with("key:")
	if id=="action":
		var bounds=Rect2(p-Vector2(106.,31.)*s,Vector2(212.,62.)*s)
		u._keyface(bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y,true)
		u.jewel("mail",p.x-68.*s,p.y,38.*s)
		u.ct(p.x+17.*s,p.y,_word(u,spec[7],spec[8]),roundi(22.*s),u.IVORY)
		u.draw_rect(area if sel else bounds.grow(3.),MINT if sel else GLINT,false,1.5,true)
		area=bounds.grow(5.)
	elif id=="stick":
		u._watch(u.COMPASS,p.x,p.y,73.*s,false,.93)
		u._watch(u.EMERALD,p.x,p.y,28.*s,false,1.)
		u.jewel("star",p.x,p.y,27.*s)
	else:
		var radius=(float(spec[2])-3.)*.92*s
		var face=u.RUBY if id in ["jump","close","post"] else u.EMERALD
		u._watch(face,p.x,p.y,radius,active,1.)
		if id=="snack":
			u.atlas(u.loot,0,p.x,p.y,48.*s)
		else:u.jewel(spec[6],p.x,p.y,radius*(1.32 if id in ["jump","grip","team","center"] else 1.16))
	if sel and id!="action":
		u.draw_arc(p,r+4.,0.,TAU,64,MINT,2.,true)
		for i in 4:
			var vec=Vector2.RIGHT.rotated(i*PI*.5)
			u.draw_circle(p+vec*(r+4.),3.,MINT)
	var target=Vector2(maxf(46.,area.size.x),maxf(46.,area.size.y))
	_box(u,"key:"+id,Rect2(p-target*.5,target))

func _footer(u,layout):
	var x=u.left
	var y=u.bottom-84.
	var w=u.right-x
	var v=keys[selected]
	var spec=layout.KEY[selected]
	u._binding(u.HIDE,x,y,w,84.,80.,21.)
	u._watch(u.EMERALD,x+52.,y+43.,23.,false,1.)
	u.jewel(spec[6],x+52.,y+43.,28.)
	u.copy_line(x+94.,y+42.,_word(u,spec[7],spec[8]),23,u.IVORY,184.)
	var min_x=x+294.
	var max_x=u.right-188.
	for pair in [["smaller",min_x,"-"],["larger",max_x,"+"]]:
		var id=pair[0]
		u.action_chip("touch|"+id,pair[1],y+17.,62.,pair[2],false,50.)
		zones[id]=Rect2(pair[1],y+17.,62.,50.)
	var start=min_x+92.
	var end=max_x-30.
	var cy=y+42.
	track=Rect2(start,cy-25.,end-start,50.)
	var amount=(v.z*100.-spec[4])/(spec[5]-spec[4])
	var current=lerpf(start,end,clampf(amount,0.,1.))
	u.sl(start,cy,end,cy,Color("021725"),11.)
	u.sl(start,cy,end,cy,Color("568b93"),3.)
	u.sl(start,cy,current,cy,MINT,5.)
	var neutral=lerpf(start,end,(100.-spec[4])/(spec[5]-spec[4]))
	u.sl(neutral,cy-11.,neutral,cy+11.,BRASS,2.)
	u.circle(current,cy,15.,Color("061a28"))
	u.circle(current,cy,12.,BRASS)
	u.circle(current,cy,8.,SEA)
	u.circle(current,cy,5.,MINT)
	_box(u,"scale",track.grow(12.))
	u.ct(u.right-70.,y+42.,str(roundi(v.z*100.))+"%",23,u.GILT)

func draw(layout,u):
	_refresh(layout,u)
	zones.clear()
	u.draw_rect(Rect2(Vector2.ZERO,Vector2(u.W,u.H)),Color("041827b9"))
	_guides(u)
	for id in _order:
		if id!=selected:_swatch(u,layout,id)
	_swatch(u,layout,selected)
	if _seeking:
		var p=field.position+Vector2(keys[selected].x,keys[selected].y)*scale_
		u.draw_line(p,_cursor,BRASS,1.5,true)
		u.draw_circle(_cursor,4.,BRASS)
	_heading(u)
	_footer(u,layout)

func close(u):
	cancel(u)
	u.change("settings")
	u.guide_return=_src
	u.settings_page=_settings_page
	zones.clear()
	draft.clear()

func cancel(u,idx=-1):
	if _drag<0 or (idx!=-1 and idx!=_drag):return
	draft=_start
	keys=_old
	_done(u)

func _done(u):
	u.pressed.erase(_drag)
	_drag=-1
	_intent=""
	_seeking=false
	_dragged=false
	_start={}
	_old={}
	u.queue_redraw()

func _resize(layout,u,percent:float):
	var info=layout.KEY[selected]
	var n=clampi(roundi(percent),info[4],info[5])
	var v=_old.get(selected,keys[selected])
	v.z=n*.01
	_set_item(layout,u,v)

func _set_item(layout,u,v:Vector3):
	var q=layout._fit(selected,v,keys)
	if not q.is_finite():return
	keys[selected]=q
	draft[selected]=layout._pack(selected,q)
	u.queue_redraw()

func _choose(pos:Vector2)->String:
	var chosen=""
	var distance=INF
	for name in zones:
		var b=zones[name]
		if not b.has_point(pos):continue
		if not name.begins_with("key:"):return name
		var gap=b.get_center().distance_squared_to(pos)
		if gap<distance:
			distance=gap
			chosen=name
	return chosen

func finger(layout,u,idx:int,pos:Vector2,down:bool):
	_refresh(layout,u)
	if down:
		if _drag!=-1:return
		_intent=_choose(pos)
		if _intent=="":return
		_drag=idx
		_home=pos
		_start=draft.duplicate(true)
		_old=keys.duplicate()
		if _intent.begins_with("key:"):
			selected=_intent.get_slice(":",1)
			var v=keys[selected]
			_finger_offset=field.position+Vector2(v.x,v.y)*scale_-pos
		elif _intent=="scale":drag(layout,u,idx,pos)
		else:u.pressed[idx]="touch|"+_intent
		u.queue_redraw()
		return
	if idx!=_drag:return
	var cmd=_intent
	if cmd.begins_with("key:") or cmd=="scale":
		drag(layout,u,idx,pos)
	elif _choose(pos)!=cmd:
		_done(u)
		return
	if cmd=="smaller" or cmd=="larger":
		_resize(layout,u,roundi(keys[selected].z*100.)+(5 if cmd=="larger" else -5))
	elif cmd=="reset":
		draft={}
	# The freed space can restore the normal position of a neighbouring
	# button. Preview the exact solve used after Apply before the next grab.
	if draft!=_start:keys=layout._arrange(draft)
	_done(u)
	if cmd=="cancel":close(u)
	elif cmd=="apply":
		if u.save_preference("touch_layout",layout.sanitize(draft)):
			layout._screen=[]
			close(u)

func drag(layout,u,idx:int,pos:Vector2):
	if idx!=_drag:return
	_refresh(layout,u)
	if idx!=_drag:return
	if _intent=="scale":
		var info=layout.KEY[selected]
		var ratio=clampf((pos.x-track.position.x)/maxf(track.size.x,1.),0.,1.)
		_resize(layout,u,lerpf(float(info[4]),float(info[5]),ratio))
	elif _intent.begins_with("key:"):
		if not _dragged and pos.distance_squared_to(_home)<9.:return
		_dragged=true
		var p=(pos+_finger_offset-field.position)/scale_
		_set_item(layout,u,Vector3(p.x,p.y,keys[selected].z))
		var v=keys[selected]
		_cursor=(pos+_finger_offset).clamp(field.position,field.end)
		_seeking=(Vector2(v.x,v.y)-p).length_squared()>144.
