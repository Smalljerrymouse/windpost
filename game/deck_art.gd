extends "res://alpine_mesh.gd"
## A small set of reusable surfaces for the shipwright. Coordinates are metres.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const IVORY=Color("fff5dc")
const HULL=Color("ecf2e8")
const BRASS=Color("df9b43")
const RIM=Color("ffcd65")
const INK=Color("153651")
const LAGOON=Color("087e88")
const ROSE=Color("e74f42")
const WOOD=Color("9b5333")
const PLANK=Color("e7ae75")
const JADE=Color("38b6aa")
const GLASS=Color("267394")
const TWILIGHT=Color("386581")
const CITRUS=Color("ffae26")

# Keep architectural accents cheap enough to repeat over the entire deck.
func pole(p:Vector3,q:Vector3,ra:float,rb:float,col:Color,n:int=6,cap:bool=true,low:float=0.86):
	var r=maxf(ra,rb)
	if r<.041: n=mini(4,n)
	elif r<.081: n=mini(5,n)
	super.pole(p,q,ra,rb,col,n,cap,low)

func surface(p:Vector3,w:float,d:float,col:Color,turn:=0.0):
	var r=Vector3(cos(turn),0,-sin(turn))*0.5*w
	var n=Vector3(sin(turn),0,cos(turn))*0.5*d
	quad(p-r-n,p+r-n,p+r+n,p-r+n,col)

func pavement(p:Vector3,q:Vector3,w:float,col:Color):
	var d=(q-p).cross(U).normalized()*w*0.5
	quad(p-d,p+d,q+d,q-d,col)

func hoop(p:Vector3,a:Vector3,b:Vector3,r:float,c:Color,n:=24,start:=0.0,stop:=TAU):
	var prev=p+a*cos(start)+b*sin(start)
	for i in range(1,n+1):
		var t=lerpf(start,stop,float(i)/n)
		var next=p+a*cos(t)+b*sin(t)
		pole(prev,next,r,r,c,6,false)
		prev=next

func orbit(p:Vector3,a:Vector3,b:Vector3,inner:float,c:Color,n:=32,start:=0.0,stop:=TAU):
	var prev=a*cos(start)+b*sin(start)
	for i in range(1,n+1):
		var t=lerpf(start,stop,float(i)/n)
		var next=a*cos(t)+b*sin(t)
		quad(p+prev*inner,p+prev,p+next,p+next*inner,c)
		prev=next

func rosette(p:Vector3,a:Vector3,b:Vector3,cols:Array,points:=8):
	var d=0.275
	for i in points:
		var t=TAU*i/points
		var tip=p+(a*cos(t)+b*sin(t))*(1.0 if i%2==0 else 0.61)
		var left=p+(a*cos(t-PI/points)+b*sin(t-PI/points))*d
		var right=p+(a*cos(t+PI/points)+b*sin(t+PI/points))*d
		tri(p,left,tip,cols[0])
		tri(p,tip,right,cols[1])

func ring_rect(p:Vector3,w:float,d:float,r:float,n:=5) -> PackedVector3Array:
	var out=PackedVector3Array()
	for k in 4:
		var x=1 if k==0 or k==3 else -1
		var z=1 if k<2 else -1
		for j in n+1:
			var t=PI*0.5*(float(k)+float(j)/n)
			out.append(p+Vector3((0.5*w-r)*x+cos(t)*r,0,(0.5*d-r)*z+sin(t)*r))
	return out

func cap(ring:PackedVector3Array,p:Vector3,c:Color):
	for i in ring.size(): tri(p,ring[i-1],ring[i],c)

func join(a:PackedVector3Array,b:PackedVector3Array,c:Color,shade:float=1.0):
	for i in a.size():
		var prev=a[i-1]
		var next=a[i]
		var n=(next-prev).cross(U).normalized()
		var f=0.90+0.105*n.dot(SUN)
		band(prev,next,b[i],b[i-1],c*shade*f,c*f)

func rounded(p:Vector3,w:float,h:float,d:float,r:float,c:Color,n:=4):
	var top=ring_rect(p+U*h*0.5,w,d,r,n)
	var low=ring_rect(p-U*h*0.5,w,d,r,n)
	join(low,top,c,0.82)
	cap(top,p+U*h*0.5,c*1.06)
	cap(low,p-U*h*0.5,c*0.63)

func lifebuoy(p:Vector3,axis:Vector3,r:float):
	var old=p+axis*r
	for i in range(1,25):
		var t=TAU*i/24
		var pt=p+(axis*cos(t)+U*sin(t))*r
		pole(old,pt,0.25*r,0.25*r,IVORY if (i+3)%6<2 else ROSE,7,false)
		old=pt

