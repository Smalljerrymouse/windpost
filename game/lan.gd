extends Node
## Small ENet star network. The game owns all state; this object owns only
## connections. Frames are independent of the SceneTree's RPC peer and pause.
## Reliable channel 0 serializes roster changes with gameplay events.
## Sequenced unreliable channel 1 carries whole movement snapshots.

signal joined()
signal lost(reason: String)
signal arrived(id: int)
signal departed(id: int)
signal message(id: int, tag: String, data: Dictionary)

const PORT = 32471
const SEARCH_PORT = 32472
const MAX_PLAYERS = 4
const MAGIC = 0x5750530B # Older peers discard poses with accessory indices above five.
const QUERY = "WINDPOST/11?"
const ADVERT = "WINDPOST/11!"
const JOIN_TIMEOUT = 8000
const RESOLVE_TIMEOUT = 4800
const DISCOVER_INTERVAL = 1300
const STALE_ROOM = 4700
const MAX_PACKET = 65536
const REASON_FULL = 1
const REASON_END = 2
const REASON_VERSION = 3
const REASON_STALE = 4
const REASON_DUPLICATE = 5
const SEAT_WAIT = 5500
const REPLACE_WAIT = 1800

var room_title: String = "云脊邮差"
var rooms: Dictionary = {}
var _net: ENetConnection
var _server: bool = false
var _id: int = 1
var _next_id: int = 2
var _members: Array = []
var _links: Dictionary = {} # id -> ENetPacketPeer, only the server on a client
var _join_before: int = 0
# Map assembly and the first rendered frame can block the main thread of
# either device. Protect only the corresponding peer, up to the existing
# 40 s gameplay watchdog. Handshakes and normal play use the old limits.
const MAP_MS=40000
var _maps:Dictionary={}

# A voyage can reclaim a stale seat before a full roster rejects it. Only
# the host of the matching voyage receives a guest's short-lived ticket.
var room_tag: String = ""
var seat_for: Callable
var owner_for: Callable
var recent_ip: String = ""
var _candidate_ip: String = ""
var _resolver = IP
var _lookup: int = IP.RESOLVER_INVALID_ID
var _lookup_port: int = PORT
var _waiting: Dictionary = {}

# Browsers use ephemeral ports. This allows several clients on one machine,
# avoids a permanent broadcast beacon, and permits unicast responses on phones.
var _radio: PacketPeerUDP
var _seen: Dictionary = {} # address -> last advert on that interface
var _beacon_id: String = ""
var _via: Dictionary = {}
var _next_query: int = 0
var _refresh_targets: int = 0
var _targets: Array = []

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)

func _exit_tree() -> void:
	close()

func host() -> int:
	close()
	var n = ENetConnection.new()
	# Two unpublished links permit a reconnect and a full-room refusal
	# without ever publishing a fifth player to the simulation.
	var err = n.create_host_bound("0.0.0.0", PORT, MAX_PLAYERS + 1, 2)
	if err != OK:
		return err
	_net = n
	_server = true
	_id = 1
	_next_id = 2
	_members = [1]
	# Unrelated to a saved voyage or a guest seat. A reopen is a new room.
	_beacon_id = Crypto.new().generate_random_bytes(8).hex_encode()
	var socket = PacketPeerUDP.new()
	if socket.bind(SEARCH_PORT, "0.0.0.0") == OK:
		_radio = socket
	set_process(true)
	return OK

# Discovery always advertises the local port. Only manual connections
# accept a translated UDP endpoint. Never send discovery to a tunnel.
static func _literal(ip:String)->bool:
	if not _valid_ip(ip):return false
	for part in ip.split("."):
		if str(part.to_int())!=part:return false
	return true

static func _hostname(host:String)->bool:
	if host.length()>253 or "." not in host or host.get_extension().is_valid_int():return false
	for label in host.split("."):
		if label.is_empty() or label.length()>63 or label.begins_with("-") or label.ends_with("-"):return false
		for c in label:
			if not (c>="a" and c<="z" or c>="A" and c<="Z" or c>="0" and c<="9" or c=="-"):return false
	return true

