extends "res://overlay.gd"
signal request(kind:String)
var inside=0.0
var blocked=false
var saved_panel=""
var sound_lock=0.0
var guide_return=""
var pending_ip=""
var _pasted=false
var clock_wait=0.0
var _last_touch={}
var _world_taps={}
# A thumb holding grip or jump can still look around on solo climbs.
# A short tap and natural finger jitter must leave the horizon alone.
const ACTION_SLOP=10.
var _button_motion={}
var prev_gallery=""
var stored_photo=false
var dress_from="home"
var return_journal="home"
var photo_clock=0
var prep=0
var incoming_ready=false
var camera_tap=0.0
var safe_menu=true
var slot_known=false
var gallery_entry=false
func setup(j,b,v,l):
	sim=j
	lan=l
	view=v
	book=b
	helm.setup(self)
	lexicon.select(book.prefs.get("language","zh"),view)
	sim.notice.connect(say)
	sim.detail.connect(optional_note)
	book.unlocked.connect(unlock)
	sim.built.connect(_begin)
	sim.finished.connect(func(): change("summary"))
	sim.laughing.connect(func(who):
		if who==sim.id:
			view.watcher=0
			view.landfall=0.
			change("laugh")
	)
	lan.lost.connect(_lost)
	address=lan.local_ips()
	gallery_path=book._base+"_photo.jpg"
	if FileAccess.file_exists(gallery_path):
		var image=Image.new()
		if image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(gallery_path))==OK:
			gallery=ImageTexture.create_from_image(image)
	sim.sound.connect(_buzz)
func _buzz(cue):
	if OS.has_feature("android") and book.prefs.vibe and sim.crew!=null and sim.dispatch!=null and sim.dispatch.bait.contact_sound=="catch" and sim.crew.hands.squeeze>=.319:
		Input.vibrate_handheld(22)
	if OS.has_feature("android") and book.prefs.vibe and cue in ["hurt","camp","stamp","tired"]:
		Input.vibrate_handheld(83 if cue=="hurt" else 38)
func _picture():
	if capture_wait: return
	capture_wait=true
	await RenderingServer.frame_post_draw
	if is_inside_tree() and sim.aboard and sim.photo_left>0 and page=="pause" and not lan.online():
		# Focus changed between scheduling and drawing the frame. Retry the
		# picture once the player resumes, never photograph the pause menu.
		launch_counter=1
	elif is_inside_tree() and sim.aboard and sim.photo_left>0 and DisplayServer.get_name()!="headless":
		var source=get_viewport().get_texture().get_image()
		if source!=null and not source.is_empty():
			if source.get_width()>1480:
				source.resize(1480,roundi(source.get_height()*1480.0/source.get_width()),Image.INTERPOLATE_BILINEAR)
			gallery=ImageTexture.create_from_image(source)
			stored_photo=source.save_jpg(gallery_path,0.90)==OK
			album_flash=0.16
			sim.sound.emit("camera")
	capture_wait=false
func _begin():
	if _pasted:
		_pasted=false
		numeric=""
	pending_ip=""
	post_ui.reset()
	tide_ui.refresh(self)
	cargo_ui.reset()
	address=lan.local_ips()
	first_look=0
	photo_clock=0
	gallery_entry=false
	homing=0.0
	var departed=was_in_port and sim.clock<1.4
	was_in_port=sim.aboard
	launch_counter=0
	item_page=0
	pot_page=0
	if departed and not sim.aboard and sim.r.biome==0 and sim.me.cp==0:
		view.landfall=view.LANDFALL_SECONDS
		sim.sound.emit("surf")
	change("play")
func _lost(reason):
	if sim.running: request.emit("home")
	pending_ip=""
	change("digits" if page=="connecting" and _pasted else "lan")
	say(reason)
func live():
	return page=="play" or page=="photo" or page=="laugh"
func _end_dye(save:bool):
	if _dye_finger<0:return
	_dye_finger=-1
	var value=view.preview_dye
	view.preview_dye=-2
	if save and can_dress() and page=="wardrobe" and dress_tab==3 and value>=0:
		if value!=book.prefs.pigment and not save_preference("pigment",value):_select_dye()
	else:_select_dye()
	queue_redraw()

func _tone_chip(value:int):
	if not can_dress() or page!="wardrobe" or dress_tab!=3:return
	_end_dye(false)
	if value!=book.prefs.pigment:save_preference("pigment",value)
	_select_dye()
	queue_redraw()