func rail(a:Vector3,b:Vector3,detail:=true,height:=1.03):
	var n=maxi(1,ceili(a.distance_to(b)/(1.55 if detail else 3.8)))
	for i in n:
		var p=a.lerp(b,float(i)/n)
		pole(p,p+height*U,0.051,0.036,IVORY,5,false)
		if detail:
			pole(p,p+0.122*U,0.086,0.06,BRASS,4,false)
			pole(p+(height-0.095)*U,p+height*U,0.067,0.058,BRASS,4,false)
	for i in ([0.14,0.46,0.75] if detail else [0.48]):
		var t=i*height*U
		pole(a+t,b+t,0.022,0.022,HULL,4,false)
	pole(a+height*U,b+height*U,0.066,0.066,WOOD if detail else IVORY,7,false)

func cord(a:Vector3,b:Vector3,sag:float,count:int,bunting:=true):
	var prev=a
	var line=(b-a).normalized()
	for j in range(1,count+1):
		var q=float(j)/count
		var pt=a.lerp(b,q)-U*sag*(4.0*q*(1.0-q))
		pole(prev,pt,0.018,0.018,INK,4,false)
		if j!=count:
			if bunting:
				var r=minf(0.284,a.distance_to(b)/count*0.34)
				var bottom=pt-0.52*U+Vector3(0.12,0,0.08)
				var c=[ROSE,IVORY,JADE,RIM,IVORY,GLASS][j%6]
				tri(pt-line*r,pt+line*r,bottom,c)
				tri(pt-line*r*0.68-U*0.104+Vector3(0.025,0,0.015),pt+line*r*0.68-U*0.104+Vector3(0.025,0,0.015),bottom*0.58+pt*0.42,c*0.9)
			else:
				var bulb=pt-U*0.145
				pole(pt,bulb,0.034,0.037,BRASS,5,false)
				octa(bulb,Vector3(0.092,0.107,0.092),Color("fff1a1"))
		prev=pt

func octa(p:Vector3,scale:Vector3,c:Color):
	var a=p+X*scale.x
	for i in range(1,5):
		var t=i*PI*0.5
		var b=p+Vector3(cos(t)*scale.x,0,sin(t)*scale.z)
		tri(a,p+U*scale.y,b,c*(1.12-0.07*i))
		tri(a,b,p-U*scale.y,c*(0.98-0.09*i))
		a=b

func frond(p:Vector3,out:Vector3,h:float,drop:float,width:float,c:Color):
	var side=out.cross(U).normalized()
	var prev=p
	var width_prev=Vector3.ZERO
	for j in range(1,6):
		var t=float(j)/5
		var tip=p+out*t+U*(h*4*t*(1-t)-drop*t)
		var lateral=side*sin(PI*t)*width
		var ridge=U*0.067*sin(t*PI)
		band(prev-width_prev,prev,tip+ridge,tip-lateral,c*0.68,c*0.81)
		band(prev,prev+width_prev,tip+lateral,tip+ridge,c*0.93,c*1.11)
		if j>1 and j<5:
			for s in [-1,1]:
				tri(tip+lateral*s,tip-lateral*s*0.18,tip+out*0.13+lateral*s*0.8-U*0.19,c*(0.83+s*0.12))
		prev=tip
		width_prev=lateral

func planted(p:Vector3,seed_num:int,palm:=true):
	pole(p,p+U*0.16,0.51,0.56,INK,10,false)
	pole(p+U*0.13,p+U*0.77,0.48,0.62,IVORY,10)
	pole(p+U*0.67,p+U*0.72,0.649,0.651,LAGOON,10)
	pole(p+U*0.74,p+U*0.83,0.677,0.67,BRASS,10)
	disk(p+U*0.838,0.57,0.57,Color("584334"),12)
	var top=p+U*0.79
	var q=top
	for i in 12:
		var a=TAU*i/12+seed_num
		var dir=Vector3(cos(a),0,sin(a))
		var leaf=top+dir*(0.56+0.12*sin(261*i))+U*(0.29+0.27*cos(47*i))
		var side=dir.cross(U)*0.19
		var centre=top.lerp(leaf,0.61)+U*0.19
		var green=[Color("24684a"),Color("3b9e54"),Color("81c556")][i%3]
		quad(top,centre+side,leaf,centre-side,green)
		if i%2==0:
			var blossom=top+dir*0.41+U*(0.33+0.10*cos(2.8*i))
			octa(blossom,Vector3(0.118,0.213,0.118),[Color("f34652"),Color("ffa33e"),Color("ef6e9a")][i%3])
			octa(blossom+U*0.12,Vector3.ONE*0.073,RIM)
	if palm:
		for j in 6:
			var end=q+U*0.27+Vector3(0.047*sin(seed_num+j*0.65),0,0.028*cos(seed_num))
			pole(q,end,0.155-j*0.009,0.132-j*0.008,Color("966345"),6,false)
			q=end
		for i in 11:
			var a=TAU*i/11+2.1*seed_num
			var dir=Vector3(cos(a),0,sin(a))
			var len=1.04+0.38*cos(41*i)
			var green=[Color("16886b"),Color("44ab60"),Color("94c94e"),Color("229d77")][i%4]
			frond(q,dir*len,0.28+0.31*sin(i*12.7),0.49*cos(5*i),0.21,green)