static func endpoint(raw:String)->Dictionary:
	if raw.length()>259:return {}
	var text=raw.strip_edges()
	if text.count(":")>1:return {}
	var address=text.get_slice(":",0)
	if not _literal(address):
		if raw!=text or ":" not in text or not _hostname(address):return {}
		address=address.to_lower()
	var port=PORT
	if ":" in text:
		var value=text.get_slice(":",1)
		if value.is_empty() or value.length()>5:return {}
		for digit in value:
			if digit<"0" or digit>"9":return {}
		port=value.to_int()
		if port<1 or port>65535:return {}
	return {"address":address,"port":port}

func join_room(ip: String) -> int:
	var target=endpoint(ip)
	if target.is_empty():
		return ERR_INVALID_PARAMETER
	close()
	if _literal(target.address):return _connect_ipv4(target.address,target.port,":" in ip)
	_lookup=_resolver.resolve_hostname_queue_item(target.address,IP.TYPE_IPV4)
	if not resolving():return ERR_CANT_RESOLVE
	_lookup_port=target.port
	_join_before=Time.get_ticks_msec()+RESOLVE_TIMEOUT
	_id=0
	set_process(true)
	return OK

func resolving()->bool:
	return _lookup!=IP.RESOLVER_INVALID_ID

func _cancel_lookup()->void:
	if resolving():
		_resolver.erase_resolve_item(_lookup)
		_lookup=IP.RESOLVER_INVALID_ID

func _poll_lookup(now:int)->void:
	if now>=_join_before:
		_fail("查找房主地址超时，请重试")
		return
	var state=_resolver.get_resolve_item_status(_lookup)
	if state==IP.RESOLVER_STATUS_WAITING:return
	if state==IP.RESOLVER_STATUS_DONE:
		var results=_resolver.get_resolve_item_addresses(_lookup)
		_cancel_lookup()
		for ip in results:
			if ip is String and _literal(ip):
				if _connect_ipv4(ip,_lookup_port,true)!=OK:_fail("无法连接到这个地址")
				return
	_fail("未找到房主地址，请检查后重试")

func _connect_ipv4(address:String,port:int,explicit_port:bool)->int:
	var n = ENetConnection.new()
	var err = n.create_host(1, 2)
	if err != OK:
		return err
	var peer = n.connect_to_host(address, port, 2, MAGIC)
	if peer == null:
		n.destroy()
		return ERR_CANT_CONNECT
	_net = n
	_server = false
	_id = 0
	_candidate_ip = address+(":"+str(port) if explicit_port else "")
	_join_before = Time.get_ticks_msec() + JOIN_TIMEOUT
	_links[1] = peer
	set_process(true)
	return OK

func close() -> void:
	_cancel_lookup()
	_close_radio()
	if _net != null:
		for peer in _net.get_peers():
			if peer.is_active():
				peer.peer_disconnect_now(REASON_END)
		_net.destroy()
		_net = null
	_links.clear()
	_maps.clear()
	_waiting.clear()
	room_tag = ""
	_candidate_ip = ""
	_members.clear()
	_id = 1
	_server = false
	_join_before = 0
	set_process(false)

# Release a stalled handshake or app that can still answer transport-level
# pings. Removing the member synchronously unblocks the crew transition.
func expire(id: int) -> void:
	if not _server or not _links.has(id): return
	var link = _links[id]
	if link.is_active(): link.peer_disconnect_now(REASON_STALE)
	_disconnected(link, REASON_STALE)

func abort_client(reason: String) -> void:
	if resolving() or (_net!=null and not _server): _fail(reason)

func my_id() -> int:
	return _id

func online() -> bool:
	return _net != null and _id > 0

func is_host() -> bool:
	return _id == 1