func change(p):
	if p=="wardrobe" and not can_dress():return
	_reading=-1
	_windnote=false
	_windbook=false
	post_ui.reset()
	if p!="play":tide_ui.aiming=false
	# Solo inventory pauses the world. Preserve only a physically held
	# climbing finger across that pause, never the stick or a jump tap.
	var crossing=(page=="play" and p=="bag") or (page=="bag" and p=="play")
	var keep=grip if crossing and grip>=0 and _solo_field() and sim.me.wall>=0 else -1
	var hand=crossing and helm.desktop and helm.held.has("grip") and _solo_field() and sim.me.wall>=0 and not lan.online()
	clear_inputs()
	if hand:helm.held.grip=true
	grip=keep
	if page=="lan" and p!="lan": lan.browse(false)
	if p=="lan":
		lan.browse(true)
		host=false
	if p in ["help","settings"] and page not in ["about","bindings","customize"]: guide_return=page
	if p=="help": help_page=0
	if p=="settings" and page!="about": settings_page=0
	if page=="about" and p!="about":
		notice_finger=-1
		notice_lines.clear()
	if p=="passport" and page not in ["album","journal","history","wardrobe","ecology","tides"]: book_from=page
	if p=="journal": return_journal=page
	if p=="wardrobe":
		dress_from=page
		view.wardrobe_angle=0.16
		dress_tab=0
		inspect_accessory=-1
	if p=="home":
		badge_queue.clear()
		stored_photo=false
		saved_panel=""
		view.showcase=false
		host=false
		was_in_port=false
	if p!="play" and page=="play":
		view.watcher=0
		view.landfall=0.0
	view.showcase=p=="wardrobe"
	page=p
	helm.change(self)
	hits.clear()
	queue_redraw()
func clear_inputs():
	helm.reset(self)
	_end_dye(false)
	post_ui.reset()
	joy=-1
	look=-1
	jump=-1
	grip=-1
	tap=false
	stick=Vector2.ZERO
	pressed.clear()
	dressing_finger=-1
	notice_finger=-1
	drag_line=0.0
	_last_touch.clear()
	_world_taps.clear()
	_button_motion.clear()

func _solo_field()->bool:
	return sim!=null and sim.running and not sim.aboard and sim.me!=null and sim.me.solo_footwork

func _drag_action(e:InputEventScreenDrag):
	if page!="play" or not _solo_field() or look!=-1:return
	var pending:Vector2=_button_motion.get(e.index,Vector2.ZERO)
	if not pending.is_finite():
		view.look(e.relative)
		return
	pending+=e.relative
	if pending.length_squared()<=ACTION_SLOP*ACTION_SLOP:
		_button_motion[e.index]=pending
		return
	_button_motion[e.index]=Vector2.INF
	view.look(pending-pending.normalized()*ACTION_SLOP)

func poll():
	if not live() or sim.waiting_start or deck_clock()>0 or (sim.aboard and page=="wardrobe"): return [Vector3.ZERO,false,false,false]
	if page in ["photo","laugh"] or sim.me.lost: return [Vector3.ZERO,false,false,false]
	var d=stick
	if helm.desktop:
		var keys_move=helm.move(self)
		if keys_move!=Vector2.ZERO:d=keys_move
	if d.length()<0.115: d=Vector2.ZERO
	if sim.me!=null:sim.me.reach_yaw=view.yaw
	if sim.crew!=null:sim.crew.hands.yaw=view.yaw
	var trigger=tap
	tap=false
	return [Vector3(d.x,0,d.y).rotated(Vector3.UP,view.yaw),trigger,jump>=0 or helm.held.has("jump"),grip>=0 or helm.held.has("grip")]
func find_hit(p):
	for j in range(hits.size()-1,-1,-1):
		if hits[j][0].has_point(p): return hits[j][1]
	return ""
# World taps are matched at both ends of the gesture. Dragging the camera or
# walking over an object must not consume it, including with a second finger.
const ParcelModel=preload("res://parcels.gd")
func _world_action(pos:Vector2)->String:
	if post_ui.busy():return ""
	if page!="play" or not sim is Object or not sim.running or not view is Node3D or tide_ui.aiming or view.landfall>0:return ""
	var me=sim.me
	if me.down>0 or me.lost or me.did_finish or me.carried_by or sim.cables.riding:return ""
	var carry=sim.pouch
	if is_instance_valid(view.tide_art) and ((sim.aboard and carry.at_table(me.p)) or carry.can_take(sim)):
		var k=view.tide_art.screen_pick(view.cam,pos,sim.aboard)
		if k!="":return k
		if sim.aboard and preload("res://deck_lobby.gd").hits_yacht(view.cam,pos,sim.r.spots[2].p):return "setup"
	if sim.aboard:
		if is_instance_valid(view.guests):return view.guests.pick(sim,view.cam,pos)
		return ""
	if sim.dispatch!=null and is_instance_valid(view.post_art):
		var choice=view.post_art.pick(sim,view.cam,pos)
		if choice!="":return choice
	if sim.is_camp() and view.world.aims_at_stove(view.cam,pos,me.ground):return "cook"
	var tile=sim.cargo.nearby(sim)
	if tile>=0:
		var k=cargo_ui.pick(self,pos,tile)
		if k!="":return k
	var loot=sim.reachable_loot
	if loot>=0 and view.drops.has(loot) and not sim.taken.has(loot):
		if _hits_drop(view.drops[loot],view.cam,pos):return "pick|"+str(loot)
	if sim.wildlings!=null and is_instance_valid(view.wildling_art):return view.wildling_art.pick(sim,view.cam,pos)
	return ""

