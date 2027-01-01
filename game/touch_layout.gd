extends RefCounted
## Phone HUD. Stored centres are fractions of the usable canvas in right-hand
## coordinates. We flip the action clusters, never the menu or the glyphs.
const Studio=preload("res://touch_editor.gd")
const IDS=["stick","jump","grip","bag","rope","snack","reach","post","close","call","kit","team","center","pause","action"]
# anchor (negative values count from right or bottom), half hit, min/max %,
# button icon, local display names. Include the live key's extra hit margin.
const KEY={
	"stick":[124,-132,84,84,76,150,"star","摇杆","Move"],
	"jump":[-99,-109,67,67,74,150,"jump","跳跃","Jump"],
	"grip":[-233,-75,50,50,76,150,"grip","抓握","Grip"],
	"bag":[-67,-251,45,45,80,150,"bag","背包","Pack"],
	"rope":[-197,-208,46,46,80,150,"rope","绳索","Rope"],
	"snack":[-319,-164,40,40,80,150,"fruit","快捷物品","Quick item"],
	"reach":[-303,-268,48,48,80,150,"reach","拉手","Reach"],
	"post":[-67,-350,41,41,86,150,"send","邮包","Parcel"],
	"close":[-160,-350,30,30,94,145,"close","取消抛投","Cancel throw"],
	"call":[67,-285,38,38,82,150,"ping","呼叫","Call"],
	"kit":[181,-285,44,50,86,150,"pouch","漂邮袋","Tidebag"],
	"team":[-179,32,33,33,88,145,"team","小队","Crew"],
	"center":[-105,32,33,33,88,145,"view","视角回正","Center view"],
	"pause":[-31,32,33,33,88,145,"pause","暂停","Pause"],
	"action":[0,-80,184,80,85,125,"mail","交互","Interact"]
}
const MENU=["team","center","pause"]
const PAD=5.
var _editor=Studio.new()
var _saved={}
var _field={}
var _screen=[]
var _hard=[]
var _limits=Rect2()
var _flip=false
var _custom=false
var _bounds:Rect2
var _flat={}
var _float=false

static func sanitize(raw)->Dictionary:
	var settings={}
	if typeof(raw)!=TYPE_DICTIONARY:return settings
	for id in IDS:
		var v=raw.get(id)
		if not v is Array or v.size()!=3:continue
		var valid=true
		for field in v:
			if typeof(field) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(field)):
				valid=false
				break
		if not valid:continue
		var info=KEY[id]
		settings[id]=[clampf(float(v[0]),0.,1.),clampf(float(v[1]),0.,1.),clampi(roundi(clampf(float(v[2]),info[4],info[5])),info[4],info[5])]
	return settings

static func _mirror(id:String)->bool:
	return id not in MENU

func _geometry(u):
	_flip=bool(u.book.prefs.left)
	# Include Android's safe insets. Outside a control the player can still
	# look around, including the clear area immediately around the reticle.
	_bounds=Rect2(u.left,u.top,maxf(1.,u.right-u.left),maxf(1.,u.bottom-u.top))
	_limits=_bounds.grow(-1.)
	_hard=[
		Rect2(u.left-3,u.top-8,450,95),
		Rect2(u.X-103,u.top-6,206,83),
		Rect2(u.right-232,u.top+80,236,65),
		Rect2(u.X-47,u.Y-40,94,80)
	]
	# Bottom row of deck shortcuts and the separate centre interaction slot
	# share space because they live in different scenes.
	var half=2.*clampf((_bounds.size.x-604.)*.25,110.,145.)
	_flat={"row":Rect2(u.X-half,u.bottom-80,half*2.,84.),"deck":Rect2(u.X-237,u.bottom-180,474,180)}

func _nominal(id:String,entry)->Vector3:
	var spec=KEY[id]
	var size_=_bounds.size
	var x=size_.x*.5 if id=="action" else float(spec[0])+(size_.x if spec[0]<0 else 0.)
	var y=float(spec[1])+(size_.y if spec[1]<0 else 0.)
	var s=1.
	if entry is Array:
		x=entry[0]*size_.x
		y=entry[1]*size_.y
		s=entry[2]*.01
	if _flip and _mirror(id):x=size_.x-x
	return Vector3(x+_bounds.position.x,y+_bounds.position.y,s)

func _pack(id:String,v:Vector3)->Array:
	var p=(Vector2(v.x,v.y)-_bounds.position)/_bounds.size
	return [1.-p.x if _flip and _mirror(id) else p.x,p.y,roundi(v.z*100.)]

static func region(id:String,v:Vector3)->Rect2:
	var spec=KEY[id]
	var radius=Vector2(spec[2],spec[3])*v.z
	return Rect2(Vector2(v.x,v.y)-radius,radius*2.)

func _obstacles(id:String,others:Dictionary)->Array:
	var obstacles=_hard.duplicate()
	if id!="action":
		obstacles.append(_flat.row)
		obstacles.append(_flat.deck)
	for k in others:
		if k!=id:obstacles.append(region(k,others[k]))
	return obstacles

