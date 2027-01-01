extends RefCounted
## Local-only player profile. The two files are alternating generations of
## one profile, not two play slots. Each commit writes the older generation,
## leaving the newest verified copy intact even if writing runs out of space.
signal unlocked(title: String)
signal unlocked_id(id: String)
const Ridge=preload("res://ridge.gd")
const BADGE_GROUPS=["山巅邮路","地貌探险","攀登身手","并肩同行","极限挑战","海上集邮","营火补给","旅途奇遇"]

const DEFAULTS = {
	"style":0, "pigment":-1, "low":false, "grab":true, "sensitivity":1.0, "sound":true, "voice":true,
	"quality":2, "scene_scale":0, "frame_cap":0, "samples":0,
	"music":true, "left":false, "ip":"", "fp":true, "eye_view":true, "nickname":0, "hat":0, "gear":0,
	"assist":false, "zoom":1.0, "vibe":true, "language":"zh"
}
const FORMAT = 1
const MAGIC = 0x57504231
const MAX_BODY = 2097152
const DIGEST_SIZE = 32

var prefs: Dictionary = DEFAULTS.duplicate()
# The active checkpoint and one for the other play mode live inside the
# same two-generation save. Guests continue to use their own voyage table.
var slot: Dictionary = {}
var _parked: Dictionary = {}
var guest: Dictionary = {}
# Guest checkpoints are private to a voyage. Keep a few other boats' seats
# when switching hosts at a LAN table. These are never part of room packets.
const OTHER_VOYAGES = 3
var _other_voyages: Dictionary = {}
# In-memory guard only. A guest replaying an earlier host checkpoint keeps
# their real passport intact until this party returns to their saved stage.
var replaying: bool = false
var stats: Dictionary = {}
var earned: Dictionary = {}
var records: Dictionary = {}
# Completed summits, newest first. Segment times stay in records.
var voyages: Array = []
var uid: String = ""
var last_error: int = OK
var recovered: bool = false
var _recover_pending: bool = false
var _handoff_preview := false
var _base: String
var _current: int = -1
var _generation: int = 0
var _by_key: Dictionary = {}
var _by_id: Dictionary = {}
var _wardrobe_by_badge: Dictionary = {}