# Failing this ray test only rules out that one drop. A thermos behind
# the player's head must not cancel the touch on a visible animal.
func _hits_drop(obj,cam,pos:Vector2)->bool:
	if not is_instance_valid(obj) or not obj is ParcelModel or not obj.is_visible_in_tree():return false
	var mesh=obj.model
	if not is_instance_valid(mesh) or mesh.mesh==null:return false
	var bounds=mesh.mesh.get_aabb()
	var q=mesh.to_global(bounds.get_center())
	if cam.is_position_behind(q):return false
	# Accept both the minimum fingertip radius and the end of a long handle.
	var eye=cam.project_ray_origin(pos)
	return cam.unproject_position(q).distance_to(pos)<46. or bounds.grow(.029).intersects_segment(mesh.to_local(eye),mesh.to_local(eye+cam.project_ray_normal(pos)*12.))!=null

func _wildling_aim()->String:
	if page!="play" or sim.wildlings==null or sim.me.ground<0 or sim.me.wall>=0 or sim.me.v.length_squared()>.48*.48:return ""
	# During a scene transition or a simulation-only replay there is no
	# screen ray. Preserve the grip gesture instead of inventing a target.
	if not is_inside_tree() or not view is Node3D or not view.is_inside_tree():return ""
	var action=_world_action(get_viewport().get_visible_rect().size*.5)
	return action if action.begins_with("gather|") or action.begins_with("nestcall|") or action.begins_with("ground|") or action.begins_with("scoop|") or action.begins_with("wing|") else ""

# A platform cancel is never a tap. An interrupted Android gesture can
# also hand the same slot back to a different control without a release.
# Release only that finger: a climber may still be holding the other hand.
func _cancel_finger(idx:int):
	if idx==_dye_finger:_end_dye(false)
	if idx<0:return
	if post_ui.tracking(idx):post_ui.reset()
	if notice_finger==idx:
		notice_finger=-1
		drag_line=0.
	if dressing_finger==idx:dressing_finger=-1
	if joy==idx:
		joy=-1
		stick=Vector2.ZERO
	if look==idx:look=-1
	if grip==idx:grip=-1
	if jump==idx:
		jump=-1
		tap=false
	pressed.erase(idx)
	_world_taps.erase(idx)
	_button_motion.erase(idx)
	_last_touch.erase(idx)

func finger(idx,pos,down):
	if page=="customize":
		helm.layout.finger(self,idx,pos,down)
		return
	if deck_clock()>0 or (live() and sim.waiting_start): return
	_button_motion.erase(idx)
	if down:
		_cancel_finger(idx)
		if page=="about" and info_tab>0 and absf(pos.x-X)<460 and pos.y>Y-152 and pos.y<Y+202:
			notice_finger=idx
			drag_line=0.0
			return
		if page=="play" and view.landfall>0.0:
			view.landfall=0.0
			hits.clear()
		if page=="wardrobe" and pos.x>left+615:
			dressing_finger=idx
			return
		if page=="photo":
			look=idx
			_last_touch[idx]=pos
			return
		var k=find_hit(pos)
		if k in ["dye_hue","dye_field"]:
			_tone_touch(idx,pos,k)
			return
		if k==post_ui.PRESS:
			post_ui.begin(self,idx,pos)
			return
		if k=="jump":
			jump=idx
			tap=true
		elif k=="grip":
			grip=idx
			var aim=_wildling_aim()
			if aim!="":_world_taps[idx]=[pos,aim,Time.get_ticks_msec(),"hand"]
		elif k=="" and page=="play":
			var world_key="" if helm.layout.fixed_stick(self) and helm.layout.joystick(self,pos) else _world_action(pos)
			if world_key!="":_world_taps[idx]=[pos,world_key,Time.get_ticks_msec()]
			if joy==-1 and helm.layout.joystick(self,pos):
				joy=idx
				origin=helm.layout.origin(self,pos)
				stick=Vector2.ZERO
			elif look==-1: look=idx
		if k: pressed[idx]=k
	else:
		if idx==_dye_finger:
			_tone_drag(pos)
			_end_dye(true)
			return
		if post_ui.tracking(idx):
			post_ui.finish(self,idx,pos)
			return
		if notice_finger==idx: notice_finger=-1
		if dressing_finger==idx: dressing_finger=-1
		if joy==idx:
			joy=-1
			stick=Vector2.ZERO
		if look==idx:
			look=-1
			if page=="photo" and _last_touch.has(idx) and pos.distance_to(_last_touch[idx])<12:
				change("play")
			_last_touch.erase(idx)
		if _world_taps.has(idx):
			var contact=_world_taps[idx]
			_world_taps.erase(idx)
			if contact.size()==4:
				if pos.distance_to(contact[0])<12. and Time.get_ticks_msec()-contact[2]<320 and find_hit(pos)=="grip" and _wildling_aim()==contact[1]:activate(contact[1])
			elif pos.distance_to(contact[0])<16. and find_hit(pos)=="" and _world_action(pos)==contact[1]:
				activate("pact|high" if contact[1]=="pact|low" and Time.get_ticks_msec()-contact[2]>=400 else contact[1])
		if jump==idx: jump=-1
		if grip==idx: grip=-1
		if pressed.has(idx):
			var k=pressed[idx]
			pressed.erase(idx)
			if find_hit(pos)==k and k not in ["jump","grip"]: activate(k)
