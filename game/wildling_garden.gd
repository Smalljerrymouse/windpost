extends "res://wildling_brush.gd"
## Original living plants with a separate, anchored fruit. Their picked
## silhouette retains the calyx, roots and stems. No spawned floating icons.
const Field=preload("res://wildling_field.gd")
const LIME=Color("a9d841")
const JADE=Color("1fa865")
const DARK=Color("205544")
const STEM=Color("78462d")
const SAND=Color("deb26c")

func draw(zone:int,fruit:bool,detailed:bool):
	fine=detailed
	var seat=Field.FOOD[zone]
	if fruit:
		_crop(zone)
	else:
		_rosette(zone)
		match zone:
			1:_weaver(seat)
			2:_mint(seat)
			3:_snowpear(seat)
			4:_lantern(seat)
			5:_cloudreed(seat)
			6:_kelp(seat)
			7:_dates(seat)
			8:_agaric(seat)
			9:_smokeplant(seat)
			10:_lightning(seat)
			_:_palm(seat)
	return finish()

func _rosette(zone:int):
	var base=STEM if zone not in [2,3,4,8,10] else Color("506484")
	for k in 7:
		var dir=Z.rotated(U,k*2.4)
		var p=dir*(.13+.039*(k%4))
		var radius=.05+.018*(k%3)
		peb(p-U*.028,Vector3(radius*1.48,radius*.98,radius),base.lerp(SAND,.11*(k%4)),U*k*2.4,6)
		if k%2==1 or not fine:continue
		var tip=dir*.29+U*(.15+.05*(k%3))
		var color=MOSS if zone not in [3,4,9] else Color("318582")
		blade(dir*.05,dir*.29+U*.18,tip,.051,dir.cross(U),color,color.lightened(.36),false)

func _palm(seat:Vector3):
	var crown=Vector3(-.04,1.12,-.078)
	for k in 5:
		var dir=Z.rotated(U,k*1.257)
		wand(dir*.24-U*.075,U*.245,.045,.078,STEM)
	var old=O-U*.11
	for i in 9:
		var t=(i+1)/9.
		var cur=crown*t+X*.052*sin(t*TAU)
		var tint=STEM.lerp(Color("c39a4e"),t)
		wand(old,cur,.099-.03*t,.124-.033*t,tint,9)
		wand(cur-U*.023,cur+U*.008,.127-.033*t,.107-.023*t,tint.lightened(.13),9)
		old=cur
	var leaf_start=verts.size()
	for i in 9:
		var dir=Z.rotated(U,2.4*i+.64)
		var span=U.cross(dir)
		var palm=crown+dir*(.85-.03*i)+U*(.28+.043*i)
		var tip=crown+dir*(.97-.025*i)+U*(.07*i-(.06 if i<4 else .025))
		if i==0 or i==8:
			palm+=U*.17
			tip+=U*.11
		var old_mid=crown
		var shade=DARK.lerp(JADE,.27+.07*i)
		for k in range(1,6):
			var t=.195*k
			var mid=crown.lerp(palm,t).lerp(palm.lerp(tip,t),t)
			wand(old_mid,mid,.016,.012,shade.lightened(.12),5)
			if fine or k%2==1:
				for side in [-1,1]:
					var reach=(.26+.046*(i%2))*(1.-t*.43)
					var p=old_mid.lerp(mid,.18)
					var point=mid+span*side*reach+dir*(.1+t*.064)-U*reach*(.36+t*.22)
					var edge=dir*.91-span*side*.36
					blade(p,mid+span*side*reach*.62+U*.028,point,.079 if fine else .13,edge,shade,shade.lerp(LIME,.28+t*.21),false)
			old_mid=mid
	for i in 6:
		var dir=Z.rotated(U,i*1.047+.6)
		var a=U*(1.05-.05*(i%2))+dir*.094
		blade(a,crown+dir*.23,crown+dir*.31+U*.192,.078,dir.cross(U),MOSS,LIME)
	# Keep stems and fruit fixed while the blades give way to a passing courier.
	for i in range(leaf_start,verts.size()):
		colors[i].a=0.
	wand(crown,seat+U*.16,.033,.018,JADE)
	for k in 4:
		var p=crown+Vector3(-.18-.04*cos(k*1.57),-.052+.043*sin(k*1.57),.13)
		wand(crown,p,.011,.008,MOSS)
		bloom(p,.065,CREAM)

