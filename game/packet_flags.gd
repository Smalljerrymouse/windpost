extends "res://packet_craft.gd"
## One small animated fabric batch. Only cloth enters this material. Every
## pendant's two corners at the line have zero displacement.
const Deck=preload("res://deck.gd")
const CANVAS="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float clock=0.;
varying vec3 ink;
void vertex(){
	float phase=clock*2.31+VERTEX.z*.504+VERTEX.x*1.998;
	float tension=COLOR.a;
	vec3 drift=vec3(.109+.125*sin(phase),.046*cos(phase+.71),.105*sin(phase-1.64));
	VERTEX+=drift*tension;
	ink=COLOR.rgb*(.919+.081*sin(phase-.763)*tension);
}
void fragment(){ALBEDO=ink;}
"""
var trim
func _pin(c:Color,amount:float):
	return Color(c.r,c.g,c.b,amount)

func _piece(a,b,c,colour,h0,h1,h2):
	wash(a,b,c,_pin(colour,h0),_pin(colour,h1),_pin(colour,h2))

func line(a:Vector3,b:Vector3,sag:float,n:int,cloth:bool):
	var last=a
	for i in range(1,n+1):
		var t=float(i)/n
		var end=a.lerp(b,t)-U*sag*4*t*(1.-t)
		trim.pole(last,end,.018,.018,WEB,4,false)
		if cloth and i>1 and i<n:
			var pair=[CORAL,MILK,OXIDE,GOLD,BAY,HULL,CHERRY,NIGHT]
			var color=pair[(i+(2 if a.x>0 else 0))%8]
			var first=last.lerp(end,.163)
			var tail=last.lerp(end,.837)
			var shift=Vector3(.027,-.564+.06*cos(i),.013)
			var tip=(first+tail)*.5+shift
			match i%5:
				0:
					var mid=first.lerp(tail,.5)
					_piece(first,mid,first+shift,color,.0,.0,1.)
					_piece(mid,tail,tail+shift,LEMON,.0,.0,1.)
					_piece(first+shift,mid,tip,color,1.,.0,1.)
					_piece(tail+shift,mid,tip,LEMON,1.,.0,1.)
				1,3:
					var p=first.lerp(tip,.36)
					var q=tail.lerp(tip,.36)
					_piece(first,tail,p,color,0,0,.36)
					_piece(p,tail,q,color,.36,.0,.36)
					_piece(p,q,tip,DEEP if i%2 else MILK,.36,.36,1.)
				_:
					_piece(first,tail,tip,color,0,0,1)
		elif not cloth and i<n:
			var btm=end-U*.144
			trim.pole(end,btm,.031,.033,GOLD,4,false)
			trim.octa(btm,Vector3(.079,.118,.079),LEMON)
		last=end

func _silk(p,x,y):
	var u=x-maxf(0.,x-10./14.)*(1.-absf(2.*y-1.))*.927
	return p+Vector3(u*2.618,-y*1.289-.172*u,.216*sin(u*TAU+.32*y)*u+u*.645)

func _house_colours(p):
	# Enamel-blue swallowtail with a cream envelope woven into its bands.
	for i in 14:
		var x=i/14.
		var q=(i+1)/14.
		for j in 8:
			var y=j/8.
			var z=(j+1)/8.
			var a=_silk(p,x,y)
			var b=_silk(p,q,y)
			var c=_silk(p,q,z)
			var d=_silk(p,x,z)
			var ink=BAY if j not in [0,7] else VELLUM
			if i<2:ink=CHERRY
			if i>=3 and i<10 and j>=2 and j<6:ink=MILK if j==2 else GOLD
			_piece(a,b,c,ink,x,q,q)
			_piece(a,c,d,ink,x,q,x)
	for i in range(3,10):
		var r=i/14.
		var u=(i+1)/14.
		var h=.512-absf(r-.463)*1.04
		var k=.512-absf(u-.463)*1.04
		for s in [-1,1]:
			var f=Z*s*.023
			_piece(_silk(p,r,.25)+f,_silk(p,u,.25)+f,_silk(p,u,k)+f,WALL_COLOR,r,u,u)
			_piece(_silk(p,r,.25)+f,_silk(p,u,k)+f,_silk(p,r,h)+f,WALL_COLOR,r,u,r)
const WALL_COLOR=Color("fff8d2")

func foremast(deck):
	var p=Vector3(0,Deck.RISE,-48.35)
	deck.ferrule(p,[[0.,.226],[.211,.198,NIGHT],[.267,.195,GOLD],[.528,.147,OXIDE],[6.732,.102,IVORY],[6.889,.197,BRASS],[7.672,.123,WALNUT],[9.281,.089,IVORY],[9.424,.214,GOLD],[9.665,.026,LEMON]],10)
	var q=p+U*7.492
	for s in [-1,1]:
		var over=q+X*s*2.49
		deck.pole(q,over,.104,.064,GOLD,7)
		trim.pole(over,q-U*.956,.026,.024,NIGHT,4,false)
		trim.pole(over,q+U*1.717,.019,.019,WEB,4,false)
		trim.octa(over,Vector3(.146,.191,.146),RIM)
		var v=Vector3(s*9.,Deck.RISE,-34.5)
		deck.ferrule(v,[[0.,.179],[.181,.151,NIGHT],[.293,.138,GOLD],[3.623,.073,IVORY],[3.712,.182,OXIDE],[3.923,.11,GOLD],[4.059,.041,LEMON]],8)
		line(over,v+U*3.921,1.062,16,true)
		line(v+U*3.972,Vector3(9.37*s,5.24,-6.0),1.409,23,false)
		# Keep the bottom of the stays up above the clear walking envelope.
		var tie=p+U*3.928+X*s*.138
		trim.pole(over,tie,.022,.022,NIGHT,4,false)
		var foot=p+X*.136*s
		trim.pole(foot+U*.425,foot+U*6.734,.013,.013,BRASS,4,false)
		trim.drop_light(over,1.061)
	var l=q-U*1.936
	deck.ferrule(l,[[0.,.126],[.226,.597,NIGHT],[.32,.611,LEMON],[.44,.481,DEEP],[1.018,.423,VELLUM],[1.149,.616,GOLD],[1.48,.188,OXIDE]],12)
	for j in 6:
		var a=j*TAU/6.
		var d=Vector3(sin(a),0,cos(a))*.466
		trim.pole(l+d+U*.388,l+d*.939+U*1.068,.029,.024,BRASS,4,false)
	_house_colours(p+U*9.297)

