extends "res://packet_craft.gd"
## Wet porcelain tiles, mitred bends and treads. No change to the pool
## profile, access positions, practice surfaces or promenade floor height.
const DUSK=Color("1a5261")
const STONE=Color("f2e5ce")
const PALE=Color("cae7d9")

func coping(p:Vector3,lip,rim,edge):
	var heel=ring_rect(p-U*.012,8.411,12.211,1.506)
	join(heel,lip,ROSEWOOD)
	join(edge,rim,OXIDE)
	# Bronze fillet, glazed keys, and a small shell fan at each corner.
	var previous=lip
	for measure in [[.256,.039,LEMON],[.212,.041,DEEP],[.083,.044,STONE],[.052,.047,DEEP],[0.,.04,PALE]]:
		var width=measure[0]
		var loop=ring_rect(p+U*measure[1],7.8+2*width,11.6+2*width,1.2+width)
		if width!=.083:join(previous,loop,measure[2])
		else:
			var index=0
			for i in loop.size():
				var n=maxi(1,roundi(loop[i-1].distance_to(loop[i])/.186))
				for j in n:
					var a=float(j)/n
					var b=float(j+1)/n
					var color=[OXIDE,FOAM,INK,FOAM,GOLD,VELLUM][index%6]
					var s=previous[i-1].lerp(previous[i],a)
					var t=loop[i-1].lerp(loop[i],a)
					var u=loop[i-1].lerp(loop[i],b)
					var v=previous[i-1].lerp(previous[i],b)
					tri(s,t,u,color)
					tri(s,u,v,STONE if index%3 else MINT)
					index+=1
		previous=loop
	# The shallow end has a continuous slope and no collision for a
	# vertical ladder. Recess both gilded grips into its non-slip sill.
	for s in [-1,1]:
		var along=Z*s
		var anchor=p+Vector3(2.15*s,.051,5.935*s)
		rounded(anchor,1.21,.044,.297,.081,DEEP,3)
		for j in [-1,1]:
			var u=anchor+X*.459*j
			surface(u+U*.024,.162,.181,BRASS)
			diamond(u+U*.027,X*.061,along*.081,MILK)
			var grip=anchor+X*.316*j
			pole(grip-U*.015,grip+U*.062,.056,.034,GOLD,8)
		pole(anchor-X*.316+U*.061,anchor+X*.316+U*.061,.033,.033,LEMON,7)
		var walk=anchor+along*.285-U*.038
		rounded(walk,1.254,.038,.271,.067,OXIDE,2)
		for j in range(-6,7):
			var center=walk+X*j*.087+U*.021
			surface(center,.042,.181,IVORY if abs(j)<6 else GOLD)
		# Two small brass dogs secure the low overboard step to the rim.
		for j in [-1,1]:
			var left=anchor-along*.15+X*.424*j
			pole(left,left-U*.122,.047,.037,GOLD,8)
		var below=anchor-along*.21-U*.111
		box(below,Vector3(.914,.033,.149),BAY)
		surface(below+U*.018,.849,.038,IVORY)

func tube(p,a,b,r,c,n,slices,cord):
	var radius=r*.252
	var plane_axis=a.cross(b)
	for i in n:
		var u=TAU*i/n
		var v=TAU*(i+1)/n
		var d=a*cos(u)+b*sin(u)
		var e=a*cos(v)+b*sin(v)
		var section=i%(n/4)
		var color=MILK if section<2 else c
		var prev=p+d*(r+radius)
		var tip=p+e*(r+radius)
		for j in range(1,slices+1):
			var t=TAU*j/slices
			var f=plane_axis*radius*sin(t)
			var g=p+d*(r+radius*cos(t))+f
			var h=p+e*(r+radius*cos(t))+f
			var seam=.971+.056*sin(t-.5)
			if j==1 or j==slices/2+1:seam*=.87
			band(prev,tip,h,g,color*seam*.937,color*seam)
			prev=g
			tip=h
		if cord:
			var t=(cos(u*4.-.96)*-.079+.119)
			var u2=(cos(v*4.-.96)*-.079+.119)
			pole(p+d*(r*1.224+t*r),p+e*(r*1.224+u2*r),r*.029,r*.029,VELLUM,3,false)

func float_ring(i:int):
	tube(Vector3.ZERO,X,-Z,.663,CORAL if i==0 else BAY,32,8,false)