func _crop(zone:int):
	match zone:
		1:
			var tip=Vector3(.21,.304,.021)
			var end=Vector3(-.071,-.19,0.)
			blade(end,Vector3(-.08,.19,.103),tip,.144,Vector3(-.83,.43,.02),Color("0c9b9d"),Color("ccff8b"))
			for i in 5:
				var from=end.lerp(tip,.135+i*.124)
				from.x-=.08
				from.z+=.057
				var to=from+Vector3(-.141+.019*i,.114,.012)
				blade(from,from+U*.092,to,.043,Vector3(.74,.47,0),JADE,BLUE,false)
			pearl(end,.029,CREAM)
		2:
			var bulb=Color("ffecc3")
			peb(O,Vector3(.125,.183,.115),bulb,-Z*.123,12)
			for i in 4:
				var u=(i-1.5)*.012
				reed([Vector3(u,-.077,.0),Vector3(u*3.,-.196,u),Vector3(u*4-.039,-.243-.015*i,.037)],[.027,.017,.002],[bulb,Color("e08783")])
			for i in 6:
				var d=Z.rotated(U,.91+i*1.047)
				blade(U*.089,U*.31+d*.094,d*.239+U*(.192+.039*(i%3)),.087,d.cross(U),MOSS,Color("72edc0"))
		3:
			lathe(O,[Vector3(.073,-.21,.077),Vector3(.156,-.157,.129),Vector3(.183,-.051,.153),Vector3(.16,.058,.137),Vector3(.094,.161,.081),Vector3(.064,.191,.061),Vector3(.035,.18,.031)],[Color("197bb6"),Color("2ea4ce"),Color("63dcee"),Color("9ef9f4"),Color("d7fbff"),WHITE],13)
			wand(U*.15,U*.258+X*.03,.018,.012,STEM)
			blade(U*.191,U*.27-X*.078,-X*.162+U*.184,.057,U,MOSS,BLUE)
			for i in 5:pearl(Vector3(.066*cos(i),-.046+.032*sin(i*3.),.144),.007,WHITE,5)
			peb(Vector3(.062,.053,.127),Vector3(.026,.042,.014),WHITE,Vector3(-.26,.36,-.58),7)
		4:
			peb(O,Vector3(.158,.184,.153),Color("34498c"),O,14)
			for i in 7:
				var d=Z.rotated(U,TAU*i/7.)
				reed([U*.157+d*.048,U*.052+d*.156,-U*.059+d*.15,-U*.15+d*.08],[.008,.018,.019,.006],[BLUE,Color("96f5e9"),Color("ffeeb7")],5)
				blade(U*.122,U*.222+d*.19,d*.197+U*.088,.069,d.cross(U),Color("176670"),BLUE)
			pearl(-U*.147,.055,HONEY,8)
			for i in 2:pearl(Vector3((i-.5)*.05,.041,.157),.021,WHITE,6)
		5:
			peb(O,Vector3(.174,.122,.136),Color("ffb74c"),O,12)
			for i in 7:
				var dir=Z.rotated(U,TAU*i/7.)
				var a=dir*.099+U*(.067+.017*(i%3))
				pearl(a,.093,Color("fff8e7"),10)
			pearl(U*.15,.097,WHITE,10)
			for side in [-1,1]:
				blade(-U*.03,Vector3(.227*side,.01,.01),Vector3(.254*side,.109,.012),.075,U,Color("dd7650"),HONEY)
		6:
			var grow=Color("477c31")
			var ripe=Color("d0ef56")
			for i in 16:
				var q=Z.rotated(U,i*2.4)*(.061+.032*sin(i+.43))
				q+=U*(.115-i*.0187)
				var shade=grow.lerp(ripe,.87-.033*i)
				var radius=.063-.001*i
				pearl(q,radius,shade,9)
				if fine:pearl(q+Vector3(.02,.025,.047)*(.94-.011*i),.011,CREAM,5)
			pearl(-U*.188,.047,JADE)
			wand(U*.086,U*.218,.018,.013,DARK)
			for s in [-1,1]:blade(U*.129,U*.235+X*s*.112,U*.156+X*s*.193,.062,U,DARK,LIME)
		7:
			for i in 7:
				var d=Z.rotated(U,2.4*i)
				var base=U*.153
				var q=U*(.064-.032*i)+d*.099
				wand(base,q,.013,.009,STEM)
				var tint=Color("ac432b").lerp(Color("ffa438"),.74-.092*i)
				peb(q,Vector3(.056,.094,.05),tint,Z*d.x*.35,9)
				if fine:peb(q+Vector3(.013,.023,.044),Vector3(.008,.032,.007),HONEY,O,6)
			wand(U*.146,U*.245,.027,.015,STEM)
		8:
			_cap(O-U*.235,.269,.213,Color("e64637"),true)
		9:
			for side in [-1,1]:
				var start=Vector3(.057*side,.142,-.012)
				var mid=Vector3(.087*side,-.017,.024)
				var q=mid+Vector3(.062*side,-.099,.03)
				var to=q+Vector3(.068*side,-.052,.052)
				var red=Color("ee322c") if side==1 else Color("ff7632")
				reed([start,mid,q,to],[.072,.069,.039,.002],[red,red.lerp(HONEY,.25),HONEY],11)
				peb(start,Vector3(.072,.056,.067),MOSS,O,9)
				peb(start+Vector3(.014,-.069,.067),Vector3(.011,.043,.012),CREAM,Z*.12,6)
				wand(U*.198,start,.019,.014,DARK)
			pearl(U*.198,.022,JADE)
		10:
			peb(O,Vector3(.152,.171,.14),Color("7056ba"),O,13)
			for i in 4:
				var a=i*TAU/4.
				var rot=Basis(U,a)
				var path=[]
				for q in [Vector3(-.037,.137,.082),Vector3(.028,.066,.137),Vector3(-.039,-.016,.142),Vector3(.043,-.093,.108),Vector3(-.022,-.141,.075)]:
					path.append(rot*q)
				reed(path,[.01,.021,.017,.019,.008],[BLUE,Color("9ffff6"),CREAM,HONEY],5)
				var d=rot*Z
				blade(U*.132,U*.245+d*.056,U*.207+d*.161,.054,d.cross(U),DARK,BLUE)
			wand(-U*.133,-U*.215,.034,.015,Color("553884"))
			pearl(-U*.215,.019,HONEY)
		_:
			_coconut()

