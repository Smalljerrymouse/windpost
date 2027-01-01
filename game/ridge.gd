extends RefCounted

const CHART_ID = 830001
const CHART_SIZE = 208
# An eight-digit passenger-facing number plus a voyage flag, agreed once
# by the host. Old passports, checkpoints and all classic codes stay valid.
const KIND_UNIT=100000000
const TRIPS=["经典六段","穿越十段","轻装六段"]
const RANK_TITLES=["自由出航","薄粮","陡风","易伤","压境","急救","孤营","绝境"]
const RANK_RULES=["普通规则","野外消耗口粮更快","强风加剧，攀岩更费力","受伤压缩更多体力","云潮、气候来得更猛","救援窗口缩短四秒","营地不再补发树莓","全队失散还会损失备用物资"]
static func visible_code(number:int)->int:
	return posmod(number,KIND_UNIT)

static func is_extended(number:int)->bool:
	return number>=KIND_UNIT

static func kind_of(number:int)->int:
	return 0 if number<KIND_UNIT else (2 if number/KIND_UNIT==2 else 1)

static func rank_of(number:int)->int:
	return clampi(number/KIND_UNIT-2,0,7)

static func leg_count(number:int)->int:
	return 10 if kind_of(number)==1 else 6

static func voyage(number:int,kind:int,rank:int=0)->int:
	var flag=clampi(kind,0,2)
	if flag==1 and rank>0: flag=clampi(rank,1,7)+2
	return KIND_UNIT*flag+visible_code(number)

static func is_official(number:int)->bool:
	var raw=visible_code(number)
	return raw>=CHART_ID and raw<CHART_ID+CHART_SIZE


# Seven-digit relay codes deterministically combine surveyed legs.
# This is also used by the host and joining phones; no random draws here.
static func is_relay(number:int)->bool:
	return visible_code(number)>=1000000 and visible_code(number)<=9999999

static func relay_index(number:int,level:int)->int:
	var picker=RandomNumberGenerator.new()
	picker.seed=visible_code(number)*141347+level*19335787+42633
	return picker.randi_range(0,CHART_SIZE-1)

static func daily_code()->int:
	var today=Time.get_date_dict_from_system()
	var stamp=Time.get_unix_time_from_datetime_dict(today)
	return CHART_ID+posmod(int(stamp/86400)*59+17,CHART_SIZE)

static func day_serial()->int:
	return int(Time.get_unix_time_from_datetime_dict(Time.get_date_dict_from_system())/86400)

static func calendar_ticket(day:int)->int:
	# Full period of 9,000,000 IDs. The next day always flips the coast.
	return 1000000+posmod(day*397591+413711,9000000)

static func todays_voyage(kind:int,rank:int=0)->int:
	return voyage(daily_code() if kind==0 else calendar_ticket(day_serial()),kind,rank)

# No ecology shares the same terrain twice during a ten-leg crossing.
const ROTATIONS=[
	[1,2,3,4,2,1,3,4],[2,1,4,3,1,2,4,3],
	[1,3,2,4,1,2,3,4],[2,1,3,4,2,3,1,4],
	[1,2,4,3,1,4,2,3],[2,3,1,4,2,1,3,4]]
static func zone_at(number:int,level:int)->int:
	if level<0: return 0
	var legs=leg_count(number)
	var n=level%legs
	if not is_extended(number): return n
	if n==legs-1: return 5
	var k=visible_code(number)+level/legs*151
	if n==0: return 0 if k%2==0 else 6
	var order=ROTATIONS[posmod(k/37+k/7,ROTATIONS.size())]
	var base=order[n-1] if legs==10 else n
	var second=legs==10 and n>=5
	var new_side=bool((k/3+k/53+k/211) & (1<<(base-1)))
	return base+(6 if new_side!=second else 0)

static func chart_source(number:int,level:int)->int:
	var clean=visible_code(number)
	var z=zone_at(number,level)
	var cycle=level/leg_count(number)
	var group=cycle*6+z%6
	var ix=-1
	if is_relay(number): ix=relay_index(clean,group)
	elif is_official(number): ix=posmod(clean-CHART_ID+cycle*67,CHART_SIZE)
	if ix<0 and is_extended(number):ix=relay_index(clean,group+59)
	if ix<0: return -1
	if z>=6: ix=posmod(ix+31+(z-6)*37,CHART_SIZE)
	return ix

