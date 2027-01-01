extends Node
const R = preload("res://ridge.gd")
const Massif = preload("res://massif.gd")
const Deck = preload("res://deck.gd")
const Ledger = preload("res://lan_ledger.gd")
const Reunion = preload("res://lan_reunion.gd")
const Pilot = preload("res://pilot.gd")
const Rescue = preload("res://lan_rescue.gd")
const ItemRoutes = preload("res://item_routes.gd")
const Express = preload("res://express.gd")
const Field = preload("res://hazard_field.gd")
const Cables=preload("res://mail_cables.gd")
const PostKit=preload("res://post_kit.gd")
const Dispatch=preload("res://post_route.gd")
const Paths = preload("res://lan_paths.gd")
const Store = preload("res://inventory_store.gd")
const Pouch=preload("res://tide_pouch.gd")
const DECK_COMMANDS=["laugh","laugh_stop","ping","offer","accept","drop","pouch"]
var pouch=Pouch.new()
const Cargo=preload("res://tide_cargo.gd")
var cargo=Cargo.new()
# Only a used stirrup can be recovered after a solo fall. A persistent
# anchor, a manual retreat, an old save or an unspent item cannot mint one.
var _recover_pin=-1
var _accident=false
var lines=preload("res://frog_lines.gd").new()
const CALLS = ["跟我来","需要帮助","等一等","这里有路","一起合影","好样的"]
const TAGS = ["奶蛙","松果","铃铛","风车","布丁","栗子","橘子","月饼","团子","雪宝","阿蓝","小满"]
signal notice(text:String)
signal detail(text:String)
signal sound(name:String)
signal built
const Joy=preload("res://courier_joy.gd")
var laughs={}
signal laughing(who:int)
signal laugh_ended(who:int)
signal finished
signal refresh
signal reset_camera
signal cut
var lan
var book
var r
var me
var id = 1
var running = false
# A transport error closes the socket before the menu saves the run.
var _hosting_run=false
var session = ""
var clock = 0.0
var total = 0.0
var altitude = 0.0
var target = 0.0
var fog_clock = 0.0
var fog_cp = 0
var fog = -9999.0
# Local relief after a respawn never rewinds a teammate's clock.
var _shelter_cp=-1
var _shelter_rise=0.0
var _shelter_seconds=0.0
var _cloud_speed=0.0
var _climb_until=-1.0
# Per-player progress for a single route. Never copy another
# player's progress in a host snapshot or a late join.
var _tasks={}
var _tide_cp=-1
var _cross_id=-1
var _cross_side=0
var _cross_last=0.0
var _cross_middle=false
var local_falls = 0
var stamps = 0
var daily = false
var taken = {}
var express:Array=[]
var wild=Field.new()
var cables=Cables.new()
var dispatch
var wildlings
var crew
var replies

var relay
var lineage:Dictionary={}
var _express_guard=0.0
var ropes = {}
var cracked = {}
var fallen = {}
var players = {}
var calls = {}
var offers = {}
var rides = {}
var send_clock = 0.0
var autosave = 0.0
var ask_clock = 0.0
var reachable_loot=-1
var glide_time = 0.0
var hazard_data = []
var reward = []
var earned_leg = false
var last_item = 0
var used = {}
var pending_gift=0
var pending_time=0.0
var revivals={}
var stamp_bag = {}
var pending_finish = false
var daily_id = 0
var personal_time = 0.0
var safe_pause = false
var remote_cp = 0
var run_id = 0
var choice_at = -1
var run_stamps = 0

var aboard=false
var photo_left:float=0.0
var _photo_active=false
var _photo_members=[]
var votes={}
var revision=0
var pending_piton=false
var ledger=Ledger.new()
var _reunion=Reunion.new()
var rescue=Rescue.new()
const Senses=preload("res://sense_field.gd")
var senses=Senses.new()
var guide_cd:float:
	get: return rescue.guide_cd
var gull_target:int:
	get: return rescue.following
var _ticket=""
var _receipt=0
var _committed=0
var _watch={}
var _accepted={}
var _request=0
var _using_item=0
var _pending={}
var _region_key=0
var _tick=0
var _last_pose={}
var _seats={}
var _rope_from=Vector3.INF
var _rope_population=-1
var _rope_best=-1
var _offered_turn=Vector3.INF
var _route_turn=Vector3.INF
var _personal_line={}
var _anchor_seq=0
var _release_after_move=false
var _need_help=false
var _party=1
var _leg_party=1
var _round_start=0.0
var _round_stamps=0
var _io_warned=false
var _link_clock=0.0
var _frame_silence=0.0
var waiting_start=false

func setup(net,mem):
	lan=net
	book=mem
	lan.joined.connect(_on_join)
	lan.message.connect(_on_message)
	lan.departed.connect(_on_leave)
	lan.arrived.connect(_on_arrival)
	lan.seat_for=_saved_seat
	lan.owner_for=_seat_owner
	lan.recent_ip=book.prefs.get("ip","")

func near_express() -> int:
	return Express.nearby(self)

func pick_express(index:int=-1) -> bool:
	var next=near_express()
	if next<0 or (index!=-1 and index!=next):
		notice.emit("到达本段营地后，在黄色邮筒旁站稳取件")
		return false
	return command("parcel",{"box":next})

func retry() -> bool:
	if cables.riding:
		notice.emit("滑车停稳后才能返回营地")
		return false
	return rescue.retry(self)

func watchable() -> Array:
	return rescue.watchable(self) if running else []

func follow_gull(who:int=0):
	if running: rescue.follow(self,who)

func guide(who:int=0) -> bool:
	return rescue.guide(self,who)

func _saved_seat(room:String) -> String:
	var ticket=book.guest_for(room).get("ticket","")
	return ticket if ticket is String else ""

func _seat_owner(ticket:String) -> int:
	var previous=ledger.tickets.find_key(ticket)
	if previous==null: return 0
	var elapsed=Time.get_ticks_msec()-_watch.get(previous,0)
	return -previous if elapsed<1350 else previous

func _reset_host(saved:Dictionary={}):
	_reunion.reset()
	book.replaying=false
	id=lan.my_id()
	ledger.reset(saved.get("ledger",{}))
	_seats={1:0}
	for peer in lan.peers(): _reserve_seat(peer)
	_ticket=""
	_receipt=0
	_committed=0
	_watch.clear()
	_accepted.clear()
	_last_pose.clear()
	votes.clear()
	revision=0
	session=saved.get("session",Crypto.new().generate_random_bytes(16).hex_encode())
	if lan.online(): lan.room_tag=session
	total=saved.get("total",0.0)
	altitude=saved.get("altitude",0.0)
	run_stamps=saved.get("run_stamps",0)
	_party=saved.get("party",1)
	_leg_party=saved.get("leg_party",1)
	_round_start=saved.get("round_start",0.0)
	_round_stamps=saved.get("round_stamps",0)
	_io_warned=false

func start(code:int,mode:int,is_daily:bool=false,resume:bool=false):
	if not lan.is_host(): return false
	var s = book.run_for(lan.online()).duplicate(true) if resume else {}
	if resume and (s.is_empty() or not s.get("stage") is int or s.stage<0):
		notice.emit("没有可继续的登山记录")
		return false
	_reset_host(s)
	daily=s.get("daily",is_daily)
	var saved=s.get("self",{})
	_legacy(s,saved)
	_init_stage(s.get("code",code),s.get("stage",0),s.get("mode",mode),s,saved)
	persist()
	return true

func board(code:int,mode:int,is_daily:bool=false) -> bool:
	if not lan.is_host() or mode<0 or mode>2 or code<0: return false
	if running and not aboard: persist()
	_reset_host()
	daily=is_daily
	votes={1:true}
	_init_stage(code,-1,mode,{}, {})
	return true

func _send_board():
	if not aboard or id!=1: return
	lan.room_title=TAGS[book.prefs.nickname]+" · "+r.title+"等候中"
	lan.send_to(0,"chart",{"session":session,"revision":revision,"code":r.code,"mode":r.mode,"daily":daily,"votes":votes})

func set_voyage(code:int,mode:int,is_daily:bool=false) -> bool:
	if not aboard or id!=1 or _photo_active or mode<0 or mode>2 or code<0 or code>999999999: return false
	if r.code==code and r.mode==mode and daily==is_daily: return true
	revision+=1
	r.code=code
	r.mode=mode
	me.mode=mode
	daily=is_daily
	votes={1:true}
	_send_board()
	if lan.online() and not lan.peers().is_empty():notice.emit("航线已更新，请队友重新准备")
	return true

func set_ready(value:bool) -> bool:
	if not aboard or _photo_active: return false
	if id==1:
		votes[1]=value
		_send_board()
	else:
		lan.send_to(1,"vote",{"session":session,"revision":revision,"value":value})
	return true

func is_ready(who:int) -> bool:
	return aboard and votes.get(who,false)==true

func all_ready() -> bool:
	if not aboard or not is_ready(id): return false
	for peer in lan.peers():
		if not players.has(peer) or not is_ready(peer): return false
	return true

func _reset_photo():
	photo_left=0.0
	_photo_active=false
	_photo_members.clear()

func _cancel_photo(line:String):
	if not _photo_active: return
	_reset_photo()
	if id==1 and aboard: lan.send_to(0,"bell",{"session":session,"revision":revision,"start":false,"line":line})
	if not line.is_empty(): notice.emit(line)

func ring_bell() -> bool:
	if id!=1 or not aboard or _photo_active: return false
	if not all_ready():
		notice.emit("还有邮差没准备好")
		return false
	_photo_members=lan.peers()
	_photo_active=true
	photo_left=4.5
	var shot={"session":session,"revision":revision,"start":true}
	var clip=lines.group("photo",shot)
	if clip:
		shot["croak"]=clip
		lines.hear(clip,id)
	lan.send_to(0,"bell",shot)
	return true

func _step_photo(dt:float):
	if not _photo_active: return
	if id==1 and (_photo_members!=lan.peers() or not all_ready()):
		_cancel_photo("队伍有变化，请重新敲钟合影")
		return
	photo_left=maxf(0.0,photo_left-dt)
	if id==1 and photo_left<=0.00001:
		_reset_photo()
		depart()

func depart() -> bool:
	if id!=1 or not aboard or _photo_active: return false
	if not all_ready():
		notice.emit("还有邮差没准备好")
		return false
	return _advance_host(0,{})

# Before the terrain change each leg had four much shorter sections. Preserve
# its route and inventory, map the exact camp number, never reuse obsolete IDs.
func _legacy(s:Dictionary,personal:Dictionary):
	if s.has("terrain") or not s.has("stage"): return
	var old=6+mini(2,int(s.stage)/3)
	var progress=personal.get("pilot",{})
	if not progress.is_empty(): progress.cp=clampi(int(progress.get("cp",0))/old,0,4)*18
	var row=personal.get("choice_at",-1)
	if row>=0: personal.choice_at=clampi(int(row)/old,0,4)*18
	s.fog_cp=clampi(int(s.get("fog_cp",0))/old,0,3)*18
	s.ropes={}
	s.cracked={}
	s.taken={}
	s["legacy_stamps"]=s.get("stamps",0)

static func _region(code:int,stage:int,mode:int):
	var area
	if stage<0: area=Deck.new()
	else: area=Massif.new()
	area.build(code,stage,mode)
	return area

# A missing packaged chart must never silently put a guest on a different
# mountain. The key covers route markers and inventory IDs. For surveyed
# terrain avoid comparing architecture-sensitive floating point noise.
static func _signature(area) -> int:
	if area.stage<0: return hash(var_to_bytes([area.spots,area.cabinets]))
	var data=PackedInt32Array([area.stage,area.biome,area.base_weather,area.length,area.end,area.terrain_seed,
		int(area.from_atlas),area.tested_pass,area.tiles.size(),area.bridges.size(),area.hazards.size()])
	if R.is_extended(area.code):
		data.append_array(PackedInt32Array([area.zone,R.leg_count(area.code),R.rank_of(area.code),Field.VERSION,
			area.NX,area.NZ,area.STRIDE,roundi(area.X0),roundi(area.DEPTH)]))
		if area.from_atlas:data.append(hash(var_to_bytes(area.walls)))
		elif area.crossings!=null:
			for segment in area.walls:
				if segment.has("basin_kind"):data.append(hash(var_to_bytes(segment.get("mail_cable",{}))))
	# Baked fields are exact multiples of 1/64 m. Hash every sample, plus
	# collision geometry, so even a local terrain-only rebake is detected.
	if area.from_atlas:
		data.append(hash(area.values.to_byte_array()))
		data.append(hash(var_to_bytes([area.bridges,area.passages,area.hazards])))
	for tile in area.tiles:
		data.append(tile.row*256+tile.item)
		data.append(hash(tile.kind))
		if area.from_atlas:
			data.append(roundi(tile.p.x*64.0))
			data.append(roundi(tile.p.z*64.0))
			data.append(roundi(tile.p.y*64.0))
	for span in area.bridges:
		data.append(span.a*8192+span.b*2+int(span.fragile))
	for danger in area.hazards: data.append(danger.id*8+danger.kind)
	return hash(data)

# Peer IDs increase for the life of the room. Physical starting positions
# instead use four reusable slots, assigned once by the host. Rejoining a
# room never pulls people who have already moved back to their markers.
func _reserve_seat(who:int) -> int:
	if _seats.has(who): return _seats[who]
	var used=_seats.values()
	for slot in 4:
		if slot not in used:
			_seats[who]=slot
			return slot
	return 0