func _coconut():
	var start=verts.size()
	peb(O,Vector3(.182,.218,.18),Color("60b63a"),X*.15,16)
	for i in range(start,verts.size()):
		var a=verts[i]
		var axis=atan2(a.x,a.z)
		var sun=smoothstep(-.18,.13,a.y+.031*sin(axis*7.+a.y*12.))
		colors[i]=Color("378446").lerp(Color("b2d835"),sun*.85+.12*sin(axis*6.))
	for i in 6:
		var dir=Z.rotated(U,TAU*i/6.)
		blade(U*.105,dir*.135+U*.224,dir*.149+U*.114,.054,dir.cross(U),JADE,LIME,false)
	for pt in [Vector3(-.121,-.109,.091),Vector3(-.063,-.127,.122),Vector3(-.078,-.156,.092)]:
		peb(pt,Vector3(.014,.012,.009),DARK,O,7)
	peb(Vector3(.086,.102,.133),Vector3(.021,.04,.011),Color("e5ee8b"),Vector3(-.55,.53,-.6),7)
	wand(U*.178,U*.24,.022,.034,STEM)

# Wind flowers and seed pod, mint rosettes, pear boughs, lantern vines
# and plumes all have visibly different silhouettes against a cliff.
func _weaver(seat:Vector3):
	var cane=Color("3b7f6b")
	var head=Vector3(-.124,1.05,-.102)
	reed([-U*.073,X*.092+U*.38,U*.69,head,head+U*.23],[.087,.059,.047,.031,.013],[STEM,cane,JADE],7)
	wand(U*.645,seat-U*.19-X*.071,.031,.023,cane)
	for i in 9:
		var dir=Z.rotated(U,i*2.4+.84)
		var h=(i%4)*.114
		var base=U*(.09+h)+X*(.088 if i%4>0 else .027)
		blade(base,base+dir*.32+U*.33,base+dir*(.48+.05*(i%3))+U*.19,.12,dir.cross(U),DARK,Color("4ab197"))
	for i in 5:
		var dir=Z.rotated(U,2.4*i+.76)
		var p=head+dir*.327+U*(.11+.09*(i%3))
		reed([head-U*.167,head+dir*.15,p],[.029,.022,.011],[MOSS,JADE])
		bloom(p,.173 if i==2 else .109,Color("fa7c36"),7,.34*i)
		pearl(p+U*.049,.047,HONEY)
		if fine:
			for k in 3:
				var a=p+Z.rotated(U,2.09*k)*.041+U*.034
				wand(a,a+U*.044,.005,.003,CREAM)
				pearl(a+U*.049,.009,Color("f95931"),5)
	bloom(head+U*.23,.139,HONEY,6)