func jackets(p:Vector3,s,z:float):
	# Each jacket and safety line lies flat against the local rail tangent.
	var side=Vector3(.375*s,0.,1).normalized() if z< -31. else Z
	tube(p,side,U,.353,CORAL,20,6,true)
	for k in [-1,1]:
		var q=p+side*k*.109
		pole(q+U*.397,q+U*.486+side.cross(U)*s*.112,.023,.028,GOLD,4,false)
		pole(q+U*.276,q+U*.423,.024,.024,DEEP,4,false)

func rails(trim,route,s:float,z0:float):
	for w in [3.41,10.08]:
		if s>0 and w==3.41:continue
		for side in [-1,1]:
			var a=Vector3(side*w,.015,z0)
			var b=Vector3(side*w,route.RISE+.015,z0+s*5.6)
			trim.pole(a+U*.91,b+U*.91,.064,.064,ROSEWOOD,7)
			trim.pole(a+U*.846,b+U*.846,.033,.033,GOLD,5,false)
			for k in 5:
				var mid=a.lerp(b,float(k)/4)
				trim.pole(mid-U*.088,mid+U*.887,.054,.043,NIGHT)
				trim.pole(mid+U*.812,mid+U*.909,.081,.055,BRASS)
				trim.pole(mid+U*.033,mid+U*.117,.084,.066,GOLD)
				if k in [0,4]:trim.octa(mid+U*.99,Vector3(.071,.094,.071),LEMON)

func stairs(boards,route,z0:float,s:float):
	# One strip for each material. The first and last risers are half-height.
	# Adjacent faces share an edge rather than multiple coplanar gold strips.
	var runner=[[-3.213,NIGHT],[-3.151,GOLD],[-3.082,OXIDE],[-2.961,LEMON],[-2.913,DEEP],
				[2.913,LEMON],[2.961,OXIDE],[3.082,GOLD],[3.151,NIGHT],[3.213,NIGHT]]
	for i in 17:
		var z=z0+s*.35*i
		var z2=z+s*.35
		var y=minf(route.RISE,.14*(i+.5))
		var y0=maxf(0.,.14*(i-.5))
		var x=route.width_at(z)
		var x2=route.width_at(z2)
		for side in [-1,1]:
			var inner=route.STAIR_X if s>0 else 3.213
			var a=Vector3(side*inner,y,z)
			var b=Vector3(side*x,y,z)
			var c=Vector3(side*x2,y,z2)
			var d=Vector3(side*inner,y,z2)
			var h=U*(y-y0)
			band(a-h,b-h,b,a,Color("af815d"),STONE)
			if i==16:continue
			var lip1=a.lerp(d,.128)
			var lip2=b.lerp(c,.128)
			quad(a,b,lip2,lip1,GOLD)
			boards.quad(lip1,lip2,c,d,PLANK)
			if s>0:
				for offset in [1.26,5.159]:
					surface(a+Vector3(side*offset,.005,.183),.108,.321,DEEP)
			elif i%4==0:
				for offset in [1.129,5.484]:
					var q=a+Vector3(side*offset,-.063,-s*.007)
					diamond(q,X*.169,U*.053,DEEP)
		if s>0:continue
		for j in range(1,runner.size()):
			var a=Vector3(runner[j-1][0],y,z)
			var b=Vector3(runner[j][0],y,z)
			var h=U*(y-y0)
			var c=runner[j-1][1]
			band(a-h,b-h,b,a,c*.711,c*1.096)
			if i==16:continue
			var last=Z*s*.35
			var slip=Z*s*.041
			quad(a,b,b+slip,a+slip,GOLD)
			quad(a+slip,b+slip,b+last,a+last,c)
		if i<16:
			for dir in [-1,1]:
				diamond(Vector3(dir*2.739,y+.005,z+s*.187),X*.077,Z*.12,FOAM if i%2 else GOLD)
	rails(self,route,s,z0)

func promenade_light(p:Vector3):
	# Spun blue enamel, a low brass shoe, four ribs and warm opal glass.
	ferrule(p,[[.0,.162],[.091,.17,NIGHT],[.137,.156,GOLD],[.309,.098,DEEP],
		[.34,.1,LEMON],[.497,.071,OXIDE],[2.162,.055,NIGHT],[2.23,.086,GOLD],
		[2.358,.078,OXIDE],[2.447,.175,BRASS],[2.531,.16,NIGHT],[2.573,.158,LEMON],
		[2.916,.201,LUSTER],[2.961,.223,GOLD],[2.988,.233,DEEP],
		[3.085,.061,NIGHT],[3.129,.007,LEMON]],8)
	for i in 4:
		var d=Vector3(cos(i*PI*.5),0,sin(i*PI*.5))
		pole(p+U*2.551+d*.158,p+U*2.944+d*.205,.019,.017,BRASS,4,false)
