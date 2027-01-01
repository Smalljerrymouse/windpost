extends RefCounted
## Screen-space illustrations share the model's plumage and hardware colours.
const P=Color("163d52")
const WHITE=Color("fffdf2")
const ORANGE=Color("f36b36")
const EGG=Color("ffc658")
const TEAL=Color("1c9b97")
const AQUA=Color("77e1c9")

static func icon(u,key:String,x:float,y:float,s:float=1.):
	if u.has_method("jewel") and key in ["shell","float","meal","pouch","gull"]:
		u.jewel(key,x,y,s*70.)
		return
	u.draw_set_transform(Vector2(x,y),0.,Vector2.ONE*s)
	match key:
		"gull":
			for sign_x in [-1,1]:
				u.rect(sign_x*14-10,28,20,10,P,5)
				u.rect(sign_x*14-8,29,16,6,ORANGE,4)
			u.circle(0,4,34,P)
			u.circle(0,4,31,WHITE)
			u.circle(0,12,19,Color("f6e2bd"))
			u.poly([-28,-3,-42,12,-31,20,-16,6],P)
			u.poly([-28,1,-38,11,-31,16,-19,6],WHITE)
			u.poly([22,-6,43,4,32,14,19,9],P)
			u.poly([24,-3,38,5,31,11,18,7],WHITE)
			u.sl(-21,-1,2,13,Color("a55333"),5)
			u.rect(-3,3,26,20,ORANGE,4,2,P)
			u.poly([-2,5,21,5,10,14],WHITE)
			u.circle(0,-11,26,P)
			u.circle(0,-11,23,WHITE)
			for k in [-1,1]:
				u.circle(k*10,-13,3.8,P)
				u.circle(k*10-1,-14,1.,WHITE)
			u.poly([-10,-6,0,-10,10,-6,0,2],ORANGE)
			u.poly([-23,-30,-19,-44,21,-44,25,-30],P)
			u.rect(-19,-41,39,9,TEAL,3)
			u.rect(-24,-33,51,8,P,4)
			u.circle(1,-36,5,EGG)
		"shell":
			u.poly([-32,-27,-4,-24,29,-7,37,10,42,33,18,24,-20,23,-36,8,-39,-10],P)
			u.poly([-29,-23,-4,-20,26,-5,33,11,37,28,19,21,-19,19,-31,5,-35,-10],AQUA)
			u.circle(-9,-7,31,P)
			u.circle(-9,-7,28,TEAL)
			var prev=Vector2(-6,-7)
			for i in range(1,51):
				var a=i*.225
				var pt=Vector2(-9,-7)+Vector2(cos(a),sin(a))*(3.+i*.445)
				u.draw_line(prev,pt,WHITE,3.,true)
				prev=pt
			u.sl(14,13,31,-2,P,10)
			u.sl(14,13,31,-2,EGG,5)
			u.sl(27,19,32,14,P,4)
			u.sl(17,-36,21,-44,P,3)
			u.sl(27,-28,36,-32,P,3)
		"float":
			u.rim(0,0,41,Color("b77742"),3)
			u.rim(0,0,28,P,24)
			u.rim(0,0,28,ORANGE,18)
			for i in range(4):
				var a=TAU*i/4.
				u.draw_arc(Vector2.ZERO,28,a-.26,a+.26,20,WHITE,18,true)
			u.sl(7,31,30,36,P,7)
			u.circle(34,34,9,P)
			u.circle(34,34,6,EGG)
		"meal":
			for k in range(-1,2):
				var cx=k*15
				u.sl(cx-1,-24,cx+4,-34,TEAL,4)
				u.sl(cx+4,-33,cx,-42,TEAL,4)
			u.rect(-32,-10,64,44,P,12)
			u.rect(-28,1,56,29,ORANGE,8)
			u.rect(-36,-18,72,22,P,8)
			u.rect(-32,-14,64,14,EGG,6)
			u.rect(-9,-17,18,49,WHITE,3,2,P)
			u.circle(0,6,11,P)
			u.circle(0,6,8,TEAL)
			u.poly([-5,6,0,1,5,6,0,11],WHITE)
		"pouch":
			u.rim(0,-21,17,P,6)
			u.rect(-37,-25,74,60,P,12)
			u.rect(-33,-22,66,53,ORANGE,10)
			u.rect(-37,-24,74,22,EGG,8,3,P)
			u.rect(-20,-10,40,29,WHITE,5,2,P)
			u.sl(-19,-8,0,5,P,3)
			u.sl(0,5,19,-8,P,3)
			u.circle(0,5,6,TEAL)
	u.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

static func seal(u,key,x,y,s,col):
	u.rim(x,y,s,col,2.)
	u.rim(x,y,s-5,col,1.)
	for j in 12:
		var a=TAU*j/12.
		u.circle(x+cos(a)*(s-2),y+sin(a)*(s-2),1.4,col)
	icon(u,key,x,y,s/60.)