func _handoff() -> Dictionary:
	var state=_shared()
	state["seats"]=_seats.duplicate()
	state["receipt_head"]=ledger.serial
	if not cables.list.is_empty():state["cables"]=cables.snapshot(true)
	return state

func _line_up(occupied:Dictionary):
	var online=lan.online()
	if not online and (aboard or me.cp!=0 or not r.shore()): return
	var slot=_reserve_seat(id) if online else -1
	var marker=r.main[me.cp]
	var others=[]
	for peer in occupied:
		if peer!=id and occupied[peer] is Dictionary and _vec(occupied[peer].get("p")):
			others.append(occupied[peer].p)
	var chosen=marker.p
	if not aboard:
		chosen=preload("res://tide_arrival.gd").ground(r,marker,slot,others)
	else:
		# Keep the deck's single row and its retry order for returning guests.
		var x=[-0.82,0.82,-2.46,2.46][slot]
		var best=-1.0
		for dz in [0.0,-1.6,1.6,-2.85,2.85]:
			var q=marker.p+Vector3(x,0,dz)
			q.y=_deck_y(q)
			if absf(q.y-marker.p.y)>0.95 or r.normal_at(q.x,q.z).y<0.76: continue
			var clearance=100.0
			for p in others:clearance=minf(clearance,q.distance_squared_to(p))
			if clearance>best:
				best=clearance
				chosen=q
			if clearance>=1.48*1.48:break
	me.p=chosen
	me.stable=chosen
	me.fall_from=chosen.y

var upcoming_rocks=[]
func _init_stage(code,stage,mode,shared,personal,prepared=null):
	senses=Senses.new()
	crew=null
	dispatch=null
	wildlings=null
	replies=null
	relay=null
	lineage={}
	laughs.clear()
	_reset_photo()
	_hosting_run=id==1 and lan.online()
	aboard=stage==-1
	players.clear()
	calls.clear()
	offers.clear()
	rides.clear()
	fallen.clear()
	used.clear()
	pending_gift=0
	pending_piton=false
	pending_time=0
	_pending.clear()
	_last_pose.clear()
	_accepted.clear()
	revivals.clear()
	cracked.clear()
	clock=shared.get("clock",0.0)
	fog_cp=shared.get("fog_cp",0)
	fog_clock=shared.get("fog_clock",0.0)
	stamps=shared.get("stamps",0)
	taken=shared.get("taken",{}).duplicate()
	reward=personal.get("reward",[]).duplicate()
	earned_leg=personal.get("earned_leg",false)
	personal_time=personal.get("personal_time",0.0)
	_tasks=personal.get("tasks",{}).duplicate()
	_tide_cp=-1
	_cross_id=-1
	_cross_side=0
	local_falls=personal.get("falls",0)
	_recover_pin=-1
	_accident=false
	choice_at=personal.get("choice_at",-1)
	ask_clock=0
	reachable_loot=-1
	autosave=0
	send_clock=0
	glide_time=0
	pending_finish=false
	_release_after_move=false
	_need_help=false
	_link_clock=0.0
	_frame_silence=0.0
	r=_region(code,stage,mode) if prepared==null else prepared
	_region_key=_signature(r)
	var remap=shared.has("region") and shared.region!=_region_key
	if remap:
		taken.clear()
		shared["ropes"]={}
		shared["cracked"]={}
		shared["legacy_stamps"]=stamps
	r.live_time=clock
	if not aboard: r.update_climate(clock)
	r.broken=fallen
	if shared.has("legacy_stamps"):
		# Obsolete marker numbers must not become new pickups or ropes.
		# Match quantities by item while leaving permanent passport totals intact.
		var remaining=shared.get("picked",{}).duplicate()
		stamps=clampi(stamps,0,r.stamps)
		remaining[4]=stamps
		for t in r.tiles:
			if t.item>0 and remaining.get(t.item,0)>0:
				taken[t.id]=1
				remaining[t.item]-=1
	fog_cp=clampi(fog_cp/r.length,0,maxi(0,r.end/r.length-1))*r.length
	if not aboard:
		for key in shared.get("cracked",{}):
			var when=shared.cracked[key]
			if key is int and key>=0 and key<r.tiles.size() and _number(when) and clock-when<10.0:
				cracked[key]=when
				if clock-when>=2.45: fallen[key]=true
	express=Express.routes(r,shared.get("express",[]),remap)
	wild.setup(self,[] if remap else shared.get("wild",[]))
	cables.setup(self,[] if remap else shared.get("cables",[]))
	me=Pilot.new()
	var saved=personal.get("pilot",{}).duplicate(true)
	if not saved.is_empty():
		saved.cp=clampi(int(saved.get("cp",0))/r.length,0,r.end/r.length)*r.length
		if saved.cp==r.end and not earned_leg: saved.cp=maxi(0,r.end-r.length)
		saved.did_finish=saved.cp==r.end and earned_leg and not aboard
	me.init(r,{"pack":{}} if aboard else saved)
	_express_guard=clampf(saved.express_guard,0.0,maxf(me.climate_guard,0.0)) if _number(saved.get("express_guard")) else 0.0
	me.auto_grab=book.prefs.grab
	me.action.connect(_on_action)
	pouch=Pouch.new()
	pouch.start(self,shared.get("pouch",{}),shared.get("cast_seat",""))
	cargo=Cargo.new()
	cargo.setup(self,{} if remap else shared.get("crates",{}))
	# Append deterministic field geometry after the base chart IDs. Crew
	# state is scoped to this leg and never reused by the next room.
	if not aboard:
		me.solo_footwork=true
		r.set_meta("solo_field",true)
		if not remap and r.mode==1 and personal.get("recover_pin",-1)==me.cp:
			_recover_pin=me.cp
			_accident=personal.get("accident",false)==true
		r.enable_solo_detours(express,wild.hazards)
		preload("res://risk_site.gd").place(self)
		preload("res://solo_provisions.gd").place(r)
		preload("res://wind_cut.gd").new().carve(self)
		preload("res://drift_field.gd").new().scatter(self,upcoming_rocks)
		upcoming_rocks=[]
		preload("res://wind_seam.gd").new().lay(r)
		preload("res://wind_lift.gd").new().raise_wind(self)
		preload("res://dew_caps.gd").grow(r)
		preload("res://drift_provisions.gd").place(r)
		# Older mid-leg saves retain their exact chart until departure.
		if shared.get("lee",not shared.has("terrain"))==true:r.set_meta("lee",true)
		preload("res://rock_fell.gd").new().scatter(self,shared.get("ropes",{}))
		pouch.recheck_pad(self)
	# An anchor on a shelf needs the shelf's collision before validation.
	_load_anchors(shared.get("ropes",{}))
	if not aboard and me.cp<fog_cp:
		me.cp=fog_cp
		me.spawn(r.main[me.cp])
	_line_up(shared.get("players",{}))
	if me.solo_footwork and not aboard:
		if lan.online():crew=preload("res://crew_field.gd").new()
		dispatch=Dispatch.new()
		dispatch.setup(self,{} if remap else personal.get("dispatch"))
		if crew!=null and (id!=1 or shared.has("colony")):crew.restore(self,shared)
		me.loose_stock=weakref(dispatch.bait)
		wildlings=preload("res://wildling_field.gd").new()
		wildlings.setup(self,shared.get("colony",personal.get("wildlings")))
		me.neighbours=weakref(wildlings)
		var plants=[]
		for s in wildlings.sites:
			plants.append([s.root,.88])
			plants.append([s.stand,.65])
			if s.animal:plants.append([s.pet,1.03])
		preload("res://natural_response.gd").new().setup(self,{} if remap else personal.get("natural"),plants)
		replies=preload("res://reply_field.gd").new()
		replies.setup(self)
		lineage=preload("res://relay_history.gd").restore(self,personal.get("lineage"),personal.get("lineage_version"))
		match r.zone:
			2:relay=preload("res://rainway_field.gd").new()
			3:relay=preload("res://icepass_field.gd").new()
			4:relay=preload("res://nightway_field.gd").new()
			_:relay=preload("res://relay_field.gd").new()
		var relay_saved=personal.get("relay")
		relay.setup(self,relay_saved if not remap and relay_saved is Dictionary else {})
	if _number(personal.get("stamina")): me.stam=clampf(personal.stamina,0.0,me.max_stam())
	if _number(personal.get("moving_time")): me.run_time=maxf(0.0,personal.moving_time)
	_shelter_cp=-1
	_shelter_rise=0.0
	_shelter_seconds=0.0
	_cloud_speed=0.0
	if _has_cloud():
		_cloud_speed=r.fog_rate()
		if personal.get("shelter_cp",-1)==me.cp and _number(personal.get("shelter_rise")):
			_shelter_cp=me.cp
			_shelter_rise=maxf(0.0,personal.shelter_rise)
			_shelter_seconds=maxf(0.0,personal.shelter_seconds) if _number(personal.get("shelter_seconds")) else _shelter_rise/maxf(_cloud_speed,0.0001)
	rescue.setup(self,personal,remap)
	var sheltered=_update_cloud(0.0,true)
	_climb_until=-1.0
	hazard_data.clear()
	for h in r.hazards: hazard_data.append({"grace":-1.0,"clear":-1.0})
	_update_hazards(false)
	if id==1:
		lan.room_title=TAGS[book.prefs.nickname]+" · "+r.title+("等候中" if aboard else "")
		for peer in lan.peers(): _watch[peer]=Time.get_ticks_msec()
	running=true
	players[id]=my_data()
	if me.lost: rescue.follow(self)
	built.emit()
	if dispatch!=null:dispatch.bait.letter.place(self)
	if remap: notice.emit("地形已更新，已迁移营地、背包与邮票")
	if sheltered: detail.emit("个人云潮已退回营地下方，重新出发吧")
	if me.did_finish: finished.emit()

func stop():
	waiting_start=false
	laughs.clear()
	if running: persist()
	crew=null
	dispatch=null
	wildlings=null
	replies=null
	relay=null
	lineage={}
	_reunion.reset()
	book.replaying=false
	running=false
	_reset_photo()
	aboard=false
	lan.close()
	players.clear()
	votes.clear()
	wild=Field.new()
	cables=Cables.new()
	me=null
	r=null

func _saved_pilot() -> Dictionary:
	var state=me.save_data()
	if _express_guard>0.0: state["express_guard"]=_express_guard
	return state

func _personal():
	var result={"pilot":_saved_pilot(),"rescue":rescue.memory(self),"stamina":me.stam,"moving_time":me.run_time,"falls":local_falls,"earned_leg":earned_leg,"reward":reward.duplicate(),"choice_at":choice_at,"personal_time":personal_time,
		"shelter_cp":_shelter_cp,"shelter_rise":_shelter_rise,"shelter_seconds":_shelter_seconds,"tasks":_tasks.duplicate()}
	if dispatch!=null:result.dispatch=dispatch.snapshot(self)
	if relay!=null:
		result.lineage=lineage.duplicate()
		result.lineage_version=preload("res://relay_history.gd").VERSION
		result.relay=relay.snapshot(self)
	if wildlings!=null and crew==null:result.wildlings=wildlings.snapshot()
	if not aboard and r!=null and r.living!=null:result.natural=r.living.snapshot(self)
	if _recover_pin>=0 and me.solo_footwork and not lan.online():
		result.recover_pin=_recover_pin
		if _accident:result.accident=true
	return result

func _has_cloud() -> bool:
	return not aboard and (r.mode==2 or (r.mode==1 and R.is_extended(r.code)))

# fog is the effective line used by both the HUD and Pilot. Only fog_cp
# and fog_clock travel in multiplayer state. Remember a rising personal
# line across saves unless the returning player would spawn in the clouds.
func _update_cloud(dt:float=0.0,returning:bool=false,restarting:bool=false) -> bool:
	fog=r.fog_line(fog_clock,fog_cp)
	if not _has_cloud() or me.did_finish or me.cp!=fog_cp:
		_shelter_cp=-1
		return false
	var camp_y=r.main[me.cp].p.y
	if _shelter_cp==me.cp:
		_shelter_seconds+=dt
		_shelter_rise=_shelter_seconds*_cloud_speed
		# Use the same grace and rise as a first attempt. A failed dash on
		# a long low traverse must never shorten the next attempt.
		var local=r.fog_line(_shelter_seconds,me.cp)
		if local<=fog: fog=local
		else: _shelter_cp=-1
	if returning and (restarting or fog>=camp_y-2.0):
		_shelter_cp=me.cp
		_shelter_rise=0.0
		_shelter_seconds=0.0
		fog=r.fog_line(0.0,me.cp)
		return true
	return false