func peers() -> Array:
	var other = _members.duplicate()
	other.erase(_id)
	return other

func send_to(id: int, tag: String, data: Dictionary, reliable: bool = true) -> void:
	if not online() or _links.is_empty() or tag.is_empty() or tag.length() > 64:
		return
	if not _server and id != 0 and id != 1:
		return
	var packet = var_to_bytes([tag, data])
	if packet.size() > MAX_PACKET:
		push_warning("联机消息过大，已跳过 " + tag)
		return
	if id == 0:
		for link in _links.values():
			_send(link, packet, reliable)
	elif _links.has(id):
		_send(_links[id], packet, reliable)
	# Hand off the new leg before a long first render. Flush the guest's
	# initial reliable pose too. Normal movement stays batched as before.
	if reliable and ((_server and tag=="next") or (not _server and tag=="pose" and _maps.has(1) and _maps[1][2]<0)):
		_net.flush()

func _send(link: ENetPacketPeer, packet: PackedByteArray, reliable: bool) -> void:
	if link.get_state() == ENetPacketPeer.STATE_CONNECTED:
		# An oversized snapshot should fragment unreliably, never queue up
		# reliable delivery behind previous snapshots when Wi-Fi is congested.
		link.send(0 if reliable else 1, packet, ENetPacketPeer.FLAG_RELIABLE if reliable else ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT)

func _roster() -> void:
	for id in _links:
		_send(_links[id], var_to_bytes([id, _members]), true)

func loading() -> bool:
	return not _maps.is_empty()

func map_link(who:int,level:int) -> void:
	if _net==null or not _links.has(who):return
	var link=_links[who]
	if link.get_state()!=ENetPacketPeer.STATE_CONNECTED:return
	_maps[who]=[level,Time.get_ticks_msec()+MAP_MS,-1]
	link.set_timeout(32,MAP_MS,MAP_MS+2000)

func _release_map(who:int) -> void:
	_maps.erase(who)
	if _links.has(who) and _links[who].is_active():
		_links[who].set_timeout(32,5000,14000)

func map_motion(who:int,level:int) -> void:
	var state=_maps.get(who)
	if state==null or state[0]!=level:return
	# The first packet can be sent just before shader warm-up. Require
	# fresh, validated poses over two seconds, not one queued snapshot.
	var now=Time.get_ticks_msec()
	if state[2]<0:state[2]=now
	elif now-state[2]>=2000:_release_map(who)

func prepare_map(level:int,cancel:bool=false) -> void:
	if not _server or _links.is_empty():return
	for who in _links:
		if cancel:_release_map(who)
		else:map_link(who,level)
	# Give the other devices the same protection before this host stops
	# servicing its queue. This contains no world state or save receipt.
	send_to(0,"map_wait",{"level":level,"cancel":cancel})
	_net.flush()

func _connected(link: ENetPacketPeer, version: int) -> void:
	link.ping_interval(500)
	link.set_timeout(32, 5000, 14000)
	if not _server:
		return
	if version != MAGIC or link.get_channels() < 2:
		link.peer_disconnect(REASON_VERSION)
		return
	if not room_tag.is_empty() and owner_for.is_valid():
		_waiting[link] = {"until":Time.get_ticks_msec() + SEAT_WAIT, "reply":false}
		_send(link, var_to_bytes(["seat_query",room_tag]), true)
		return
	_accept(link)

func _accept(link: ENetPacketPeer) -> void:
	if _members.size() >= MAX_PLAYERS:
		link.peer_disconnect(REASON_FULL)
		return
	var id = _next_id
	_next_id += 1
	_links[id] = link
	_members.append(id)
	_roster()
	arrived.emit(id)

