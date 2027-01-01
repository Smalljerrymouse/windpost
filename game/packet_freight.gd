extends "res://packet_craft.gd"
## The training cargo doubles as a row of strapped mail trunks. Latches,
## labels and raised ribs are recessed behind the existing handhold planes.
const PAINT=[Color("d27a40"),Color("218e95"),Color("3d7897"),Color("c84f38"),Color("138588"),Color("d28a37")]

func crate(t:Dictionary,index:int):
	var p=t.p
	var height=p.y-t.base
	var count=maxi(1,roundi(height/1.46))
	var h=height/float(count)
	for j in count:
		var low=p-U*(height-j*h)
		var color=PAINT[index%6].lerp(NIGHT,.073*((index+j)%3))
		_course(low,t.rx,t.rz,h,color,j==count-1)
		var center=low+U*h*.5
		for side in [-1,1]:
			# The faces are approached from both sides on a return trip.
			_face(center+Z*side*t.rz,X*side,Z*side,t.rx,h,j,index)
			_face(center+X*side*t.rx,-Z*side,X*side,t.rz,h,j,index)
	_lid(t,index)

func _course(low,rx,rz,h,color,top):
	var prev=ring_rect(low+U*.002,2.*rx-.078,2.*rz-.078,.086,2)
	for strip in [[.049,.032,.093,NIGHT],[.092,.032,.093,DEEP],[.115,.074,.091,BRASS],
		[h-.146,.074,.091,color],[h-.107,.043,.072,WALNUT],[h-.048,.032,.061,DEEP],
		[h-.031,.012,.044,GOLD],[h-.003,.002,.033,NIGHT]]:
		var edge=ring_rect(low+U*strip[0],(rx-strip[1])*2.,(rz-strip[1])*2.,strip[2],2)
		join(prev,edge,strip[3],.854)
		prev=edge
	if top:
		# The rim extends to the four corners of the rectangular foothold.
		plane(low+U*(h-.003),X*rx,Z*rz,NIGHT)
	else:
		cap(prev,low+U*(h-.003),BRASS)

func _face(c,a,f,r,h,layer,index):
	var marked=index in [3,5]
	var p=c-f*.066
	for s in [-1,1]:
		# Piping and recessed buckles, held behind the grab face.
		var x=a*s
		var edge=p+x*(r-.191)
		plane(edge,x*.074,U*(h*.5-.13),ROSEWOOD)
		var strap=p+x*r*.538
		var top=strap+U*(h*.5-.147)
		var base=strap-U*(h*.5-.113)
		var line=x*.068
		quad(base-line,base+line,top+line,top-line,VELLUM)
		quad(base-line*.787+f*.006,base+line*.787+f*.006,top+line*.787+f*.006,top-line*.787+f*.006,BRASS)
		var catch=top-U*.057+f*.021
		plane(catch,x*.095,U*.111,NIGHT)
		plane(catch+f*.008,x*.069,U*.078,GOLD)
		plane(catch+f*.014,x*.049,U*.052,LACQUER)
		plane(catch+f*.023,x*.059,U*.012,LEMON)
		for k in [-1,1]:
			var cap=c+x*(r-.151)+U*k*(h*.5-.111)-f*.022
			plane(cap,x*.077,U*.082,BRASS)
			diamond(cap+f*.006,x*.027,U*.027,MILK)
	if h>.92:
		var tab=p+U*(h*.5-.232)+f*.001
		plane(tab,a*.232,U*.092,LACQUER)
		plane(tab+f*.006,a*.197,U*.077,BRASS)
		plane(tab+f*.012,a*.156,U*.054,NIGHT)
		pole(tab-a*.17+f*.028,tab+a*.17+f*.028,.021,.021,LEMON,4,false)
	var stamp=p-U*.039
	var h_scale=minf(.248,h*.216)
	# Keep the legacy upward chevron and repeat its shape in the airmail flap.
	var wide=a*h_scale*1.18
	var tall=U*h_scale*.807
	for side in [-1,1]:
		quad(stamp-wide*side-tall*.078,stamp+tall,stamp+tall*.262,stamp-wide*side-tall*.816,MILK)
	if h>1.2:
		var label=p-U*(h*.5-.218)-a*.164
		plane(label,a*.128,U*.068,VELLUM)
		plane(label+f*.005-a*.051,a*.062,U*.021,CORAL if (index+layer)%2 else BAY)
		plane(label+f*.006+a*.079,a*.027,U*.029,DEEP)
		if marked:diamond(label+a*.317,a*.059,U*.066,LEMON)

func _lid(t,index):
	var p=t.p
	var r=t.rx-.152
	var s=t.rz-.152
	var paint=PAINT[index%6].lightened(.107)
	plane(p,X*r,Z*s,paint)
	for k in [-1,1]:
		surface(p+U*.002+Z*k*s,2.*r+.054,.046,GOLD)
		surface(p+U*.002+X*k*r,.055,2.*s+.046,LEMON)
		for i in [-1,1]:
			diamond(p+U*.003+X*i*(r-.123)+Z*k*(s-.129),X*.051,Z*.061,MILK)
	orbit(p+U*.004,X*.652,Z*.652,.932,MILK,28)
	if index in [3,5]:
		rosette(p+U*.006,X*.54,Z*.54,[LEMON,MILK],8)
	else:
		var d=Z if index>3 else -Z
		for i in 2:
			var m=p+U*.006+d*(i-.681)*.289
			for j in [-1,1]:quad(m+X*j*.311-d*.121,m+d*.138,m+d*.326,m+X*j*.311+d*.081,MILK)
