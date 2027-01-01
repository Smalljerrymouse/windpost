extends RefCounted
## A shell call is a bearing to a single supply site. An answer opens a
## second bearing. Do not draw a walkable line through rock or pick an item up.
const R=preload("res://ridge.gd")
const Routes=preload("res://item_routes.gd")
const VERBS=["找口粮","找器材"]
const FLAVOUR=[
	"船长，出发前先来张合影！","它冲着训练货台扇了两下翅膀。","它替还没到的朋友留了个位子。",
	"它叼住信封一角。要是信能飞就好了。","它啄了啄你的邮帽，像是在点名。","还差最后一位收信人，山顶见！"]
const TONES=["低声","高声"]
var origin=Vector3.ZERO
var caller=0
var tone=0
var expires=0.0
var mark_until=0.0
var marks=[]
var ringing=0.0
var pet_after=0.0
var saying=0
var chirped=false

static func candidate(j,p:Vector3,high:int,skip:int=-1)->int:
	var win=-1
	var best=INF
	# A sounding never reaches into the next section or marks a souvenir.
	var side=clampi(j.r.row_of(p.z)/j.r.length,0,3)
	for t in j.r.tiles:
		if t.item<=0 or t.item==4 or t.id==skip or j.taken.has(t.id):continue
		if t.row>(side+1)*j.r.length or t.row<side*j.r.length:continue
		if t.p.z>p.z+13.0 or absf(t.p.y-p.y)>52.:continue
		var distance=t.p.distance_to(p)
		if distance>88.:continue
		var edible=Routes.is_food(t.item) or Routes.is_healing(t.item)
		var score=distance+maxf(0.,t.p.z-p.z)*2.4
		if (high==0)!=edible:score+=120.
		if t.item in [13,39]:score+=12.
		if score<best:
			best=score
			win=t.id
	return win

func offer(j,who:int)->bool:
	return caller>0 and j.clock<expires and (caller!=who or j.aboard or "gull" in j.pouch.slots)

func call_data(j,who:int,p:Vector3,high:int)->Dictionary:
	var pick=-1 if j.aboard else candidate(j,p,high)
	return {"p":p,"tone":high,"hit":pick,"t":j.clock,"from":who}

func reply_data(j,who:int,p:Vector3)->Dictionary:
	var skip=marks.front() if not marks.is_empty() else -1
	var point=origin if who==caller else p
	var pick=-1 if j.aboard else candidate(j,point,1-tone,skip)
	return {"p":point,"tone":1-tone,"hit":pick,"t":j.clock,"from":caller}

func receive(j,d:Dictionary,reply:bool):
	if not j._vec(d.get("p")) or not j._number(d.get("t")) or not d.get("hit") is int or d.get("tone") not in [0,1]:return
	if not d.get("from") is int:return
	var now=d.t
	if not reply:
		caller=d.actor
		tone=d.tone
		expires=now+8.
		ringing=now+19. if not j.aboard else now+4.
		origin=d.p
		marks.clear()
	else:
		caller=0
		expires=0.
		if not j.aboard:j.cargo.insight=now+j.Cargo.KNOWN_TIME
		if not j.aboard and j.id==d.actor:
			j.book.best("tide_reply",1)
			j.persist()
	var auto_reply=reply and d.actor==d.from
	if auto_reply:j.pouch.flap=2.5
	j.pouch.echo=2.65
	mark_until=now+22.
	var named=j.player_name(d.actor) if not auto_reply else "阿沫"
	var words=named+(" 回了一声" if reply else " · "+TONES[d.tone]+"螺")
	if d.hit>=0 and d.hit<j.r.tiles.size() and not j.aboard:
		var t=j.r.tiles[d.hit]
		if t.item>0 and not j.taken.has(d.hit) and d.hit not in marks:
			marks.append(d.hit)
			words+="  ·  "+R.ITEMS[t.item]
	elif not j.aboard:words+="  ·  附近没有新发现"
	if j.aboard and reply:words+="  ·  晴海号收到！"
	if not auto_reply:j.calls[d.actor]={"text":"在这儿！" if reply else "听见请回答","p":d.p,"end":now+6.,"flare":false}
	j.sound.emit("chirp" if auto_reply else ("shell_up" if d.tone==1 else "shell_low"))
	j.notice.emit(words)

static func tide_words(j)->String:
	var r=j.r
	var wave=0.181+0.008*(r.terrain_seed%11)
	var angle=fposmod(j.clock*wave+r.wind_phase,TAU)
	if cos(angle)>=0:return "正在涨潮，%d 秒后到高潮"%ceili(fposmod(PI*.5-angle,TAU)/wave)
	return "正在退潮，%d 秒后到低潮"%ceili(fposmod(PI*1.5-angle,TAU)/wave)

func speak(j,d:Dictionary):
	if not d.get("hint") is String or not j._number(d.get("t")):return
	pet_after=d.t+2.4
	j.pouch.flap=2.75
	j.sound.emit("chirp")
	j.notice.emit("阿沫  ·  "+d.hint.left(36))

func hint(j,a:Dictionary)->String:
	saying+=1
	if j.aboard:return FLAVOUR[posmod(saying+j.r.code,3)]
	if j.r.biome==0 and a.cp==0 and a.p.y<5.5:return tide_words(j)
	if a.get("st",100)<30:return "先找块平地，我替你看着信。"
	if j.r.voyage_live and j.r.change_in<18.0:
		return "%d 秒后%s，记得看天！"%[ceili(j.r.change_in),R.MODS[j.r.forecast]]
	if a.cp>=j.r.length*3 and j.r.biome==5:return FLAVOUR[5]
	return FLAVOUR[3+posmod(saying+j.r.code,2)]