func _check_waiting(now: int) -> void:
	for link in _waiting.keys():
		var entry = _waiting[link]
		if link.get_state() != ENetPacketPeer.STATE_CONNECTED:
			_waiting.erase(link)
			continue
		if not entry.reply:
			if now >= entry.until:
				_waiting.erase(link)
				link.peer_disconnect(REASON_STALE)
			continue
		var previous = 0
		if not entry.ticket.is_empty() and owner_for.is_valid():
			previous = int(owner_for.call(entry.ticket))
		# A negative ID means the original phone is still sending frames.
		# Give a recently closed app a moment for its disconnect to arrive.
		if previous < 0 and now < entry.until: continue
		_waiting.erase(link)
		if previous < 0:
			link.peer_disconnect(REASON_DUPLICATE)
			continue
		if previous > 1:
			expire(previous)
			if _net == null or not _server: return
		_accept(link)
		if _net == null or not _server: return

func _disconnected(link: ENetPacketPeer, reason: int) -> void:
	_waiting.erase(link)
	if not _server:
		var notice = "无法连接，请确认在同一局域网" if _id == 0 else "连接中断，可重新加入"
		match reason:
			REASON_FULL: notice = "队伍已满，最多四人"
			REASON_END: notice = "房主已结束联机"
			REASON_VERSION: notice = "联机版本不同，请使用相同版本"
			REASON_STALE: notice = "同步超时，请重新加入队伍"
			REASON_DUPLICATE: notice = "这份登山记录已在线，请稍后再加入"
		_fail(notice)
		return
	var id = _links.find_key(link)
	if id == null:
		return
	_links.erase(id)
	_maps.erase(id)
	_members.erase(id)
	_roster()
	departed.emit(id)

func _receive(link: ENetPacketPeer, channel: int) -> void:
	var packet = link.get_packet()
	if packet.size() < 8 or packet.size() > MAX_PACKET:
		return
	var sender = _links.find_key(link)
	if sender == null and not _waiting.has(link):
		return
	# Deserialise only built-in values. Never allow executable Object payloads.
	var frame = bytes_to_var(packet)
	if not frame is Array or frame.size() != 2:
		return
	if _waiting.has(link):
		var entry = _waiting[link]
		if entry.reply or channel != 0 or not frame[0] is String or frame[0] != "seat_reply" or not frame[1] is String: return
		entry.ticket = frame[1] if frame[1].length()==32 and frame[1].is_valid_hex_number(false) else ""
		entry.reply = true
		entry.until = Time.get_ticks_msec() + REPLACE_WAIT
		return
	if not _server and _id == 0 and channel == 0 and frame[0] is String and frame[0] == "seat_query":
		if not frame[1] is String or frame[1].is_empty() or frame[1].length() > 100: return
		var ticket = seat_for.call(frame[1]) if seat_for.is_valid() else ""
		_send(link, var_to_bytes(["seat_reply",ticket]), true)
		return
	if frame[0] is int:
		if _server or channel != 0 or not frame[1] is Array:
			return
		var mine: int = frame[0]
		var ids: Array = frame[1]
		if ids.size() < 2 or ids.size() > MAX_PLAYERS or not ids.has(1) or not ids.has(mine) or mine < 2:
			return
		for id in ids:
			if not id is int or id <= 0 or ids.count(id) != 1:
				return
		if _id != 0 and _id != mine:
			return
		_members = ids
		if _id == 0:
			_id = mine
			recent_ip = _candidate_ip
			_join_before = 0
			joined.emit()
	elif _id > 0 and frame[0] is String and not frame[0].is_empty() and frame[0].length() <= 64 and frame[1] is Dictionary:
		if not _server and channel==0 and sender==1 and frame[0]=="map_wait":
			if frame[1].get("level") is int and frame[1].get("cancel") is bool:
				if frame[1].cancel:_release_map(1)
				else:map_link(1,frame[1].level)
			return
		message.emit(sender, frame[0], frame[1])

func _fail(reason: String) -> void:
	close()
	lost.emit(reason)