func _shared():
	var snapshot={"terrain":3,"lee":r.has_meta("lee"),"region":_region_key,"code":r.code,"stage":r.stage,"mode":r.mode,"session":session,"daily":daily,
		"clock":clock,"total":total,"altitude":altitude,"fog_cp":fog_cp,"fog_clock":fog_clock,
		"stamps":stamps,"run_stamps":run_stamps,"taken":taken.duplicate(),"ropes":ropes.duplicate(true),
		"express":express.duplicate(true),
		"cracked":cracked.duplicate(),"party":_party,"leg_party":_leg_party,"round_start":_round_start,"round_stamps":_round_stamps}
	if crew!=null and wildlings!=null:
		snapshot.colony=wildlings.snapshot()
		snapshot.patches=dispatch.bait.colour_zones.duplicate(true)
		snapshot.rubble=dispatch.bait.scree.snapshot(self)
	if pouch.live:snapshot["pouch"]=pouch.snapshot()
	if not cargo.crates.is_empty():snapshot["crates"]=cargo.crates.duplicate()
	if not wild.hazards.is_empty():snapshot["wild"]=wild.snapshot()
	if not cables.list.is_empty():snapshot["cables"]=cables.snapshot()
	return snapshot

func _guest_state()->Dictionary:
	return _reunion.attach({"terrain":3,"region":_region_key,"session":session,"stage":r.stage,
		"self":_personal(),"ticket":_ticket,"receipt":_receipt})

func _save_error(err:int) -> String:
	if err==ERR_ALREADY_IN_USE:return "请关闭重复打开的窗口"
	if err==ERR_FILE_CORRUPT:return "护照文件损坏或版本不匹配，已保留原文件"
	return "请检查可用空间"

func persist() -> bool:
	if not running: return false
	# Food, cargo and status effects can change together on a single frame.
	# Clamp before taking a checkpoint, not one render tick afterwards.
	me.stam=clampf(me.stam,0.0,me.max_stam())
	# Boarding is only a lobby. Neither joining nor leaving it may replace a
	# host or guest save until this party actually departs for the coast.
	if not aboard:
		if id==1:
			book.set_run(_shared(),_hosting_run)
			book.slot["self"]=_personal()
			book.slot["ledger"]=ledger.save()
			if pouch.anchor.is_finite() and not pouch.cast_ticket.is_empty():book.slot["cast_seat"]=pouch.cast_ticket
			var counts={}
			for marker in taken:
				if marker is int and marker>=0 and marker<r.tiles.size():
					var item=r.tiles[marker].item
					if item>0: counts[item]=counts.get(item,0)+1
			book.slot["picked"]=counts
		else:
			book.remember_guest(_guest_state())
	var err=book.save()
	if err==OK:
		_committed=_receipt
		_io_warned=false
	elif not _io_warned:
		_io_warned=true
		notice.emit("存档未写入，"+_save_error(err))
	autosave=0
	return err==OK

func is_camp():
	return not aboard and me!=null and not me.lost and me.ground>=0 and r.tiles[me.ground].kind=="camp" and me.p.distance_to(r.tiles[me.ground].p)<=5.6

func choose(i:int):
	if not reward.has(i): return
	if dispatch!=null and PostKit.take(self,i):
		dispatch.refresh(self)
	elif i>=0 and i<R.PERKS.size() and not me.perks.has(i):
		me.perks.append(i)
		detail.emit("装备了"+R.PERKS[i][0])
	elif i<0:
		if not preload("res://leg_supply.gd").deliver(self,-i): return
	reward.clear()
	sound.emit("stamp")
	persist()

func roll_perk(row):
	if row==choice_at: return
	choice_at=row
	reward.clear()
	var pool=[]
	for i in R.PERKS.size():
		if not me.perks.has(i): pool.append(i)
	var rng=RandomNumberGenerator.new()
	rng.seed=r.code*1037+r.stage*513+row*77+id
	while reward.size()<3 and not pool.is_empty():
		reward.append(pool.pop_at(rng.randi()%pool.size()))
	if R.is_extended(r.code):
		if reward.size()<3: preload("res://leg_supply.gd").fill(self,reward,row)
	else:
		for k in [-15,-16,-9]:
			if reward.size()>=3: break
			reward.append(k)
	if dispatch!=null:PostKit.roll(self)

func all_done() -> bool:
	if not running or aboard or not me.did_finish or not earned_leg: return false
	for i in lan.peers():
		if not players.has(i) or not players[i].done: return false
	return true

func at_summit() -> bool:
	return running and not aboard and r.biome==5 and me.did_finish and earned_leg

func next_stage() -> bool:
	if id!=1 or not all_done(): return false
	var next=r.stage+1
	return _advance_host(next,_transfer(next))

func _advance_host(next:int,personal:Dictionary) -> bool:
	# Prepare a pristine checkpoint without destructively clearing the current
	# camp. No phone receives "next" until both disk generations verify.
	if lan.online():lan.prepare_map(next)
	var area=_region(r.code,next,r.mode)
	var group=1+lan.peers().size()
	var reset=next%R.leg_count(r.code)==0
	var duration=total+(0.0 if aboard else clock)
	var height=altitude+(0.0 if aboard else r.peak)
	var fresh=Pilot.new()
	fresh.init(area,personal.get("pilot",{}))
	var checkpoint={"terrain":3,"lee":true,"region":_signature(area),"session":session,"code":area.code,"mode":area.mode,"stage":next,"daily":daily,
		"clock":0.0,"total":duration,"altitude":height,"fog_cp":0,"fog_clock":0.0,"stamps":0,"run_stamps":run_stamps,
		"party":group if reset else _party,"leg_party":group,"round_start":duration if reset else _round_start,
		"round_stamps":run_stamps if reset else _round_stamps,"taken":{},"ropes":{},"cracked":{},"picked":{},
		"ledger":ledger.save(),"self":{"pilot":fresh.save_data(),"stamina":fresh.stam,"tasks":personal.get("tasks",{})}}
	if pouch.live and not reset:checkpoint["pouch"]=pouch.snapshot(true)
	if dispatch!=null and not reset:
		checkpoint.self.lineage_version=preload("res://relay_history.gd").VERSION
		checkpoint.self.lineage=preload("res://relay_history.gd").advance(self)
	checkpoint["hosted"]=_hosting_run
	var err=book.save_handoff(checkpoint)
	if err!=OK:
		if lan.online():lan.prepare_map(next,true)
		notice.emit("暂未换段，"+_save_error(err)+"后重试")
		return false
	_committed=_receipt
	_io_warned=false
	votes.clear()
	total=duration
	altitude=height
	_leg_party=group
	_party=checkpoint.party
	_round_start=checkpoint.round_start
	_round_stamps=checkpoint.round_stamps
	_init_stage(area.code,next,area.mode,checkpoint,checkpoint.self,area)
	preload("res://leg_supply.gd").notify_transfer(self,personal)
	for peer in lan.peers():lan.map_link(peer,next)
	lan.send_to(0,"next",_handoff())
	return true

func _transfer(next):
	var reset=next%R.leg_count(r.code)==0
	var kit=0 if reset else me.kit_weight
	return {"pilot":_pack_for_leg(_saved_pilot(),reset,r.code,r.mode,kit),"tasks":{} if reset else _tasks.duplicate()}

func _pack_for_leg(original:Dictionary,reset:bool,code:int=0,mode:int=1,kit_weight:int=0) -> Dictionary:
	var mem=original.duplicate(true)
	mem.hp=0
	mem.food=100
	mem.poison=0.0
	mem.cp=0
	mem.goggles=false
	mem.did_finish=false
	if reset: mem.perks=[]
	if _number(mem.get("express_guard")) and _number(mem.get("climate_guard")):
		mem.climate_guard=maxf(0.0,mem.climate_guard-maxf(0.0,mem.express_guard))
	mem.erase("express_guard")
	if R.is_extended(code):
		var quick=book.prefs.get("quick",1) if book!=null else 1
		preload("res://leg_supply.gd").prepare(mem,Pilot.new(),quick if quick is int else 1,mode,kit_weight)
		return mem
	Store.overflow(mem)
	mem.pack[1]=maxi(2,mem.pack.get(1,0))
	mem.pack[2]=maxi(2,mem.pack.get(2,0))
	return mem

func _finish():
	if earned_leg or aboard: return
	earned_leg=true
	personal_time=clock
	pouch.landed(self,id)
	if book.replaying:
		# Still acknowledge arrival so the host can advance. This earlier
		# section has already been credited in the original timeline.
		persist()
		_show_result()
		return
	var legs=R.leg_count(r.code)
	pouch.checkpoint(self)
	# Parallel regions share a terrain family. Their destination badges do not.
	book.mark("finish"+str(r.zone))
	book.mark("zone"+str(r.zone))
	book.mark("team" if _leg_party>1 else "solo")
	if daily: book.mark("daily")
	if local_falls==0: book.mark("flawless")
	if clock<=210: book.mark("swift")
	if r.mode==2:
		book.mark("chase")
		_tasks.pursuit=int(_tasks.get("pursuit",0)) | (1<<(r.stage%legs))
		if _tasks.pursuit==(1<<legs)-1: book.mark("chase_round")
	if stamps==r.stamps and r.stamps>0: book.mark("full")
	if r.biome==5:
		book.mark("clear")
		book.best("rank",R.rank_of(r.code))
		if legs==10: book.mark("long_run")
		book.log_voyage({"stage":r.stage+1,"code":r.code,"mode":r.mode,
			"seconds":maxf(0.0,total+clock-_round_start),"stamps":maxi(0,run_stamps-_round_stamps),"party":_party})
	book.best("stage",r.stage+1)
	book.best("altitude",roundi(altitude+r.peak))
	var key=record_key()
	book.records[key]=minf(clock,book.records.get(key,1.0e9))
	sound.emit("finish" if r.biome==5 else "camp")
	persist()
	_show_result()

func _show_result():
	var region=r
	var legs=R.leg_count(r.code)
	finished.emit()
	if running and region==r and r.stage%legs==legs-1:command("laugh",{})

func record_key():
	var prefix=("v"+str(R.leg_count(r.code))+"r"+str(R.rank_of(r.code))+".") if R.is_extended(r.code) else ""
	return prefix+str(r.mode)+"."+str(r.zone)+("d"+str(r.code) if daily else "")+("t" if _leg_party>1 else "s")

func _return_kit(kind:String):
	if not me.solo_footwork or r.mode!=1 or lan.online():return
	match kind:
		"sling":
			_recover_pin=me.cp
		"down","downed":
			_accident=true
		"revived","pulled":
			_accident=false
		"return","camp":
			var recover=kind=="return" and _accident and _recover_pin==me.cp and Store.count(me,2)==0
			_recover_pin=-1
			_accident=false
			# Count a thrown or tethered pin still reachable on the camp
			# apron exactly as the regular camp supply check does.
			if recover and (dispatch==null or dispatch.bait.at_halt(me,r).get(2,0)==0):
				me.add(2,1)
				me.stam=minf(me.max_stam(),me.stam)

func _on_action(kind,data):
	if running and me.down<=0 and not me.lost and not _photo_active:
		lines.movement(kind,data,aboard,id)
	if aboard:
		if kind=="cut": cut.emit()
		if kind in ["jump","grip","land","spring","vault"]: sound.emit(kind)
		return
	_return_kit(kind)
	if kind=="pulled" and me.ground>=0:senses.crew(self,1,me.p+Vector3.UP*.1)
	if kind=="rope" and data==0 and dispatch!=null:dispatch.nest.strap.clip(self,dispatch)
	if dispatch!=null and kind in ["land","fall"]:dispatch.impact(self,kind,data)
	if kind in ["grip","jump","vault","spring","rope","revived","fall"]:
		book.mark({"fall":"falls","revived":"rescued"}.get(kind,kind))
	match kind:
		"cut": cut.emit()
		"field_note": detail.emit(str(data))
		"return_request": retry()
		"share": command("share",{"item":data})
		"camp":
			_update_cloud()
			book.mark("camps")
			if _tide_cp>=0 and data==_tide_cp+r.length: book.best("tide_cross",1)
			_tide_cp=-1
			var carried=me.get("camp_mass")
			if carried is int and carried>16: book.best("loaded",1)
			if dispatch!=null:
				dispatch.arrived(self,data)
			if me.passenger: _release_after_move=true
			if me.did_finish:
				pending_finish=true
			else:
				if data==r.length or data==r.length*3: roll_perk(data)
				if persist(): detail.emit("营地已存档 · 治疗与补给")
		"stem": sound.emit("step")
		"piton": command("piton",{})
		"sling":
			book.mark("item2")
			sound.emit("rope")
			persist()
		"rope_blocked": notice.emit("绳路受阻")
		"guard": detail.emit("暖石挡住了伤害")
		"whistle": ping(1)
		"missed": notice.emit("上一座营地还没报到")
		"tide": detail.emit("涨潮了！")
		"flare": command("flare",{})
		"crack":
			if not cracked.has(data):
				command("crack",{"tile":data})
				detail.emit("岩面碎裂")
		"fall":
			_tide_cp=-1
			local_falls+=1
			if data:
				book.mark("shield")
				detail.emit("护身铃挡住了伤害" if me.solo_footwork and me.p.y<fog else "护身铃把你送回了岩顶")
			if me.passenger: _release_after_move=true
		"down","downed":
			rescue.down(self)
			if me.passenger: _release_after_move=true
			if lan.online(): _need_help=true
		"hurt": detail.emit(str(data)+" · 受伤")
		"tired": detail.emit("力竭")
		"sick": detail.emit("青斑果  ·  中毒")
		"return":
			_line_up(players)
			if dispatch!=null and dispatch.cast.away():
				dispatch.cast.settle_account(self,dispatch)
				persist()
			_tide_cp=-1
			detail.emit("已回营 · 个人云潮重新起算" if _update_cloud(0.0,true,true) else "已回到营地")
		"pulled","revived": detail.emit("队友救了你")
		"mantle": pass
	if kind in ["camp","grip","jump","vault","land","hurt","return","rope","spring","revived","sick","tired"]:
		sound.emit(kind)

