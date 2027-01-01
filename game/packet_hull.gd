extends "res://packet_craft.gd"
## Intact hull only. Cross sections meet Deck.HULL at the sheer. Cut real
## openings on both sides of the honour gallery, even in the low preset.
const Deck=preload("res://deck.gd")
const WATERLINE=-10.
const MARINE=Color("16394b")
const KEEL=Color("102539")
const ANTIFOUL=Color("a03e32")
const REEF=Color("1d606f")
const SMOKE=Color("33677d")
# z along ship, half-beam on deck, half-beam two decks below, z on water.
const SECTIONS=[
	[-52.,1.72,.82,-49.88],[-47.,6.4,5.332,-45.71],
	[-39.,11.8,10.21,-38.08],[-31.,14.8,13.58,-30.56],
	[-11.6,14.8,13.84,-11.6],[14.,14.8,13.81,13.826],
	[19.,14.1,12.56,18.467],[20.35,12.98625,11.641,19.485],
	[23.,10.8,8.17,21.692]]
const STRAKES=[
	[-12.3,0.,ANTIFOUL],[-10.18,0.,ANTIFOUL],[-9.69,.032,CHERRY],
	[-9.57,.046,LEMON],[-8.82,.102,NIGHT],[-7.12,.259,MARINE],
	[-6.862,.286,OXIDE],[-6.769,.293,GOLD],[-6.597,.389,KEEL],
	[-4.522,.642,MARINE],[-4.428,.678,GOLD],[-4.19,.845,NIGHT],
	[-3.91,.967,HULL],[-3.568,1.,IVORY],[-1.03,1.,IVORY],
	[-.919,1.002,OXIDE],[-.598,1.,HULL],[-.392,1.023,IVORY],
	[-.273,1.04,NIGHT],[-.136,1.031,BRASS],[0.,1.,HULL]]
var ship
func _point(n:int,h:float,f:float,s:float):
	var k=SECTIONS[n]
	var enclose=clampf((h+4.198)/.516,0.,1.)*(1.-smoothstep(-1.,.0,h))
	var w=lerpf(k[2],k[1],f)
	if n in [6,7]:w=lerpf(w,14.802,enclose)
	var z=lerpf(k[3],k[0],f)
	var p=Vector3(s*w,h,z)
	if h< -10.5:p.x*=.818
	return p

func _section(i:int,s):
	var a=STRAKES[i]
	var ring=PackedVector3Array()
	for k in SECTIONS.size():ring.append(_point(k,a[0],a[1],s))
	return ring

func form(deck):
	ship=deck
	for s in [-1,1]:
		var last=_section(0,s)
		for i in range(1,STRAKES.size()):
			var points=_section(i,s)
			var tint=STRAKES[i][2]
			for k in range(1,SECTIONS.size()):
				if i==14 and k in [5,6,7]:continue
				var a=last[k-1]
				var b=last[k]
				var value=tint*(.948+.044*(b-a).normalized().dot(Z))
				band(a,b,points[k],points[k-1],value*.924,value)
			if s==1:
				for k in [0,-1]:
					var one=last[k]
					var two=points[k]
					band(one,one*Vector3(-1,1,1),two*Vector3(-1,1,1),two,tint*.84,tint)
			last=points
		_gallery(s)
		_scuppers(s)
		_bow(s)
		_transom(s)
		for i in 3:
			_boat(Vector3(15.07*s,-5.174,6.671-10.78*i),s)
	# Raised crest on the stern, directly on the aft wall.
	var p=Vector3(0.,.995,23.038)
	crest(p,X,U,Z,.754)
	for s in [-1,1]:
		feather(p+X*.541*s,X*s,U,Z,.813)
		for j in 3:
			pole(p+X*2.234*s-U*.19*j,p+X*(8.865-.586*j)*s-U*.19*j,.064,.052,[GOLD,OXIDE,DEEP][j],5,false)

