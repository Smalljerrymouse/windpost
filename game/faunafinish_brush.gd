extends "res://wildling_brush.gd"
## Static colour washes for the near-field puppets. Baked once into the shared
## vertex stream, independent of wind and animation. No added passes or textures.
var animal=0
var joint_id=0
const PORCELAIN=Color("fff1cf")
const BOUNCE=Color("473255")
const KEY=Vector3(-.48,.80,.36)
const GLEAM=Vector3(-.37,.53,.76)

func wash():
	if joint_id==5:return
	var mineral=animal in [0,2,6,7,9]
	var gloss=joint_id in [4,6] or mineral
	var soft=not gloss and animal in [1,3,4,8,10]
	for i in verts.size():
		var p=verts[i]
		var n=normals[i]
		# A compressed sole, rather than the bottom of an ellipsoid, meets
		# the bank. Leave the paw/wing pivots in the original rig.
		if joint_id==0 and p.y<.058:
			var floor_y=[.016,0.,.013,.007,0.,.01,.011,.009,.009,.009,.008][animal]
			var overhang=absf(p.x)+.53*maxf(0.,p.z)
			var relief=smoothstep(.13,.37,overhang)*[.012,0.,.004,.004,0.,.003,.009,.008,.008,.007,0.][animal]
			if animal==7:relief+=.007*smoothstep(.12,.25,-p.z)
			if animal==9:relief+=.010*smoothstep(.10,.18,overhang)
			if animal==8:relief+=.005*smoothstep(.09,.18,overhang)
			if animal==7:relief+=.006*smoothstep(.075,.17,absf(p.x))
			if animal==5:relief+=.006*smoothstep(.035,.12,absf(p.z))
			var bed=floor_y+relief
			var heel=clampf(p.y,.0,.058)
			p.y=bed+(.058-bed)*pow(heel/.058,2.)+minf(0.,p.y)*.033
			verts[i]=p
		var c=colors[i]
		var lambert=clampf(.48+.56*n.dot(KEY),0.,1.)
		var sky=clampf(.5+.5*n.y,0.,1.)
		var lum=.61+.30*lambert+.19*sky
		var dark=c*Color(.75,.81,1.)
		var v=c.lerp(dark,.64*(1.-sky))*lum
		# Ground contact, shade under the chin, bounce below a raised arm.
		if joint_id==0:
			if animal not in [1,4]:v*=.69+.31*smoothstep(.0,.122,p.y)
			if animal in [0,2,3,5,6,7,8,9,10]:
				var chin=smoothstep(.01,.15,p.z)*(1.-smoothstep(.05,.206,absf(p.x)))
				v*=1.-.18*chin
		if joint_id in [2,3]:v*=.76+.24*smoothstep(0.,.14,p.length())
		if joint_id==1 and p.z>0. and p.y<-.075:v*=.92
		if soft and fine:
			var nap=.5+.5*sin(p.x*113.+p.z*56.+sin(p.y*68.)*1.6)
			v=v.lerp(PORCELAIN,.079*nap*sky)
		if joint_id==0 and animal in [2,6,7] and fine:
			var scatter=pow(.5+.5*cos(94.*p.x+sin(46.*p.z))*sin(86.*p.y),3.)
			v=v.lerp(Color("faf3c1"),.28*scatter*sky)
		var rim=pow(1.-absf(n.z),3.)*sky
		v=v.lerp(Color("bae2ef"),rim*(.14 if gloss else .089))
		if gloss:
			var glint=maxf(0.,n.dot(GLEAM))
			var glint2=maxf(0.,n.dot(Vector3(.81,.44,-.38)))
			var weight=.49 if joint_id==6 else (.31 if joint_id==4 else .20)
			v=v.lerp(WHITE,weight*(pow(glint,13.)+.76*pow(glint2,18.)))
		# Protect the pale lip and knees against the strong coastal key.
		# Keep the pearl in the eye bright even in the lee of a palm.
		if animal==0 and joint_id in [0,2,3,4]:
			var peak=maxf(v.r,maxf(v.g,v.b))
			if peak>.66:
				v*=(.66+.41*(peak-.66))/peak
		colors[i]=Color(minf(v.r,1.),minf(v.g,1.),minf(v.b,1.),1.)

func peb(p:Vector3,r:Vector3,c:Color,turn:=O,n:=9):
	var sides=maxi(5,n if n>=10 else n-1) if fine else maxi(4,n-4)
	var rows=maxi(3,roundi(sides*.54))
	if r.length_squared()<.0028:
		sides=mini(sides,6 if fine else 5)
		rows=3 if fine else 2
	egg(p,r,c,sides,rows,turn,1.)