const NAMES = ["晴潮海岸", "琥珀断崖", "紫晶雨谷", "白鲸冰脊", "夜灯天阶", "朝阳之巅"]
const ZONES=["晴潮海岸","琥珀断崖","紫晶雨谷","白鲸冰脊","夜灯天阶","朝阳之巅","海蚀群岛","赤岩荒漠","巨菌密林","熔火山谷","雷暴浮峰"]
const PLACES=[["潮音港","沉钟礁"],["蜃光岩","骆铃隘"],["蘑灯庭","菌丝潭"],["余烬口","黑釉谷"],["鸣电柱","云涡顶"]]
const BIOME_NOTES=[
	"看潮位穿石洞，也能绕上另一侧的高崖。","借气眼弹起，过红桥时留意脚下。",
	"雨水打湿陡壁，戴雪镜或抹止滑粉再上。","迎着风雪找暖泉，冰面记得提前收脚。",
	"横风一阵一阵，观察旗子再离开崖边。","在最后一座灯塔等齐队友，把信一起送到。",
	"留心喷潮的橙圈，海浪退后走低处石洞。","走阴影，去树下避暑，带好解热的食物。",
	"金色菌环能弹跳，落回菌伞，别踩孢浆。","熔潮会淹没近路，等退潮或绕上高岩。",
	"跃进白色风带，按住跳跃让风托起滑翔伞。"]
const EXTRA_LETTERS=[
	["给守潮的小灯塔","海浪拿走了我的一只鞋。\n退潮时，它多还了我一只寄居蟹。"],
	["给夏天寄一口水","沙海里只有一棵树，投下的影子却很大。\n我们挤了挤，还给下一位留了个位置。"],
	["给蘑菇伞下的客人","它们在雨里轻轻敲着伞，说的是哪国语言？\n我们敲了两下，它们也回了两下。"],
	["给雪山对面的炉火","你托我带来的冰已经化了。\n好在水壶还满着，足够我们走出山谷。"],
	["给云上的修钟人","那天雷响了七次，第八声是山口的钟。\n我看见下面的朋友抬头朝我挥手。"]]
static func place_word(z:int,side:int,regular:String)->String:
	return PLACES[z-6][side%2] if z>=6 else regular

static func opening_weather(z:int,seed_weather:int)->int:
	return [seed_weather,seed_weather,2,5,seed_weather,seed_weather,1,6,7,8,9][z]

const FLAVOR = ["从沙滩出发，越过风口，向灯塔送信。","金色气眼可以借力高跳，峡谷间有吊桥。","雨打在紫晶上。蓝色湿岩更费力。","冰面会打滑，提前收住脚步。","夜风横穿山口。留意飘动的旗帜。","薄云藏着险峰。把信送到最高的灯塔。"]
const LETTERS = [
	["给在海边等风的爸爸","潮水退去后，我捡到了一枚海螺。\n贴在耳边，我听到了家的声音。"],
	["给明年才发芽的种子","今天我飞过了一座金色的峡谷。\n等你长高了，一定也能看见它。"],
	["给收集雨声的妹妹","山谷里下着亮晶晶的雨。\n我把最响的那一滴，藏进了信封。"],
	["给白鲸气象站","我在雪地里踩了一串歪歪扭扭的脚印。\n要是夜里孤单，就顺着它们来找我。"],
	["给值守的点灯人","昨晚我们看见远处闪了三下灯。\n是你吧？我们也把灯举了起来。"],
	["给一路同行的你","山顶的邮筒空了。原来最后一封信是给你的。\n谢谢你把我也带到了云上。"]
]
const ITEMS = ["", "树莓", "绳钉", "药草", "邮票", "羽果", "暖茶", "蜜饼", "弹跳菇", "护身铃", "口袋风筝", "雪镜", "信号弹", "青斑果", "烤串", "急救包", "热气球",
	"椰青","海盐","珊瑚糖","止滑粉","琥珀蜜","回风叶","救生哨","望远镜",
	"紫晶露","薄荷根","暖石","雪团","夜光果","云朵糖","海盐饭","晨曦汤",
	"海葡萄","青柠","紫菜卷","红刺梨","沙枣","裂岩果","大伞菇","蜜桃",
	"夜笋","冰晶梨","烤栗子","紫薯","焰椒","爆谷","云果","雷糖莓",
	"冰果饮","紫菜饭团","蜜渍果脯","沙枣派","菌菇浓汤","焰椒焗薯","焦栗酥","云顶布丁",
	"野餐篮","暖手炉","复苏花露","折风靴","绞盘钩","巡路灯","极光衣","泡泡帆"]
