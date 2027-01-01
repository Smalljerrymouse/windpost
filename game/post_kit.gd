extends RefCounted
## A single fitting for the courier's delivery bag. The journey owns the fitting
## across legs. Dispatch passes it to the pilot only while carrying a parcel.
enum { STOCK, SHELL, NET, FIN }
const NAMES=["原装邮袋","硬壳匣","轻网兜","定风尾翼"]
const TRADE=["恢复原装邮袋","护件更稳 · 更重","减重 · 容易受损","抗横风 · 滑翔费力"]
const ICONS=["mail","guard","bag","glide"]

static func _solo(j)->bool:
	return j.me!=null and j.me.solo_footwork and j.me.perks.size()>=8

static func id(j)->int:
	if not _solo(j): return STOCK
	var current=j._tasks.get("post_kit",STOCK)
	return current if current is int and current>=STOCK and current<=FIN else STOCK

static func _eligible(j)->bool:
	if not _solo(j) or j.reward.size()!=3: return false
	var last=j.reward[2]
	return last is int and last<0 and j.reward.count(last)==1

static func roll(j):
	# Only a freshly rolled supply card receives this marker. An old pending
	# reward keeps its original meaning. The reward IDs themselves never change.
	if not _eligible(j): return
	var current=id(j)
	var previous=j._tasks.get("post_offer",STOCK)
	if current!=STOCK and previous!=STOCK:
		j._tasks.post_offer=STOCK
		return
	var last=j._tasks.get("post_cursor",STOCK)
	var weather=j.r.forecast if j.choice_at>j.r.length else j.r.weather
	# Roaming disables wind, leaving the fin with only a stamina penalty.
	var limit=NET if j.r.mode==0 else FIN
	var next=FIN if limit==FIN and weather in [1,8,9] else SHELL
	if last is int and last>=SHELL and last<=limit: next=last%limit+1
	if next==current: next=next%limit+1
	j._tasks.post_cursor=next
	j._tasks.post_offer=next

static func _offer(j)->int:
	if not _eligible(j): return -1
	var pick=j._tasks.get("post_offer",-1)
	if not pick is int or pick<STOCK or pick>FIN or pick==id(j): return -1
	return pick

static func take(j,choice:int)->bool:
	var pick=_offer(j)
	if pick<0 or choice!=j.reward[2]: return false
	j._tasks.post_kit=pick
	j.detail.emit("换回原装邮袋" if pick==STOCK else "装上"+NAMES[pick])
	return true

static func draw(u,i:int,x:float,y:float)->bool:
	if i!=2: return false
	var j=u.sim
	var pick=_offer(j)
	if pick<0: return false
	var current=id(j)
	var key="perk|"+str(j.reward[i])
	var title="邮袋 · "+NAMES[pick]
	if pick==STOCK: title="卸下"+NAMES[current]
	elif current!=STOCK: title=NAMES[current]+" → "+NAMES[pick]
	u.glyph(ICONS[pick],x,y-10,21,u.GOLD)
	u.ct(x,y+28,title,20,u.SUN if u.active(key) else u.LIGHT)
	u.ct(x,y+58,TRADE[pick],18,u.SUN)
	u.hit(key,x-118,y-38,236,122)
	return true

static func mass(fit:int,base:int)->int:
	if base<=0: return 0
	if fit==SHELL: return base+3
	if fit==NET: return maxi(1,base-2)
	return base

static func wear(fit:int,amount:float)->float:
	if fit==SHELL: return amount*0.60
	if fit==NET: return amount*1.35
	return amount

static func wind(fit:int)->float:
	return 0.50 if fit==FIN else 1.0

static func glide(fit:int)->float:
	return 1.22 if fit==FIN else 1.0