# Stable IDs are saved. Names and targets can evolve without losing a medal.
# Entries are grouped in eights. Each title is short enough for a phone card.
var badges: Array = [
	["pine","潮声来信","送达晴潮海岸","finish0",1],
	["amber","琥珀回声","送达琥珀断崖","finish1",1],
	["rain","雨滴信笺","送达紫晶雨谷","finish2",1],
	["whale","白鲸脚印","送达白鲸冰脊","finish3",1],
	["lamp","夜灯守望","送达夜灯天阶","finish4",1],
	["dawn","迎接朝阳","送达朝阳之巅","finish5",1],
	["round","一圈邮路","走完 1 轮完整邮路","clear",1],
	["veteran","老邮差","走完 3 轮完整邮路","clear",3],

	["two_loops","穿潮而过","海岸涉水后不坠落，抵达下一营地","tide_cross",1],
	["long_haul","石拱来信","走进山腹的天然石拱下","arch",1],
	["height_1","半千峰","累计海拔达到 500 米","altitude",500],
	["height_2","云端之上","累计海拔达到 1500 米","altitude",1500],
	["jump_1","蹦蹦跳跳","起跳 25 次","jump",25],
	["jump_2","小跳羚","起跳 300 次","jump",300],
	["grip_1","新手岩客","抓住岩壁 12 次","grip",12],
	["grip_2","铁指手套","抓住岩壁 150 次","grip",150],

	["spring","踩上弹簧","弹跳起飞 5 次","spring",5],
	["vault","壁上飞身","在岩壁上跃升 12 次","vault",12],
	["rope","借绳上山","借绳攀登 8 次","rope",8],
	["piton","开路先锋","架设 5 枚绳钉","piton",5],
	["glide_1","一阵风","累计滑翔 45 秒","glide",45],
	["glide_2","索桥舞者","从索桥一端走到另一端","crossing",1],
	["camps","灯火相伴","到达营地 15 次","camps",15],
	["falls","拍拍尘土","累计坠落 5 次","falls",5],

	["revive_1","伸出爪子","救起或拉上队友 1 次","revive",1],
	["revive_2","救援队长","救起或拉上队友 10 次","revive",10],
	["rescued","谢谢你","被队友救起 1 次","rescued",1],
	["gift","见者有份","赠送补给 5 次","gift",5],
	["carry","我背你走","背起队友 1 次","carry",1],
	["ping","看这里","标记位置 5 次","ping",5],
	["team_1","结伴出发","联机完成 1 关","team",1],
	["team_2","双向托付","同一轮邮路亲手递出并收到补给","exchange",1],

	["solo","独行邮差","单人完成 6 关","solo",6],
	["daily_1","今日值班","完成 1 关每日路线","daily",1],
	["daily_2","风雨无阻","完成 7 关每日路线","daily",7],
	["chase","和云赛跑","追云模式完成 1 关","chase",1],
	["flawless_1","稳稳落地","零坠落完成 1 关","flawless",1],
	["flawless_2","岩间舞者","零坠落完成 6 关","flawless",6],
	["swift_1","特快专递","210 秒内完成 1 关","swift",1],
	["swift_2","逆境来信","一轮内走完追云模式全程","chase_round",1],

	["stamp_1","首日封","收集 1 枚邮票","stamps",1],
	["stamp_2","贴满信封","收集 6 枚邮票","stamps",6],
	["stamp_3","小小藏家","收集 18 枚邮票","stamps",18],
	["stamp_4","集邮册","收集 42 枚邮票","stamps",42],
	["stamp_5","极光邮戳","收集 84 枚邮票","stamps",84],
	["stamp_6","海上展览","走进晴海号下层的成就展厅","museum",1],
	["full_1","一枚不落","集齐单关所有邮票","full",1],
	["full_2","寻宝老手","集齐 6 关的所有邮票","full",6],

	["cook_1","开饭啦","烹饪 1 次","cook",1],
	["cook_2","山野大厨","烹饪 12 次","cook",12],
	["eat","好胃口","进食 25 次","eat",25],
	["heal","随身药箱","治疗 8 次","heal",8],
	["shield","叮铃一声","护身铃抵挡 1 次坠落","shield",1],
	["balloon","热气球手","乘热气球 1 次","balloon",1],
	["feather","轻如鸿羽","吃下 3 枚羽果","item5",3],
	["tea","围炉喝茶","喝 3 杯暖茶","item6",3],

	["cake","甜蜜时刻","吃下 3 块蜜饼","item7",3],
	["mushroom","蘑菇猎人","使用 3 株弹跳菇","item8",3],
	["kite","放风筝","使用 3 次口袋风筝","item10",3],
	["goggles","雪山行家","戴上雪镜 3 次","item11",3],
	["flare","天空烟花","发射 1 枚信号弹","item12",1],
	["green","敢尝一口","吃下 3 枚青斑果","item13",3],
	["skewer","藏在水里的信","走进晴海号的泳池泡水","pool",1],
	["aid","满载而归","背包负重超过 16 时抵达营地","loaded",1]
]

