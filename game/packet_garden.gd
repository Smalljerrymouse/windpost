extends "res://deck_fittings.gd"
## Soft fittings of the Qinghai. All are added to the original furniture
## batches, using vertex colours and the common deck finish.
const NIGHT=Color("10374b")
const JET=Color("174d58")
const BAY=Color("19838a")
const AQUA=Color("7fd0bd")
const RUSSET=Color("883e35")
const CORAL=Color("dd523d")
const EMBER=Color("f28046")
const CLASSIC=Color("246887")
const GOLD=Color("e2a653")
const LEMON=Color("ffd27a")
const LINEN=Color("fff0cc")
const RATTAN=Color("a85d37")
const SALT=Color("fbf3dc")
const BREEZE=Vector3(.8,0,.6)
const STRIPES=[CORAL,BAY,CLASSIC,Color("c54c43")]
const LEAVES=[Color("328557"),Color("59a65b"),Color("2d966a"),Color("80ad4c")]
const PALMS=[Color("227c5a"),Color("329e66"),Color("42924b"),Color("93bd55")]

func _dir(a:float)->Vector3:
	return Vector3(cos(a),0,sin(a))

# The stem follows one prevailing breeze. Tips fold about the midrib and
# separate into leaflets rather than forming a solid faceted crown.
func _palm(root:Vector3,id:int):
	var prev=root
	var phase=id*2.402
	var height=1.57+.059*sin(id*.74)
	for i in 5:
		var t=(i+1)*.2
		var center=root+U*height*t+BREEZE*(.138*t*t)+_dir(phase)*(.053*sin(PI*t))
		var c=RATTAN.lerp(MOCHA,t*.63)
		var a=_dir(phase)
		for j in range(1,7):
			var b=_dir(phase+j*TAU/6)
			var warm=c*(.93+.12*a.dot(SUN))
			var low=.151-i*.013
			var high=low-.013
			band(prev+a*low,prev+b*low,center+b*high,center+a*high,warm*.68,warm*1.12)
			a=b
		prev=center
	disk(prev,.086,.086,JET,6,phase)
	for i in 9:
		var dir=_dir(phase+.086*sin(13.*i)+i*2.4)
		var side=dir.cross(U)
		var tall=i>=6
		var span=(.611 if tall else .816)+.074*cos(phase+2.1*i)+.022*dir.dot(BREEZE)
		# Keep the low tips and lateral leaflets within the planter buffer.
		var lean=(dir*span+BREEZE*.167).limit_length(.849)-BREEZE*.138
		var arch=.429 if tall else .391
		var fall=(-.234 if tall else .243)+.137*sin(phase+3.76*i)
		var c=PALMS[(i+id)%4]*(1.05 if tall else .96)
		var tip=prev+lean-U*fall
		var a=prev+lean*.226+U*(arch*.767-.226*fall)
		var b=prev+lean*.489+U*(arch-.489*fall)
		var d=prev+lean*.75+U*(arch*.723-.75*fall)
		for s in [-1.,1.]:
			var wide=side*(s*.184)
			var first=a+wide*.61-U*.071
			var second=b+wide-U*.063
			var third=d+wide*.83-U*.092
			var tone=c*(1. if s>0 else .844)
			var shade=tone*.63
			wash(prev,a,first,shade,tone,tone*.81)
			band(a,b,second,first,tone,tone*.88)
			band(b,d,third,second,tone,tone*.71)
			wash(d,tip,third,tone*.86,tone*.81,tone*.63)
			# The triangular openings break up the silhouette from below.
			tri(first,second,second+lean*.092+wide*.12-U*.161,tone*.814)
			tri(second,third,third+lean*.079-U*.198,tone*.938)