func cook(recipe:int) -> bool:
	if not is_camp() or me.did_finish or me.down>0 or me.carried_by or pending_gift or pending_piton: return false
	if recipe<0 or recipe>=R.RECIPES.size(): return false
	var spec=R.RECIPES[recipe]
	var cost=spec.cost
	if me.count(spec.item)>=99:
		notice.emit("这种补给已经装满了")
		return false
	for k in cost:
		if Store.count(me,k)<cost[k]:
			notice.emit("材料不足，沿途搜集补给")
			return false
	Store.consume(me,cost)
	me.add(spec.item)
	book.mark("cook")
	sound.emit("camp")
	detail.emit("做好了"+R.ITEMS[spec.item])
	persist()
	send_pose()
	return true

# Discarding never creates a pickup. A submitted gift or anchor remains
# reserved until we have its receipt or an explicit rejection from the host.
func discard(item:int) -> bool:
	if not running or aboard or cables.riding or not _usable(item) or me.count(item)<=0: return false
	if item==pending_gift or (item==2 and pending_piton):
		notice.emit("这份补给正等房主确认")
		return false
	if me.lost or me.down>0 or me.carried_by:
		notice.emit("先站稳再整理背包")
		return false
	me.add(item,-1)
	detail.emit("已丢弃 "+R.ITEMS[item]+" × 1")
	persist()
	send_pose(true)
	return true

func use_item(item:int) -> bool:
	if aboard or not running or cables.riding or me.lost or item<1 or item>=R.ITEMS.size() or item==4: return false
	if item==pending_gift or (item==2 and pending_piton): return false
	if item==2:
		if me.wall>=0 and not pending_piton and not pending_gift:return me.sling.begin(me,r)
		return command("piton",{})
	_using_item=item
	var consumed=me.use(item,r)
	_using_item=0
	if consumed:
		if dispatch!=null:dispatch.on_item(self,item)
		last_item=item
		book.mark("item"+str(item))
		if ItemRoutes.is_food(item): book.mark("eat")
		if ItemRoutes.is_healing(item): book.mark("heal")
		if item==16: book.mark("balloon")
		sound.emit("item")
		if item!=13 or me.poison<=0: detail.emit("使用了"+R.ITEMS[item])
		persist()
		send_pose()
		return true
	notice.emit("现在无法使用")
	return false

func my_data():
	var holding=0
	var throwing=0
	var facing=me.face
	var open=crew!=null and crew.hands.ready
	if open:facing=crew.hands.yaw
	if crew!=null and dispatch!=null and me.state in ["run","idle"] and not me.lost and me.down<=0.:
		var b=dispatch.bait
		if b.aiming:
			holding=b.item
			facing=crew.hands.yaw
		elif b.follow_through>0.:
			throwing=clampi(ceili(b.follow_through*15./.38),1,15)
			facing=b.release_yaw
	return {"p":me.p,"v":me.v,"f":float(facing),"s":me.state,"palm":open,"supply":holding,"throwing":throwing,"style":book.prefs.style,"pigment":book.prefs.get("pigment",-1),"nick":book.prefs.nickname,
		"hat":book.prefs.get("hat",0),"gear":book.prefs.get("gear",0),"g":me.ground,"cp":me.cp,
		"hp":mini(me.hp,4),"st":int(me.stam),"down":me.down>0,"done":me.did_finish and earned_leg,
		"lost":me.lost,"left":me.lost_left if me.lost else me.down,"phase":rescue.phase,
		"long":3 in me.perks,"bridge":me.on_bridge,"lamp":me.lamp>0.}

func player_name(who):
	if not players.has(who): return "邮差"
	var nick=players[who].nick
	var duplicate_name=false
	var order=1
	for other in players:
		if other==who: continue
		if other<who: order+=1
		if players[other].nick==nick: duplicate_name=true
	return TAGS[nick]+("·"+str(order) if duplicate_name else "")

static func _number(x:Variant) -> bool:
	return (x is float or x is int) and is_finite(x)

static func _vec(p:Variant) -> bool:
	return p is Vector3 and p.is_finite() and p.length_squared()<3240000

func _validate_move(d:Dictionary) -> bool:
	if not (_vec(d.get("p")) and _vec(d.get("v")) and _number(d.get("f")) and d.get("s") is String): return false
	if d.v.length()>500 or d.s.length()>16: return false
	if not aboard and r!=null and R.is_extended(r.code) and not Paths.inside_map(r,d.p):return false
	for k in ["style","nick","g","cp","hp","st"]:
		if not d.get(k) is int: return false
	if not (d.get("down") is bool and d.get("done") is bool): return false
	if not d.get("palm",false) is bool:return false
	if not d.get("supply",0) is int or not d.get("throwing",0) is int:return false
	if d.get("supply",0)!=0 and not preload("res://trail_toss.gd").throwable(d.supply):return false
	if d.get("throwing",0)<0 or d.get("throwing",0)>15:return false
	if not d.get("long",false) is bool or not d.get("bridge",false) is bool or not d.get("lamp",false) is bool: return false
	if not d.get("lost",false) is bool or (d.get("lost",false) and (d.down or d.done or not rescue.enabled)): return false
	if not d.get("phase",0) is int or d.get("phase",0)<0 or d.get("phase",0)>1100000000: return false
	if not _number(d.get("left",0.0)) or d.get("left",0.0)<0 or d.get("left",0.0)>120: return false
	d["lost"]=d.get("lost",false)
	d["left"]=d.get("left",0.0)
	d["phase"]=d.get("phase",0)
	var dye=d.get("pigment",-1)
	if not dye is int or dye< -1 or dye>0xffffff:return false
	for accessory in ["hat","gear"]:
		var v=d.get(accessory,0)
		var lim=R.HATS.size()-1 if accessory=="hat" else R.GEARS.size()-1
		if not v is int or v<0 or v>lim: return false
		d[accessory]=v
	if d.cp<0 or d.cp>r.end or d.cp%r.length!=0 or d.done and (aboard or d.cp!=r.end): return false
	return d.style>=0 and d.style<R.STYLES.size() and d.nick>=0 and d.nick<TAGS.size() and d.g>=-2 and d.g<r.tiles.size() and d.hp>=0 and d.hp<=4 and d.st>=0 and d.st<10000

func _on_arrival(who):
	_reserve_seat(who)
	if aboard: _cancel_photo("有新队友登船，合影已取消，请重新敲钟")
	_watch[who]=Time.get_ticks_msec()

func _on_join():
	_seats.clear()
	id=lan.my_id()
	lan.send_to(1,"hello",{})

func _clear_peer(who):
	if crew!=null:crew.leave(who)
	_end_laugh(who)
	pouch.leave(self,who)
	rescue.forget(who)
	cables.forget(who)
	_seats.erase(who)
	players.erase(who)
	calls.erase(who)
	votes.erase(who)
	revivals.erase(who)
	offers.erase(who)
	for target_id in offers.keys():
		if offers[target_id].actor==who: offers.erase(target_id)
	_last_pose.erase(who)
	_watch.erase(who)
	_accepted.erase(who)

func _on_leave(who):
	if not running: return
	if aboard: _cancel_photo("队友离开了，合影已取消，请重新敲钟")
	_release(who)
	if players.has(who): notice.emit(player_name(who)+" 离开了队伍")
	_clear_peer(who)
	ledger.unbind(who)
	lan.send_to(0,"left",{"session":session,"who":who})
	_send_board()

func _admit(who:int,d:Dictionary):
	if ledger.tickets.has(who): return
	var ticket=ledger.bind(who,d.get("ticket","") if d.get("ticket") is String else "")
	var group=1+lan.peers().size()
	if not aboard:
		_party=maxi(_party,group)
		_leg_party=maxi(_leg_party,group)
	var s=_handoff()
	s["players"]=players
	s["rides"]=rides
	s["votes"]=votes
	s["revision"]=revision
	s["ticket"]=ticket
	if pouch.anchor.is_finite() and s.has("pouch"):s.pouch["personal"]=ticket==pouch.cast_ticket
	var acknowledged=clampi(d.receipt,0,ledger.serial) if d.get("receipt") is int else 0
	s["inbox"]=ledger.replay(who,acknowledged)
	s["rescues"]=ledger.rescue_inbox(who,r.stage)
	lan.map_link(who,r.stage)
	lan.send_to(who,"load",s)

func _client_saved(d:Dictionary,advancing:bool=false,leg_length:int=18):
	var source=_guest_state() if advancing and not aboard else book.guest_for(d.session)
	_ticket=d.get("ticket",_ticket)
	_receipt=0
	_committed=0
	var g=_reunion.pick(source,d.session,_ticket,d.stage)
	book.replaying=not _reunion.future.is_empty()
	if d.stage<0: return {}
	var personal={}
	if not g.is_empty():
		personal=g.get("self",{})
		_legacy(g,personal)
		# The host has already checked its copy of the new chart. Compare
		# the guest's old ledge separately, including pre-signature saves.
		# Keep its injury, timer and rescue phase so an update cannot heal it.
		if g.get("region")!=d.get("region") and personal.get("rescue") is Dictionary:
			personal.rescue.erase("p")
		_receipt=g.get("receipt",0)
		_committed=_receipt
	# Only the active replay leg owns its handovers. Crossing the boundary
	# rebases onto this host's receipt numbers without awarding old gifts.
	if (_reunion.returning or _reunion.restored) and d.get("receipt_head") is int:
		_receipt=maxi(0,d.receipt_head)
		_committed=0
	# These are receipts the client had not yet confirmed on disk when the
	# previous connection ended. The same receipt can never be applied twice.
	if not personal.is_empty() and personal.has("pilot"):
		var progress=personal.get("tasks",{})
		for op in d.get("inbox",[]):
			if _valid_receipt(op) and op.n>_receipt:
				_credit(op,personal.pilot.pack,progress,personal.pilot,d.stage)
				if op.credit=="ground" and op.stage==g.stage:preload("res://crew_field.gd").replay(personal,op)
				if op.credit=="gather" and op.stage==g.stage and personal.has("dispatch") and op.kind==personal.dispatch.kind:
					personal.dispatch.wrap=maxf(personal.dispatch.wrap,op.wrap)
		if g.stage<d.stage:
			var legs=R.leg_count(d.code)
			var new_round=g.stage/legs<d.stage/legs
			# A guest might have missed a transfer of the party pouch.
			var kit=d.get("pouch",{})
			var carried=Pouch.weight(kit.slots) if Pouch.valid(kit) and kit.carrier==id else 0
			var prior=personal
			personal={"pilot":_pack_for_leg(prior.pilot,new_round,d.code,d.get("mode",0),carried)}
			if new_round: progress={}
			else:
				var history=preload("res://relay_history.gd")
				personal.lineage_version=history.VERSION
				personal.lineage=history.advance(self) if advancing and relay!=null else history.missed_handoff(d.code,g.stage,prior,leg_length)
		personal["tasks"]=progress
	# A host restored from its older generation can have a lower serial.
	# Rebase acknowledgements so subsequent deliveries aren't rejected.
	var head=d.get("receipt_head",_receipt)
	if head is int and head>=0:
		_receipt=mini(_receipt,head)
		_committed=mini(_committed,head)
	return personal

func _load_packet(tag:String,d:Dictionary):
	if not (d.get("code") is int and d.get("stage") is int and d.get("mode") is int and d.get("session") is String): return
	if d.mode<0 or d.mode>2 or d.stage< -1 or d.stage>1000000 or d.code<0 or d.code>999999999: return
	for field in ["clock","total","altitude","fog_clock","round_start"]:
		if not _number(d.get(field)) or d[field]<0: return
	for field in ["run_stamps","fog_cp","stamps","party","leg_party","round_stamps"]:
		if not d.get(field) is int or d[field]<0: return
	if not d.get("daily") is bool: return
	for field in ["players","rides","votes","taken","ropes","cracked","seats"]:
		if not d.get(field,{}) is Dictionary: return
	if not d.get("inbox",[]) is Array or not d.get("rescues",[]) is Array or not d.get("express",[]) is Array: return
	if not d.get("wild",[]) is Array or d.get("wild",[]).size()>12:return
	if not d.get("cables",[]) is Array or d.get("cables",[]).size()>4:return
	if tag=="load":
		if running or not d.get("ticket") is String: return
	elif not running or session!=d.session or d.stage!=r.stage+1: return
	lan.map_link(1,d.stage)
	var area=_region(d.code,d.stage,d.mode)
	if _signature(area)!=d.get("region"):
		lan.abort_client("山体数据不一致，请确认全队使用同一版本")
		return
	var personal=_client_saved(d,tag=="next",area.length)
	session=d.session
	total=d.total
	altitude=d.altitude
	run_stamps=d.run_stamps
	daily=d.daily
	_party=clampi(d.party,1,4)
	_leg_party=clampi(d.leg_party,1,4)
	_round_start=d.round_start
	_round_stamps=d.round_stamps
	votes=d.get("votes",{})
	revision=d.get("revision",0)
	_seats.clear()
	for peer in d.get("seats",{}):
		var seat=d.seats[peer]
		if peer is int and seat is int and seat>=0 and seat<4 and seat not in _seats.values(): _seats[peer]=seat
	# A reliable transfer lets us build while the host's renderer is busy.
	# Keep this local to the joining device. The first pose is still sent
	# below, so neither a fast client nor a slow one can block its peers.
	waiting_start=tag=="next"
	_init_stage(d.code,d.stage,d.mode,d,personal,area)
	preload("res://leg_supply.gd").notify_transfer(self,personal)
	for i in d.get("players",{}):
		if i!=id and i in lan.peers() and d.players[i] is Dictionary and _validate_move(d.players[i]): players[i]=d.players[i]
	rides=d.get("rides",{})
	if rescue.enabled and (tag=="load" or _reunion.restored):
		for order in d.get("rescues",[]):
			if order is Dictionary: rescue.decide(self,order,true)
		rescue.finish_restore(self,personal.get("rescue"))
		if me.lost: rescue.follow(self)
	persist()
	send_pose(true)
	if book.replaying:
		notice.emit("陪队友重走这一段，原背包和成绩已保留")
	elif _reunion.restored:
		notice.emit("队伍追上了，已取回原来的背包与进度")