func _init(profile: String = "windpost") -> void:
	# QA can pass its own profile name, never a path.
	if profile.is_empty() or not profile.is_valid_ascii_identifier():
		last_error = ERR_INVALID_PARAMETER
		return
	_base = "user://" + profile
	for kind in Ridge.INSIGNIA:
		var names=Ridge.HATS if kind=="hat" else Ridge.GEARS
		var goals=Ridge.INSIGNIA[kind]
		for i in goals.size():
			_wardrobe_by_badge[goals[i]]=names[Ridge.ACC_UNLOCK.size()+i]
	for badge in badges:
		_by_id[badge[0]]=badge
		if not _by_key.has(badge[3]):
			_by_key[badge[3]] = []
		_by_key[badge[3]].append(badge)
	var data = {}
	var sibling = {}
	for index in [0,1]:
		var candidate = _read(_path(index))
		if candidate.is_empty() and FileAccess.file_exists(_path(index)): recovered = true
		if candidate.get("gen",0) > _generation:
			sibling = data
			data = candidate
			_generation = data.gen
			_current = index
		else:
			sibling = candidate
	# The first handoff copy is not a completed departure. Keep the
	# highest observed generation as a write fence, but protect the last
	# committed slot until the next save. A sole valid copy is never lost.
	if data.get("handoff_preview")==true and sibling.get("uid")==data.uid and sibling.gen<data.gen:
		data=sibling
		_current=1-_current
		recovered=true
	# A process killed between flush() and rename may leave the most
	# recent, fully verified generation in its own staging file.
	var pending = _read(_base + ".pending")
	if pending.get("gen",0) > _generation and (data.is_empty() or pending.uid == data.uid):
		_generation = pending.gen
		if data.is_empty() or pending.get("handoff_preview")!=true:
			data = pending
			_recover_pending = true
		recovered = true
	if data.is_empty():
		recovered = false
		# Give fresh phone installs a low-cost first scene. Loaded preferences,
		# including manual resolution, MSAA and frame caps, always win.
		if OS.has_feature("android"):
			preload("res://field_quality.gd").select(prefs, "quality", 0)
		uid = Crypto.new().generate_random_bytes(16).hex_encode()
		if FileAccess.file_exists(_path(0)) or FileAccess.file_exists(_path(1)):
			# Don't write anything automatically over unreadable/future saves.
			last_error = ERR_FILE_CORRUPT
		else:
			save()
		return
	uid = data.uid
	prefs.merge(data.prefs, true)
	if prefs.has("keymap"):prefs.keymap=preload("res://helm_keys.gd").sanitize(prefs.keymap)
	if prefs.has("touch_layout"):prefs.touch_layout=preload("res://touch_layout.gd").sanitize(prefs.touch_layout)
	# One-time change of the old default. Later choices in settings persist.
	if not data.prefs.has("eye_view"):prefs.fp=true
	for key in DEFAULTS:
		if typeof(prefs[key]) != typeof(DEFAULTS[key]):
			prefs[key] = DEFAULTS[key]
	preload("res://field_quality.gd").restore(prefs)
	if prefs.language not in ["zh","en"]:prefs.language="zh"
	if prefs.pigment < -1 or prefs.pigment > 0xffffff: prefs.pigment=-1
	prefs.style = clampi(prefs.style, 0, Ridge.STYLES.size() - 1)
	if not prefs.hat in range(Ridge.HATS.size()): prefs.hat=0
	if not prefs.gear in range(Ridge.GEARS.size()): prefs.gear=0
	if not is_finite(prefs.zoom) or prefs.zoom <= 0.0: prefs.zoom = 1.0
	prefs.nickname = clampi(prefs.nickname, 0, 11)
	if not is_finite(prefs.sensitivity) or prefs.sensitivity <= 0:
		prefs.sensitivity = 1.0
	slot = data.slot
	_parked = data.get("parked",{})
	guest = data.guest
	var voyages_away=data.get("away",{})
	if voyages_away is Dictionary:
		for room in voyages_away:
			var checkpoint=voyages_away[room]
			if room is String and room!=guest.get("session") and checkpoint is Dictionary and checkpoint.get("session")==room and _valid_run(checkpoint):
				_other_voyages[room]=checkpoint
			if _other_voyages.size()>=OTHER_VOYAGES:break
	stats = data.stats
	earned = data.earned
	records = data.records
	var history = data.get("voyages", [])
	if history is Array:
		for report in history:
			if voyages.size() >= 8: break
			if _valid_voyage(report):
				voyages.append(report)
	for key in _by_key:
		_check(key, false)
	# Recompute grants only after restoring old progress. Equipping or
	# removing an accessory never consumes a badge or creates another save.
	for kind in Ridge.INSIGNIA:
		if prefs[kind]>=Ridge.ACC_UNLOCK.size() and not accessory_open(kind,prefs[kind]):
			prefs[kind]=0

func accessory_goal(kind:String, idx:int)->String:
	var i=idx-Ridge.ACC_UNLOCK.size()
	if i<0 or not Ridge.INSIGNIA.has(kind) or i>=Ridge.INSIGNIA[kind].size():return ""
	return Ridge.INSIGNIA[kind][i]

