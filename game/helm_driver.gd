extends RefCounted
const Keys=preload("res://helm_keys.gd")
const Layout=preload("res://touch_layout.gd")
const MOUSE=4096
var desktop=not (OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile"))
var keys=Keys.new()
var layout=Layout.new()
var belt=preload("res://helm_belt.gd").new()
var actions=preload("res://helm_actions.gd").new()
var hud=preload("res://helm_hud.gd").new()
var held={}
var clean=false
var focused=true
var cursor_press=false
var mouse_down=false
var captured=false
var skip_warp=false
var recapture=false
var quiet=false

func setup(u):
	keys.load_keys(u.book.prefs.get("keymap",{}))
	# Headless tests and offscreen preview windows must never capture the OS mouse.
	quiet=DisplayServer.get_name()=="headless" or (OS.has_feature("editor") and OS.get_environment("TS_OUT")!="")

func focus(u,on:bool):
	focused=on
	if not on:
		recapture=desktop and u.page=="play" and u.lan.online()
		keys.cancel()
		u.clear_inputs()
	sync_cursor(u)

func reset(u):
	held.clear()
	actions.reset()
	belt.cancel(u)
	cursor_press=false
	mouse_down=false
	layout.cancel(u)

func change(u):
	if u.page=="bindings":keys.begin()
	if u.page=="customize":layout.open(u)
	if u.page!="play":recapture=false
	if u.page in ["home","summary"]:clean=false
	sync_cursor(u)

func sync_cursor(u):
	var want=desktop and focused and not recapture and (u.page=="play" or u.page=="photo") and not held.has("cursor") and not u.sim.waiting_start and u.deck_clock()<=0.
	if captured==want:return
	captured=want
	skip_warp=want
	if not quiet and u.is_inside_tree():
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if want else Input.MOUSE_MODE_VISIBLE

func tick(u,dt:float):
	if not desktop:return
	sync_cursor(u)
	if u.page!="play" or not u.sim.running:return
	if not u.sim.aboard:
		belt.tick(u,dt)
		if u.tide_ui.aiming:
			var j=u.sim
			var p=j.pouch
			var ctx=u.context_key()
			if "float" not in p.slots or not p.nearby(j,j.id) or j.clock<p.reload_at or j.me.down>0 or j.me.lost or j.me.did_finish or (not ctx.is_empty() and ctx[0] in actions.AID):u.tide_ui.aiming=false
	hud.tick(u,dt)

func move(u)->Vector2:
	var delta=Vector2(int(held.has("right"))-int(held.has("left")),int(held.has("backward"))-int(held.has("forward")))
	if delta.length_squared()==0:return delta
	u.view.landfall=0.
	var p=u.sim.me
	# Full joystick range for sprint, climbing and airborne corrections.
	var speed=1. if held.has("sprint") or held.has("grip") or p.wall>=0 or p.ground<0 or p.rope>=0 else .72
	return delta.normalized()*speed

func _screen_mouse(u,e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if not e.pressed and not mouse_down:return
		mouse_down=e.pressed
		u.finger(MOUSE,e.position,e.pressed)
	elif e is InputEventMouseMotion and mouse_down:
		var drag=InputEventScreenDrag.new()
		drag.index=MOUSE
		drag.position=e.position
		drag.relative=e.relative
		u._input(drag)

func handle(u,e)->bool:
	if not desktop:return false
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		return u.page in ["play","photo"] or e.device==InputEvent.DEVICE_ID_EMULATION
	if not (e is InputEventMouse or e is InputEventKey):return false
	if u.page=="bindings" and keys.listen(u,e):return true
	if e is InputEventMouseMotion:
		if captured:
			if skip_warp:
				skip_warp=false
				if e.relative.length_squared()>22500.:return true
			if u.view.landfall<=0. and u.deck_clock()<=0. and not u.sim.waiting_start:
				var delta=e.screen_relative
				if delta==Vector2.ZERO:delta=e.relative
				if delta.is_finite():u.view.look(delta*.55)
		elif u.page not in ["play","photo"]:_screen_mouse(u,e)
		return true
	if e is InputEventKey and e.echo:return true
	var mouse=e is InputEventMouseButton
	var code:int=-int(e.button_index) if mouse else e.keycode
	var action:String=keys.reverse.get(code,"")
	var down:bool=e.pressed
	if u.page not in ["play","photo"]:
		if not down and action=="grip":held.erase("grip")
		if mouse:
			if u.page=="about" and code in [-4,-5]:return false
			_screen_mouse(u,e)
			return true
		if u.page=="digits":return false
		if down and code==KEY_ESCAPE:u.back()
		elif down and action=="fullscreen":fullscreen(u)
		elif down and (action=="pause" and u.page in ["pause","laugh"] or action==u.page and u.page in ["team","bag","passport"] or action=="signal" and u.page=="call" or action=="pouch" and u.page=="pouch"):u.back()
		return true
	if not focused or u.deck_clock()>0 or u.sim.waiting_start:return true
	if recapture:
		if down and mouse:recapture=false;sync_cursor(u)
		elif down and code==KEY_ESCAPE:u.back()
		return true
	if not down:
		if mouse and code==-1 and cursor_press:
			cursor_press=false
			if held.has("cursor"):actions.release(u,e.position)
			return true
		if not held.has(action):return true
		held.erase(action)
		if action=="cursor":
			actions.reset()
			cursor_press=false
			sync_cursor(u)
		elif action=="throw" and belt.active():belt.release(u)
		elif action=="act":actions.release(u,Vector2(u.X,u.Y))
		return true
	if u.view.landfall>0:u.view.landfall=0.;return true
	if code==KEY_ESCAPE or action=="pause":
		if belt.active():belt.cancel(u)
		else:u.back()
		return true
	if action=="fullscreen":fullscreen(u);return true
	if u.page=="photo":
		if action=="clean" or (mouse and code==-1):u.change("play")
		return true
	if mouse and held.has("cursor"):
		if code==-1 and not u.post_ui.busy():
			cursor_press=true
			actions.begin(u,e.position)
		return true
	if action=="" or held.has(action):return true
	if code not in [-4,-5]:held[action]=true
	if action=="cursor":
		actions.reset()
		sync_cursor(u)
		return true
	if belt.active() and action in ["act","mail","protect","nest","rope","other","pouch","meal"]:return true
	if action=="grip" and (u.post_ui.aiming() or u.tide_ui.aiming):
		held.erase(action)
		if not belt.active():actions.interact(u)
		return true
	actions.perform(u,action)
	return true

func fullscreen(u):
	if quiet or not u.is_inside_tree():return
	var win=u.get_window()
	win.mode=Window.MODE_WINDOWED if win.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN
	skip_warp=true