func _packet() -> Dictionary:
	_tick+=1
	return {"session":session,"level":r.stage,"tick":_tick}

func _pose_packet() -> Dictionary:
	var data=_packet()
	data["body"]=my_data()
	data["bag"]=Ledger.pack(me.pack,R.ITEMS.size())
	data["ack"]=_committed
	return data

# Four poses with named fields no longer fit comfortably in one Wi-Fi packet.
# Keep the internal dictionary API and use a short positional tuple over ENet.
static func _wire(p:Dictionary) -> Array:
	var flags=int(p.down)+2*int(p.done)+4*int(p.get("long",false))+8*int(p.get("bridge",false))
	flags+=16*int(p.get("lost",false))+(clampi(roundi(p.get("left",0.0)*100),0,12000)<<5)
	if p.get("palm",false):flags|=1<<19
	# Keep the pose within the existing 31-bit field and the same MTU.
	flags|=(p.get("supply",0)&127)<<20
	flags|=(p.get("throwing",0)&15)<<27
	# Preserve the 14-value pose and its 32-bit integer. Each frog owns
	# one colour, separate from wardrobe choice. Old colours default to -1.
	var style_word=p.style+R.STYLES.size()*(p.get("pigment",-1)+1)
	return [p.p,p.v,p.f,p.s,style_word,p.nick,p.get("hat",0),p.get("gear",0),p.g,p.cp,p.hp,p.st,flags,p.get("phase",0)]

static func _pose(raw:Variant) -> Dictionary:
	if not raw is Array or raw.size()!=14 or not raw[12] is int: return {}
	if not raw[4] is int or raw[4]<0 or raw[4]>=0x1000001*R.STYLES.size():return {}
	var flags=raw[12]
	return {"p":raw[0],"v":raw[1],"f":raw[2],"s":raw[3],"style":raw[4]%R.STYLES.size(),"pigment":int(raw[4]/R.STYLES.size())-1,"nick":raw[5],"hat":raw[6],"gear":raw[7],
		"g":raw[8],"cp":raw[9],"hp":raw[10],"st":raw[11],"down":bool(flags&1),"done":bool(flags&2),
		"long":bool(flags&4),"bridge":bool(flags&8),"lost":bool(flags&16),"palm":bool(flags&(1<<19)),"supply":(flags>>20)&127,"throwing":(flags>>27)&15,"left":((flags>>5)&16383)*0.01,"phase":raw[13]}

func _frame_packet() -> Dictionary:
	var data=_packet()
	var actors={}
	for peer in players: actors[peer]=_wire(players[peer])
	data.merge({"a":actors,"t":clock,"fogt":fog_clock,"cp":fog_cp,"party":_party,"leg":_leg_party})
	return data

func send_pose(reliable:bool=false):
	if not running: return
	players[id]=my_data()
	if not lan.online(): return
	if id==1:
		lan.send_to(0,"frame",_frame_packet(),reliable)
	else: lan.send_to(1,"pose",_pose_packet(),reliable)

func _accept_pose(sender:int,d:Dictionary) -> bool:
	if not d.get("tick") is int or d.tick<=_last_pose.get(sender,-1): return false
	if not d.get("body") is Dictionary or not _validate_move(d.body): return false
	var arrived=not players.has(sender)
	_last_pose[sender]=d.tick
	if not rescue.accept(sender,d.body): return false
	players[sender]=d.body
	if crew!=null:crew.hands.remember(self,sender,d.body)
	if d.body.done:pouch.landed(self,sender)
	if arrived: notice.emit(player_name(sender)+" 加入了队伍")
	ledger.observe(sender,d.get("bag"),d.get("ack"),R.ITEMS.size())
	_watch[sender]=Time.get_ticks_msec()
	if lan.loading():lan.map_motion(sender,r.stage)
	return true

func _on_message(sender,tag,d):
	if id==1:
		if not running or sender==1: return
		if tag=="hello":
			lan.send_to(sender,"invite",{"session":session})
			return
		if d.get("session")!=session: return
		if tag=="ticket":
			_admit(sender,d)
			return
		if not ledger.tickets.has(sender): return
		if aboard and tag=="vote":
			if not _photo_active and d.get("revision")==revision and d.get("value") is bool:
				votes[sender]=d.value
			_send_board()
			return
		if d.get("level")!=r.stage: return
		if crew!=null and crew.receive(self,sender,tag,d):return
		if tag=="pose": _accept_pose(sender,d)
		elif tag=="act" and d.get("event") is String and d.get("req") is int and d.req>_accepted.get(sender,0):
			# Carry the exact submitting pose on the reliable channel. A
			# request must not depend on the preceding motion packet arriving.
			if not d.get("body") is Dictionary or not _validate_move(d.body):
				_reject(sender,d,"位置尚未同步，请稍后再试")
				return
			_accept_pose(sender,d)
			if not players.has(sender):
				_reject(sender,d,"位置尚未同步，请稍后再试")
				return
			_accepted[sender]=d.req
			_authorize(sender,d.event,d)
		return
	if sender!=1: return
	if tag=="invite" and not running and d.get("session") is String:
		var ticket=_saved_seat(d.session)
		var receipt=book.guest_for(d.session).get("receipt",0) if not ticket.is_empty() else 0
		lan.send_to(1,"ticket",{"session":d.session,"ticket":ticket,"receipt":receipt})
		return
	if tag=="load" or tag=="next":
		_load_packet(tag,d)
		return
	if not running or d.get("session")!=session: return
	if tag=="left" and d.get("who") is int:
		_clear_peer(d.who)
		return
	if tag=="bell" and aboard:
		if d.get("revision")!=revision: return
		if d.get("start")==true:
			_photo_active=true
			photo_left=4.5
			lines.hear(d.get("croak"),1)
		elif d.get("start")==false:
			_cancel_photo(str(d.get("line","合影已取消")).left(48))
		return
	if tag=="chart" and aboard:
		if not (d.get("revision") is int and d.revision>=revision and d.get("mode") in [0,1,2] and d.get("code") is int and d.get("daily") is bool and d.get("votes") is Dictionary): return
		if d.revision!=revision: notice.emit("航线变更，请重新准备")
		revision=d.revision
		r.code=d.code
		r.mode=d.mode
		me.mode=d.mode
		daily=d.daily
		votes=d.votes
		return
	if d.get("level")!=r.stage: return
	if crew!=null and crew.receive(self,sender,tag,d):return
	if tag=="frame":
		if not d.get("tick") is int or d.tick<=_last_pose.get(1,-1): return
		if not _number(d.get("t")) or not _number(d.get("fogt")) or not d.get("cp") is int or not d.get("a") is Dictionary: return
		if d.cp<0 or d.cp>=r.end or d.cp%r.length!=0 or d.fogt<0 or d.t<0: return
		if waiting_start:
			if not _validate_move(_pose(d.a.get(1))):return
			waiting_start=false
		_last_pose[1]=d.tick
		if lan.loading():lan.map_motion(1,r.stage)
		_frame_silence=0.0
		if absf(d.t-clock)>0.5: clock=d.t
		else: clock=lerpf(clock,d.t,0.17)
		fog_cp=d.cp
		fog_clock=d.fogt
		if d.get("party") is int: _party=clampi(d.party,1,4)
		if d.get("leg") is int: _leg_party=clampi(d.leg,1,4)
		var live=lan.peers()
		for i in d.a:
			if i not in live: continue
			var pose=_pose(d.a[i])
			if _validate_move(pose): players[i]=pose
	elif tag=="event": _apply(d)
	elif tag=="declined":
		_unlock_pending(d.get("req",-1))
		cables.declined(d.get("req",-1))
		if d.get("line") is String and not d.line.is_empty(): notice.emit(d.line.left(50))

func _unlock_pending(number):
	if not _pending.has(number): return
	if _pending[number]=="gift": pending_gift=0
	if _pending[number]=="piton": pending_piton=false
	_pending.erase(number)

func _reject(who,d,line:String="") -> bool:
	if who==id:
		_unlock_pending(d.get("req",-1))
		if not line.is_empty(): notice.emit(line)
	else:
		lan.send_to(who,"declined",{"session":session,"level":r.stage,"req":d.get("req",-1),"line":line})
	return false

func pick_supply(tile:int):
	if not running or aboard or tile<0 or tile!=reachable_loot or me.down>0 or me.carried_by:return
	if r.loot_near(me.p,taken)!=tile or fallen.has(tile):return
	if command("claim",{"tile":tile}):
		reachable_loot=-1
		ask_clock=.30

func command(tag:String,data:Dictionary) -> bool:
	if not running or waiting_start: return false
	if aboard and tag not in DECK_COMMANDS: return false
	if cables.riding and tag not in ["cable_cancel","ping"]:return false
	if me.lost and tag not in ["guide","drop"]: return false
	var d=data.duplicate()
	if tag=="flare" and _using_item!=12:return false
	if tag=="share" and (_using_item not in [57,58,59] or _using_item!=d.get("item")):return false
	var ingredient=tag=="pouch" and d.get("verb")=="cook"
	if tag=="gift" or ingredient:
		var item=d.get("item",0)
		if pending_gift or pending_piton: return false
		if not _usable(item) or me.count(item)<=0: return false
		if me.carried_by or me.down>0:
			notice.emit("先站稳再递出补给")
			return false
		pending_gift=item
	if tag=="piton":
		if pending_piton or pending_gift: return false
		if me.count(2)<1:
			notice.emit("需要一枚绳钉")
			return false
		if me.did_finish or not _stable(my_data()) or me.carried_by or me.on_bridge:
			notice.emit("无法固定绳钉")
			return false
		pending_piton=true
	_request+=1
	if tag in ["gift","piton"] or ingredient:
		_pending[_request]="gift" if ingredient else tag
		pending_time=0.0
	d["req"]=_request
	d["event"]=tag
	if id==1:
		players[id]=my_data()
		return _authorize(id,tag,d)
	d.merge(_pose_packet(),true)
	lan.send_to(1,"act",d)
	return true

func _broadcast(actor,tag,data={},effects={}):
	data["actor"]=actor
	data["event"]=tag
	var clip=lines.group(tag,data)
	if clip:data["croak"]=clip
	data["level"]=r.stage
	data["session"]=session
	# The helper can go offline after the team accepted an action but
	# before the confirmation reaches that phone. Keep its badge credit
	# on the same durable, ordered ledger as a handover. Never replay the
	# physical pull or put a disconnected passenger back on a shoulder.
	if not aboard and effects.is_empty():
		if tag=="carry":
			effects={actor:_op(0,0,"carry")}
		elif tag in ["pull","revive"] or (tag=="rescue" and data.get("kind")=="lift"):
			effects={actor:_op(0,0,"revive")}
	if not effects.is_empty():
		ledger.record(effects)
		data["effects"]=effects
	# Commit first so a guest can reconnect even if its connection drops
	# during the reliable delivery. Private tickets never enter a broadcast.
	_apply(data)
	lan.send_to(0,"event",data)

func _qty(who:int,item:int) -> int:
	return me.count(item) if who==id else ledger.qty(who,item)

static func _usable(item) -> bool:
	return item is int and item>0 and item<R.ITEMS.size() and item!=4

static func _op(item:int,amount:int,credit:String="") -> Dictionary:
	return {"item":item,"delta":amount,"credit":credit}

static func _valid_receipt(op) -> bool:
	if not op is Dictionary or not op.get("n") is int or not op.get("item") is int or not op.get("delta") is int: return false
	if op.get("credit")=="express": return Express.valid_credit(op)
	if op.get("credit")=="ground":return (not op.has("plate") or preload("res://relay_pan.gd").valid(op)) and op.get("token") is int and op.get("stage") is int and op.get("key") is int and op.item==0 and op.delta==0
	if op.get("credit")=="gather":return preload("res://crew_field.gd").valid(op)
	if op.get("credit")=="wild": return Field.valid_credit(op)
	if op.get("credit")=="cook":return op.item in Pouch.Meal.MENU and op.delta==-1
	if op.get("credit") in ["stamps","carry","revive"]:return op.item==0 and op.delta==0
	if not op.get("credit") in ["","gift","receive","piton"]: return false
	return _usable(op.item) and op.delta in [-1,1]