func accessory_open(kind:String, idx:int)->bool:
	if not Ridge.INSIGNIA.has(kind) or idx<0:return false
	if idx<Ridge.ACC_UNLOCK.size():return earned.size()>=Ridge.ACC_UNLOCK[idx]
	var target=accessory_goal(kind,idx)
	return not target.is_empty() and earned.has(target)

func accessory_badge(kind:String, idx:int)->Array:
	return _by_id.get(accessory_goal(kind,idx),[])

func accessory_reward(badge_id:String)->String:
	return _wardrobe_by_badge.get(badge_id,"")

static func _valid_voyage(entry:Variant) -> bool:
	if not entry is Dictionary: return false
	for field in ["code","mode","stamps","party","stage"]:
		if not entry.get(field) is int: return false
	if not (entry.get("seconds") is float or entry.get("seconds") is int): return false
	return entry.seconds>=0.0 and is_finite(entry.seconds) and entry.code>=0 and entry.mode in [0,1,2] and entry.party in range(1,5) and entry.stamps>=0 and entry.stage>0

func log_voyage(report: Dictionary) -> void:
	if replaying or not _valid_voyage(report): return
	voyages.push_front(report.duplicate())
	while voyages.size()>8: voyages.pop_back()

func mark(key: String, n: int = 1) -> void:
	if replaying or n <= 0 or key.is_empty():
		return
	stats[key] = int(stats.get(key, 0)) + n
	_check(key)

func best(key: String, n: int) -> void:
	if replaying or key.is_empty() or n <= int(stats.get(key, 0)):
		return
	stats[key] = n
	_check(key)

func _check(key: String, announce: bool = true) -> void:
	if not _by_key.has(key):
		return
	var amount = int(stats.get(key, 0))
	for badge in _by_key[key]:
		if amount >= badge[4] and not earned.has(badge[0]):
			earned[badge[0]] = true
			if announce:
				unlocked_id.emit(badge[0])
				unlocked.emit(badge[1])

func _path(which: int) -> String:
	return _base + ("_a.sav" if which == 0 else "_b.sav")

func guest_for(room:String) -> Dictionary:
	if guest.get("session")==room:return guest
	return _other_voyages.get(room,{})

func remember_guest(checkpoint:Dictionary) -> void:
	var incoming=checkpoint.session
	_other_voyages.erase(incoming)
	var leaving=guest.get("session","")
	if leaving!=incoming and not leaving.is_empty() and guest.has("ticket"):
		_other_voyages.erase(leaving)
		_other_voyages[leaving]=guest
		while _other_voyages.size()>OTHER_VOYAGES:
			_other_voyages.erase(_other_voyages.keys().front())
	guest=checkpoint

static func _digest(body: PackedByteArray) -> PackedByteArray:
	var h = HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(body)
	return h.finish()