func _gallery(s):
	# Do not fill the lower hall's windows with a false blue ribbon. Only
	# countersunk jambs and a low anti-spray rail cross the outer opening.
	var ext=X*s
	var length=Deck.GALLERY_MAX-Deck.GALLERY_MIN
	var c=Vector3(14.795*s,-3.568,(Deck.GALLERY_MAX+Deck.GALLERY_MIN)*.5)
	for h in [.089,.299,2.422]:
		box(c+U*h,Vector3(.124,.087,length),GOLD if h>.143 else OXIDE)
	for j in 9:
		var p=c+Z*(j-4)*length/8.
		box(p+U*1.269,Vector3(.201,2.536,.179),IVORY)
		for k in [.19,2.341]:box(p+U*k,Vector3(.258,.105,.231),BRASS)
		var front=p+ext*.111+U*2.221
		if j==8:continue
		var w=length/16.
		# A transom above eye level leaves an uninterrupted sea view.
		plane(front+Z*w+U*.141,Z*(w-.067),U*.166,DEEP)
		for i in range(-2,3):
			diamond(front+ext*.009+Z*(w+i*.528)+U*.141,Z*.148,U*.102,GOLD if i==0 else FOAM)
		var mid=front+Z*w
		for f in [-1,1]:
			var q=mid+Z*f*(w-.089)
			tri(q,q-U*.479,q-Z*f*.61,OXIDE)
			pole(q-U*.479,q-Z*f*.61,.035,.035,GOLD,4,false)

func _scuppers(s):
	# A flying shear line and four rows of windows. Window reveals are
	# indexed by the same cross section as the plating underneath them.
	for run in [[-8.058,.174,.241,2,7,2.462],[-5.628,.518,.328,2,7,2.907],[-2.316,1.,.395,2,4,1.928]]:
		var h=run[0]
		var r=run[2]
		for n in range(run[3],run[4]):
			var a=_point(n,h,run[1],s)
			var b=_point(n+1,h,run[1],s)
			var count=maxi(1,roundi(a.distance_to(b)/run[5]))
			var d=(b-a).normalized()
			var f=U.cross(d)*s
			for i in count:
				var p=a.lerp(b,(i+.5)/count)+f*.076
				if h>-3:
					plane(p,d*.734,U*.754,NIGHT)
					plane(p+f*.022,d*.642,U*.654,SMOKE)
					plane(p+f*.03-U*.17,d*.642,U*.446,Color("204664"))
					plane(p+f*.041+U*.283,d*.682,U*.056,HULL)
					plane(p+f*.048+U*.586,d*.683,U*.018,GOLD)
					plane(p+f*.064-U*.716,d*.807,U*.061,GOLD)
				else:
					if h>-6. and n>2:continue
					ellipse(p,d*r*1.14,U*r*1.14,NIGHT,12)
					ellipse(p+f*.032,d*r,U*r,LEMON,12)
					ellipse(p+f*.052,d*r*.754,U*r*.754,SMOKE,12)
					ellipse(p+f*.061-U*.037,d*r*.633,U*r*.577,KEEL,12)
	for j in range(-4,5):
		if j*s<0 or (j==0 and s<0):continue
		var t=Vector3(j*2.123,-2.316,23.017)
		plane(t,X*.682,U*.784,DEEP)
		plane(t+Z*.026,X*.562,U*.651,SMOKE)
		plane(t+Z*.04-U*.09,X*.563,U*.519,NIGHT)
		plane(t+Z*.062+U*.303,X*.614,U*.044,GOLD)
		if j==0:continue
		plane(Vector3(j*2.21,-3.223,23.035),X*.123,U*.11,GOLD)

func _transom(s):
	var p=Vector3(9.164*s,.74,23.043)
	for j in 2:
		var t=p-X*j*.718*s
		ellipse(t,X*.249,U*.263,NIGHT,10)
		ellipse(t+Z*.051,X*.199,U*.211,BRASS,10)
		ellipse(t+Z*.072,X*.159,U*.172,KEEL,10)
	for j in range(5):
		var q=Vector3((j-2)*2.891,-7.822,22.063)
		if q.x*s<0 or (q.x==0 and s<0):continue
		ellipse(q,X*.326,U*.326,GOLD,12)
		ellipse(q+Z*.02,X*.272,U*.272,KEEL,12)