func _mint(seat:Vector3):
	var purple=Color("9151cb")
	var lilac=Color("e99adb")
	var wet=Color("116862")
	for k in 12:
		var dir=Z.rotated(U,k*2.4)
		var hi=.38+.13*(k%4)
		var rim=dir*(.47-.033*(k%5))
		if dir.z>.46:hi*=.42
		var top=rim+U*hi
		var fork=rim*.53+U*hi*.61
		var axis=dir.cross(U)
		wand(-U*.056,fork,.03,.019,wet)
		blade(fork*.6,fork+U*.19,top,.121,axis,wet,Color("68ce8c"))
		if fine and k%2:
			var p=fork+dir*.034+U*.037
			pearl(p,.025,Color("b9fff3"),6)
	for s in [-1,1]:
		var stem=Vector3(.38*s,.93+.15*s,-.19)
		var bend=U*.61+X*.19*s-Z*.09
		reed([-U*.06,bend,stem],[.045,.021,.011],[wet,MOSS])
		for i in 3:
			var mouth=stem-U*(i*.111)+X*(.09-.04*i)*s
			wand(bend.lerp(stem,1.-.25*i),mouth,.012,.009,MOSS)
			lathe(mouth,[Vector3(.075,-.122,.073),Vector3(.048,-.091,.047),Vector3(.042,-.027,.044),Vector3(.018,.013,.014)],[lilac,purple,wet],7,Basis(X,-.43))
			pearl(mouth+Vector3(0,-.111,.06),.026,HONEY,7)
	# Mossy collar under the exposed root. The fine taproot now sinks
	# below the surrounding ledge rather than hovering above the rosette.
	var base=seat-U*.262
	peb(base-U*.163,Vector3(.252,.204,.209),Color("277c73"),U*.231,9)
	for i in 8:
		var side=Z.rotated(U,i*.786)
		var q=base+side*.12-U*.066
		blade(q,q+U*.142+side*.075,q+side*.168+U*.116,.078,side.cross(U),wet,Color("65b582"))
	wand(-U*.07,seat-U*.105-Z*.075,.065,.041,wet)

