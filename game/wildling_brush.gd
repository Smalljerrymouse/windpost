extends "res://courier_mesh.gd"
## A small brush set for local flora and fauna. Units are metres. The
## illustrated front of each mesh faces local +Z. One draw per rigid part.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
const WHITE=Color("fff9e7")
const EYE=Color("15223b")
const TEAL=Color("0e6874")
const HONEY=Color("ffc341")
const ROSE=Color("ef4c40")
const CREAM=Color("ffe5a0")
const MOSS=Color("117e53")
const BLUE=Color("5cdade")
var fine=true

func peb(p:Vector3,r:Vector3,c:Color,turn:=O,n:=9):
	var sides=n if fine else maxi(5,n-3)
	egg(p,r,c,sides,maxi(4,int(sides*.65)),turn,1.)

func pearl(p:Vector3,r:float,c:Color,n:=7):
	peb(p,Vector3.ONE*r,c,O,n)

func wand(a:Vector3,b:Vector3,r:float,end:float,c:Color,n:=6):
	if a.distance_squared_to(b)>.000001:tube(a,b,r,c,n,end)

func reed(points:Array,radii:Array,paint:Array,n:=7):
	for i in range(1,points.size()):
		wand(points[i-1],points[i],radii[i-1],radii[i],paint[mini(i-1,paint.size()-1)],n)

# A curved blade with two changing planes and a tapered rib. edge controls
# the actual fold rather than a flat card drawn through another leaf.
func blade(a:Vector3,h:Vector3,b:Vector3,width:float,edge:Vector3,c:Color,t:Color,rib:=true):
	var sides=6 if fine else 4
	var old_mid=a
	var old_left=a
	var old_right=a
	var axis=edge.normalized()
	var fold=axis.cross(b-a).normalized()
	for i in range(1,sides+1):
		var f=float(i)/sides
		var cur=a.lerp(h,f).lerp(h.lerp(b,f),f)
		var wid=width*pow(maxf(0.,sin(PI*f)),.72)
		var mid=cur+fold*wid*.27
		var left=cur-axis*wid
		var right=cur+axis*wid
		var tint=c.lerp(t,f)
		if i==1:
			tri(a,left,mid,tint)
			tri(a,mid,right,tint.darkened(.14))
		elif i==sides:
			tri(old_left,cur,old_mid,tint)
			tri(old_mid,cur,old_right,tint.darkened(.14))
		else:
			quad(old_left,left,mid,old_mid,tint)
			quad(old_mid,mid,right,old_right,tint.darkened(.14))
		if fine and rib and i<sides:
			wand(old_mid,mid,.0083-.006*f,.007-.006*f,tint.lightened(.23),4)
		old_mid=mid
		old_left=left
		old_right=right

func bloom(p:Vector3,r:float,c:Color,count:=5,turn:=0.):
	for i in count:
		var a=TAU*i/count+turn
		var axis=X.rotated(U,a)
		var tip=p+axis*r
		blade(p-U*r*.16,p+axis*r*.42+U*r*.48,tip,r*.35,axis.cross(U),c,WHITE.lerp(c,.66),false)
	peb(p+U*r*.14,Vector3(.27,.21,.27)*r,HONEY,O,7)

func eye(p:Vector3,r:float,rim:Color=WHITE):
	peb(p,Vector3(1.,1.08,.89)*r,rim,O,10)
	peb(p+Z*.48*r+U*r*.041,Vector3(.825,.92,.69)*r,EYE,O,10)
	pearl(p+Vector3(.29,.39,1.05)*r,r*.252,WHITE,7)
	if fine:pearl(p+Vector3(-.29,-.29,1.05)*r,r*.09,BLUE,5)

func grin(p:Vector3,w:float):
	for side in [-1,1]:
		wand(p-X*side*.0001,p+Vector3(w*side,w*.26,-w*.133),w*.111,w*.052,EYE,5)

func dust(p:Vector3,r:float,tint:Color):
	for i in 3:
		pearl(p+Vector3(.7*i-.7,.34*(i%2),0.)*r,r*(.3 if i==1 else .19),tint,5)