func _process(_dt: float) -> void:
	var now = Time.get_ticks_msec()
	if resolving():
		_poll_lookup(now)
		return
	if _radio != null:
		_discovery(now)
	if _net == null:
		return
	var initial = _net
	for i in range(128):
		var event = _net.service(0)
		match event[0]:
			ENetConnection.EVENT_NONE: break
			ENetConnection.EVENT_CONNECT: _connected(event[1], event[2])
			ENetConnection.EVENT_DISCONNECT: _disconnected(event[1], event[2])
			ENetConnection.EVENT_RECEIVE: _receive(event[1], event[3])
			ENetConnection.EVENT_ERROR:
				_fail("网络已断开，请检查无线连接")
				return
		if _net != initial:
			# A signal handler may quit, reconnect, or start another room.
			return
	if not _maps.is_empty():
		for who in _maps.keys():
			if now>=_maps[who][1]:_release_map(who)
	if _server and not _waiting.is_empty(): _check_waiting(now)
	if _join_before > 0 and now >= _join_before:
		_fail("连接超时，请检查房主地址和无线网络")

func _close_radio() -> void:
	if _radio != null:
		_radio.close()
		_radio = null
	_targets.clear()
	_seen.clear()
	_via.clear()
	_beacon_id = ""
	rooms.clear()
	_next_query = 0
	_refresh_targets = 0

func browse(enabled: bool) -> void:
	if _net != null or resolving():
		return # Hosting and browsing never share a discovery socket.
	if not enabled:
		_close_radio()
		set_process(false)
		return
	if _radio != null:
		return
	var socket = PacketPeerUDP.new()
	if socket.bind(0, "0.0.0.0") != OK:
		return
	socket.set_broadcast_enabled(true)
	_radio = socket
	set_process(true)

func _discover_targets() -> void:
	_targets = ["255.255.255.255"]
	for ip in local_ips():
		var prefix = ip.get_slice(".", 0) + "." + ip.get_slice(".", 1) + "." + ip.get_slice(".", 2) + "."
		if _is_lan(ip) and not _targets.has(prefix + "255"):
			# Limited broadcast can pick the wrong adapter on multihomed
			# machines; this also covers common /24 Wi-Fi and tether networks.
			_targets.append(prefix + "255")
		if _valid_ip(recent_ip) and recent_ip.begins_with(prefix) and recent_ip not in _targets:
			# Some hotspots filter broadcast but allow a direct unicast reply.
			_targets.append(recent_ip)

func _discovery(now: int) -> void:
	if not _server and now >= _next_query:
		_next_query = now + DISCOVER_INTERVAL
		if now >= _refresh_targets:
			_refresh_targets = now + 7000
			_discover_targets()
		for dest in _targets:
			if _radio.set_dest_address(dest, SEARCH_PORT) == OK:
				_radio.put_packet(QUERY.to_ascii_buffer())
		if _expire_rooms(now):_group_rooms()
	var changed=false
	for i in range(mini(32, _radio.get_available_packet_count())):
		var packet = _radio.get_packet()
		var ip = _radio.get_packet_ip()
		var port = _radio.get_packet_port()
		if packet.size() > 240 or not _valid_ip(ip):
			continue
		if _server:
			if packet == QUERY.to_ascii_buffer() and port > 0 and _radio.set_dest_address(ip, port) == OK:
				var reply = _advertisement()
				_radio.put_packet(reply.to_utf8_buffer())
		elif port == SEARCH_PORT and packet.size() > ADVERT.length() + 2:
			if packet.slice(0, ADVERT.length()) != ADVERT.to_ascii_buffer():
				continue
			var text = packet.get_string_from_utf8()
			if text.is_empty():
				continue
			var count = text.substr(ADVERT.length(), 1).to_int()
			if count < 1 or count > MAX_PLAYERS or (not _seen.has(ip) and _seen.size() >= 32):
				continue
			_observe_room(ip,text.substr(ADVERT.length()+2),count,now)
			changed=true
	if changed:_group_rooms()