const DESC = ["","补 48 体力与 15 饱腹","固定在当前岩顶，全队可借绳升起","治 1 伤，清除中毒与孢雾","全队收藏并解锁新装","12 秒不耗体力","保暖 75 秒，失温减 28，补 25 饱腹","补足饱腹，回 30 体力","下次起跳获得强力弹射","下一次坠落免伤并返回岩顶","立即向前滑翔 5 秒","本关免受冰面打滑与湿岩影响","全队回 50 体力，标记你的位置","补 80 体力与 40 饱腹，有 42% 概率中毒","治愈 1 伤，补满体力与饱腹","治愈全部伤势，清除中毒与孢雾","缓升 5 秒，可操控方向",
	"回 40 体力与 35 饱腹，暑热减 24","补 10 饱腹，搭配椰青可做海盐饭","60 秒内免除负重惩罚","40 秒内攀爬省力，雨天和冰面不再打滑",
	"回 55 体力，15 秒内攀爬更省力","向面朝方向疾飞 3 秒，顶风也能穿过山谷","自动呼救并标记自己，额外恢复 30 体力","60 秒内标记附近的邮票与补给",
	"清空孢雾并解毒，30 秒抗毒和孢雾","治疗 1 层伤势，补 12 饱腹。可以做汤","持续保温 120 秒，并抵挡下一次伤害","补 25 饱腹，暑热减 40，损失 15 秒保暖",
	"点亮身边 60 秒，显示隐藏邮票与危区","无负重且无限体力 18 秒","补满饱腹，60 秒内减缓饥饿","治满伤势和饱腹，保暖 90 秒并解毒",
	"补 22 饱腹，回 26 体力，暑热减 18","解毒，暑热减 35，补 12 饱腹",
	"补 38 饱腹，25 秒内减缓饥饿","治 1 伤，补 16 饱腹，回 25 体力",
	"补 22 饱腹，15 秒内每秒回 3 体力","补 28 饱腹，35 秒内免除负重惩罚",
	"补 32 饱腹，下次弹跳增强，吸入 18 孢雾","回 58 体力，补 27 饱腹",
	"孢雾减 60，补 22 饱腹，抗毒 12 秒","暑热减 70，补 24 饱腹，失温加 12",
	"失温减 30，保暖 40 秒，补 25 饱腹","补 55 饱腹，45 秒内减缓饥饿",
	"8 秒不耗体力，保暖 50 秒，暑热加 22","回 35 体力，补 18 饱腹，攀爬省力 20 秒",
	"补 16 饱腹，轻装且体力无限 8 秒","补 18 饱腹，免疫天气影响 10 秒",
	"清除暑热，回 65 体力，补 25 饱腹","补满饱腹，90 秒内减缓饥饿",
	"治 1 伤，30 秒内每秒回 3 体力","补 75 饱腹，轻装 90 秒，回 35 体力",
	"清除孢雾和中毒，抗毒 80 秒，补 55 饱腹","清除失温，保暖 120 秒，补 70 饱腹",
	"挡下 1 次受伤，补 45 饱腹，回 45 体力","治 2 伤，补 40 饱腹，体力无限 15 秒",
	"与 5.5 米内队友共享，补 48 饱腹和 32 体力","与 5.5 米内队友共享，减 60 失温，保暖 65 秒",
	"与 5.5 米内队友共享，治 1 伤，清空孢雾并解毒","空中也能立即起跳止坠，头顶须有空间",
	"攀墙时用，回 30 体力，加速上攀 1.4 秒","照亮四周，标记邮票、物资和危区 90 秒",
	"清空暑热、失温、孢雾，免疫天气 35 秒","先升空近 2 秒，再自动滑翔 3 秒"]