func _bow(s):
	# The bow crest is carried across the change of angle using local axes.
	var axis=Vector3(.683*s,0.,.731).normalized()
	var f=Vector3(axis.z*s,0.,-absf(axis.x))
	var p=Vector3(4.068*s,.964,-49.491)+f*.071
	crest(p,axis,U,f,.767)
	feather(p+axis*.512,axis,U,f,.85)
	feather(p-axis*.512,-axis,U,f,.85)
	for n in [0,1]:
		var a=_point(n,-1.852,1.,s)
		var b=_point(n+1,-1.852,1.,s)
		var d=(b-a).normalized()
		var front=U.cross(d)*s
		var t=a+front*.076
		var u=b+front*.076
		pole(t,u,.084,.082,GOLD,5,false)
		pole(t-U*.19,u-U*.19,.036,.036,LAGOON,4,false)
		for i in 4:
			if n==0 and i in [2,3]:continue
			var q=t.lerp(u,(i+.5)/4.)-U*.975
			diamond(q,d*.398,U*.297,OXIDE)
			diamond(q+front*.023,d*.198,U*.168,GOLD)
	for n in [1,2]:
		var a=_point(n,0,1.,s)
		var b=_point(n+1,0,1.,s)
		var d=(b-a).normalized()
		var front=U.cross(d)*s
		if n==1:
			var mid=(a+b)*.5+U*.996+front*.064
			for pair in [[2.603,.567,DEEP],[2.51,.466,GOLD],[2.441,.395,NIGHT]]:
				plane(mid+front*(.13-.19*pair[1]),d*pair[0],U*pair[1],pair[2])
			for k in [-1,1]:
				diamond(mid+d*k*2.002+front*.094,d*.25,U*.251,LEMON)
		else:
			for k in 4:
				var mid=a.lerp(b,(k+.5)/4.)+U*.855+front*.041
				ellipse(mid,d*.374,U*.374,DEEP,14)
				ellipse(mid+front*.014,d*.324,U*.324,BRASS,14)
				ellipse(mid+front*.039,d*.272,U*.272,SMOKE,14)
				plane(mid+front*.053+U*.071,d*.271,U*.039,FOAM)
	_aft_accent(s)
	var a=_point(0,-3.102,1.,s)
	var b=_point(1,-3.102,1.,s)
	var head=a.lerp(b,.716)+f*.091
	_anchor(head,f,axis)
	var nose=Vector3(0.,.32,-52.084)
	for i in 3:
		if s==1:pole(nose+U*i*.514,nose+U*(.514*i+.525),.171-.024*i,.157-.024*i,DEEP if i==1 else GOLD,7,false)
		var begin=nose+U*(.514*i+.281)
		pole(begin,begin+X*s*1.726,.055,.053,GOLD,5,false)
	if s==1:
		crest(nose+U*.623-Z*.187,X,U,-Z,.468)
		var beak=Vector3(0.,-.623,-52.055)
		pole(beak,nose+U*.349,.104,.176,GOLD,8)
		pole(beak,Vector3(0.,-3.491,-52.024),.106,.099,GOLD,8,false)
		pole(Vector3(0.,-3.491,-52.024),Vector3(0.,-6.628,-50.721),.099,.068,GOLD,8,false)

func _aft_accent(s):
	for n in [5,6,7]:
		var a=_point(n,0.,1.,s)
		var b=_point(n+1,0.,1.,s)
		var d=(b-a).normalized()
		var f=U.cross(d)*s
		pole(a+U*1.878+f*.031,b+U*1.878+f*.031,.043,.042,BRASS,5,false)
		pole(a+U*.413+f*.031,b+U*.413+f*.031,.062,.056,OXIDE,5,false)
		var count=[3,1,2][n-5]
		for k in count:
			var p=a.lerp(b,(k+.5)/count)+U*1.149+f*.039
			ellipse(p,d*.389,U*.389,NIGHT,12)
			ellipse(p+f*.021,d*.314,U*.314,LEMON,12)
			ellipse(p+f*.039,d*.263,U*.263,SMOKE,12)
	if s<0:return
	for n in [7]:
		for side in [-1,1]:
			var a=_point(n,-2.293,1.,side)
			var b=_point(n+1,-2.293,1.,side)
			var d=(b-a).normalized()
			var f=U.cross(d)*side
			for k in 3:
				var p=a.lerp(b,(k+.5)/3.)+f*.033
				plane(p,d*.481,U*.712,INK)
				plane(p+f*.027,d*.391,U*.611,SMOKE)
				plane(p+f*.052+U*.315,d*.433,U*.038,GOLD)

