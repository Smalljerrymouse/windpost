extends "res://alpine_mesh.gd"
## Low-poly, double-sided colour geometry for individual hazard mechanisms.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK

func egg(p:Vector3,size:Vector3,tint:Color,n:=8,tilt:=0.):
	var axis=Basis(Vector3.FORWARD,tilt)
	var prev=Vector3.ONE
	var above=Vector3.ONE
	var below=Vector3.ONE
	var high=p+axis*(U*size.y)
	var low=p-axis*(U*size.y)
	for i in n+1:
		var angle=TAU*i/n
		var v=Vector3(cos(angle),0.,sin(angle))
		var center=p+axis*(v*size)
		var shoulder=p+axis*((v*.73+U*.675)*size)
		var base=p+axis*((v*.72-U*.68)*size)
		if i>0:
			var c=tint*(.96+.12*v.dot(SUN))
			wash(above,shoulder,high,c,c,c*1.15)
			band(prev,center,shoulder,above,c*.88,c)
			band(below,base,center,prev,c*.66,c*.88)
			tri(below,base,low,c*.59)
		prev=center
		above=shoulder
		below=base

func hoop(p:Vector3,a:Vector3,b:Vector3,outer:float,rim:float,tint:Color,n:=12):
	var prev=p+a*outer
	var inner=p+a*(outer-rim)
	for i in range(1,n+1):
		var t=TAU*i/n
		var d=a*cos(t)+b*sin(t)
		var q=p+d*outer
		var r=p+d*(outer-rim)
		band(prev,q,r,inner,tint,tint*.74)
		prev=q
		inner=r

func leaf(p:Vector3,q:Vector3,breadth:Vector3,fold:Vector3,tint:Color):
	var center=p.lerp(q,.46)
	var a=center+breadth
	var b=center-breadth
	var c=center+fold
	wash(p,a,c,tint*.64,tint*.86,tint)
	wash(p,b,c,tint*.71,tint,tint*1.08)
	wash(q,a,c,tint*1.04,tint*.89,tint)
	wash(q,b,c,tint*1.17,tint,tint*1.13)

func blade(p:Vector3,q:Vector3,w:Vector3,tint:Color):
	var tip=p.lerp(q,.66)
	var b=tip+w
	var c=tip-w
	wash(p,b,q,tint*.78,tint,tint*1.12)
	wash(p,c,q,tint*.64,tint*.86,tint)

func spark(p:Vector3,size:float,tint:Color):
	for v in [X,Z]:
		quad(p-U*size,p+v*size*.29,p+U*size,p-v*size*.29,tint)
		quad(p-v*size*.66,p+U*size*.18,p+v*size*.66,p-U*size*.18,tint)

func spiral(p:Vector3,r0:float,r1:float,height:float,turns:float,start:float,thick:float,tint:Color,n:=16):
	var prev=Vector3.ZERO
	var rim=Vector3.ZERO
	for i in n+1:
		var f=float(i)/n
		var a=start+f*turns*TAU
		var arm=Vector3(cos(a),0.,sin(a))
		var pos=p+arm*lerpf(r0,r1,f)+U*(height*f)
		var out=pos+(U+.37*arm)*thick*(.09+.91*sin(PI*f))
		if i>0: band(prev,pos,out,rim,tint*.78,tint)
		prev=pos
		rim=out

func crystal(p:Vector3,tip:Vector3,r:float,tint:Color,n:=5):
	var d=tip-p
	var side=d.normalized().cross(Vector3.RIGHT if absf(d.normalized().x)<.75 else Vector3.BACK).normalized()
	var front=side.cross(d.normalized())
	var previous=side
	for i in range(1,n+1):
		var axis=side*cos(TAU*i/n)+front*sin(TAU*i/n)
		var a=p+previous*r
		var b=p+axis*r
		var c=b+d*.28
		var e=a+d*.28
		var tone=tint*(1.+.22*(axis+previous).normalized().dot(SUN))
		band(a,b,c,e,tone*.65,tone)
		wash(c,e,tip,tone,tone,tint.lightened(.46))
		tri(a,b,p,tint*.65)
		previous=axis