const RECIPES=[
	{"cost":{1:1,13:1},"item":14},{"cost":{1:2},"item":7},{"cost":{3:2},"item":15},{"cost":{1:1,3:1},"item":6},
	{"cost":{18:1,1:1},"item":19},{"cost":{17:1,18:1},"item":31},{"cost":{21:1,28:1},"item":30},{"cost":{26:1,25:1},"item":32},
	{"cost":{18:1,3:1},"item":20},{"cost":{29:1,8:1},"item":16},{"cost":{17:1,28:1},"item":25},{"cost":{26:1,7:1},"item":27},
	{"cost":{34:1,28:1},"item":49},{"cost":{35:1,18:1},"item":50},{"cost":{36:1,21:1},"item":51},{"cost":{37:1,38:1},"item":52},
	{"cost":{39:1,41:1},"item":53},{"cost":{45:1,44:1},"item":54},{"cost":{43:1,7:1},"item":55},{"cost":{47:1,40:1},"item":56},
	{"cost":{7:1,33:1},"item":57},{"cost":{6:1,43:1},"item":58},{"cost":{3:1,26:1},"item":59},{"cost":{5:1,8:1},"item":60},
	{"cost":{2:1,38:1},"item":61},{"cost":{24:1,29:1},"item":62},{"cost":{48:1,25:1},"item":63},{"cost":{33:1,46:1},"item":64},
	{"cost":{1:1,35:1},"item":57},{"cost":{21:1,40:1},"item":51},{"cost":{27:1,45:1},"item":58},{"cost":{19:1,42:1},"item":49}
]
const LOCAL_LOOT = [[17,17,18,18,23,19],[21,21,22,20,18,24],[25,25,26,26,20,24],[27,28,28,21,26,25],[29,29,22,24,23,8],[30,31,32,20,29,27]]
const MASS = [0, 1,3,1,0,1,2,2,1,1,2,2,2,1,2,3,2, 2,1,1,1,1,1,1,2,2,1,4,1,1,1,2,3,
	1,1,1,1,1,2,2,1,1,2,1,2,1,1,1,1,
	2,1,1,1,2,2,1,2,3,3,2,2,3,2,3,2]