func _snowpear(seat:Vector3):
	var wood=Color("503449")
	var roof=Color("c9ebee")
	var alcove=Vector3(-.214,.89,-.14)
	var fork=Vector3(.033,1.23,-.071)
	reed([-U*.13,U*.23+X*.05,alcove,fork,Vector3(-.09,1.43,-.19)],[.147,.119,.083,.049,.023],[wood,Color("714256"),Color("8b5763")],8)
	reed([fork,seat+U*.248,seat+U*.175],[.038,.021,.01],[wood,STEM])
	for k in 7:
		var dir=Z.rotated(U,2.4*k)
		if k==0:continue
		var main=alcove.lerp(fork,.113*(k%4))
		var arch=main+dir*.358+U*(.139+.044*(k%3))
		var end=arch+dir*.276+U*(.223-.097*(k%3))
		reed([main,arch,end],[.05,.034,.016],[wood,STEM])
		for h in 3:
			var arm=arch.lerp(end,float(h)/3.)
			blade(arm,arm+dir*.116+U*.075,arm+dir*.174+U*.156,.05,dir.cross(U),MOSS,BLUE,false)
			peb(arm+U*.076,Vector3(.138,.056,.112),roof.lerp(WHITE,.26*h),O,8)
		var up=arch+U*.273
		wand(arch,up,.017,.009,wood)
		for i in 3:pearl(up+X*(i-1)*.04+U*.019*(i%2),.034,ROSE,7)
	peb(U*.23+X*.05,Vector3(.121,.107,.121),wood,O,9)
	for i in 4:
		var q=Z.rotated(U,i*1.57)*.137
		peb(q+U*.024,Vector3(.166,.096,.139),roof,O,8)

func _lantern(seat:Vector3):
	var ink=Color("2d3967")
	var stem=Color("236474")
	var sky=Color("81ddee")
	for i in 3:
		var start=-U*.1
		for k in range(1,9):
			var dir=Z.rotated(U,k*.696+i*2.094)
			var p=dir*.132+U*k*.141
			wand(start,p,.039-.003*k,.031-.0016*k,ink.lerp(stem,k*.105))
			if k%3==1 and dir.z<.31:
				blade(p,p+dir*.223+U*.21,p+dir*.508+U*.149,.153,dir.cross(U),ink,sky)
				pearl(p+dir*.51+U*.149,.026,WHITE)
			start=p
		var hang=start+Z.rotated(U,i*2.094+.967)*.29+U*.219
		reed([start,hang+U*.102,hang],[.024,.017,.011],[stem])
		lathe(hang,[Vector3(.031,-.132,.032),Vector3(.085,-.053,.081),Vector3(.064,.019,.055),Vector3(.021,.05,.018)],[HONEY,Color("ff976d"),stem],6)
		wand(hang-U*.119,hang-U*.214,.008,.005,CREAM)
		pearl(hang-U*.219,.018,HONEY,5)
	reed([U*1.06,seat+U*.24,seat+U*.155],[.027,.019,.012],[stem,MOSS])

func _cloudreed(seat:Vector3):
	var root=Color("a85037")
	var tip=Color("ffab4d")
	for i in 12:
		var dir=X.rotated(U,i*2.4)
		var q=dir*.49+U*(.27+.075*(i%4))
		var turn=q*.5+U*.08
		if dir.z>.3:q.y*=.6
		blade(-U*.058,turn+U*.21,q,.117,dir.cross(U),root,tip)
	for i in 5:
		var stem=Vector3(.148*(i-2),1.293-.11*abs(i-2),-.177+.042*i)
		var bend=stem*.52-X*.106
		reed([O,bend,stem],[.047,.024,.014],[STEM,root])
		for k in 6:
			var q=stem-U*k*.041
			var dir=Z.rotated(U,i*3.1+k*2.4)
			blade(q,q+dir*.145+U*.122,q+dir*.159+U*.167,.048,dir.cross(U),tip,WHITE,false)
		pearl(stem+U*.099,.063,CREAM,7)
	wand(U*.579-X*.095,seat,.021,.016,root)

