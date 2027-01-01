extends RefCounted
## A rescued letter always has a story. Two marginal notes are independent:
## an animal's mark and a line in salt ink that shows up on wet paper.
const SHEET=preload("res://windletter_marks.png")
const LETTERS=[
	["搬家启事","阿姐，别把那只蓝茶杯收走。","昨天我听见杯里有人敲门。","今天它背着杯子过了马路。","杯底的回信：房租付了两颗珍珠。"],
	["借一小截太阳","小禾，今晚别等我点灯。","窗台上的蜂蜡会替我亮一会儿。","来取蜡的蜂只拿了最暗的那角。","请把第一勺蜜留给看灯的人。"],
	["末班渡船","爸，河涨了，我走叶子桥回家。","你数到第五声蛙叫就来开门。","它在门外只叫了四声，留一声给我。","那天你从第一声就开着门。"],
	["少了一只手套","妈妈，右手那只随雪橇跑了。","左手这只，晚上总是暖的。","白鼬蜷在里面，尾巴还露了一截。","明年织三只吧，它也要过冬。"],
	["收灯的人","外婆，每晚最后一盏灯是谁收的？","我昨夜躲在兰花后头，等到睡着。","醒来时，有双翅膀替我遮着光。","灯还在。是天亮了，看不见它。"],
	["把明天寄回来","小满，山顶是不是先到明天？","如果是，帮我看看明天还刮风吗？","燕子在背面画了一个大大的圈。","圈里夹着我的风筝线。"],
	["退潮后请转交","船长，失物箱多出一把小铜匙。","钥匙孔在礁石上，要等退潮才看见。","八只手一起拧，海里响了一声。","箱子开了，里面全是小时候的夏天。"],
	["最后一块阴凉","哥哥，你画的树苗还没长大。","我先把伞插在了树苗旁边。","壁虎每天把尾巴挪进那块阴影里。","等树长大了，换它替伞遮太阳。"],
	["寄往伞背","下雨那天你在菌伞上跳了两下。","伞下的我以为天又打雷了。","长耳朵的邻居回了三下。","两短一长，是我们约好的暗号。"],
	["冷掉的晚饭","师傅，锅我照你说的埋进了黑岩。","第二天来，锅和晚饭一起不见了。","一行圆脚印，尽头是洗干净的锅。","锅底刻着两个字：少盐。"],
	["风筝上的地址","致第一次送信的我，别怕那道雷。","山那边总有一只手会把线拉紧。","今天是一张小小的飞膜接住了它。","落款被雨冲开了。原来还是你的字。"]
]

static func mark(u,zone:int,x:float,y:float,d:float):
	u.draw_texture_rect_region(SHEET,Rect2(x-d*.5,y-d*.5,d,d),Rect2(zone*128,0,128,128))

static func result(rows:Dictionary)->int:
	var flags=0
	for v in rows.values():
		if v>=1 and v<=4:flags|=1|(2 if v>=3 else 0)|(4 if v%2==0 else 0)
	return flags

static func read_flags(book,zone:int)->int:
	var z=str(zone)
	if not book.stats.get("wind_read"+z,0):return 0
	return 1|(2 if book.stats.get("wind_paw"+z,0) else 0)|(4 if book.stats.get("wind_rain"+z,0) else 0)

static func ribbon(u,zone:int,flags:int,x:float,y:float,w:float):
	if flags&2:mark(u,zone,x,y,w)
	else:u.glyph("mail",x,y,w*.37,u.TEAL)
	if flags&4:
		u.circle(x+w*.34,y+w*.34,w*.153,u.PAPER)
		u.glyph("drop",x+w*.34,y+w*.34,w*.117,Color("247caf"))

static func card(u,x:float,y:float,zone:int,flags:int):
	if not flags:
		u.glyph("mail",x+225,y+158,41,u.MID)
		u.ct(x+225,y+256,"第 %02d 封   ·   等风投递"%(zone+1),22,u.MID)
		return
	var note=LETTERS[zone]
	u.txt(x+25,y+52,note[0],25,u.NAVY)
	u.txt(x+26,y+92,u.R.ZONES[zone],18,u.TEAL)
	ribbon(u,zone,flags,x+379,y+65,89.)
	u.sl(x+23,y+131,x+427,y+131,Color("b9caae"),2)
	u.txt(x+25,y+182,note[1],19,u.INK)
	u.txt(x+25,y+224,note[2],19,u.INK)
	# Margin notes re-appear on future visits, never erase the other ink.
	if flags&2:u.txt(x+25,y+289,note[3],18,u.TEAL)
	if flags&4:
		u.glyph("drop",x+34,y+345,10,Color("247caf"))
		u.txt(x+54,y+345,note[4],18,Color("1e6181"))