const HATS = ["素净","小水手","贝壳花","邮务帽","风车","云冠","船长帽","蘑菇帽","小皇冠","探险盔","雪绒帽","夜灯笠"]
const GEARS = ["素净","圆框镜","红领结","潜水镜","金星","飞行镜","小墨镜","小邮包","绒围巾","云翅包","花环领","小披风"]
# Items 0..5 have always used the original medal counts. The new pieces
# are keyed by stable passport IDs, never by the order of the journal pages.
const ACC_UNLOCK=[0,0,4,10,20,32]
const INSIGNIA={
	"hat":["team_1","mushroom","round","long_haul","whale","lamp"],
	"gear":["skewer","stamp_1","tea","glide_1","gift","revive_1"]
}
const HAZARDS = ["荆棘球","滚石","雷区","冰雹","夜枭","流火"]
const WARN = ["绕开带刺的红球","留意横穿山路的滚石","发光圆环闪烁时离开","冰雹落下前躲开蓝圈","小心俯冲的夜枭","避开旋转的流火"]
const MODS = ["晴空","横风","潮雨","薄霭","丰收","寒潮","烈日","孢雾","炽风","雷暴"]
const PERKS = [
	["鹿皮手套","攀爬体力消耗减少 18%"],
	["风羽靴","跳得更高，滑翔更远"],
	["蜂蜜壶","体力上限增加 18 点"],
	["绳索匠","架绳更长，营地多备一枚绳钉"],
	["野莓糖","吃树莓还能治疗一层伤势"],
	["软木护膝","安全落差增加近 5 米"],
	["火种袋","寒潮不再损耗体力，营地完全治愈"],
	["信风披肩","横风减弱，滑翔耗力减半"],
	["快递腰带","地面奔跑与攀爬提速 14%"],
	["观星镜","收取邮票时获得 12 秒无限体力"]
]
const MODENAMES = ["漫游","远征","追云"]
const STYLES = ["原色","海风","红邮","青芽","白花","飞行","夜星","极光"]
const UNLOCK = [0,0,0,0,6,18,42,84]
const COATS = ["f4d036","269cb9","df5044","47a861","f8ead0","a56437","434c87","59c9b1"]
const GAP = 5.95
const EDGE = 1.46
var code = 1
var stage = 0
var mode = 1
var biome = 0
var zone = 0
var base_weather = 0
var rank = 0
var weather = 0
var length = 6
var end = 24
var tiles = []
var rows = []
var main = []
var stamps = 0
var rng = RandomNumberGenerator.new()
var peak = 0.0
var drift = 0.0
var title = ""
var wind_phase = 0.0
var section = []
var bridges = []
var hazards = []
func build(s:int, level:int, difficulty:int):
	code = s
	stage = level
	biome = posmod(stage,6)
	mode = difficulty
	rng.seed = code * 2833 + stage * 106897 + 787
	weather = rng.randi_range(0,5)
	if stage == 0:
		weather = [0,0,0,4][code%4]
	elif stage < 6:
		weather = [0,1,2,5,1,3][biome]
	wind_phase = rng.randf()*6.28
	title = NAMES[biome]
	length = 6 + mini(2, stage/3)
	end = length * 4
	tiles.clear()
	rows.clear()
	main.clear()
	section.clear()
	bridges.clear()
	hazards.clear()
	stamps = 0
	var x = 0.0
	var y = 0.0
	var swing = rng.randf_range(-0.8,0.8)
	var challenge = minf(1.0,stage*0.14)
	var before = 0.0
	var side = 1
	var style = 0
	var gift = 3
	for i in range(end+1):
		rows.append([])
		var k = i % length
		if k == 1:
			side = [-1,1][rng.randi()%2]
			style = rng.randi_range(0,5)
			if i == 1 and stage == 0:
				style = 0
			gift = rng.randi_range(2,length-1)
			section.append(style)
			swing = clampf(swing+rng.randf_range(-1.32,1.32),-1.45,1.45)
		before = y
		var rise = rng.randf_range(1.1,4.9) + challenge*1.25
		var dx = rng.randf_range(-1.65,1.65) + swing
		var kind = "rock"
		if i <= 4 and stage == 0:
			rise = [0,0.6,2.3,3.6,1.2][i]
			dx = [0,0.25,1.2,-1.35,-1.3][i]
		elif k == 0:
			rise = rng.randf_range(1.0,2.8)
			dx *= 0.6
		else:
			match style:
				1:
					dx = (3.15 if k%2==0 else -3.15)*side
					rise *= 0.74
				2:
					rise = (6.2+challenge if k%2==1 else 0.4)
				3:
					if k%3 == 1: kind = "spring"
					if k%3 == 2: rise = 6.7
				4:
					if k in [2,4]: kind = "crack"
				5:
					if k%3 == 1: rise = -1.5
					if k%3 == 2: rise = 6.2
					dx = 2.85*side
			if kind == "rock":
				var u = rng.randf()
				if biome == 3 and u < 0.55: kind="ice"
				elif (weather == 2 or biome==2) and u<0.48: kind="wet"
				elif stage > 0 and u<0.16: kind="crack"
				elif u>0.91: kind="spring"
		x+=dx
		y+=rise
		var rx = rng.randf_range(2.18,2.65)
		var rz = rng.randf_range(2.15,2.53)
		var z = -GAP*i
		var loot = 0
		if k == 0:
			kind = "camp"
			rx = 3.95
			rz = 3.15
		elif k==1 or k==length-1 or weather==4 and k==3:
			loot = [1,1,2,3,5,6][rng.randi()%6]
		if stage == 0 and i==1: loot=1
		if stage == 0 and i==2: loot=2
		main.append(add_tile(Vector3(x,y,z),rx,rz,i,0,kind,loot))
		if k==0: continue
		for lane in [-1,1]:
			var rich = lane == side and k==gift
			if not rich and rng.randf() < (0.11 if lane==side else 0.38): continue
			if stage == 0 and i==1 and lane<0: continue
			var off = lane*rng.randf_range(5.7,6.65)
			var hy = rng.randf_range(-1.5,1.55)
			if rise>4.1: hy=-(y-before)*0.48
			if rich: hy=rng.randf_range(-0.2,1.9)
			var alt = ["rock","rock","rock","spring","crack","ice","wet","rock"][rng.randi()%8]
			if stage == 0 and i < 6: alt = "rock"
			var pickup = [0,0,0,0,1,2,3,5,6][rng.randi()%9]
			if rich:
				pickup=4
				stamps+=1
				alt="rock"
			add_tile(Vector3(x+off,y+hy,z+rng.randf_range(-0.67,0.67)),rng.randf_range(1.72,2.51),rng.randf_range(1.8,2.37),i,lane,alt,pickup)
	peak = y
	drift=x
	populate()