func _input(e):
	if not book:return
	if helm.handle(self,e):return
	if page=="customize":
		if e is InputEventScreenTouch and e.canceled:
			helm.layout.cancel(self,e.index)
			return
		if e is InputEventScreenDrag:
			helm.layout.drag(self,e.index,e.position)
			return
	if e is InputEventScreenTouch and e.canceled:
		_cancel_finger(e.index)
		return
	if live() and sim.waiting_start:return
	if e is InputEventScreenTouch:
		finger(e.index,e.position,e.pressed)
	elif e is InputEventMouseButton and page=="about" and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: shift_notice(3)
		elif e.button_index==MOUSE_BUTTON_WHEEL_UP: shift_notice(-3)
	elif e is InputEventScreenDrag:
		if e.index==_dye_finger:
			_tone_drag(e.position)
			return
		post_ui.move(e.index,e.position)
		if _world_taps.has(e.index) and e.position.distance_to(_world_taps[e.index][0])>=16.:_world_taps.erase(e.index)
		if page=="about" and notice_finger==e.index:
			drag_line-=e.relative.y/23.0
			if absf(drag_line)>=1:
				shift_notice(int(drag_line))
				drag_line-=int(drag_line)
		elif joy==e.index:
			stick=((e.position-origin)/helm.layout.travel(self)).limit_length(1)
		elif e.index==dressing_finger and page=="wardrobe": view.wardrobe_angle+=e.relative.x*0.013
		elif look==e.index and live(): view.look(e.relative)
		elif grip==e.index or jump==e.index:_drag_action(e)
	elif e is InputEventKey and e.pressed and not e.echo:
		if deck_clock()>0: return
		if view.landfall>0:
			view.landfall=0
			return
		if e.keycode==KEY_ESCAPE: back()
		elif page=="digits":
			if new_ip and e.ctrl_pressed and e.keycode==KEY_V:activate("paste")
			elif e.keycode in [KEY_ENTER,KEY_KP_ENTER]: activate("oknum")
			elif e.keycode==KEY_BACKSPACE: activate("num|退格")
			elif e.unicode>=48 and e.unicode<=57 or e.unicode==46 or (new_ip and e.unicode==58): activate("num|"+String.chr(e.unicode))

func back():
	if page=="bindings":helm.keys.back(self);return
	if page=="customize":helm.layout.discard(self);return
	if helm.belt.active():helm.belt.cancel(self);return
	if post_ui.busy():
		post_ui.reset()
		hits.clear()
		return
	if page=="laugh":
		sim.skip_laugh()
		change("summary" if sim.me.did_finish else "play")
		return
	if not book or deck_clock()>0: return
	if tide_ui.aiming:
		tide_ui.aiming=false
		return
	match page:
		"rig","pouch","tides","galley":tide_ui.action(self,"tideback")
		"play": change("pause" if not sim.me.did_finish else "summary")
		"settings","help": change(guide_return if guide_return else "home")
		"about": change("settings")
		"home": request.emit("exit")
		"setup","bell": change("play")
		"ranks": change("setup")
		"passport": change(book_from if book_from in ["home","play","pause"] else "home")
		"journal": change(return_journal if return_journal in ["passport","play","pause","exhibit"] else "home")
		"wardrobe": change(dress_from if dress_from in ["passport","home","play"] else "home")
		"album","history","ecology": change("passport")
		"lan": change("home")
		"digits":
			numeric=""
			_pasted=false
			change("lan" if new_ip else "setup")
		"connecting":
			lan.close()
			pending_ip=""
			change("digits" if _pasted else "lan")
		"summary": change("play")
		"confirm": change("bell")
		"quitroom": change(saved_panel)
		_: change("play" if sim.running else "home")
func roll():
	if seed_mode==0:
		var old=code
		var n=randi_range(1000000,9999999)
		if n==R.visible_code(old): n=1000000+posmod(n-999999,9000000)
		code=R.voyage(n,R.kind_of(old),R.rank_of(old))
	elif seed_mode==1:
		code=R.todays_voyage(R.kind_of(code),R.rank_of(code))
	else:
		new_ip=false
		numeric=""
		change("digits")

