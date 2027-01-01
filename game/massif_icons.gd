extends RefCounted
## Hand-shaped emblems above the first turn of a new valley.
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const IVORY=Color("fff3c9")
const TIDE=Color("20b9ad")
const BRASS=Color("d28e33")
const SUN=Color("ffb52c")
const LAPIS=Color("424081")
const BRIGHT=Color("67f8f3")
const AMETHYST=Color("9170df")

static func sun_compass():
	var m=Batch.new()
	var rim=Color("bc492d")
	# Suspended bird watching the sun. Patterned woven flight feathers.
	m.pole(-Z*0.33,Z*0.36,1.08,0.98,BRASS,14)
	m.pole(Z*0.35,Z*0.49,1.026,0.89,SUN,14)
	m.pole(Z*0.49,Z*0.57,0.69,0.5,IVORY,11)
	for k in 18:
		var a=k*TAU/18
		var b=(k+1)*TAU/18
		var d=Vector3(cos(a),sin(a),0)
		var e=Vector3(cos(b),sin(b),0)
		m.pole(1.31*d,1.31*e,0.063,0.064,IVORY,5,false)
		m.tri(d*1.13,e*1.13,(d+e)*0.889,SUN if k%2 else rim)
	for side in [-1,1]:
		for j in 5:
			var left=X*side*(0.95+0.28*j)+U*(0.31+0.077*j)
			var right=left+X*side*0.42+U*0.16
			var tip=X*side*(1.39+j*0.65)+U*(0.49*j-0.75)
			m.wash(left,right,tip,IVORY,TIDE,TIDE if j%2 else Color("146b73"))
			m.tri(left.lerp(tip,0.76)+Z*0.021,right.lerp(tip,0.76)+Z*0.021,tip+Z*0.021,IVORY)
		var edge=X*side*1.23+U*0.81
		m.pole(edge,edge+X*side*2.96+U*0.93,0.072,0.037,rim,5)
		var tie=-U*1.19+X*side*0.27
		for i in 6:
			var p=tie-U*(0.559*i)+X*0.38*side*sin(i*0.53)
			var q=tie-U*(0.559*(i+1))+X*0.38*side*sin((i+1)*0.53)
			m.quad(p-X*0.141,p+X*0.141,q+X*0.141,q-X*0.141,TIDE if i%2 else IVORY)
	return m

static func geode(w,center:Vector3,target:Vector3,s:float):
	var m=Batch.new()
	var root=center-U*0.18
	var height=maxf(target.y-root.y,2.1)
	for i in 8:
		var a=i*2.39996
		var d=Vector3(sin(a),0,cos(a))
		var q=root+d*s*(0 if i==0 else 0.48+0.19*i)
		var p=q+d*s*i*0.24+U*height*(0.97-0.089*i)
		var r=s*(0.98-i*0.069)
		var c=[BRIGHT,AMETHYST,Color("fb9bde")][i%3]
		m.pole(q,p-U*0.33*s,r,r*0.81,c,6,false,0.35)
		m.pole(p-U*0.33*s,p+U*0.093*s,r*0.818,r*0.79,c.lerp(IVORY,0.66),6,false)
		m.pole(p+U*0.093*s,p+U*r*1.47,r*0.795,0.0,c.lerp(IVORY,0.35),6)
		if i%2==0: w.stations.lantern(p,c)
	for i in 18:
		var a=i*TAU/18
		var q=target+Vector3(cos(a)*2.0,sin(a*3.0)*0.47,sin(a)*1.79)*s
		m.stone(q,Vector3(0.114,0.226,0.12)*s,IVORY if i%3 else BRIGHT,4)
	m.emit(w,w.pm,"CrystalChoir")

static func storm_token(m,k:int):
	var rim=Color("b87a49")
	var core=BRIGHT if k%3 else Color("8be7ff")
	# Drifting lodestones wrapped in copper induction rings.
	m.pole(-U*1.69,Vector3.ZERO,0.029,1.03,LAPIS,6)
	m.pole(Vector3.ZERO,U*1.33,1.035,0.029,core,6)
	m.pole(-U*0.11,U*0.064,1.11,1.11,IVORY,6)
	for i in 13:
		var a=i*TAU/13
		var b=(i+1)*TAU/13
		var v=Vector3(cos(a)*1.56,sin(a)*0.63,sin(a)*1.37)
		var d=Vector3(cos(b)*1.56,sin(b)*0.63,sin(b)*1.37)
		m.pole(v,d,0.104,0.111,rim if i%3 else IVORY,5,false)
		if i%4==1: m.stone(v,Vector3.ONE*0.204,BRIGHT,5)
	for i in 3:
		var p=Vector3((i-1)*0.36,-1.77-0.36*i,0)
		m.pole(p,p+U*0.23,0.12,0,BRIGHT,4)
		m.pole(p,p-U*0.19,0.12,0,IVORY,4)
