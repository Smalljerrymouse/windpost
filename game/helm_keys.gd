extends RefCounted
# Positive codes are logical Godot keys, negative codes are mouse buttons.
# Only gameplay resolves these. Menu navigation and OS shortcuts stay independent.
const SECTIONS=[["行动","Movement"],["随身物品","Gear"],["伙伴与邮路","Crew & mail"],["航行与画面","Voyage & view"]]
const PAGES=[
	[["forward","前进","Forward",KEY_W],["backward","后退","Back",KEY_S],["left","左移","Move left",KEY_A],["right","右移","Move right",KEY_D],["sprint","奔跑","Run",KEY_SHIFT],["jump","跳跃 / 滑翔","Jump / glide",KEY_SPACE],["grip","抓握 / 接住","Grip / catch",-MOUSE_BUTTON_LEFT],["act","拾取 / 互动","Interact",KEY_E],["rope","绳索 / 绳钉","Rope / pin",KEY_R],["cursor","按住指向场景","Hold to point",KEY_ALT]],
	[["bag","背包","Backpack",KEY_TAB],["use","使用 / 确认投掷","Use / confirm throw",-MOUSE_BUTTON_RIGHT],["throw","放下 / 蓄力投掷","Drop / charge throw",KEY_Q],["pouch","漂邮袋 / 阿沫","Pouch / gull",KEY_T],["slot1","快捷栏 1","Slot 1",KEY_1],["slot2","快捷栏 2","Slot 2",KEY_2],["slot3","快捷栏 3","Slot 3",KEY_3],["slot4","快捷栏 4","Slot 4",KEY_4],["prev","上一件","Previous item",-MOUSE_BUTTON_WHEEL_UP],["next","下一件","Next item",-MOUSE_BUTTON_WHEEL_DOWN]],
	[["help","拉手 / 救援 / 放下","Help / let go",KEY_F],["team","查看队伍","Crew",KEY_Z],["signal","呼叫队友","Signal",KEY_C],["laugh","表情 / 大笑","Emote / laugh",KEY_G],["mail","邮件 / 瞄准","Mail / aim",KEY_H],["protect","护件 / 召回 / 退件","Guard / recall / return",KEY_Y],["nest","云燕邮篮","Swift basket",KEY_J],["other","另一侧 / 高声","Other seal / high note",KEY_X],["recipient","切换收件人","Change recipient",KEY_N],["meal","饭盒 / 低声","Lunchbox / low note",KEY_K]],
	[["passport","航海护照","Passport",KEY_B],["route","航线","Route",KEY_L],["ready","敲钟 / 准备","Bell / ready",KEY_ENTER],["museum","展厅 / 回甲板","Gallery / deck",KEY_M],["center","镜头回正","Center view",KEY_U],["camera","切换视角","Switch view",KEY_V],["clean","隐藏界面","Hide HUD",KEY_F10],["fullscreen","全屏 / 窗口","Fullscreen",KEY_F11],["cycle","切换跟随","Next teammate",KEY_P],["pause","暂停 / 返回","Pause / back",KEY_ESCAPE]]
]
const HELD=["forward","backward","left","right","grip","jump","sprint","cursor","throw","act"]
const MOUSE={-1:["鼠标左键","Left click"],-2:["鼠标右键","Right click"],-3:["鼠标中键","Middle"],-4:["滚轮上","Wheel up"],-5:["滚轮下","Wheel down"],-8:["鼠标侧键 1","Mouse 4"],-9:["鼠标侧键 2","Mouse 5"]}
var bindings={}
var reverse={}
var draft={}
var tab=0
var capture=""
var conflict=""
var reason=""
var labels={}
var hover=Vector2.INF

static func defaults()->Dictionary:
	var data={}
	for group in PAGES:
		for item in group:data[item[0]]=item[3]
	return data

static func accepts(action:String,k:int)->bool:
	if k<0:return k in MOUSE and (k not in [-4,-5] or action not in HELD)
	if k==KEY_ESCAPE:return action=="pause"
	return k>=KEY_SPACE and k<=KEY_ASCIITILDE or k>=KEY_F1 and k<=KEY_F12 or k in [KEY_TAB,KEY_BACKSPACE,KEY_ENTER,KEY_KP_ENTER,KEY_INSERT,KEY_DELETE,KEY_HOME,KEY_END,KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_PAGEUP,KEY_PAGEDOWN,KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_KP_MULTIPLY,KEY_KP_DIVIDE,KEY_KP_SUBTRACT,KEY_KP_PERIOD,KEY_KP_ADD] or k>=KEY_KP_0 and k<=KEY_KP_9

static func sanitize(raw)->Dictionary:
	var clean=defaults()
	if not raw is Dictionary:return clean
	var taken={}
	for a in clean:
		var k=raw.get(a,clean[a])
		if not k is int or not accepts(a,k) or taken.has(k):return defaults()
		taken[k]=true
		clean[a]=k
	return clean

func load_keys(raw):
	bindings=sanitize(raw)
	reverse.clear()
	for a in bindings:reverse[bindings[a]]=a
	for group in PAGES:
		for row in group:labels[row[0]]=row

func name_for(k:int,en:bool)->String:
	if k in MOUSE:return MOUSE[k][int(en)]
	if k==KEY_ESCAPE:return "Esc"
	if k==KEY_SPACE:return "Space" if en else "空格"
	if k==KEY_ENTER:return "Enter"
	if k==KEY_SHIFT:return "Shift"
	if k==KEY_CTRL:return "Ctrl"
	if k==KEY_ALT:return "Alt"
	return OS.get_keycode_string(k)