# The nearest legal centre is the requested point, a projection onto one
# obstacle edge or a crossing of two obstacle edges. Evaluate those only on
# drag/resize or settings changes, not per draw call.
func _fit(id:String,wanted:Vector3,others:Dictionary)->Vector3:
	var spec=KEY[id]
	var size_=wanted.z
	var half=Vector2(spec[2],spec[3])*size_
	var lo=_limits.position+half
	var hi=_limits.end-half
	if id not in ["stick","kit","action"] and id not in MENU:
		lo.y=maxf(lo.y,_limits.position.y+half.y*1.32)
	if hi.x<lo.x or hi.y<lo.y:return Vector3.INF
	var p=Vector2(wanted.x,wanted.y).clamp(lo,hi)
	var blocked=[]
	var legal=true
	for rect in _obstacles(id,others):
		var r=rect.grow_individual(half.x+PAD,half.y+PAD,half.x+PAD,half.y+PAD)
		if not r.intersects(_limits):continue
		blocked.append(r)
		if r.has_point(p):legal=false
	if legal:return Vector3(p.x,p.y,size_)
	var xs=[p.x,lo.x,hi.x]
	var ys=[p.y,lo.y,hi.y]
	for r in blocked:
		if r.position.x>lo.x+.5 and r.position.x-.5<=hi.x:xs.append(r.position.x-.5)
		if r.end.x<hi.x-.5 and r.end.x+.5>=lo.x:xs.append(r.end.x+.5)
		if r.position.y>lo.y+.5 and r.position.y-.5<=hi.y:ys.append(r.position.y-.5)
		if r.end.y<hi.y-.5 and r.end.y+.5>=lo.y:ys.append(r.end.y+.5)
	var best=Vector3.INF
	var distance=INF
	for x in xs:
		var dx=x-p.x
		if dx*dx>=distance:continue
		for y in ys:
			var candidate=Vector2(x,y)
			var cost=p.distance_squared_to(candidate)
			if cost>=distance:continue
			var free=true
			for r in blocked:
				if r.has_point(candidate):
					free=false
					break
			if free:
				best=Vector3(x,y,size_)
				distance=cost
	return best

func _arrange(pref:Dictionary)->Dictionary:
	var result={}
	# Keep the large action strip and the joystick placeable even on narrower
	# screens. Explicit positions outrank untouched controls.
	var order=["action","stick"]
	for id in IDS:
		if pref.has(id) and not order.has(id):order.append(id)
	for id in IDS:
		if not order.has(id):order.append(id)
	for id in order:
		var desired=_nominal(id,pref.get(id))
		var chosen=_fit(id,desired,result)
		if not chosen.is_finite():
			desired.z=KEY[id][4]*.01
			chosen=_fit(id,desired,result)
		if not chosen.is_finite():
			if not pref.is_empty():return _arrange({})
			# Only for an unsupported tiny canvas. Keep every item addressable.
			chosen=desired
			var cell=IDS.find(id)
			var p=_limits.position+_limits.size*Vector2((cell%5+.5)/5.,(floori(cell/5.)+.5)/3.)
			chosen.x=p.x
			chosen.y=p.y
		result[id]=chosen
	return result

func _screen_key(u)->Array:
	return [u.left,u.top,u.right,u.bottom,u.W,u.H,u.book.prefs.left]

func _refresh(u):
	var screen=_screen_key(u)
	var raw=u.book.prefs.get("touch_layout",{})
	if _screen==screen and raw==_saved:return
	_screen=screen
	_saved=raw.duplicate(true) if typeof(raw)==TYPE_DICTIONARY else {}
	_geometry(u)
	var clean=sanitize(raw)
	_custom=not clean.is_empty()
	_field=_arrange(clean) if _custom else {}
	_float=not clean.has("stick")

func start(u):
	_refresh(u)
	if not _custom:return
	for id in _field:
		var box=region(id,_field[id])
		if box.position.y<u.bottom-179.:
			u.label_boxes.append(box.grow(6.))

func point(id:String,x:float,y:float)->Vector3:
	if _custom and _field.has(id):return _field[id]
	return Vector3(x,y,1.)

func fixed_stick(u)->bool:
	_refresh(u)
	return _custom and not _float

func joystick(u,p:Vector2)->bool:
	if fixed_stick(u):
		var v=_field.stick
		return p.distance_squared_to(Vector2(v.x,v.y))<=pow(KEY.stick[2]*v.z,2)
	return (p.x<u.W*.44 if not u.book.prefs.left else p.x>u.W*.56) and p.y>u.H*.26

func origin(u,p:Vector2)->Vector2:
	if not fixed_stick(u):return p
	var v=_field.stick
	return Vector2(v.x,v.y)

func travel(u)->float:
	return 65.*(_field.stick.z if fixed_stick(u) else 1.)

func active()->bool:
	return _custom

# Position and scale a whole pre-existing compound graphic as one. Its
# badges, counters and icons keep the same origin. Remap just its own hits.
func begin_group(u,id:String,x:float,y:float)->Array:
	if not _custom:return []
	var v=_field[id]
	var delta=Vector2(v.x-x*v.z,v.y-y*v.z)
	u.draw_set_transform(delta,0.,Vector2.ONE*v.z)
	return [u.hits.size(),delta,v.z]

func end_group(u,frame:Array):
	if frame.is_empty():return
	u.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	for j in range(frame[0],u.hits.size()):
		var b:Rect2=u.hits[j][0]
		u.hits[j][0]=Rect2(frame[1]+b.position*frame[2],b.size*frame[2])

func open(u):
	_refresh(u)
	_editor.open(self,u,sanitize(u.book.prefs.get("touch_layout",{})))
func draw(u):
	_editor.draw(self,u)
func finger(u,idx,pos,down):
	_editor.finger(self,u,idx,pos,down)
func drag(u,idx,pos):
	_editor.drag(self,u,idx,pos)
func cancel(u,idx=-1):
	_editor.cancel(u,idx)
func discard(u):
	_editor.close(u)