func start(resume=false):
	lan.browse(false)
	if host:
		var err=lan.host()
		if err!=OK:
			if page=="lan": lan.browse(true)
			say("房间开启失败，端口可能正被使用")
			return
	else: lan.close()
	if resume: sim.start(code,mode,false,true)
	else: sim.board(code,mode,seed_mode==1)
func countdown():
	if not sim.aboard or sim.id!=1: return
	if sim.ring_bell():
		timer=0
		badge_time=0
		change("play")

func _clipboard_text()->String:
	return DisplayServer.clipboard_get()

func _paste_host():
	if page!="digits" or not new_ip:return
	var raw=_clipboard_text()
	var target=preload("res://lan.gd").endpoint(raw)
	if target.is_empty() or raw!=raw.strip_edges():
		say("请粘贴 IP 或域名:端口")
		return
	numeric=target.address+(":"+str(target.port) if ":" in raw else "")
	_pasted=true

func connect_ip(ip):
	if preload("res://lan.gd").endpoint(ip).is_empty():
		say("请检查房主地址和端口")
		return
	change("connecting")
	pending_ip=ip
	clock_wait=14.0
	# A pasted endpoint is a draft for this join only.
	if not _pasted:book.prefs.ip=ip
	var err=lan.join_room(ip)
	if err!=OK:
		pending_ip=""
		change("digits" if _pasted else "lan")
		say("无法连接到这个地址")

# Commit before redrawing a new outfit or announcing a shortcut. A guest
# or a second desktop window can still hold an earlier passport revision.
func save_preference(key:String,value)->bool:
	if key=="language" and (page!="settings" or value not in ["zh","en"]):return false
	if key in ["style","hat","gear","pigment","nickname"] and (page!="wardrobe" or not can_dress()):return false
	if key=="pigment" and (not value is int or value< -1 or value>0xffffff):return false
	if key in ["hat","gear"] and (not value is int or not book.accessory_open(key,value)):return false
	var known=book.prefs.has(key)
	var prior=book.prefs.get(key)
	book.prefs[key]=value
	var error=book.save()
	if error==OK:return true
	if known:book.prefs[key]=prior
	else:book.prefs.erase(key)
	say("未保存，"+sim._save_error(error))
	return false