func _flower(p:Vector3,d:Vector3,height:float,r:float,tint:Color):
	var bloom=p+d*.067+U*height
	var axis=(U*.84+d*.537).normalized()
	var side=d.cross(U)
	var up=axis.cross(side)
	var last=side
	quad(p-side*.019,p+side*.019,bloom+side*.013,bloom-side*.013,Color("4d913b"))
	quad(p-d*.016,p+d*.016,bloom+d*.012,bloom-d*.012,Color("37854e"))
	for k in range(1,6):
		var a=k*TAU/5.
		var next=side*cos(a)+up*sin(a)
		var left=bloom+last*r*.792+axis*r*.286
		var right=bloom+next*r*.792+axis*r*.286
		var edge=bloom+(last+next)*r*.617+axis*r*.517
		wash(bloom,left,edge,tint*.724,tint*.927,tint.lightened(.266))
		wash(bloom,edge,right,tint*.815,tint.lightened(.204),tint)
		tri(bloom+axis*r*.478,bloom+last*r*.279+axis*r*.098,bloom+next*r*.279+axis*r*.098,LEMON)
		last=next

func _plumes(p:Vector3,d:Vector3,h:float):
	var side=d.cross(U)
	var q=p+U*h+d*.055
	pole(p,q-U*.03,.022,.016,LEAVES[1],4,false)
	var tip=q+d*.197+U*.052
	for s in [-1.,1.]:
		var wing=q+side*s*.057-U*.028+d*.072
		tri(q,wing,tip,RUSSET)
		tri(wing,q-U*.087,tip,CORAL)
		tri(wing,q,q-U*.087,RUSSET)
	for i in 4:
		var a=.041*i+.004
		var axis=(d*(i*.376-.395)+U+side*.173*cos(i*3.41)).normalized()
		var root=q+d*a+U*(a*.385-.019)
		var bud=root+axis*(.229-.029*i)
		wash(root,bud,root+U*.091-d*.036,CORAL,LEMON,EMBER)
		wash(root,bud,root+U*.057+side*.044,ROSE,LEMON,EMBER)

func planted(p:Vector3,seed_num:int,palm:=true):
	var glaze=JET if seed_num%3==1 else SALT
	# A flared stoneware pot with a cast foot, a painted shoulder and a lip.
	# Same sector counts on each ring keep the sides joined without endcaps.
	pole(p,p+U*.121,.469,.481,NIGHT,10,false)
	pole(p+U*.121,p+U*.586,.481,.56,glaze,10,false,.722)
	pole(p+U*.586,p+U*.665,.56,.574,BAY if glaze==SALT else AQUA,10,false)
	pole(p+U*.665,p+U*.739,.574,.608,GOLD,10,false)
	disk(p+U*.739,.608,.608,LEMON,10,PI*.5)
	var soil=p+U*.745
	var rim=soil+Z*.541
	for i in range(1,11):
		var next=soil+_dir(i*TAU/10.+PI*.5)*.541
		wash(soil,rim,next,Color("1c201b"),Color("594437"),Color("594437"))
		rim=next
	var crown=p+U*.738
	var angle=2.418*seed_num
	var plumes=not palm or seed_num%3==1
	# A low layer of satin green leaves. All roots enter the soil.
	for i in 13:
		var tall=i>=8
		var d=_dir(angle+.41+(i*TAU/5. if tall else i*PI*.25)+.059*cos(angle+2.62*i))
		var root=crown+d*(.087 if tall else .167+.051*cos(angle+i*7.6))
		var span=.331 if tall else .572
		var rise=(.715 if plumes else .461) if tall else .092
		var tip=crown+d*(span+.032*cos(angle+i*7.6))+U*(rise+(.144 if tall else .052)*sin(i*2.62+angle))
		var mid=root.lerp(tip,.57)+U*(.204 if tall else .157)
		var side=d.cross(U)*(.151+.031*cos(angle+i*.4))
		var c=LEAVES[(i+seed_num)%4]
		for s in [-1.,1.]:
			var edge=mid+side*s-U*.043
			var tint=c*(.821 if s>0 else 1.)
			wash(root,edge,mid,tint*.447,tint*.876,tint)
			wash(mid,edge,tip,tint,tint*.851,tint*1.212)
	for k in (4 if palm else 6):
		var d=_dir(angle+k*2.399)
		var root=crown+d*(.294+.039*cos(k*3.56))
		var bird=plumes and k%2==0
		var h=.452+.176*sin(angle+k*1.762) if bird else .418+.081*cos(angle+1.42*k)
		if bird:
			_plumes(root,d,h)
		else:
			root+=d*.026
			_flower(root,d,h,.139+.024*cos(1.73*k),[CORAL,Color("ef627c"),EMBER,LINEN][(k+seed_num)%4])
		var stem=root+U*h*.34+d*(.019 if bird else .023)
		var side=d.cross(U)*(.12 if k%2 else -.12)
		var tip=stem+d*.155+side+U*.106
		var mid=stem+d*.091+U*.126+side*.53
		wash(stem,mid+side*.582,tip,LEAVES[0],LEAVES[3],LEAVES[1])
		wash(stem,mid-side*.582,tip,JET,LEAVES[1],LEAVES[3])
	if palm:_palm(crown,seed_num)