func _kelp(seat:Vector3):
	var base=Color("19565f")
	var tip=Color("42caaa")
	for k in 9:
		var dir=Z.rotated(U,k*2.4)
		var axis=dir.cross(U)
		var q=-U*.113+dir*.126
		var h=.77+.073*(k%5)
		if dir.z>.4:h*=.55
		var top=q+U*h+dir*.349
		for i in 5:
			var f=float(i)/5.
			var start=q.lerp(top,f)+axis*sin(i*1.45)*.114
			var end=q.lerp(top,f+.2)+axis*sin((i+1)*1.45)*.114
			var width=.103-.011*(i%2)
			var tint=base.lerp(tip,f)
			var half=axis*width
			var next=axis*(width if i<4 else .012)
			quad(start-half,start+half,end+next,end-next,tint)
			if fine:wand(start,end,.012,.009,tint.lightened(.21),5)
		if k%3==1:pearl(top+axis*sin(5.*1.45)*.114,.038,HONEY,7)
	var joint=Vector3(-.194,.793,-.171)
	reed([-U*.082,joint,joint+U*.252,seat+U*.208],[.083,.051,.033,.021],[base,tip,JADE])
	for side in [-1,1]:
		for k in 3:
			var q=Vector3((.15+.071*k)*side,.042,.043*k)
			peb(q,Vector3(.067,.135,.063),Color("e88766"),Z*side*.24,7)

func _dates(seat:Vector3):
	var dark=Color("716336")
	var ochre=Color("bd8433")
	# An overlapping diamond bark and splayed dusk-coloured fan.
	for i in 6:
		var q=Vector3(.081*sin(i*.382),.187*i,-.062*i)
		var next=q+Vector3(.021,.198,-.06)
		var tint=STEM.lerp(ochre,i*.156)
		wand(q-U*.084,next,.142,.112,tint,9)
		for k in 7:
			var d=Z.rotated(U,.898*k+.43*i)
			blade(q+d*.119,q+U*.075+d*.141,q+U*.183+d*.171,.063,d.cross(U),tint,ochre,false)
	var crown=Vector3(.087,1.154,-.322)
	wand(crown,seat+U*.225,.039,.021,STEM)
	for i in 11:
		var d=Z.rotated(U,i*2.4)
		var end=crown+d*(.763-.041*(i%4))+U*(.267+.139*(i%5))
		var edge=d.cross(U)
		var hinge=crown.lerp(end,.51)+U*.086
		var green=dark.lerp(MOSS,.113*(i%7))
		wand(crown,hinge,.023,.013,dark)
		for k in range(-2,3):
			var tip=end+edge*k*.095-U*.047*absf(k)
			blade(hinge*.88+crown*.12,hinge.lerp(tip,.61)+U*.068,tip,.068,edge,green,Color("eabd52"),false)
	for i in 5:
		var d=Z.rotated(U,i*1.27)
		blade(O,d*.23+U*.158,d*.391+U*.128,.091,d.cross(U),dark,HONEY)

func _cap(foot:Vector3,h:float,r:float,c:Color,marked:bool):
	var pale=Color("fff1d2")
	wand(foot,foot+U*h,r*.33,r*.201,pale,10)
	var p=foot+U*h
	lathe(p,[Vector3(r*.17,-.17*r,r*.16),Vector3(r*.91,0.,r*.86),Vector3(r,.124*r,r*.94),Vector3(r*.769,.522*r,r*.73),Vector3(r*.34,.708*r,r*.33)],[SAND,pale,c,c.lightened(.14)],13)
	if marked:
		for i in 7:
			var d=Z.rotated(U,TAU*i/7.)
			peb(p+d*r*.558+U*r*.596,Vector3(.104,.058,.13)*r,pale,Vector3(.33,i*TAU/7.,0),6)
		peb(p+U*.713*r,Vector3(.17,.052,.169)*r,pale,O,9)
	if fine:
		for i in 9:
			var d=Z.rotated(U,TAU*i/9.)
			wand(p-U*r*.139,p+d*r*.885,r*.021,r*.013,pale,5)