func activate(k):
	if deck_clock()>0 or (live() and sim.waiting_start): return
	sim.sound.emit("click")
	var arg=k.get_slice("|",1)
	var idx=int(arg) if arg.is_valid_int() else int(k.right(1)) if k.right(1).is_valid_int() else 0

	match k.get_slice("|",0):
		"bindings","customize":
			if page=="settings":change(k)
		"bind":helm.keys.action(self,k)
		"nestcall":
			if page=="play" and sim.dispatch!=null and arg.is_valid_int() and is_instance_valid(view.post_art):
				view.post_art.roost.answer(sim,idx)
		"windnote":
			if page=="summary" and sim.dispatch!=null and not sim.dispatch.bait.letter.receipts.is_empty():
				_windnote=not _windnote
				queue_redraw()
		"windbook":
			if page=="ecology":
				_windbook=not _windbook
				queue_redraw()
		"letter":
			# The ledger stays immutable. Opening any of the four signed
			# replies can never deliver a gift or switch to the next leg.
			if page=="summary" and arg.is_valid_int() and sim.dispatch!=null:
				if not sim.dispatch.reply_at(idx).is_empty():
					_reading=idx
					_windnote=false
					queue_redraw()
		"homebird":
			if page=="play" and is_instance_valid(view.guests):view.guests.greet(sim,idx)
		"post":
			post_ui.action(self,k)
			hits.clear()
		"kit","tideback","packit","equip","pact","ppick","pshift":tide_ui.action(self,k)
		"seal","recipient":cargo_ui.activate(self,k)
		"pick":sim.pick_supply(idx)
		"ground":
			if page=="play" and sim.crew!=null and not post_ui.busy() and sim.dispatch.bait.hands(sim):
				sim.command("ground",{"owner":idx,"key":int(k.get_slice("|",2))})
		"scoop","wing":
			if page=="play" and arg.is_valid_int() and sim.dispatch!=null and not post_ui.busy():
				var b=sim.dispatch.bait
				if k.begins_with("scoop|"):b.scoop(sim,idx)
				else:b.letter.take(sim,b,idx)
		"gather":
			if page=="play" and sim.wildlings!=null and arg.is_valid_int():sim.wildlings.take(sim,idx)
		"pause","play","lan","help","settings","journal","summary","photo","call","perks","passport","history","bell": change(k)
		"wardrobe":
			change("wardrobe")
		"cook":
			if not sim.aboard:preload("res://inventory.gd").action(self,"pot",0)
		"setup":
			if sim.aboard:
				mode=sim.r.mode
				code=sim.r.code
				seed_mode=1 if sim.daily else (0 if R.is_relay(code) or R.is_official(code) else 2)
				change("setup")
		"apply":
			if sim.id==1 and sim.set_voyage(code,mode,seed_mode==1):
				view.ship_marker=3
				change("play")
		"toggle_ready":
			if sim.aboard and sim.id!=1:
				sim.set_ready(not sim.is_ready(sim.id))
				change("play")
		"locked": say("航线由房主选择")
		"historycode":
			if sim.aboard and sim.id==1 and idx<book.voyages.size():
				var voyage=book.voyages[idx]
				mode=voyage.mode
				seed_mode=2
				code=voyage.code
				change("setup")
		"wild": zone_focus=clampi(idx,0,10)
		"ecology": change(k)
		"album":
			if gallery!=null: change(k)
			else: say("敲响船头钟，和朋友合个影吧")
		"pigment":
			if arg.is_valid_int() and idx>=0 and idx<TINT_TRAY.size():_tone_chip(TINT_TRAY[idx])
		"original":_tone_chip(-1)
		"dresstab":
			if not can_dress() or page!="wardrobe":return
			if arg.is_valid_int() and idx>=0 and idx<=3 and idx!=dress_tab:
				_end_dye(false)
				if idx==3:_select_dye()
				# Identical accessory slot IDs are reused across hats and gear.
				pressed.clear()
				hits.clear()
				dress_tab=idx
				inspect_accessory=-1
				queue_redraw()
		"acc":
			if page!="wardrobe" or dress_tab not in [1,2] or not arg.is_valid_int():return
			var kind="hat" if dress_tab==1 else "gear"
			if idx<0 or idx>=(R.HATS.size() if kind=="hat" else R.GEARS.size()):return
			inspect_accessory=idx
			if book.accessory_open(kind,idx):
				save_preference(kind,idx)
			queue_redraw()
		"back": back()
		"more":
			if help_page==manual_pages().size()-1: back()
			else: help_page+=1
		"prev": help_page=maxi(0,help_page-1)
		"awardprev": award_page=posmod(award_page-1,8)
		"awardnext": award_page=(award_page+1)%8
		"solo","host":
			host=k=="host"
			seed_mode=0
			mode=1
			code=R.voyage(1,1)
			roll()
			start()
		"start":
			if not sim.all_ready(): say("等队友点准备，再敲钟")
			elif book.has_run(lan.online()): change("confirm")
			else: countdown()
		"replace": countdown()
		"resume","roomresume":
			host=k=="roomresume"
			start(true)
		"next": sim.next_stage()
		"reroll": roll()
		"mode0","mode1","mode2":
			mode=idx
			if mode!=2 and R.rank_of(code)>0:
				code=R.voyage(code,1)
				say("已取消进阶挑战")
		"trip":
			if sim.id==1 and idx in [0,1,2]:
				code=R.voyage(code,idx,R.rank_of(code))
				if seed_mode==1: roll()
		"ranks": change("ranks")
		"rank":
			if sim.id==1:
				if idx>0: mode=2
				code=R.voyage(code,1,idx)
				if seed_mode==1: roll()
				change("setup")
		"seed0","seed1":
			seed_mode=idx
			roll()
		"seed2","code","ip":
			# Commit the selected mode only when a valid number is confirmed.
			new_ip=k=="ip"
			_pasted=false
			numeric=book.prefs.ip if new_ip else ("" if k=="seed2" else str(R.visible_code(code)))
			change("digits")
		"via":
			lan.cycle_room(arg)
			hits.clear()
			queue_redraw()
		"room": connect_ip(arg)
		"paste":_paste_host()
		"erase":
			numeric=""
			_pasted=false
		"num":
			if arg=="清空": numeric=""
			elif arg=="退格": numeric=numeric.left(maxi(0,numeric.length()-1))
			elif numeric.length()<((259 if _pasted else 21) if new_ip else 8):
				if arg.length()==1 and arg>="0" and arg<="9":numeric+=arg
				elif new_ip and ":" not in numeric:
					if arg=="." and numeric.count(".")<3:numeric+="."
					elif arg==":" and (_pasted or numeric.count(".")==3):numeric+=":"
		"oknum":
			if new_ip: connect_ip(numeric)
			elif numeric.is_valid_int() and int(numeric)>0 and int(numeric)<R.KIND_UNIT:
				code=R.voyage(int(numeric),R.kind_of(code),R.rank_of(code))
				seed_mode=2
				change("setup")
			else: say("请输入 1 到 8 位正整数")
		"language":
			if page!="settings" or k not in ["language|en","language|zh"]:return
			if book.prefs.language!=arg and save_preference("language",arg):
				lexicon.select(arg,view)
				pressed.clear()
				hits.clear()
				queue_redraw()
		"pref":
			if save_preference(arg,k.ends_with("1")):request.emit("prefs")
		"graphics":
			if page!="settings" or settings_page!=2:return
			var old=book.prefs.duplicate()
			var value=k.get_slice("|",2)
			if not value.is_valid_int() or not FieldQuality.select(book.prefs,arg,int(value)):return
			if old==book.prefs and book.last_error==OK:return
			if book.save()==OK:
				request.emit("prefs")
			else:
				book.prefs.merge(old,true)
				say("未保存，"+sim._save_error(book.last_error))
			hits.clear()
			queue_redraw()
		"cfg":
			settings_page=clampi(idx,0,2)
			pressed.clear()
			hits.clear()
			queue_redraw()
		"about":
			license_section(0)
			change("about")
		"legal": license_section(idx)
		"legal_prev": shift_notice(-NOTICE_ROWS)
		"legal_next": shift_notice(NOTICE_ROWS)
		"zoommin","zoomadd":
			save_preference("zoom",clampf(book.prefs.zoom+(-0.1 if k=="zoommin" else 0.1),0.75,1.48))
		"sensmin","sensadd":
			save_preference("sensitivity",clampf(book.prefs.sensitivity+(-0.2 if k=="sensmin" else 0.2),0.4,2.0))
		"coat0","coat1","coat2","coat3","coat4","coat5","coat6","coat7":
			if page!="wardrobe" or dress_tab!=0:return
			if book.stats.get("stamps",0)>=R.UNLOCK[idx]:
				save_preference("style",idx)
			else: say("收集 %d 枚邮票解锁"%R.UNLOCK[idx])
		"nickback","nicknext":
			save_preference("nickname",posmod(book.prefs.nickname+(1 if k=="nicknext" else -1),J.TAGS.size()))
		"retry":
			if sim.me.did_finish:
				change("summary")
				return
			if sim.me.passenger or sim.me.carried_by:
				sim.command("drop",{})
				change("play")
				return
			if sim.aboard: sim.me.spawn(sim.r.main[0])
			else: sim.retry()
			change("play")
			view.center()
		"exhibit":
			if near_exhibit()==idx:
				show_item=idx
				change("exhibit")
		"ex_journal":
			award_page=[1,4,3,5,0,7][show_item]
			change("journal")
		"museum":
			if sim.aboard:
				view.ship_marker=4
				view.center()
				homing=12.0
		"upstairs":
			if sim.aboard:
				view.ship_marker=2
				view.center()
				homing=10.0
		"cabinet":
			if sim.aboard and sim.r.near_cabinet(sim.me.p)==idx:
				award_page=idx
				change("journal")
		"center":
			if sim.aboard and sim.r.near_spot(sim.me.p,3.25)==view.ship_marker and view.ship_marker!=4: view.ship_marker=3
			view.center()
		"reach":
			sim.reach()
		"cable": sim.cables.interact(idx)
		"secure":
			if not sim.wild.interact(idx):say("距离太远或未站稳")
		"collect_post":
			if not sim.pick_express(): say("暂时够不到急件")
		"laugh":
			if sim.running and page in ["team","call","play","summary"]:
				if page in ["call","team"]:change("play")
				sim.command("laugh",{})
		"showteam": change("team")
		"bag","turnbag","box","bpage","item","equipment","fast","use","give","senditem","castfood","discard","store","retrieve","storeall","takeall","lightpack","pot","turnpot","readyturn":
			preload("res://inventory.gd").action(self,k,idx)
		"sling":
			# Finger down on rock, finger up after landing must never place a rope.
			if sim.me.wall>=0 and sim.available_rope()<0:sim.use_item(2)
		"ribbon":
			if page!="play" or sim.dispatch==null or idx!=sim.dispatch.cast.serial():return
			if not sim.me.sling.active and sim.available_rope()==0:sim.me.join_rope(0)
		"rope":
			# Don't consume a pin when the highlighted line is temporarily unusable.
			if sim.me.sling.active or not sim.me.can_grip_rope():return
			var target=sim.available_rope()
			if target>=0: sim.me.join_rope(target)
			else: sim.use_item(2)
		"snack": preload("res://inventory.gd").action(self,k,idx)
		"perk":
			sim.choose(idx)
			change("play")
		"recipe","cook0","cook1","cook2","cook3": preload("res://inventory.gd").action(self,k,idx)
		"ping0","ping1","ping2","ping3","ping4","ping5":
			sim.ping(idx)
			change("play")
		"save","revive":
			sim.command("revive",{"target":idx if k.begins_with("save") else sim.nearest(4.85,true)})
			change("play")
		"accept":
			if sim.offers.has(sim.id): sim.command("accept",{"target":sim.offers[sim.id].actor})
		"pull","carry":
			sim.reach(idx,k.begins_with("carry"))
			change("play")
		"drop": sim.command("drop",{})
		"leave":
			if lan.online() and sim.id==1 and sim.players.size()>1:
				saved_panel=page
				change("quitroom")
			else: request.emit("home")
		"quit": request.emit("home")
		"send_wind":
			if sim.me.lost and sim.guide_cd<=0.:
				if not sim.guide(): say("下一位队友在等你，切换跟随试试")
		"next_gull":
			var options=sim.watchable()
			if not options.is_empty(): sim.follow_gull(options[(options.find(sim.gull_target)+1)%options.size()])
		"watch":
			change("play")
			var list=sim.watchable()
			view.watcher=list[0] if list else 0
			view.yaw=0.0 if view.watcher else PI
			view.pitch=-0.16
		"cycle_watch":
			var others=sim.watchable()
			if not others.is_empty(): view.watcher=others[(others.find(view.watcher)+1)%others.size()]
		_: pass