func _advertisement()->String:
	# Existing browsers only display the first 30 characters of the title.
	# Keep the extension outside that field. Old hosts have no extension.
	return ADVERT+str(_members.size())+" "+_clean_title(room_title).rpad(30)+"\n"+_beacon_id

func _observe_room(ip:String,body:String,count:int,now:int):
	var group=ip
	if body.length()==47 and body[30]=="\n" and body.right(16).is_valid_hex_number(false):
		group=body.right(16)
		body=body.left(30)
	_seen[ip]={"at":now,"group":group,"title":_clean_title(body),"count":count}

func _expire_rooms(now:int)->bool:
	var changed=false
	for ip in _seen.keys():
		if now-_seen[ip].at>STALE_ROOM:
			_seen.erase(ip)
			changed=true
	return changed

func _group_rooms():
	var groups={}
	for ip in _seen:
		var key=_seen[ip].group
		if not groups.has(key):groups[key]=[]
		groups[key].append(ip)
	rooms.clear()
	for key in _via.keys():
		if not groups.has(key) or not groups[key].has(_via[key]):_via.erase(key)
	for key in groups:
		var addresses=groups[key]
		var selected=addresses[0]
		var latest=_seen[selected]
		for ip in addresses:
			if _is_lan(ip) and not _is_lan(selected):selected=ip
			if _seen[ip].at>latest.at:latest=_seen[ip]
		if addresses.has(recent_ip):selected=recent_ip
		selected=_via.get(key,selected)
		rooms[selected]={"title":latest.title,"count":latest.count,"routes":addresses}

func cycle_room(ip:String):
	if not rooms.has(ip) or not _seen.has(ip):return
	var routes=rooms[ip].routes
	_via[_seen[ip].group]=routes[(routes.find(ip)+1)%routes.size()]
	_group_rooms()

static func _clean_title(title: String) -> String:
	var text = title.strip_edges().replace("\n"," ").replace("\r"," ").replace("\t"," ").left(30)
	return "云脊邮差" if text.is_empty() else text

static func _valid_ip(ip: String) -> bool:
	if ip.contains(":") or not ip.is_valid_ip_address() or ip.get_slice_count(".") != 4:
		return false
	var first = ip.get_slice(".", 0).to_int()
	return first > 0 and first < 224 and ip.get_slice(".", 3) != "255"

static func _is_lan(ip: String) -> bool:
	var sec = ip.get_slice(".", 1).to_int()
	return ip.begins_with("192.168.") or ip.begins_with("10.") or (ip.begins_with("172.") and sec >= 16 and sec <= 31)

func local_ips() -> Array:
	var primary = []
	var virtual = []
	var secondary = []
	for adapter in IP.get_local_interfaces():
		var label = (str(adapter.friendly) + " " + str(adapter.name)).to_lower()
		var wifi = label.contains("wlan") or label.contains("wi-fi") or label.contains("wireless") or label.contains("热点") or label.contains("ap0") or label.contains("softap")
		# A Radmin address may not belong to a private IPv4 range. Show it
		# for manual joining, without using it for directed LAN broadcasts.
		for ip in adapter.addresses:
			if not _valid_ip(ip) or ip.begins_with("127.") or ip.begins_with("169.254."):
				continue
			if "radmin" in label:
				if not virtual.has(ip):virtual.append(ip)
				continue
			if _is_lan(ip) and not primary.has(ip) and not secondary.has(ip):
				if wifi:
					primary.append(ip)
				else:
					secondary.append(ip)
	# Some Android builds expose addresses but not interface labels.
	if primary.is_empty() and secondary.is_empty():
		for ip in IP.get_local_addresses():
			if _valid_ip(ip) and _is_lan(ip) and not secondary.has(ip):
				secondary.append(ip)
	var result=primary+secondary
	for ip in virtual:
		if not result.has(ip):result.insert(mini(1,result.size()),ip)
	return result