# Slightly bowed striped panels, scalloped valance and a narrow edge
# of contrasting braid. Each panel is sewn to its neighbour at the rib.
func parasol(p:Vector3,index:int):
	var cloth=STRIPES[index%4]
	# The lowered collar sits over the pole. Stretchers clear 2.82 m by
	# the time they reach the walkable part of the deck (r >= 0.52 m).
	var hub=p+U*2.751
	var peak=p+U*3.11
	pole(p,p+U*.127,.23,.225,NIGHT,8)
	pole(p+U*.121,p+U*.244,.185,.073,GOLD,7)
	pole(p+U*.231,peak,.058,.041,RATTAN,8,false)
	pole(hub-U*.163,hub,.087,.068,GOLD,6)
	pole(hub-U*.128,hub-U*.042,.093,.093,NIGHT,6,false)
	var phase=index*.412
	for i in 12:
		var a=phase+i*PI/6
		var rib=_dir(a)
		var neighbor=_dir(a+PI/6)
		var mid=_dir(a+PI/12)
		var elbow=peak+rib*.917-U*.038
		var next_elbow=peak+neighbor*.917-U*.038
		var tip=peak+rib*1.816-U*.184
		var next_tip=peak+neighbor*1.816-U*.184
		var billow=peak+mid*.916-U*.009
		var arc=peak+rib*1.486-U*.106
		var next_arc=peak+neighbor*1.486-U*.106
		var crown=peak+mid*1.476-U*.075
		var hem=(tip+next_tip)*.5+mid*.033
		var tint=cloth if i%2==0 else LINEN
		var piping=LINEN if i%2==0 else cloth
		wash(peak,elbow,billow,tint,tint*.861,tint*1.053)
		wash(peak,billow,next_elbow,tint,tint*1.053,tint*.932)
		band(elbow,billow,crown,arc,tint*.988,tint*.943)
		band(billow,next_elbow,next_arc,crown,tint,tint*.96)
		band(arc,crown,hem,tip,tint*.943,tint*.779)
		band(crown,next_arc,next_tip,hem,tint*.96,tint*.873)
		var edge=tip
		var old=tip-U*.041
		for k in range(1,5):
			var t=k*.25
			var here=tip.lerp(next_tip,t)+mid*(.033*(1.-absf(2.*t-1.)))
			var low=here-U*(.041+.058*sin(PI*t))
			band(edge,here,low+U*.016,old+U*.016,tint*.774,tint)
			band(old+U*.016,low+U*.016,low,old,piping*.922,piping)
			old=low
			edge=here
		# The brass stretchers lock onto the wooden ribs below the canvas.
		var seat=elbow-U*.024
		pole(seat,tip-U*.032,.022,.016,MOCHA,3,false)
		pole(seat,peak-U*.032,.022,.024,MOCHA,3,false)
		if i%2==0:
			pole(hub-U*.031,seat,.031,.025,GOLD,4,false)
			pole(tip-U*.024,tip-U*.092,.017,.031,GOLD,4)
	pole(peak-U*.016,peak+U*.011,.198,.119,NIGHT,8)
	pole(peak+U*.009,peak+U*.048,.114,.039,GOLD,6)

