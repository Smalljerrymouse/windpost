extends "res://deck_art.gd"
## House details shared by the winter garden and the wheelhouse. Each surface
## is drawn in metres. 'a' and 'b' are the in-plane axes of an ornament.
const NIGHT=Color("102e42")
const DEEP=Color("08465a")
const OXIDE=Color("166675")
const BAY=Color("258f91")
const FOAM=Color("92d8c6")
const MINT=Color("57b7ab")
const LACQUER=Color("73392f")
const WALNUT=Color("542f2f")
const ROSEWOOD=Color("a04f36")
const CHERRY=Color("af3831")
const RUBY=Color("883039")
const CORAL=Color("de543b")
const GOLD=Color("e3a956")
const LEMON=Color("ffce79")
const VELLUM=Color("f8e6bc")
# Opal glass. The opaque enamel shader uses low alpha as a lamp marker.
const LUSTER=Color("fff2b624")
const PEWTER=Color("457183")
const SHADE=Color("274353")
const WEB=Color("34495a")
const MILK=Color("fff3d3")
const PORCELAIN=Color("e9ddc5")

func ellipse(p:Vector3,a:Vector3,b:Vector3,col:Color,n=24):
	var prev=p+a
	for i in range(1,n+1):
		var t=TAU*i/n
		var q=p+a*cos(t)+b*sin(t)
		tri(p,prev,q,col)
		prev=q

func plane(p:Vector3,a:Vector3,b:Vector3,c:Color):
	quad(p-a-b,p+a-b,p+a+b,p-a+b,c)

func diamond(p:Vector3,a:Vector3,b:Vector3,c:Color):
	quad(p-a,p-b,p+a,p+b,c)

func gem(p:Vector3,r:Vector3,u:Vector3,h:Vector3,c:Color):
	tri(p-r,p-u,p+h,c*.68)
	tri(p+r,p-u,p+h,c*.91)
	tri(p+r,p+u,p+h,c*1.12)
	tri(p-r,p+u,p+h,c*.89)

func envelope(p:Vector3,x:Vector3,y:Vector3,f:Vector3,wax=true):
	# Two diagonals and a folded flap, legible down to the hull escutcheon.
	var a=p-x-y
	var b=p+x-y
	var c=p+x+y
	var d=p-x+y
	var k=p+f*.014
	tri(a,b,k,VELLUM)
	tri(a,d,k,Color("e3b670"))
	tri(c,b,k,Color("edcb88"))
	tri(d,c,k,IVORY)
	tri(d+f*.016,c+f*.016,p-y*.39+f*.021,Color("bf813c"))
	tri(d+f*.021,c+f*.021,p-y*.29+f*.026,MILK)
	if wax:ellipse(p-y*.171+f*.032,x*.139,y*.228,CORAL,10)

func crest(p:Vector3,x:Vector3,y:Vector3,dir:Vector3,r:float,seal=true):
	var f=dir*r
	var a=x*r
	var b=y*r
	orbit(p,a,b,.883,GOLD,32)
	ellipse(p+f*.018,a*.891,b*.891,DEEP,32)
	orbit(p+f*.023,a*.817,b*.817,.96,LEMON,32)
	envelope(p+f*.047,a*.545,b*.323,f,seal)
	for s in [-1,1]:diamond(p+f*.052+s*b*.572,a*.061,b*.109,LEMON)

func feather(p:Vector3,a:Vector3,b:Vector3,dir:Vector3,r:float):
	# The sunlit edge is continuous across the three pinions.
	for i in 3:
		var root=p+(.15-.238*i)*b*r
		var stem=a*r*(1.68-.31*i)
		var tip=root+stem+b*r*(.64-.134*i)
		var mid=root+stem*.67+b*r*(.191-.041*i)
		var under=mid-b*r*(.227-.041*i)
		var bottom=root-b*r*.183
		var shade=GOLD if i==1 else VELLUM
		quad(root,mid,under,bottom,shade)
		quad(mid,tip,tip-stem*.214-b*r*(.355-.046*i),under,shade)
		var edge=dir*r*.018
		tri(root+edge,mid+edge,under+edge,LEMON if i==1 else MILK)
		tri(mid+edge,tip+edge,under+edge,GOLD if i!=1 else MILK)

func cornice(p:Vector3,spans:Array):
	for span in spans:
		rounded(p+U*span[0],span[1],span[2],span[3],span[4],span[5],3)

func sweep(a:Vector3,b:Vector3,c:Vector3,d:Vector3,r:float,col:Color,n:=9):
	var v=a
	for i in range(1,n+1):
		var q=a.bezier_interpolate(b,c,d,float(i)/n)
		pole(v,q,r,r,col,4,false)
		v=q

func belt(p:Vector3,d:Vector3,a:Vector3,b:Vector3,col:Color,n:=24):
	# A smooth curved moulding with a rectangular cross-section. Unlike
	# a chain of short cylinders it uses just two faces per segment.
	var prev=a
	for j in range(1,n+1):
		var t=TAU*j/n
		var q=a*cos(t)+b*sin(t)
		band(p+prev,p+q,p+q+d,p+prev+d,col*.84,col)
		prev=q

func ferrule(p:Vector3,profile:Array,n:=12,size:=1.):
	for i in range(1,profile.size()):
		var a=profile[i-1]
		var b=profile[i]
		pole(p+U*(a[0]*size),p+U*(b[0]*size),a[1]*size,b[1]*size,b[2],n,false)

func drop_light(top:Vector3,size:float):
	var t=U*size
	var b=top-t
	pole(top,b+t*.701,.032*size,.033*size,BRASS,4,false)
	ferrule(b,[[.778,.041],[.695,.091,GOLD],[.657,.157,NIGHT],[.589,.257,DEEP],[.542,.259,LEMON],[.117,.164,LUSTER],[.063,.172,GOLD],[-.071,.056,OXIDE],[-.117,.031,BRASS]],8,size)
	for i in 4:
		var d=Vector3(cos(PI*i*.5),0,sin(PI*i*.5))*size
		pole(b+t*.548+d*.259,b+t*.111+d*.167,.017*size,.014*size,GOLD,4,false)
	octa(b-t*.152,Vector3(.063,.108,.063)*size,LEMON)