func _agaric(seat:Vector3):
	var c=Color("734865")
	var cup=seat-U*.225
	reed([-U*.182,X*.04+U*.283,cup],[.241,.181,.136],[c,Color("bd786d")],11)
	peb(cup,Vector3(.241,.087,.226),Color("b67e73"),O,10)
	for i in 7:
		var d=Z.rotated(U,i*2.4+.2)
		var h=.254+.071*(i%5)
		var a=d*.215+U*h
		var b=d*.313+U*(h+.114)
		var top=d*.487+U*(h+.206)
		var hue=Color("7764af") if i%2==0 else Color("db8477")
		reed([U*.209,a,b,top],[.064,.043,.029,.018],[c,Color("b57979")])
		_cap(top-U*.012,.074,.121-.018*(i%3),hue,i%3==0)
		if fine and d.z<0.:
			reed([top,top+U*.153,top+U*.236-d*.057],[.014,.009,.004],[Color("e2ad9e")])
			pearl(top+U*.243-d*.057,.022,HONEY,6)

func _smokeplant(seat:Vector3):
	var bark=Color("532e4c")
	var deep=Color("812842")
	var root=Vector3(-.041,.824,-.136)
	reed([-U*.114,X*.139+U*.284,-X*.151+U*.581,root,U*1.132],[.148,.112,.08,.055,.028],[bark,deep,bark],8)
	wand(root,seat+U*.198,.022,.017,MOSS)
	for k in 10:
		var d=Z.rotated(U,2.4*k)
		var h=U*(.115+.063*(k%4))
		if k>5:h=root-U*.073
		var middle=h+d*.27+U*.295
		var tip=h+d*(.529-.037*(k%4))+U*(.381-.088*(k%3))
		if d.z>.6 and k>5:tip+=U*.205
		var at=h+X*.044
		blade(at,middle,tip,.113,d.cross(U),bark,Color("c34946"))
		wand(tip,tip+U*.052,.018,.003,HONEY,5)
	for i in 4:
		var d=Z.rotated(U,i*1.597)
		var tip=U*1.212+d*.215
		wand(U*1.052,tip,.022,.012,deep)
		bloom(tip,.084,Color("ff732d"),5)

func _lightning(seat:Vector3):
	var deep=Color("285386")
	for i in 3:
		var base=Z.rotated(U,2.094*i)*.162
		var l=[base-U*.112,base*.12+U*.33+X*.129,base*.87+U*.612-X*.12,base+U*.932-Z*.125,seat+U*.166]
		reed(l,[.078,.056,.042,.032,.009],[deep,Color("5367b6"),deep,TEAL])
		for k in 3:
			var a=l[1+k]
			var d=Z.rotated(U,i*2.094+k*.936)
			var elbow=a+d*.243+U*.128
			var tip=elbow+d*.157+U*.249
			wand(a,elbow,.032,.017,TEAL)
			blade(elbow-d*.04,elbow+d*.16+U*.149,tip,.086,d.cross(U),Color("5078d5"),BLUE)
			wand(tip-U*.053,tip+U*.049,.014,.005,WHITE)
			pearl(tip+U*.048,.023,HONEY,6)
	for i in 5:
		var d=Z.rotated(U,TAU*i/5.)
		blade(O,d*.24+U*.092,d*.38+U*.389,.083,d.cross(U),deep,BLUE,false)