func _towel(p:Vector3,d:Vector3,tint:Color,s:float):
	# A folded towel over the foot of one sprung canvas bed in each pair.
	var middle=p-d*.618
	var top=middle+U*.344
	var a=top-s*Z*.225
	var b=top+s*Z*.354+U*.062
	var bend=top+s*Z*.414+U*.026
	var c=top+s*Z*.409-U*.114
	var prev=a-U*.017
	var across=d-U*.0475
	for point in [a,top+s*Z*.253,b,bend,c]:
		var edge=-.21
		for spec in [[-.171,LINEN],[-.156,tint],[-.125,LINEN],[-.081,tint],[.081,LINEN],[.125,tint],[.156,LINEN],[.171,tint],[.21,LINEN]]:
			var u=across*edge
			var v=across*spec[0]
			band(prev+u,prev+v,point+v,point+u,spec[1],spec[1]*.92)
			edge=spec[0]
		prev=point
	for i in 6:
		var n=c+across*((i-2.5)*.068)
		band(n-d*.024,n+d*.024,n+U*(-.031-.01*cos(i))+d*.017,n-U*.038-d*.019,LINEN,PEARL)

func lounger(p:Vector3,index:int):
	var d=X*signf(p.x)
	var c=STRIPES[(index/2)%4]
	var start=p-d*.999+U*.346
	var base=p+d*.391+U*.346
	var end=p+d*.986+U*.813
	for s in [-1.,1.]:
		var a=Z*s*.358
		pole(base+a,start+a,.049,.047,MOCHA,5)
		pole(base+a,end+a,.048,.051,MOCHA,5)
		for t in [-1.,1.]:
			var shoe=p+a+X*.704*t
			var joint=shoe+U*.342-X*.24*t
			pole(shoe+U*.033,joint,.048,.048,RATTAN,5,false)
			pole(shoe,shoe+U*.059,.054,.055,GOLD,5)
			var rivet=p+a+X*.464*t+U*.346
			pole(rivet,rivet+Z*.049*s,.032,.032,GOLD,6)
	# Sling bows in the middle. Welt ends share the frame so there are
	# no separate hovering planks between the seat and the raised back.
	for seg in [[start,base],[base,end]]:
		var head=seg[0]
		var foot=seg[1]
		var mid=head.lerp(foot,.5)-U*.033
		for j in 7:
			var low=Z*((j-3.5)*.1)
			var high=low+Z*.1
			var cloth=c if j%2 else CANVAS
			band(head+low,head+high,mid+high,mid+low,cloth,cloth*.918)
			band(mid+low,mid+high,foot+high,foot+low,cloth*.918,cloth)
		pole(head-Z*.338,head+Z*.338,.029,.03,WOOD,4,false)
	pole(end-Z*.372,end+Z*.372,.046,.046,MOCHA,6)
	var pillow=end-d*.159-U*.042
	pole(pillow-Z*.196,pillow+Z*.196,.087,.087,LINEN,8,false)
	for s in [-1.,1.]:
		pole(pillow+Z*.196*s,pillow+Z*.238*s,.087,.087,c,8,false)
		pole(pillow+Z*.238*s,pillow+Z*.315*s,.087,.079,PEARL,8)
		pole(pillow+Z*.314*s,pillow+Z*.321*s,.027,.027,GOLD,7)
	if index%2==0:_towel(p,d,c,-1.)


