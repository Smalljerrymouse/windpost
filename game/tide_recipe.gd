extends RefCounted
## One real ingredient per sealed pot. Heat changes the result in place.
## Always derive serving effects from the ingredient, never from a previous result.
const NAMES=["潮果羹","清露饮","椰香冰酿","薄荷汤","火山炖菜","刺果糊","风干杂烩"]
const HEAT=["空盒","鲜煮","收汁","焙炭"]
const LIMIT=3
const MENU=[1,3,17,13,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,5,6,7,8,14,18,19,21,25,26,28,29,30,31,32,49,50,51,52,53,54,55,56,57]
static func group(item:int)->int:
	if item in [1,7,14,21,35,37,40,44,50,51,52,55,56,57]:return 0
	if item in [3,25,26,34,41,53]:return 1
	if item in [17,28,33,42,49]:return 2
	if item in [6,29,32,43]:return 3
	if item in [45,46,48,54]:return 4
	if item in [13,39]:return 5
	return 6

static func title(item:int,heat:int)->String:
	if not item:return "空饭盒"
	if heat==3:return "余烬暖包"
	return HEAT[heat]+" · "+NAMES[group(item)]

static func options(pack:Dictionary)->Array:
	var out=[]
	for item in MENU:
		if pack.get(item,0)>0:out.append(item)
	return out

static func result(item:int,heat:int)->Dictionary:
	if not item or heat<1:return {}
	if heat==3:return {"warm":72,"chill":50,"dry":25}
	var reduced=heat==2
	var g=group(item)
	var meal={"food":14 if reduced else 20,"stam":8 if reduced else 24}
	if reduced:meal["ration"]=55
	match g:
		0:
			if reduced:meal["slow"]=14
			else:meal.stam=38
		1:
			meal["cure"]=1
			if reduced:meal["antidote"]=45
		2:
			meal["heat"]=62 if reduced else 38
			if reduced:meal["climate"]=12
		3:
			meal["warm"]=85 if reduced else 48
			meal["chill"]=36
		4:
			meal["boost"]=6 if reduced else 4
			meal["spice"]=0 if reduced else 14
		5:
			if reduced:meal["slow"]=20
			else:
				meal.stam=58
				meal["poison"]=16
		6:
			meal["feather"]=46 if reduced else 24
	return meal

static func details(item:int,heat:int)->Array:
	if not item:return ["靠近营火，拿出一份随身食材","装好后可在路上和身旁的人分着吃"]
	if heat==3:return ["食物已成炭 · 不再充饥","减失温 50，保暖 72 秒，止滑 25 秒"]
	var m=result(item,heat)
	var top="饱腹 +%d  ·  体力 +%d"%[m.food,m.stam]
	if m.get("ration"):top+="  ·  耐饿 55 秒"
	var text=["", "解毒、清空孢雾","减暑热 %d"%m.get("heat",0),"减失温 36，保暖 %d 秒"%m.get("warm",0),
	"无限体力 %d 秒"%m.get("boost",0),"", "轻装 %d 秒"%m.get("feather",0)][group(item)]
	if m.get("slow"):text="每秒回 3 体力，持续 %d 秒"%m.slow
	if m.get("antidote"):text+="，抗毒 45 秒"
	if m.get("climate"):text+="，防天气 12 秒"
	if m.get("spice"):text+="，暑热 +14"
	if m.get("poison"):text="会中毒 16 秒，再煮一次可去毒"
	if text.is_empty():text="赶路时趁热吃，立刻恢复"
	return [top,text]

static func serve(p,item:int,heat:int):
	var meal=result(item,heat)
	if meal.is_empty():return
	p.food=minf(100.,p.food+meal.get("food",0))
	if meal.get("cure"):
		p.poison=0.
		p.bloom=0.
	if meal.get("poison") and p.antidote<=0.:p.poison=maxf(p.poison,meal.poison)
	p.heat=clampf(p.heat+meal.get("spice",0)-meal.get("heat",0),0.,100.)
	p.chill=maxf(0.,p.chill-meal.get("chill",0))
	for key in ["warm","antidote","feather","boost","ration","slow","climate","dry"]:
		if not meal.has(key):continue
		var prop={"slow":"slow_release","climate":"climate_guard","dry":"powder"}.get(key,key)
		p.set(prop,maxf(p.get(prop),meal[key]))
	p.stam=minf(p.max_stam(),p.stam+meal.get("stam",0))