static func _finite(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(v)

# Validate the nested fields that would otherwise enter simulation code
# unchecked. Earlier, unversioned checkpoint keys remain optional.
static func _valid_run(s: Dictionary, nested:bool=false) -> bool:
	if s.is_empty(): return true
	if s.has("hosted") and not s.hosted is bool:return false
	for key in ["stage","code","mode","stamps","run_stamps","fog_cp","party","leg_party","round_stamps","receipt"]:
		if s.has(key) and (not s[key] is int or s[key]<0): return false
	if s.get("mode",0)>2 or s.get("stage",0)>1000000 or s.get("code",0)>999999999: return false
	for key in ["clock","total","altitude","fog_clock","round_start"]:
		if s.has(key) and (not _finite(s[key]) or s[key]<0): return false
	for key in ["session","ticket"]:
		if s.has(key) and (not s[key] is String or s[key].length()>100): return false
	if s.has("region") and not s.region is int:return false
	for side in ["previous","future"]:
		if not s.has(side):continue
		# At most one leaf on either side, from the same voyage and seat.
		var entry=s[side]
		if nested or not entry is Dictionary or not _valid_run(entry,true):return false
		if not entry.has("self") or not entry.self.has("pilot") or not s.has("stage") or not entry.has("stage"):return false
		if entry.get("session")!=s.get("session") or entry.get("ticket")!=s.get("ticket"):return false
		if side=="previous" and entry.stage!=s.stage-1:return false
		if side=="future" and entry.stage<=s.stage:return false
	for key in ["self","picked","taken","ropes","cracked","ledger"]:
		if s.has(key) and not s[key] is Dictionary: return false
	if s.has("daily") and not s.daily is bool: return false
	for amount in s.get("picked",{}).values():
		if not amount is int or amount<0: return false
	var ledger=s.get("ledger",{})
	if not ledger.get("serial",0) is int or ledger.get("serial",0)<0: return false
	for group in ["pending","recent"]:
		if not ledger.get(group,{}) is Dictionary: return false
		for queue in ledger.get(group,{}).values():
			if not queue is Array: return false
			var previous=0
			for op in queue:
				if not op is Dictionary or not op.get("n") is int or op.n<=previous or op.n>ledger.get("serial",0): return false
				if not op.get("item") is int or not op.get("delta") is int or not op.get("credit") is String: return false
				previous=op.n
	var player=s.get("self",{})
	if not player.get("pilot",{}) is Dictionary or not player.get("tasks",{}) is Dictionary: return false
	for field in ["exchange","pursuit"]:
		if not player.get("tasks",{}).get(field,0) is int: return false
	if not player.get("reward",[]) is Array: return false
	for key in ["falls","choice_at","shelter_cp"]:
		if player.has(key) and not player[key] is int: return false
	if not player.get("earned_leg",false) is bool: return false
	for key in ["personal_time","moving_time","stamina","shelter_rise"]:
		if player.has(key) and not _finite(player[key]): return false
	var pilot=player.get("pilot",{})
	if not pilot.get("locker",{}) is Dictionary: return false
	if not pilot.get("pack",{}) is Dictionary or not pilot.get("perks",[]) is Array: return false
	if not pilot.get("cp",0) is int or not pilot.get("hp",0) is int: return false
	for key in ["shield","spring","goggles","did_finish","step_guard"]:
		if pilot.has(key) and not pilot[key] is bool: return false
	for key in ["heat","chill","bloom","tonic","climate_guard","slow_release","food","powder","thermal","boost","warm","scope","antidote","feather","lamp","ration","poison"]:
		if pilot.has(key) and not _finite(pilot[key]): return false
	for item in pilot.get("pack",{}):
		if not item is int and not (item is String and item.is_valid_int()): return false
		if not pilot.pack[item] is int: return false
	for perk in pilot.get("perks",[]):
		if not perk is int or perk<0 or perk>=Ridge.PERKS.size(): return false
	for reward in player.get("reward",[]):
		if not reward is int or reward <= -Ridge.ITEMS.size() or reward>=Ridge.PERKS.size(): return false
	return true

static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f = FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() < 8 + DIGEST_SIZE or f.get_32() != MAGIC:
		return {}
	var size = f.get_32()
	if size < 8 or size > MAX_BODY or f.get_length() != 8 + size + DIGEST_SIZE:
		return {}
	var body = f.get_buffer(size)
	if body.size() != size or _digest(body) != f.get_buffer(DIGEST_SIZE):
		return {}
	# Variant preserves integer inventory keys and Vector3 positions.
	# get_var(false) never instantiates serialized game objects.
	f.seek(4)
	var d = f.get_var(false)
	if not d is Dictionary or d.get("version") != FORMAT:
		return {}
	if not d.get("gen") is int or d.gen < 1 or not d.get("uid") is String or d.uid.length()!=32:
		return {}
	for field in ["prefs","slot","guest","stats","earned","records"]:
		if not d.get(field) is Dictionary:
			return {}
	if not _valid_run(d.slot) or not _valid_run(d.guest): return {}
	if d.has("parked"):
		if not d.parked is Dictionary or not _valid_run(d.parked):return {}
		if not d.parked.is_empty() and (d.slot.is_empty() or _hosted(d.parked)==_hosted(d.slot)):return {}
	for key in d.records:
		if not key is String or not _finite(d.records[key]): return {}
	for key in d.stats:
		if not key is String or not d.stats[key] is int or d.stats[key] < 0:
			return {}
	return d

func save() -> int:
	last_error = _commit()
	return last_error

# Before separate checkpoints an old voyage with no guests could be
# either mode. Leave it resumable from both menus until the first split.
static func _hosted(run:Dictionary)->bool:
	if run.has("hosted"):return run.hosted
	if run.get("self",{}).has("dispatch"):return false
	return run.get("party",1)>1 or run.get("leg_party",1)>1 or run.get("ledger",{}).get("serial",0)>0

func has_run(hosted:bool)->bool:
	return not slot.is_empty() and (_hosted(slot)==hosted or not _parked.is_empty())

func run_for(hosted:bool)->Dictionary:
	# The first time in the other mode, the player can explicitly continue
	# at this camp. Future writes must never overwrite the original voyage.
	if not _parked.is_empty() and _hosted(slot)!=hosted:return _parked
	return slot

func set_run(run:Dictionary,hosted:bool):
	if not slot.is_empty() and _hosted(slot)!=hosted:_parked=slot
	run["hosted"]=hosted
	slot=run

func save_handoff(checkpoint:Dictionary) -> int:
	# Flush and read back both generations BEFORE announcing departure.
	# A failed write leaves the lobby/pass available for another attempt.
	var prior=slot
	var other=_parked
	set_run(checkpoint,_hosted(checkpoint))
	for i in 2:
		_handoff_preview=i==0
		var error=save()
		_handoff_preview=false
		if error!=OK:
			slot=prior
			_parked=other
			if i==1 and _current>=0:
				var old=_read(_path(1-_current))
				if old.get("uid")==uid and old.gen<_generation:
					_current=1-_current
			return error
	return OK

func _commit() -> int:
	if _base.is_empty():
		return ERR_INVALID_PARAMETER
	# A damaged or future-format passport must survive ordinary settings
	# changes or an automatic save on focus loss, not just initial loading.
	if _current<0 and not _recover_pending and (FileAccess.file_exists(_path(0)) or FileAccess.file_exists(_path(1))):
		return ERR_FILE_CORRUPT
	# Protect a newer generation if the desktop game was opened twice.
	if _current >= 0:
		# A second window can have resumed the prior slot and written
		# over this process's preview. Check both copies before either write.
		var active = _read(_path(_current))
		var other = _read(_path(1 - _current))
		if active.get("gen",0)>_generation or other.get("gen",0)>_generation:
			return ERR_ALREADY_IN_USE
		if active.is_empty() and not other.is_empty():
			return ERR_FILE_CORRUPT
	var tmp = _base + ".pending"
	if not _recover_pending and FileAccess.file_exists(tmp) and _read(tmp).get("gen",0)>_generation:
		return ERR_ALREADY_IN_USE
	if _recover_pending:
		# Do not truncate the sole surviving copy before it is promoted.
		var pending = _read(tmp)
		if pending.get("gen",0) != _generation or pending.get("uid","") != uid:
			return ERR_ALREADY_IN_USE
		var target = 0 if _current != 0 else 1
		var promotion = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(_path(target)))
		if promotion != OK: return promotion
		_current = target
		_recover_pending = false
	var to_index = 0 if _current != 0 else 1
	var dest = _path(to_index)
	var body = var_to_bytes({
		"version":FORMAT, "gen":_generation + 1, "uid":uid, "handoff_preview":_handoff_preview,
		"prefs":prefs, "slot":slot, "parked":_parked, "guest":guest, "away":_other_voyages,
		"records":records, "stats":stats, "earned":earned, "voyages":voyages
	})
	if body.is_empty() or body.size() > MAX_BODY:
		return ERR_OUT_OF_MEMORY
	var file = FileAccess.open(tmp, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_32(MAGIC)
	file.store_32(body.size())
	file.store_buffer(body)
	file.store_buffer(_digest(body))
	file.flush()
	var status = file.get_error()
	file.close()
	if status == OK and _read(tmp).get("gen",0) != _generation + 1:
		status = ERR_FILE_CORRUPT
	if status == OK:
		status = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(dest))
	if status != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return status
	_current = to_index
	_generation += 1
	return OK