func _credit(op:Dictionary,pack:Dictionary,progress:Dictionary,backup:Variant=null,stage:int=-1):
	if op.credit in ["carry","revive"]:
		# A live action already marked its helper. An inbox recovery
		# has no corresponding physical action.
		if backup!=null:book.mark(op.credit)
		_receipt=op.n
		return
	if op.credit=="wild":
		Field.credit(book,op)
		_receipt=op.n
		return
	if op.credit=="express":
		var level=r.stage if backup==null else stage
		Express.credit(book,op,me if backup==null else backup,level)
		if op.level==level and op.reward=="guard":
			if backup==null: _express_guard+=45.0
			else: backup["express_guard"]=45.0+float(backup.get("express_guard",0.0))
		_receipt=op.n
		return
	if op.item!=0:
		pack[op.item]=clampi(int(pack.get(op.item,0))+op.delta,0,99)
		if pack[op.item]==0: pack.erase(op.item)
	if op.credit=="ground":
		if op.has("plate"):
			if backup==null and crew!=null:preload("res://relay_pan.gd").finish(self,op)
			else:book.mark("cook")
		elif backup==null and crew!=null:crew._debit(self,op.token,false)
		if op.get("toss",false):
			book.mark("gift")
			progress.exchange=int(progress.get("exchange",0))|1
			if progress.exchange==3:book.best("exchange",1)
	elif op.credit=="gather":
		if backup==null and crew!=null:crew.grant(self,op)
	elif not op.credit.is_empty(): book.mark(op.credit)
	if op.credit=="piton": book.mark("item2")
	if op.credit in ["gift","receive"]:
		progress.exchange=int(progress.get("exchange",0)) | (1 if op.credit=="gift" else 2)
		if progress.exchange==3: book.best("exchange",1)
	_receipt=op.n

func _deck_y(p:Vector3) -> float:
	return r.floor_at(p) if r.has_method("floor_at") else r.height_at(p.x,p.z)

# The gallery sits directly underneath the promenade. A short distance in
# 3D alone is insufficient: check both endpoints and the intervening floor.
func _within_reach(a:Vector3,b:Vector3) -> bool:
	if a.distance_squared_to(b)>5.5*5.5: return false
	if not aboard:return not _layered() or Paths.hands(r,a,b)
	if not r.has_method("in_museum"):return true
	if r.in_museum(a)!=r.in_museum(b) and not (r.on_stairs(a) or r.on_stairs(b)): return false
	if absf(_deck_y(a)-_deck_y(b))>3.5: return false
	for t in [0.25,0.5,0.75]:
		var mid=a.lerp(b,t)
		if absf(_deck_y(mid)-mid.y)>2.15: return false
	return true

func _layered()->bool:
	return R.is_extended(r.code) or r.has_meta("drift")

func _stable(body:Dictionary) -> bool:
	if body.g<0 or body.down or body.get("lost",false) or body.s in ["sit","pulled","rope","jump","glide","fall","slide"] or absf(body.v.y)>1.2: return false
	var point=body.p
	if aboard: return absf(point.y-_deck_y(point))<=0.48
	if Pouch.Foot.on_pad(r,point):return false
	if body.get("bridge",false):
		if _layered() and not Paths.clear_feet(r,point):return false
		return absf(point.y-r.bridge_y(point,r.row_of(point.z)))<=0.5
	if _layered():return Paths.footing(r,point)
	if absf(point.y-r.upper_floor(point))<=0.48: return true
	return absf(point.y-r.height_at(point.x,point.z))<=0.48 and r.normal_at(point.x,point.z).y>=0.61

func _release(who):
	for k in rides.keys():
		if k!=who and rides[k]!=who: continue
		var mount=players.get(k,{})
		var g=mount.get("g",-1)
		var p=mount.get("p",Vector3.ZERO)
		# The ring can be reeled in between the release and the next network
		# frame. Record the transient support while we can still see it.
		var temp=g>=0 and not aboard and (Pouch.Foot.on_pad(r,p) or p.y>Pouch.Foot._floor(r,p)+.48)
		_broadcast(k,"drop",{"target":rides[k],"tile":g,"p":p,"temporary":temp,"bridge":mount.get("bridge",false),"v":mount.get("v",Vector3.ZERO)})

func _occupied(who):
	return rides.has(who) or rides.values().has(who)

func _item_action(who:int,actor:Dictionary,d:Dictionary,item:int)->bool:
	if aboard or actor.down or actor.done or actor.get("lost",false) or rides.values().has(who):return false
	if who==id:return _using_item==item and me.count(item)>0
	# The pilot emits this action just before consuming the item. Its
	# reliable packet carries that bag even if a newer movement update
	# (which already shows the item removed) reached the host first.
	var bag=d.get("bag")
	return bag is PackedByteArray and bag.size()==R.ITEMS.size() and bag[item]>0

func _authorize(who,tag,d) -> bool:
	if not players.has(who) or (aboard and tag not in DECK_COMMANDS): return false
	var actor=players[who]
	if tag=="cable_cancel":return cables.cancel(self,who,d)
	if cables.busy(who) and tag!="ping":return _reject(who,d,"等滑车停稳再行动")
	if rescue.awaiting(who) and tag!="drop": return _reject(who,d,"正在确认归队，请稍候")
	if actor.get("lost",false) and tag not in ["guide","drop"]: return _reject(who,d)
	if tag=="laugh_stop":
		if laughs.has(who) or who==id:_broadcast(who,tag,{})
		return true
	if tag=="laugh":
		if _photo_active or actor.down or rides.has(who) or rides.values().has(who) or laughs.has(who):return false
		if not actor.done and (actor.s not in ["idle","wave"] or not _stable(actor) or actor.v.length_squared()>.36):return _reject(who,d,"先站稳脚跟")
		_broadcast(who,tag,{})
		return true
	if tag=="ground" and crew!=null:return crew.request(self,who,d)
	if tag=="contract_line" and crew!=null:return crew.unlock(self,who,d)
	if tag=="gather" and crew!=null:return crew.harvest(self,who,d)
	if tag=="impact" and crew!=null:return crew.impact(self,who,d)
	if tag=="pouch":return pouch.allow(self,who,d)
	# Reliable actions can trail a newer movement datagram. Preserve the
	# submitted foot position without rolling back anyone's visible pose.
	if who!=id and tag in ["claim","piton","crack","ping","flare"] and d.has("body"):
		actor=d.body
	var tile=d.get("tile",-1)
	var other=d.get("target",0)
	if not tile is int or not other is int or tile>=r.tiles.size(): return _reject(who,d)
	var dest=players.get(other,{})
	var nearby=not dest.is_empty() and not dest.get("lost",false) and not rescue.awaiting(other) and not cables.busy(other) and who!=other and _within_reach(actor.p,dest.p)
	var receipt=d.get("req",0)
	match tag:
		"parcel": return Express.take(self,who,d)
		"unseal":return cargo.unpack(self,who,d)
		"secure": return wild.allow(self,who,d)
		"cable":return cables.allow(self,who,d)
		"retreat":
			if not d.get("phase") is int or _occupied(who): return false
			return rescue.retreat(self,who,d.phase)
		"guide": return rescue.host_guide(self,who,other)
		"share":
			if d.get("item") not in [57,58,59] or not _item_action(who,actor,d,d.item): return false
			var recipients=[]
			for peer in players:
				var person=players[peer]
				if peer==who or person.done or person.down or person.get("lost",false) or rescue.awaiting(peer): continue
				if _within_reach(actor.p,person.p): recipients.append(peer)
			if not recipients.is_empty(): _broadcast(who,"share",{"item":d.item,"guests":recipients})
		"claim":
			if tile<0 or cargo.crates.has(tile) or taken.has(tile) or fallen.has(tile) or actor.down or actor.done or rides.values().has(who): return false
			var marker=r.tiles[tile]
			var item=marker.item
			if actor.p.distance_to(marker.p)>1.93 or item<1 or item>=R.ITEMS.size(): return false
			if not aboard and r.has_meta("drift"):
				if not Paths.pickup(r,actor.p,marker.p):return false
			elif item!=4 and not _within_reach(actor.p,marker.p):return _reject(who,d,"隔着岩壁够不到")
			var effects={}
			if item==4:
				for peer in players: effects[peer]=_op(0,0,"stamps")
			else:
				if _qty(who,item) not in range(0,99): return _reject(who,d,"这种补给已经装满了")
				effects[who]=_op(item,1)
			_broadcast(who,tag,{"tile":tile},effects)
		"crack":
			if tile<0 or cracked.has(tile) or r.tiles[tile].kind!="crack" or actor.p.distance_to(r.tiles[tile].p)>5.0: return false
			_broadcast(who,tag,{"tile":tile,"at":clock})
		"piton":
			var fragile=actor.g>=0 and r.tiles[actor.g].kind=="crack" and (not _layered() or r.tiles[actor.g].p.distance_squared_to(actor.p)<4.)
			if not _stable(actor) or actor.get("bridge",false) or actor.done or rides.values().has(who) or fragile:
				return _reject(who,d,"无法固定绳钉")
			if _qty(who,2)<1: return _reject(who,d,"需要一枚绳钉")
			if ropes.size()>=160: return _reject(who,d,"这一段绳钉已用完")
			for anchor in ropes.values():
				if anchor.p.distance_to(actor.p)<1.5: return _reject(who,d,"此处已有绳索")
			# A restored chart can keep pin 160 but lose an earlier seat.
			# Only recycle a gap after the last wire ID has been reached.
			var anchor_id=_anchor_seq+1
			if anchor_id>160:
				anchor_id=1
				while ropes.has(anchor_id):anchor_id+=1
			var length=13.0 if actor.get("long",false) else 9.3
			_broadcast(who,tag,{"anchor":anchor_id,"p":actor.p,"length":length,"req":receipt},{who:_op(2,-1,"piton")})
		"gift":
			if not nearby: return _reject(who,d,"请靠近要赠送的队友")
			if not _usable(d.get("item")) or actor.down or rides.values().has(who): return _reject(who,d,"现在无法赠送")
			if _qty(who,d.item)<1: return _reject(who,d,"这份补给已经用完")
			if _qty(other,d.item)<0: return _reject(who,d,"请等队友同步背包")
			if _qty(other,d.item)>=99: return _reject(who,d,"对方的这种补给已满")
			_broadcast(who,tag,{"item":d.item,"target":other,"req":receipt},{who:_op(d.item,-1,"gift"),other:_op(d.item,1,"receive")})
		"revive":
			if not nearby or not dest.down or actor.down or _occupied(who) or clock<=revivals.get(other,-1): return false
			if rescue.enabled:
				if not _stable(actor): return _reject(who,d,"站稳后才能救起队友")
				revivals[other]=clock+1.0
				return rescue.lift(self,who,other)
			revivals[other]=clock+1.0
			dest.down=false
			_broadcast(who,tag,{"target":other})
		"offer":
			if not nearby: return _reject(who,d,"请在同一层靠近队友" if aboard else "再靠近一点，距离不能超过 5.5 米")
			if not _stable(actor): return _reject(who,d,"请先站稳再伸手")
			if dest.down or dest.done or dest.s=="pulled" or _occupied(who) or _occupied(other): return _reject(who,d,"现在不方便拉手")
			if offers.has(other) and offers[other].end>clock and offers[other].actor!=who:
				return _reject(who,d,"队友正在回应另一位邮差")
			var ride=d.get("ride")==true
			if ride and actor.done: return _reject(who,d,"到达后可以向队友伸手")
			if not ride and not aboard and R.is_extended(r.code) and not Paths.pull(r,dest.p,actor.p):return _reject(who,d,"中间有岩石挡住，换个角度再伸手")
			_broadcast(who,tag,{"target":other,"ride":ride,"until":clock+7.0})
		"accept":
			if not offers.has(who) or offers[who].actor!=other or offers[who].end<clock: return _reject(who,d,"邀请已过期，请队友再伸手")
			if not nearby or not _stable(dest) or actor.done or actor.down:
				return _reject(who,d,"队友离得太远或没有站稳")
			if _occupied(who) or _occupied(other): return _reject(who,d,"已有队友在背上")
			if not offers[who].ride and not aboard and R.is_extended(r.code) and not Paths.pull(r,actor.p,dest.p):return _reject(who,d,"岩面阻挡了拉手")
			_broadcast(other,"carry" if offers[who].ride else "pull",{"target":who,"tile":dest.g,"p":dest.p})
		"drop": _release(who)
		"ping":
			if not d.get("call") is int or d.call<0 or d.call>=CALLS.size(): return false
			_broadcast(who,tag,{"call":d.call,"p":actor.p})
		"flare":
			if not _item_action(who,actor,d,12):return false
			_broadcast(who,tag,{"p":actor.p})
		_: return false
	return true