func _process(dt):
	if post_ui.busy():post_ui.tick(self,dt)
	if view and view is Node3D:view.sight_pad=page=="play" and tide_ui.aiming
	if not book: return
	helm.tick(self,dt)
	age+=dt
	timer-=dt
	if page!="photo" and deck_clock()<=0 and view.landfall<=0.0:
		badge_time-=dt
		if badge_time<=0 and not badge_queue.is_empty(): next_badge()
	if page=="laugh" and not sim.laughs.has(sim.id):change("summary" if sim.me.did_finish else "play")
	if page=="play":
		if view.landfall>0.0: view.landfall=maxf(0.0,view.landfall-minf(dt,0.1))
		album_flash=maxf(0,album_flash-dt)
	homing=maxf(0.0,homing-dt)
	if sim.running and sim.aboard and sim.photo_left<=0.:
		if sim.r.in_museum(sim.me.p) and not sim.r.on_stairs(sim.me.p):
			if not gallery_entry:
				gallery_entry=true
				homing=0
				view.ship_marker=2
				if book.stats.get("museum",0)<1:
					book.mark("museum")
					sim.persist()
		else: gallery_entry=false
	if sim.running and deck_clock()>0:
		if page!="play": change("play")
		timer=0
		if not launch_counter:
			sim.sound.emit("bell")
			launch_counter=1
		if deck_clock()<1.24 and launch_counter==1:
			launch_counter=2
			_picture()
	elif sim.photo_left<=0.:
		launch_counter=0
	if page=="connecting":
		clock_wait-=dt
		if clock_wait<0:
			lan.close()
			_lost("连接超时，请检查房主地址和网络")
	if sim.running and (sim.me.down>0 or sim.me.lost) and page not in ["play","pause","quitroom","settings","about","help","bindings","customize"]:
		change("play")
	queue_redraw()