static func paint_name(root):
	var font=load("res://RidgeSans.otf")
	for s in [-1,1]:
		var f=Vector3(8.*s,0.,-5.4).normalized()
		var text=preload("res://ship_lettering.gd").new()
		text.name="LetteringPort" if s<0 else "LetteringStarboard"
		text.caption="晴 海 号"
		text.font=font
		text.pixel_size=.00391
		text.font_size=169
		text.outline_size=0
		text.modulate=Color("ffdfa1")
		text.shaded=false
		text.double_sided=false
		text.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		text.basis=Basis(U.cross(f),U,f)
		text.position=Vector3(s*9.1,.995,-43.)+f*.206
		root.add_child(text)

func _anchor(top,f,x):
	# Open hawsepipe with a stock, a bow shackle and cast flukes.
	ellipse(top,x*.386,U*.424,MARINE,16)
	ellipse(top+f*.025,x*.35,U*.374,LEMON,16)
	ellipse(top+f*.039,x*.285,U*.31,KEEL,16)
	var a=top+f*.227+U*.039
	hoop(a,x*.228,U*.211,.068,SHADE,10)
	var center=a-U*.342
	pole(center+U*.166,center-U*1.24,.093,.155,NIGHT,8)
	pole(center-x*.66,center+x*.66,.111,.107,SHADE,6)
	for s in [-1,1]:
		var toe=center+x*.874*s-U*.571
		var q=center-U*1.179
		sweep(q,q+x*.68*s,toe-U*.204,toe,.114,NIGHT,6)
		tri(toe-x*.342*s,toe+x*.129*s,toe+x*.161*s+U*.466,WEB)
		tri(toe-x*.342*s,toe+x*.129*s,toe+f*.176-U*.273,PEWTER)
		pole(center+x*.609*s,center+x*.714*s,.132,.104,GOLD,7)
		pole(q-U*.162,q+U*.073,.087,.127,NIGHT,6)

func _boat(p,s):
	# Lifeboats rest on two curved arms under the gallery windows.
	var out=X*s
	var low=ring_rect(p-U*.72,1.08,4.661,.522,3)
	var mid=ring_rect(p-U*.253,1.755,6.46,.869,3)
	var top=ring_rect(p+U*.069,1.801,6.617,.899,3)
	var rim=ring_rect(p+U*.207,1.829,6.714,.912,3)
	join(low,mid,CORAL,.721)
	cap(low,p-U*.74,NIGHT)
	join(mid,top,Color("ee8b28"),.88)
	join(top,rim,IVORY)
	var cover=ring_rect(p+U*.399,1.583,6.015,.78,3)
	join(rim,cover,OXIDE)
	cap(cover,p+U*.578,Color("c7dccd"))
	for i in [-1,1]:
		var q=p+Z*1.938*i
		var a=q+U*1.377-out*.563
		var b=q+out*1.115-U*.438
		sweep(a,a+out*1.914,b+U*2.175,b,.087,IVORY,7)
		pole(b,q-out*.813-U*.764,.067,.087,DEEP,6,false)
		pole(q+U*1.432+out*.701,q+U*.438+out*.641,.031,.031,NIGHT,5,false)
		pole(q+U*.197+out*.917,q-U*.533+out*.709,.088,.093,NIGHT,5,false)
		pole(q+out*.89+U*.166,q+out*.784+U*.411,.071,.074,GOLD,5,false)
	for k in 5:
		var q=p+out*.904+Z*((k-2)*.659)-U*.102
		ellipse(q,Z*.113,U*.109,NIGHT,8)
		ellipse(q+out*.012,Z*.073,U*.067,SMOKE,8)