func _apply(d):
	if not (d.get("actor") is int and d.get("event") is String and d.get("effects",{}) is Dictionary): return
	if aboard and d.event not in ["laugh","laugh_stop","ping","offer","carry","pull","drop","pouch"]: return
	var who=d.actor
	var mine=who==id
	var to_me=d.get("target",0)==id
	var tile=d.get("tile",-1)
	if not tile is int or tile>=r.tiles.size(): return
	if d.event in ["gift","offer","pull","carry","drop","revive"] and not d.get("target") is int: return
	if d.event in ["pull","drop","ping","flare","piton"] and not _vec(d.get("p")): return
	if mine: _unlock_pending(d.get("req",0))
	var op=d.get("effects",{}).get(id)
	if op!=null and (not _valid_receipt(op) or op.n<=_receipt): return
	var award_count=book.earned.size()
	match d.event:
		"laugh":
			if not players.has(who) or laughs.has(who) or _photo_active:return
			laughs[who]=0.
			laughing.emit(who)
		"laugh_stop":_end_laugh(who)
		"pouch":
			if not pouch.apply_event(self,d):return
		"cable_open","cable_ride":
			if not cables.apply(self,d):return
		"cable_cancel":
			cables.release(self,who,d.get("serial"))
		"unearthed":
			if wildlings==null or not wildlings.traces.reveal(self,wildlings,d):return
			if id==1:persist()
		"potluck":
			if crew==null or not d.get("pan") is int or d.pan<0 or d.pan>=dispatch.bait.kitchen.fires.size():return
			for owner in d.effects:
				var part=d.effects[owner]
				if crew.others.has(owner) and _valid_receipt(part) and part.has("plate"):
					var rows=crew.others[owner].view[5]
					for i in range(rows.size()-1,-1,-1):
						if rows[i][0]==part.key:
							if part.plate==0:rows.remove_at(i)
							else:
								rows[i][0]=part.serve
								rows[i][1]=part.plate
								rows[i][5]=0.
			dispatch.bait.cue(self,"cook",dispatch.bait.kitchen.fires[d.pan]+Vector3.UP*1.25,"sizzle",6)
		"handover":
			if crew==null:return
			if crew.others.has(who):
				var items=crew.others[who].view[5]
				for k in range(items.size()-1,-1,-1):
					if items[k][0]==d.key:items.remove_at(k)
			if _vec(d.get("caught")):
				if to_me and op!=null and op.credit=="receive":
					crew.hands.squeeze=.32
					crew.hands.caught_item=op.item
				dispatch.bait.cue(self,"catch",d.caught,"pickup")
			elif to_me:sound.emit("pickup")
		"contract_line":
			if crew==null or not d.get("line") is int or d.line<0 or d.line>=cables.list.size():return
			var h=cables.list[d.line]
			if h.open or h.rider or not d.get("serial") is int or d.serial<=h.serial:return
			h.open=true
			h.side=0
			h.from=0.
			h.serial=d.serial
			if id==1:persist()
		"gather":
			if crew==null or not crew.picked(self,d):return
		"wild_begin","wild_touch","wild_clear":
			if not wild.apply(self,d):return
		"express":
			if not Express.apply_event(self,d): return
		"unseal":
			if not cargo.receive(self,d):return
		"claim":
			if tile<0 or taken.has(tile): return
			taken[tile]=who
			var item=r.tiles[tile].item
			if item==4:
				stamps+=1
				run_stamps+=1
				if 9 in me.perks: me.boost+=12
				sound.emit("stamp")
				detail.emit("全队收集邮票  %d / %d" % [stamps,r.stamps])
			elif mine:
				sound.emit("pickup")
				detail.emit(R.ITEMS[item]+" +1")
			refresh.emit()
		"crack":
			if tile>=0 and _number(d.get("at")): cracked[tile]=d.at
		"piton":
			if not d.get("anchor") is int or d.anchor<=0 or d.anchor>160 or not _number(d.get("length")): return
			ropes[d.anchor]={"p":d.p,"length":clampf(d.length,1.0,13.0)}
			_anchor_seq=maxi(_anchor_seq,d.anchor)
			refresh.emit()
			if mine:
				last_item=2
				sound.emit("rope")
				detail.emit("已在脚下架绳")
			else: detail.emit(player_name(who)+" 架好了绳索")
		"gift":
			if not _usable(d.get("item")): return
			if mine: notice.emit("已递给"+player_name(d.target))
			if to_me:
				sound.emit("pickup")
				notice.emit(player_name(who)+" 递来"+R.ITEMS[d.item])
		"rescue": rescue.decide(self,d)
		"guide": rescue.apply_guide(self,d)
		"share":
			if d.get("item") not in [57,58,59] or not d.get("guests") is Array: return
			if id in d.guests and not me.lost and not me.did_finish and me.down<=0:
				ItemRoutes.share(me,d.item)
				notice.emit(player_name(who)+" 分享了 "+R.ITEMS[d.item])
				sound.emit("item")
				persist()
			elif mine: detail.emit("和附近 "+str(d.guests.size())+" 位队友分享了补给")
		"revive":
			if to_me and me.down>0: me.recover(r,true)
			if mine:
				me.reach_time=2.2
				if not aboard: book.mark("revive")
		"offer":
			if not d.get("ride") is bool or not _number(d.get("until")): return
			offers[d.target]={"actor":who,"ride":d.ride,"end":d.until}
			if to_me:
				notice.emit(player_name(who)+(" 想背你" if d.ride else " 向你伸手"))
				sound.emit("ping")
			elif mine:
				me.reach_time=2.2
				notice.emit("等待回应")
		"carry":
			offers.erase(d.target)
			rides[who]=d.target
			if players.has(who):senses.crew(self,2,players[who].p+Vector3.UP*1.05)
			if to_me:
				me.carried_by=who
				me.rope=-1
			if mine:
				me.passenger=d.target
				me.stam=minf(me.stam,me.max_stam())
				if not aboard: book.mark("carry")
		"pull":
			offers.erase(d.target)
			if to_me:
				if aboard or not R.is_extended(r.code) or Paths.pull(r,me.p,d.p):me.start_pull(d.p)
				else:notice.emit("岩面阻挡了拉手")
			if not to_me or me.assist_time>0.:senses.crew(self,0,d.p+Vector3.UP*.97)
			if mine:
				me.reach_time=2.2
				if not aboard: book.mark("revive")
		"drop":
			rides.erase(who)
			if tile>=0:senses.crew(self,3,d.p+Vector3.UP*.11)
			if mine: me.passenger=0
			if to_me:
				me.carried_by=0
				var resting_point=me.stable
				var saved_ground=me.safe
				var previous=me.last
				var temporary=d.get("temporary",false)==true or (not aboard and Pouch.Foot.on_pad(r,d.p))
				var stamina=me.stam
				var facing=me.face
				var on_bridge=d.get("bridge",false)==true
				# The actual foot position may be tens of metres from the nearest
				# route marker. Copy it exactly, with no free stamina on a drop.
				if tile>=0:
					me.spawn({"p":d.p,"id":tile})
					me.stam=minf(stamina,me.max_stam())
					me.face=facing
					me.on_bridge=on_bridge
					if on_bridge or temporary:
						me.stable=resting_point
						me.safe=saved_ground
						me.last=previous
					var place=r.tiles[tile]
					if not aboard and not temporary and place.kind=="camp" and place.row==me.cp+r.length and me.p.distance_to(place.p)<=5.6:
						me.camp(r,place.row)
				else:
					me.ground=-1
					me.wall=-1
					me.rope=-1
					me.p=d.p
					me.fall_from=d.p.y
					me.v=d.v if _vec(d.get("v")) else Vector3.ZERO
					me.invul=2.0
					me.state="fall"
		"ping","flare":
			var flare=d.event=="flare"
			if not flare and (not d.get("call") is int or d.call<0 or d.call>=CALLS.size()): return
			if flare: me.stam=minf(me.stam+50,me.max_stam())
			var line="信号弹" if flare else CALLS[d.call]
			calls[who]={"text":line,"p":d.p,"end":clock+(12 if flare else 5),"flare":flare}
			if who==id:detail.emit(line)
			sound.emit("signal" if flare else "ping")
		_: return
	if d.has("croak"):lines.hear(d.croak,who)
	if op!=null:
		_credit(op,me.pack,_tasks)
		me._mass()
	if (id==1 and d.has("effects")) or op!=null:
		var saved=persist()
		if id!=1: send_pose(true)
		elif saved and op!=null and lan.online():
			# A peer can recover its last handover from our receipt tail. The
			# host has no upstream copy, so mirror its own side in both slots.
			book.save()
	elif mine and d.event in ["pull","revive","carry"] and book.earned.size()>award_count:
		# Rescue without an inventory receipt still earns a permanent wardrobe item.
		persist()

func _end_laugh(who:int):
	if laughs.erase(who):laugh_ended.emit(who)

func skip_laugh():
	if not laughs.has(id):return
	_end_laugh(id)
	if running:command("laugh_stop",{})

func _laugh_time(dt:float):
	if laughs.is_empty():return
	for who in laughs.keys():
		if not players.has(who) or _photo_active:
			_end_laugh(who)
			continue
		var peer=players[who]
		var moving=peer.s not in ["idle","wave","cheer"] or peer.v.length_squared()>.36
		laughs[who]+=dt
		if laughs[who]>=Joy.END or peer.down or peer.get("lost",false) or (moving and not peer.done and laughs[who]>.24):
			_end_laugh(who)

func ping(n):
	if not running or me.lost or n<0 or n>=CALLS.size(): return
	command("ping",{"call":n})
	if not aboard: book.mark("ping")
	me.wave=4.30

func nearest(limit:float,only_down:bool=false):
	var best_id=0
	for i in players:
		if id==i or cables.busy(i) or players[i].get("lost",false): continue
		if only_down and not players[i].down: continue
		var d=me.p.distance_to(players[i].p)
		if d<=5.5 and not _within_reach(me.p,players[i].p): continue
		if aboard and d>5.5:continue
		if d<=limit:
			limit=d
			best_id=i
	return best_id

func reach(who:int=0,ride:bool=false) -> bool:
	if not running or me.lost or cables.riding: return false
	if offers.has(id) and (who==0 or offers[id].actor==who) and not ride:
		return command("accept",{"target":offers[id].actor})
	if who==0 and not ride: who=nearest(5.5,true)
	if who==0: who=nearest(5.5)
	if who==0 or not players.has(who) or who==id or players[who].get("lost",false):
		notice.emit("请靠近队友再伸手")
		return false
	if not _within_reach(me.p,players[who].p):
		notice.emit("请在同一层靠近队友" if aboard else "够不到队友")
		return false
	if players[who].down: return command("revive",{"target":who})
	if not _stable(my_data()):
		notice.emit("请先站稳再伸手")
		return false
	return command("offer",{"target":who,"ride":ride})

func _load_anchors(saved:Dictionary):
	_rope_population=-1
	_offered_turn=Vector3.INF
	_personal_line.clear()
	_anchor_seq=0
	ropes={}
	for k in saved:
		if not k is int or k<=0 or k>160: continue
		var a=saved[k]
		if not a is Dictionary or not _vec(a.get("p")) or not _number(a.get("length")): continue
		if a.length<1 or a.length>13: continue
		if not aboard and _layered() and not Paths.footing(r,a.p):continue
		ropes[k]={"p":a.p,"length":a.length}
		_anchor_seq=maxi(_anchor_seq,k)

func available_rope():
	if not running or aboard or cables.riding or not me.can_grip_rope():return -1
	var fixed=_pinned_rope()
	if fixed>=0:return fixed
	if dispatch!=null and dispatch.active_kind()==dispatch.NEST and dispatch.nest.strap.available(self,dispatch):return 0
	return -1

func _pinned_rope():
	if me.p==_rope_from and ropes.size()==_rope_population: return _rope_best
	_rope_from=me.p
	_rope_population=ropes.size()
	_offered_turn=Vector3.INF
	_personal_line.clear()
	# Detours only reduce the score, so once the next candidate cannot
	# beat the best usable line we can stop simulating climb frames.
	var candidates=[]
	for key in ropes:
		var anchor=ropes[key]
		var delta=anchor.p-me.p
		var dist=delta.length()
		if delta.y<0.1 or dist>anchor.length or dist<0.8: continue
		var value=delta.y-0.31*Vector2(delta.x,delta.z).length()
		candidates.append([value,key,dist])
	if candidates.size()>1:
		candidates.sort_custom(func(a,b): return a[0]>b[0] if a[0]!=b[0] else a[1]<b[1])
	var next=-1
	var score=-999.0
	for candidate in candidates:
		var value=candidate[0]
		if value<score: break
		var key=candidate[1]
		var detour=_rope_detour(me.p,ropes[key].p,candidate[2],ropes[key].length)
		if detour<0: continue
		value-=detour
		if value>score or (value==score and key<next):
			score=value
			next=key
			_offered_turn=_route_turn
	_rope_best=next
	return next

func _rope_detour(origin:Vector3,top:Vector3,distance:float,length:float=13.0) -> float:
	_route_turn=Vector3.INF
	var stacked=_layered()
	if stacked and (not Paths.clear_feet(r,origin) or not Paths.footing(r,top)):return -1.0
	var direct=_rope_segment(origin,top,distance,stacked)
	if direct>=0. and (not stacked or direct<=length+.01):return maxf(0.,direct-distance)*.55
	if not stacked or r.tors==null or r.tors.nearby(top).is_empty():return -1.
	# An exposed ledge can have a clear vertical approach even when the
	# straight chord intersects the slab. The rope first rounds the lip,
	# then continues to the real anchor. Never spend more than its length.
	var horizontal=Vector2(top.x-origin.x,top.z-origin.z).length()
	if horizontal<.24:return -1.
	for f in [.69,.50,.31,.14,0.]:
		var bend=origin.lerp(top,f)
		bend.y=top.y+.14
		var first=origin.distance_to(bend)
		var last=bend.distance_to(top)
		if first+last>length+.01 or not Paths.clear_feet(r,bend):continue
		var a=_rope_segment(origin,bend,first,true)
		if a<0. or a+last>length+.01:continue
		var b=_rope_segment(bend,top,last,true)
		if b<0. or a+b>length+.01:continue
		_route_turn=bend
		return maxf(0.,a+b-distance)*.55
	return -1.