func _draw():
	if not book or not sim: return
	measure()
	if (not sim.running or sim.me==null or sim.r==null) and page in ["play","pouch","rig","galley","exhibit","bell","setup","ranks","pause","summary","team","call","bag","cook","perks","quitroom","confirm"]: return
	if page=="laugh" and sim.running:
		if helm.desktop and helm.clean:return
		button("back",right-154,bottom-80,141,54,"看结算" if sim.me.did_finish else "收起",GLASS,LIGHT,20)
		return
	if page=="play" and view.landfall>0.0:
		landfall_shot()
		return
	match page:
		"home": home()
		"passport": passport_page()
		"rig","pouch","tides","galley": tide_ui.draw(self)
		"history": history_page()
		"ecology": ecology_page()
		"album": album_page()
		"exhibit": exhibit_panel()
		"bell": bell_page()
		"setup": journey_setup()
		"ranks": rank_page()
		"lan": lan_page()
		"digits": numbers()
		"wardrobe": costume()
		"journal": journal()
		"settings": prefs()
		"bindings": helm.keys.draw(self)
		"customize": helm.layout.draw(self)
		"about": about_page()
		"help": guide()
		"pause": pause_page()
		"summary": summary()
		"team": team_page()
		"call": signals_page()
		"play":
			if helm.desktop:
				helm.hud.draw(self)
				hits.clear()
				if helm.clean:return
			else:play()
		"photo": return
		"bag": pack_page()
		"cook": camp_page()
		"perks": perks_page()
		"connecting":
			modal(680,305,"正在寻找队伍")
			ct(X,Y,"正在查找房主地址" if lan.resolving() else "连接 "+address_label(pending_ip,23,490)+" ...",23,TEAL)
			button("back",X-125,Y+52,250,56,"取消",LIGHT)
		"confirm","quitroom":
			modal(680,346,"开启新邮路？" if page=="confirm" else "结束本次组队？")
			ct(X,Y-30,("会替换上次建房的营地存档。" if lan.online() else "会替换上次单人营地存档。") if page=="confirm" else "房间将关闭，队友会断开连接。",23,INK)
			ct(X,Y+16,"徽章、服装、邮票和纪录都会保留。" if page=="confirm" else "下次可以从营地重新建房。",20,MID)
			button("back",X-294,Y+70,280,60,"取消",LIGHT)
			button("replace" if page=="confirm" else "quit",X+12,Y+70,282,60,"确认出发" if page=="confirm" else "存档并退出",GOLD)
	if page!="play" or deck_clock()<=0: toasty()