# The cushion has a pinched corded seam, with an inset front for the
# embroidered winged letters and compass roses.
func _cushion(p:Vector3,front:Vector3,s:float,ink:Color):
	var normal=(front+U*.25).normalized()
	var across=Z.rotated(normal,.116*s)
	var up=(U-front*.25).normalized().rotated(normal,.116*s)
	var a=p+across*.229
	var q=p+normal*.102
	for pt in [Vector2(.212,.151),Vector2(.158,.206),Vector2(0,.221),
			Vector2(-.158,.206),Vector2(-.212,.151),Vector2(-.229,0.),
			Vector2(-.212,-.151),Vector2(-.158,-.206),Vector2(0,-.221),
			Vector2(.158,-.206),Vector2(.212,-.151),Vector2(.229,0.)]:
		var b=p+across*pt.x+up*pt.y
		var c=q+(b-p)*.775
		var e=q+(a-p)*.775
		tri(a,b,p-normal*.16,ink*.74)
		band(a,b,b+normal*.017,a+normal*.017,GOLD,LEMON)
		band(a+normal*.017,b+normal*.017,c,e,ink*.79,ink*1.06)
		wash(c,e,q,ink,ink,ink*1.111)
		a=b
	if s>0:
		rosette(q+normal*.002,across*.127,up*.137,[GOLD,LINEN],8)
		rosette(q+normal*.004,across*.053,up*.055,[NIGHT,JET],4)
		return
	var m=q+normal*.002
	var x=across*.078
	var y=up*.052
	quad(m-x-y,m+x-y,m+x+y,m-x+y,LINEN)
	tri(m-x+y+normal*.002,m+x+y+normal*.002,m-y*.36+normal*.002,GOLD)
	rosette(m+normal*.004,across*.02,up*.02,[ROSE,CORAL],6)
	for hand in [-1.,1.]:
		var edge=m+x*hand
		var wing=across*hand
		tri(edge+y*.81,edge+wing*.071+y*1.31,edge,LINEN)
		tri(edge,edge+wing*.053+y*.241,edge-y*.786,LEMON)

func sofa(p:Vector3):
	var front=-X*signf(p.x)
	var blue=JET if p.z>0 else CLASSIC
	var trim=BAY if p.z>0 else Color("3488a2")
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var shoe=p+X*s*.341+Z*t*1.064
			pole(shoe,shoe+U*.164,.064,.089,GOLD,6,false)
	var foot=ring_rect(p+U*.135,.918,2.49,.176,2)
	var rail=ring_rect(p+U*.295,1.026,2.614,.224,2)
	var lip=ring_rect(p+U*.353,1.026,2.614,.224,2)
	var seat=ring_rect(p+U*.454,.986,2.568,.176,2)
	cap(foot,p+U*.135,NIGHT)
	join(foot,rail,NIGHT,.72)
	join(rail,lip,GOLD)
	join(lip,seat,blue,.721)
	cap(seat,p+U*.454,blue)
	# Curved inclined back. Bleached piping catches the sun along the top.
	var rear=p-front*.329
	var low=ring_rect(rear+U*.447,.374,2.481,.166,2)
	var high=ring_rect(rear+U*1.122-front*.041,.281,2.441,.126,2)
	var welt=ring_rect(rear+U*1.154-front*.041,.281,2.441,.126,2)
	var top=ring_rect(rear+U*1.199-front*.048,.208,2.362,.093,2)
	join(low,high,trim,.74)
	join(high,welt,LINEN)
	join(welt,top,trim,1.06)
	cap(top,rear+U*1.199-front*.048,trim*1.122)
	for s in [-1.,1.]:
		var pad=p+front*.162+Z*s*.532
		var bottom=ring_rect(pad+U*.452,.706,1.054,.127,2)
		var side=ring_rect(pad+U*.556,.706,1.054,.127,2)
		var layer=ring_rect(pad+U*.58,.706,1.054,.127,2)
		var face=ring_rect(pad+U*.622,.633,.982,.106,2)
		join(bottom,side,LINEN,.792)
		join(side,layer,GOLD)
		join(layer,face,LINEN)
		cap(face,pad+U*.643,IVORY)
		var arm=p+Z*(1.174*s)
		var a=ring_rect(arm+U*.412,.961,.249,.108,1)
		var b=ring_rect(arm+U*.84,1.004,.266,.118,1)
		var c=ring_rect(arm+U*.895,1.004,.266,.118,1)
		var e=ring_rect(arm+U*.943,.938,.206,.095,1)
		cap(a,arm+U*.412,NIGHT)
		join(a,b,trim,.695)
		join(b,c,blue)
		join(c,e,LINEN)
		cap(e,arm+U*.955,IVORY)
		_cushion(p+U*.822+Z*s*.756-front*.044,front,s,blue if s<0 else CORAL)