func key(a:String,en:bool)->String:
	return name_for(bindings[a],en)

func begin():
	draft=bindings.duplicate()
	tab=0
	cancel()

func cancel():
	capture=""
	conflict=""
	reason=""
	hover=Vector2.INF

func back(u):
	if capture!="":cancel()
	else:u.change("settings")

func assign(a:String,k:int):
	draft[a]=k
	cancel()

func propose(k:int):
	if capture=="" or conflict!="":return
	if k==KEY_ESCAPE:cancel();return
	if not accepts(capture,k):
		reason="invalid"
		return
	var other=draft.find_key(k)
	if other!=null and other!=capture:
		if not accepts(other,draft[capture]):
			reason="invalid"
			return
		conflict=other
		reason=""
	else:assign(capture,k)

func action(u,k:String):
	if u.page!="bindings":return
	var op=k.get_slice("|",1)
	var arg=k.get_slice("|",2)
	match op:
		"cancel":cancel()
		"swap":
			if capture!="" and conflict!="":
				var previous=draft[conflict]
				draft[conflict]=draft[capture]
				assign(capture,previous)
		"tab":
			if capture=="":tab=clampi(int(arg),0,PAGES.size()-1)
		"pick":
			if arg in draft and capture=="":capture=arg
		"defaults":
			if capture=="":draft=defaults()
		"apply":
			if capture=="" and sanitize(draft)==draft and u.save_preference("keymap",draft.duplicate()):
				load_keys(draft)
				u.change("settings")
	u.hits.clear()
	u.pressed.clear()
	u.queue_redraw()

func listen(u,e)->bool:
	if e is InputEventMouseMotion:hover=e.position
	if e is InputEventKey:
		if not e.pressed or e.echo:return true
		if e.keycode==KEY_ESCAPE:back(u)
		elif conflict!="":
			if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:action(u,"bind|swap")
		elif capture!="":propose(e.keycode)
		elif e.keycode in [KEY_ENTER,KEY_KP_ENTER]:action(u,"bind|apply")
		return true
	if e is InputEventMouseButton and e.pressed and capture!="" and conflict=="":
		if e.button_index==MOUSE_BUTTON_LEFT and u.find_hit(e.position)=="bind|cancel":return false
		propose(-int(e.button_index))
		u.pressed.clear()
		u.hits.clear()
		return true
	return false

func draw(u):
	var en=u.lexicon.english
	var i=2 if en else 1
	var x=u.X-432
	var y=u.Y-322
	u.modal(942,644,"Key bindings" if en else "键鼠设置")
	for n in SECTIONS.size():
		u.chip("bind|tab|%d"%n,x+219*n,y+101,207,47,SECTIONS[n][int(en)],tab==n)
	u.sl(u.X,y+170,u.X,y+461,Color("c7ac79"))
	for n in PAGES[tab].size():
		var row=PAGES[tab][n]
		var a=row[0]
		var xx=x+451*(n/5)
		var yy=y+173+(n%5)*59
		var bounds=Rect2(xx-5,yy-6,420,55)
		var focus=bounds.has_point(hover) and capture==""
		var changed=draft[a]!=bindings[a]
		if focus:u.draw_rect(bounds,Color("d7e2d8"))
		u.sl(xx,yy+49,xx+409,yy+49,Color("d5bf93"))
		u.copy_line(xx+5,yy+21,row[i],21,u.TEAL if changed or focus else u.INK,230.)
		var k="bind|pick|"+a
		u.chip(k,xx+242,yy,164,42,name_for(draft[a],en),capture==a or focus or changed)
		u.hit(k,bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y)
	u.ct(u.X,y+495,("Select an action, then press a key or a mouse button. Esc always goes back." if en else "选择动作，再按键盘或鼠标。Esc 始终可返回。"),18,u.MID)
	u.button("bind|defaults",x,y+535,226,57,"Reset all" if en else "全部恢复默认",u.PAPER,u.INK,21)
	u.button("back",x+418,y+535,182,57,"Cancel" if en else "取消",u.PAPER,u.INK,21)
	u.button("bind|apply",x+620,y+535,244,57,"Apply" if en else "保存键位",u.GOLD,u.INK,22)
	if capture=="":return
	u.hits.clear()
	u.modal(664,324,labels[capture][i],"")
	if conflict!="":
		var before=name_for(draft[capture],en)
		var after=name_for(draft[conflict],en)
		u.ct(u.X,u.Y-33,("%s is bound to %s." if en else "%s 正用于「%s」")%[after,labels[conflict][i]],22,u.INK)
		u.ct(u.X,u.Y+14,("%s will use %s." if en else "交换后「%s」改用 %s")%[labels[conflict][i],before],20,u.TEAL)
		u.button("bind|cancel",u.X-252,u.Y+59,230,56,"Cancel" if en else "取消")
		u.button("bind|swap",u.X+22,u.Y+59,230,56,"Swap" if en else "交换键位",u.GOLD)
	else:
		u.ct(u.X,u.Y-26,("Press a key or mouse button" if en else "按下新的键盘或鼠标按键"),23,u.INK)
		var line=("Cannot assign that key. Try another." if en else "此动作无法使用该键，请换一个。") if reason!="" else ("Esc to cancel" if en else "按 Esc 取消")
		u.ct(u.X,u.Y+18,line,19,u.RED if reason!="" else u.MID)
		u.button("bind|cancel",u.X-107,u.Y+63,214,52,"Cancel" if en else "取消")