func wand(a:Vector3,b:Vector3,r:float,end:float,c:Color,n:=6):
	if (a-b).length_squared()<.00000001:return
	var count=maxi(n if fine else n-2,4)
	var d=(b-a).normalized()
	var e=d.cross(Z if absf(d.z)<.95 else X).normalized()
	var f=e.cross(d)
	var start=verts.size()
	var slope=(r-end)/a.distance_to(b)
	for k in count:
		var t=TAU*k/count
		var radial=e*cos(t)+f*sin(t)
		var norm=(radial+slope*d).normalized()
		vertex(a+r*radial,norm,c.darkened(.12))
		vertex(b+end*radial,norm,c)
		var l=start+2*k
		var h=start+2*((k+1)%count)
		indices.append_array([l,h,h+1,l,h+1,l+1])
	for k in range(1,count-1):
		var l=start+2*k
		indices.append_array([start,l+2,l,start+1,l+1,l+3])

# Continuous tapered tube with elliptical cross sections. The frame follows
# the bend so stripes stay on the outside of the limb.
func sweep(points,radii,inks,across,depth=1.,steps=7):
	var n=steps if fine else maxi(4,steps-3)
	var e=across
	for k in points.size():
		var lead=points[mini(k+1,points.size()-1)]-points[maxi(0,k-1)]
		var d=lead.normalized()
		var f=e.cross(d).normalized()
		e=d.cross(f).normalized()
		var start=verts.size()
		for i in n:
			var t=TAU*i/n
			var p=points[k]+radii[k]*(e*cos(t)+f*sin(t)*depth)
			var norm=(e*cos(t)+f*sin(t)/depth).normalized()
			var tint=inks[mini(k,inks.size()-1)].darkened(.14*maxf(0.,-sin(t)))
			vertex(p,norm,tint)
			if k:
				var a=start+i
				var b=start+(i+1)%n
				indices.append_array([a-n,b-n,b,a-n,b,a])
		if k==0 or k==points.size()-1:
			for i in range(1,n-1):
				var l=start+i
				if k:indices.append_array([start,l,l+1])
				else:indices.append_array([start,l+1,l])

# Folded lobes with two curved faces, an actual rim and a fine pale edge.
func plume(a,h,b,width,edge,paint,tip,thickness=.29,steps=6):
	var n=steps if fine else 4
	var e=edge.normalized()
	var normal=e.cross(b-a).normalized()
	var start=verts.size()
	vertex(a,normal,paint.darkened(.25))
	for k in range(1,n):
		var t=k/float(n)
		var p=a.lerp(h,t).lerp(h.lerp(b,t),t)
		var w=width*pow(sin(PI*t),.69)
		var c=paint.lerp(tip,t)
		var j=verts.size()
		vertex(p-e*w,-e,c.darkened(.18))
		vertex(p+normal*w*thickness,normal,c.lightened(.12))
		vertex(p+e*w,e,c)
		vertex(p-normal*w*thickness,-normal,c.darkened(.06))
		for m in 4:
			var l=j+m
			var r=j+(m+1)%4
			if k==1:indices.append_array([start,l,r])
			else:indices.append_array([l-4,l,r,l-4,r,r-4])
	var end=verts.size()
	vertex(b,normal,tip)
	for m in 4:indices.append_array([end,end-4+(m+1)%4,end-4+m])

func eye(p:Vector3,r:float,rim:Color=WHITE):
	var n=14 if fine else 9
	var iris=[Color("4ddbd0"),HONEY,BLUE,Color("6eaff4"),Color("bd90ff"),BLUE,HONEY,HONEY,Color("e0994d"),Color("ef8242"),BLUE][animal]
	egg(p,Vector3(1.,1.08,.88)*r,rim,n,5 if fine else 4,O,1.)
	var center=p+U*.04*r
	var bands=[[.89,.39],[.825,.76],[.63,1.03],[.54,1.12],[.012,1.20]]
	for k in bands.size():
		var i=verts.size()
		for j in n:
			var t=TAU*j/n
			var q=Vector3(cos(t),sin(t),0.)
			var c=Color("172038")
			if k in [1,2]:c=c.lerp(iris,(.16 if k==1 else .41)*(.84-.8*q.y))
			if k>=3:c=Color("10172d")
			var norm=(q*bands[k][0]+Z*(bands[k][1]-.39)).normalized()
			vertex(center+(Vector3(q.x,q.y*1.1,0)*bands[k][0]+Z*bands[k][1])*r,norm,c)
			if k>0:
				var l=i+j
				var h=i+(j+1)%n
				indices.append_array([l-n,l,h,l-n,h,h-n])
			if k==4 and j>1:indices.append_array([i,i+j,i+j-1])
	pearl(center+Vector3(-.29,.41,1.075)*r,r*.257,WHITE,7)
	if fine:pearl(center+Vector3(.33,-.28,1.08)*r,r*.135,Color("e2fcff"),6)