func populate():
	var loot_pool = [1,1,2,2,3,3,5,6,6,7,7,8,9,10,11,12,13,13,14,15,16]
	for t in tiles:
		if t.item!=0 and t.item!=4 and (stage>0 or t.row>2):
			t.item = loot_pool[rng.randi()%loot_pool.size()]
		if t.kind=="camp" or t.item==4: continue
		if t.row> (4 if stage==0 else 1) and rng.randf()<(0.27 if t.lane==0 else 0.42) + minf(0.2,stage*0.028):
			hazards.append({"id":t.id,"phase":t.phase,"kind":biome,"dir":1 if rng.randf()>0.5 else -1})
		if t.lane==0 or absf(t.p.y-main[t.row].p.y)>1.95: continue
		if t.row%length==2 or rng.randf()<0.21:
			var other = main[t.row]
			var start = t.p.lerp(other.p, (t.rx-0.18)/absf(other.p.x-t.p.x))
			var stop = other.p.lerp(t.p, (other.rx-0.18)/absf(other.p.x-t.p.x))
			start.y=t.p.y+0.035
			stop.y=other.p.y+0.035
			bridges.append({"a":t.id,"b":other.id,"from":start,"to":stop})
	# At least one lesson per leg, even for lucky seeds.
	if hazards.is_empty():
		hazards.append({"id":main[5].id,"phase":0.0,"kind":biome,"dir":1})

func bridge_y(p:Vector3,row:int) -> float:
	for b in bridges:
		var a = b.from
		if absf(p.z-a.z)>1.6: continue
		var dest = b.to
		var u = (p.x-a.x)/(dest.x-a.x)
		if u<0 or u>1: continue
		if absf(p.z-lerpf(a.z,dest.z,u))<0.79:
			return lerpf(a.y,dest.y,u)
	return -10000.0

func add_tile(p:Vector3, rx:float, rz:float, row:int, lane:int, kind:String, item:int):
	var t = {"id":tiles.size(),"p":p,"rx":rx,"rz":rz,"row":row,"lane":lane,"kind":kind,"item":item,"phase":rng.randf()*TAU,"seed":rng.randi(),"bridge":false}
	tiles.append(t)
	rows[row].append(t)
	return t

# Positive outside, uses the same bevel planes as the rendered rock.
static func dist(t:Dictionary, p:Vector3) -> float:
	var x = absf(p.x-t.p.x)
	var z = absf(p.z-t.p.z)
	return maxf(maxf(x-t.rx,z-t.rz),(x/t.rx+z/t.rz-EDGE)*minf(t.rx,t.rz)*0.707107)

static func normal(t:Dictionary, p:Vector3) -> Vector3:
	var x = absf(p.x-t.p.x)
	var z = absf(p.z-t.p.z)
	var sx = signf(p.x-t.p.x)
	var sz = signf(p.z-t.p.z)
	if (x/t.rx+z/t.rz-EDGE)*minf(t.rx,t.rz)*0.707107 > maxf(x-t.rx,z-t.rz):
		return Vector3(sx/t.rx,0,sz/t.rz).normalized()
	return Vector3(sx,0,0) if x-t.rx > z-t.rz else Vector3(0,0,sz)

func row_of(z:float) -> int:
	return clampi(roundi(-z/GAP),0,end)

func camp_at(row:int) -> int:
	return clampi(floori(float(row)/length)*length,0,end)

func wind(clock:float) -> float:
	if mode==0: return 0.0
	var strength = 1.85 if weather==1 else (1.15 if biome==5 or stage>=6 else 0.0)
	if is_extended(code):
		if weather==9: strength=2.8
		elif weather==8: strength=1.4
		elif weather==3 and biome!=5: strength=0.25
		if rank>=2: strength*=1.28
	return strength * sin(clock*0.72+wind_phase)

func fog_line(clock:float,cp:int) -> float:
	if mode!=2: return -9999.0
	return minf(main[mini(cp+length,end)].p.y-1.0,main[cp].p.y-12.0+clock*(0.38+minf(0.22,stage*0.016)))