func _rope_segment(origin:Vector3,top:Vector3,distance:float,stacked:bool) -> float:
	# Test the actual climbing step at the project's physics rate. This
	# includes terrain deflection and the same headroom test as the rider.
	var stride_max=Pilot.ROPE_SPEED/Engine.physics_ticks_per_second
	var limit=ceili((distance*2.0+2.0)/stride_max)+8
	var walked=0.0
	var p=origin
	for i in limit:
		var aim=Pilot.rope_step(r,p,top,stride_max)
		if not aim.is_finite(): return -1.0
		if stacked and r.roof(aim)<aim.y+1.53:return -1.0
		walked+=p.distance_to(aim)
		p=aim
		if p.distance_to(top)<0.001:return walked
	return -1.0

func _line_for_rider()->Dictionary:
	# Index zero belongs to the basket. The shared / saved anchor list
	# never contains it. Pulling the mail back cannot leave a phantom pin.
	if me.rope==0 and dispatch!=null:return dispatch.nest.strap.rider(dispatch)
	# This small scratch dictionary belongs only to the local climber.
	# The shared anchor never contains another player's approach point.
	if me.rope<0 or not _offered_turn.is_finite():return ropes
	if me.rope!=_rope_best or not ropes.has(me.rope) or me.p.distance_squared_to(_offered_turn)<.000001:
		_offered_turn=Vector3.INF
		_personal_line.clear()
		return ropes
	if _personal_line.is_empty():
		var copy=ropes[me.rope].duplicate()
		copy["via"]=_offered_turn
		_personal_line[me.rope]=copy
	return _personal_line

# Hazard origins match the renderer's mesh pivots. Sample after moving in
# XZ so the rock and warning circle share one contact point, even on slopes.
func _update_hazards(hits):
	var active=hits and not me.lost and me.down<=0 and not me.did_finish and not me.carried_by and me.assist_time<=0
	if active and (me.wall>=0 or me.state=="climb"): _climb_until=clock+0.4
	for i in range(r.hazards.size()):
		var h=r.hazards[i]
		var t=r.tiles[h.id]
		var u=fposmod(clock*0.25+h.phase,1.0)
		var angle=u*TAU
		var pos=t.p
		var lift=0.39
		var radius=0.74
		var live=true
		var warning=true
		var top=0.78
		match h.kind:
			0:
				pos.x+=h.dir*0.95
				pos.z+=sin(h.phase)*0.7
				radius=0.73
			1:
				pos.x+=sin(angle)*t.rx*0.95
				lift=0.59
				radius=0.86
				top=1.10
			2,3:
				pos.x+=h.dir*0.52
				lift=0.88+maxf(0,0.79-u)*22 if h.kind==3 else 0.025
				radius=1.38 if h.kind==2 else 1.09
				top=1.45 if h.kind==2 else 1.10
				live=u>=0.79 and u<0.94
				warning=u>=0.34 and u<0.94
			4:
				pos.x+=cos(angle)*2.7
				lift=1.69+sin(angle)
				pos.z+=0.45
				live=lift<1.55
				top=lift+0.35
			5:
				pos.x+=cos(angle)*1.35
				pos.z+=sin(angle)*1.35
				lift=0.48
				radius=0.82
				top=1.0
		var surface=r.height_at(pos.x,pos.z)
		pos.y=surface+lift
		var data=hazard_data[i]
		data.pos=pos
		data.surface=surface
		data.u=u
		data.live=live and not fallen.has(h.id)
		data.warning=warning and not fallen.has(h.id)
		data.radius=radius
		if not active or not data.warning: continue
		var delta=me.p.y-surface
		if delta < -1.55 or delta>top+0.75: continue
		var dx=me.p.x-pos.x
		var dz=me.p.z-pos.z
		var distance_sq=dx*dx+dz*dz
		if distance_sq>(radius+0.9)*(radius+0.9): continue
		# A camera facing a cliff can hide the warning circle below a lip.
		# Offer a short reaction window once per approach, including mantles.
		if clock<=_climb_until and clock>data.clear:
			data.grace=clock+0.95
			detail.emit(R.HAZARDS[h.kind])
		if data.grace>=0.0: data.clear=clock+1.5
		if not data.live or me.invul>0 or clock<data.grace: continue
		if distance_sq<radius*radius and delta>=-0.55 and delta<top:
			me.injury(R.HAZARDS[h.kind])

func _explore():
	# Replay suppresses permanent medals. A still-locked arch would otherwise
	# request another disk commit at every physics tick under the same roof.
	if book.replaying or me.lost or me.down>0 or me.carried_by or me.did_finish or me.assist_time>0:
		_cross_id=-1
		return
	if me.ground>=0:
		if r.biome==0 and me.water>0.12 and not book.earned.has("two_loops"): _tide_cp=me.cp
		if not book.earned.has("long_haul"):
			var ceiling=r.roof(me.p)
			if ceiling<9999.0 and ceiling-me.p.y>=1.5:
				book.best("arch",1)
				persist()
	if book.earned.has("glide_2"): return
	if me.rope>=0 or (me.ground<0 and me.state not in ["climb","fall"]):
		_cross_id=-1
		return
	var span=r.bridge_here(me.p,r.row_of(me.p.z))
	if span==null:
		_cross_id=-1
		return
	var u=(me.p.x-span.from.x)/(span.to.x-span.from.x)
	# The bridge and the bank can trade places under a walker's feet near
	# the mooring. Count that seam, but require a real step on the middle
	# span and a continuous route inside the railings. Never count a jump.
	var on_boards=me.on_bridge and me.ground>=0
	if not on_boards:
		var offset=me.p.y-r.bridge_point(span,u).y
		var at_bank=u<0.33 or u>0.67
		if offset< -0.24 or offset>(1.9 if at_bank else 0.72):
			_cross_id=-1
			return
	if _cross_id!=span.b or absf(u-_cross_last)>0.1:
		_cross_id=span.b
		_cross_side=0
		_cross_middle=false
	_cross_last=u
	if me.ground<0: return
	if on_boards and u>=0.33 and u<=0.67: _cross_middle=true
	var edge=clampf(1.8/span.from.distance_to(span.to),0.015,0.16)
	var side=-1 if u<edge else (1 if u>1.0-edge else 0)
	if side==0: return
	if _cross_side==-side and _cross_middle:
		book.best("crossing",1)
		persist()
	_cross_side=side
	_cross_middle=false

func _follow_carrier():
	if me.carried_by and players.has(me.carried_by):
		var carrier=players[me.carried_by]
		me.p=carrier.p+Vector3(0,0.50,0.54).rotated(Vector3.UP,carrier.f)
		if not aboard and R.is_extended(r.code):me.p=Paths.passenger(r,carrier.p,me.p)
		me.face=carrier.f
		me.v=carrier.v
		if carrier.g>=0 and (aboard or not Pouch.Foot.on_pad(r,carrier.p)):
			if not carrier.get("bridge",false):me.safe=carrier.g
			if not carrier.get("bridge",false) and _stable(carrier): me.stable=carrier.p
			if not aboard and carrier.cp==me.cp+r.length and carrier.cp<r.end: me.camp(r,carrier.cp)
	else:
		me.auto_grab=book.prefs.grab

func step(dt:float,move:Vector3,tap:bool,held:bool,grab:bool):
	if not running: return
	if id!=1 and lan.online():
		var silent=_frame_silence
		_frame_silence+=dt
		if silent<6.0 and _frame_silence>=6.0: notice.emit("正在等待房主同步")
		if _frame_silence>=20.0 and (not lan.loading() or _frame_silence>=40.0):
			lan.abort_client("房主暂停了同步，重新加入可继续登山")
			return
	if waiting_start:return
	lines.tick(dt)
	_laugh_time(dt)
	# Reading a completed stage summary should not lengthen the expedition.
	var waiting_for_next=all_done()
	if not waiting_for_next: clock+=dt
	pouch.tick(self,dt)
	r.live_time=clock
	if not aboard: r.update_climate(clock)
	r.broken=fallen
	send_clock+=dt
	_link_clock+=dt
	if id==1 and _link_clock>=1.0:
		_link_clock=0.0
		for peer in _watch.keys():
			if Time.get_ticks_msec()-_watch[peer]>40000: lan.expire(peer)
	for i in calls.keys():
		if calls[i].end<clock: calls.erase(i)
	for i in offers.keys():
		if offers[i].end<clock: offers.erase(i)
	if aboard:
		_step_photo(dt)
		if not aboard: return
		_follow_carrier()
		me.step(dt,r,move,tap,held,grab,fallen,ropes,0.0,-9999.0)
		if not book.earned.has("skewer") and me.ground>=0 and not me.carried_by and me.p.y< -0.08 and r.in_pool(me.p):
			book.best("pool",1)
			persist()
		if send_clock>=1.0/15.0:
			send_clock=fmod(send_clock,1.0/15.0)
			send_pose()
		return
	if not waiting_for_next: fog_clock+=dt
	autosave+=dt
	ask_clock-=dt
	if not _pending.is_empty():
		var waiting=pending_time
		pending_time+=dt
		if waiting<6.0 and pending_time>=6.0:
			notice.emit("还没收到房主的确认，已为你留好这份补给")
		if pending_time>=22.0 and id!=1:
			lan.abort_client("补给确认超时，重新加入可核对本次交接")
			return
	if id==1:
		var common=r.end if me.lost else me.cp
		for peer in lan.peers():
			var person=players.get(peer,{})
			if not person.get("lost",false): common=mini(common,person.get("cp",fog_cp))
		if common>fog_cp and common<r.end:
			fog_cp=common
			fog_clock=0.0
			persist()
	_update_cloud(0.0 if waiting_for_next else dt)
	for i in cracked.keys():
		var age=clock-cracked[i]
		if age>10:
			fallen.erase(i)
			cracked.erase(i)
		elif age>2.45: fallen[i]=true
	_follow_carrier()
	if rescue.enabled: me.rescue_solo=not lan.online() or lan.peers().is_empty()
	var before_guard=me.climate_guard
	var on_cable=cables.step(self,dt)
	if r.living!=null:r.living.tick(self,dt)
	if relay!=null:relay.tick(self,dt)
	if not on_cable:
		if not wild.hazards.is_empty():move=wild.control(self,move,grab)
		var bell=me.solo_footwork and me.shield
		me.step(dt,r,move,tap,held,grab,fallen,_line_for_rider(),r.wind(clock),fog)
		# Check the actual fallback after Pilot resolves its last stable ledge.
		# A submerged ledge would spend the bell and cause a second fall.
		if bell and not me.shield and me.p.y<fog and not lan.online():
			var guard=me.invul
			me.rally_at(r,me.cp)
			if not rescue.enabled:me.invul=guard
			me.fog_floor=fog
			persist()
	wild.step(self,dt)
	if _express_guard>0: _express_guard=maxf(0.0,_express_guard-maxf(0.0,before_guard-me.climate_guard))
	_update_hazards(not on_cable)
	if not on_cable:
		# Hazards and food during this step can also exhaust the last free slice.
		me.settle_exposure()
		_explore()
	if crew!=null:crew.hands.tick(self,grab,dt)
	if dispatch!=null:dispatch.tick(self,dt)
	if crew!=null:crew.tick(self,dt)
	elif wildlings!=null:wildlings.tick(self,dt)
	if replies!=null:replies.tick(self,dt)
	if relay!=null:relay.after(self,dt)
	senses.step(self,grab,tap)
	# A fall may briefly touch a route marker inside Pilot._fall(). Wait for
	# the final safe point before dispatching a drop or a rescue location.
	if _release_after_move:
		_release_after_move=false
		if me.passenger: command("drop",{})
	rescue.step(self,dt)
	if id==1 and not express.is_empty():
		if not rescue.enabled: players[id]=my_data()
		Express.check_arrivals(self)
	if _need_help:
		_need_help=false
		if lan.online(): ping(1)
	if me.state=="glide":
		glide_time+=dt
		if glide_time>=1:
			glide_time-=1.0
			var earned_before=book.earned.size()
			book.mark("glide")
			# Save the award on this frame, without writing on every second of flight.
			if book.earned.size()>earned_before: persist()
	# Only the team stamp has no inventory cost. A courier chooses what to carry.
	reachable_loot=-1
	if not on_cable and not me.lost and not me.did_finish and me.down<=0 and not me.carried_by and ask_clock<=0:
		var loot=r.loot_near(me.p,taken)
		if loot>=0 and not fallen.has(loot):
			if r.tiles[loot].item==4:
				command("claim",{"tile":loot})
				ask_clock=0.38
			elif _within_reach(me.p,r.tiles[loot].p):reachable_loot=loot
	if pending_finish:
		pending_finish=false
		_finish()
		send_pose(true)
	if send_clock>=1.0/15.0:
		send_clock=fmod(send_clock,1.0/15.0)
		send_pose()
	if autosave>=12.0: persist()
