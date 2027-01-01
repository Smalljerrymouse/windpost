extends RefCounted
## Plants, salt and wet fissures cling to the vertical sides of the actual
## outcrops. They share the hanging-garden mesh buckets and never add ledges.
const UP=Vector3.UP
const STEM=["454833","64352b","153747","34728e","343454","714733","21535a","8d3f27","302c47","452640","45476a"]
const GREEN=["95b956","b96930","399777","a5e2ed","a091c7","c5a571","47a477","d57545","99b044","b26849","94c1cb"]
const BLOOM=["f1e887","ffe08a","efa5fa","eeffff","ffe96d","fde7a2","ffc48e","fff0b0","ff894d","f29942","d4eeff"]
var g=RandomNumberGenerator.new()
var firm
var water
var z=0
var dark
var mid
var pale
var f
var r

func grow(world,site,batches):
	f=site
	g.seed=site.key+7883
	firm=batches[0]
	water=batches[1]
	r=world
	z=r.zone
	dark=Color(STEM[z])
	mid=Color(GREEN[z])
	pale=Color(BLOOM[z])
	var spread=clampf(f.w*.65,.68,1.67)
	var rocky=z in [1,3,7,9,10]
	var count=g.randi_range(2,4) if rocky else g.randi_range(2,3)
	if f.power>0.:
		_cascade(f.river)
		count=6
	elif z==2:count=4
	for j in count:
		var hand=1. if j%2==0 else -1.
		var lane=g.randf_range(.12,.88)
		if f.power>.5:lane=.5+hand*g.randf_range(.38,.467)
		var level=g.randf_range(.07,minf(1.63,f.span*.69))
		if j==0:level=g.randf_range(.04,.14)
		if j>=2:level=g.randf_range(.23,.87)*f.span
		var a=f.a.lerp(f.b,lane)
		a.y-=level
		var span=r.tors.list[f.id].span(a-f.n*.02)
		if a.y<span.x+.025 or a.y>span.y+.03:continue
		if r.camera_blocked(a+f.n*.07):continue
		var size=spread*g.randf_range(.63,1.04)
		var d=clampf(minf(f.span-level,a.y-span.x),.09,4.)
		var h=g.randf_range(.52,1.12)
		_patch(a,size,hand,d)
		if rocky:
			_spar(a,hand,size,h*d,j)
		elif z==5:
			_rowan(a,hand,size,d,j)
		else:
			if j<2:_lace(a,hand,minf(size*h*1.47,d),size*.122)
			_bud(a,hand,size*(1.04 if z==2 else .81),j)
	f=null
	r=null
	firm=null
	water=null

func _paint(c:Color,v:float)->Color:
	c.a=.135+v*.71
	return c

func _patch(a,scale,hand,length):
	var col=mid.lerp(dark,g.randf_range(.4,.85))
	var dir_=Vector3.UP*.77+f.t*.29*hand
	var prev=a+f.n*.014+dir_*.12*scale
	for i in 8:
		var th=TAU*(i+1)*.125
		var w=f.t*minf(f.w*.13,scale*g.randf_range(.092,.199))
		var h=dir_*g.randf_range(.086,.22)*minf(length,scale)
		var u=a+f.n*.017+w*sin(th)+h*cos(th)
		firm.wash(prev,u,a+f.n*.094,dark.darkened(.2),col,mid.lerp(col,.58))
		prev=u

func _lace(a,sign_,length,size):
	if length<.25:return
	var num=clampi(ceili(length/.17),3,11)
	var p=a
	var bend=g.randf_range(-.41,.23)
	for k in num:
		var u=float(k+1)/num
		var q=a-UP*length*u+f.n*(.058+.045*sin(PI*u))+f.t*(.12*sin(u*5.+bend)+bend*u*.54)*sign_
		var l=sign_ if k%2 else -sign_
		var w=lerpf(.017,.005,u)
		var t=f.t*w
		var c=_paint(mid.lerp(dark,.67),u*.5)
		firm.band(p-t,p+t,q+t,q-t,_paint(dark,maxf(0.,u-.15)*.5),c)
		var b=q+f.t*l*size*(1.22-u*.56)+f.n*.074-UP*size*.86
		var h=q.lerp(b,.5)
		var m=_paint(mid.lerp(dark,g.randf_range(.03,.48)),u*.69)
		var end=_paint(mid.lightened(.11),u*.84)
		firm.wash(q,h+UP*size*.53,b,c,m,end)
		firm.wash(q,h-UP*size*.62,b,c,m.darkened(.32),end)
		p=q

func _rowan(p,hand,scale,clearance,j):
	# Foreshortened, wind-trained sprays, rooted in a single actual fault.
	# The longest shoots sweep along the wall rather than out across a hold.
	var reach=minf(f.w*.31,scale*g.randf_range(.48,1.08))
	if reach<.21:return
	var fall=minf(clearance*.69,g.randf_range(.23,.91)*scale)
	var ochre=Color("ef993d") if g.randf()>.46 else Color("d45934")
	if j>1:ochre=ochre.lerp(Color("ffd978"),.47)
	var bunch=g.randi_range(2,4) if j==0 else g.randi_range(1,2)
	var start=p+f.n*.029
	var elbow=start+f.n*.079+UP*.048+f.t*hand*.057
	firm.pole(p-f.n*.025,elbow,.041,.031,_paint(dark,.0),5)
	for k in bunch:
		var sign_=hand if k!=1 else -hand
		var side=f.t*sign_
		var length=reach*g.randf_range(.61,1.09)
		var sinking=fall*g.randf_range(.32,.97) if k==0 or k==2 else -scale*g.randf_range(.12,.24)
		var a=elbow
		var n=g.randi_range(4,6)
		var width=clampf(length*.214,.058,.147)
		var col=ochre.lerp(Color("ffdc82"),g.randf_range(.02,.33))
		for i in n:
			var t=float(i+1)/n
			var b=elbow+side*t*length+f.n*(.053*t+.024*sin(t*PI))+UP*(.083*sin(t*PI)-sinking*t*t)
			var seg=b-a
			var tangent=seg.normalized()
			var edge=tangent.cross(f.n).normalized()
			var w=edge*lerpf(.021,.004,t)
			var bark=dark.lerp(Color("b86b33"),t)
			firm.band(a-w,a+w,b+w*.72,b-w*.72,_paint(bark,t*.39),_paint(bark,t*.5))
			for s in [-1.,1.]:
				var pivot=a.lerp(b,.49 if s<0. else .83)
				var size=width*g.randf_range(.87,1.54)*(1.2-.46*t)
				var axis=(tangent*.73+edge*s*.81+f.n*.31-UP*.19).normalized()
				var tip=pivot+axis*size
				var slant=axis.cross(f.n).normalized()*size*.31
				var center=pivot.lerp(tip,.47)+f.n*size*.18
				var ink=col.lerp(Color("9b3724"),g.randf_range(.03,.61))
				var lo=_paint(dark,t*.47)
				var hi=_paint(col.lightened(.08),t*.49+.35)
				firm.wash(pivot,center+slant,tip,lo,_paint(ink,t*.58+.19),hi)
				firm.wash(pivot,center-slant,tip,lo,_paint(ink.darkened(.18),t*.58+.19),hi)
			a=b

func _bud(p,hand,scale,j):
	var k=8 if z==2 else 5
	var origin=p+f.n*.029
	var length=g.randf_range(.21,.44)*scale
	for i in k:
		var phase=TAU*i/k
		var v=sin(phase)
		var u=cos(phase)
		var h=length*g.randf_range(.68,1.32)
		var tip=origin+(UP*u+f.t*v)*h+f.n*h*.4-UP*h*.34
		var center=origin.lerp(tip,.53)+UP*h*.29+f.n*h*.21
		var wing=(UP*v-f.t*u)*h*.18
		var col=mid.lerp(dark,g.randf_range(.06,.34))
		var c=_paint(col,.43)
		var b=_paint(col.lightened(.16),.95)
		firm.wash(origin,center+wing,tip,_paint(dark,.0),c,b)
		firm.wash(origin,center-wing,tip,_paint(dark,.0),c.darkened(.22),b)
	if j>0 and (z!=2 or j%3!=0):return
	var a=origin+f.n*length*.35+UP*length*.43
	var n=3 if z==2 else 1
	for k_ in n:
		var b=a+UP*length*.35+f.t*hand*length*(.46 if k_==1 else -.28)+f.n*length*.18
		var h=p if k_==0 else a
		firm.band(h-f.t*.012,h+f.t*.012,b+f.t*.008,b-f.t*.008,_paint(mid,.0),_paint(mid,.57))
		var c=pale.lerp(Color("fff8ce"),.23)
		var petals=5 if z in [0,2] else 4
		var w=length*(.29 if z==2 else .23)
		for i in petals:
			var angle=TAU*i/petals+.38
			var tip=b+(UP*cos(angle)+f.t*sin(angle))*w+f.n*w*.38
			var d=b.lerp(tip,.66)+f.n*w*.12
			var wing=(UP*sin(angle)-f.t*cos(angle))*w*.38
			var cc=_paint(c,.88)
			var inner=_paint(pale.darkened(.27),.6)
			firm.wash(b,d+wing,tip,inner,_paint(pale,.75),cc)
			firm.wash(b,d-wing,tip,inner,_paint(pale.lightened(.08),.75),cc)
		a=b

func _spar(a,hand,size,drop,i):
	var salt=z in [7,1]
	var pine=z==3
	var h=clampf(drop,.12,1.49)*(.71 if pine else .38)
	var count=g.randi_range(3,6)
	var b=mid.lerp(dark,g.randf_range(.05,.46))
	for j in count:
		var p=a+f.t*hand*(j-count*.5)*minf(f.w*.057,.098*size)
		var w=size*g.randf_range(.039,.087)
		var direction=UP if salt and i%2==1 else -UP
		var len_=h*g.randf_range(.21,1.08)
		var q=p+direction*len_+f.n*.164*size+f.t*len_*.16*hand
		var end=b.lerp(pale,g.randf_range(.25,.85))
		var top=p+f.n*w*1.39
		firm.wash(p-f.t*w,p+f.t*w,q,b,dark,end)
		firm.wash(p-f.t*w,top,q,b.darkened(.21),b,end)
		firm.wash(p+f.t*w,top,q,b.lightened(.15),b,end)
		firm.wash(p-f.t*w,p+f.t*w,top,b,dark,b.lightened(.27))

func _cascade(v):
	# The five measured waterfall sections are the same trapezoids used
	# by the courier and cargo contact test, including the splash at the foot.
	var grid=[]
	var marks=[]
	var side=v.t
	var phase=g.randf()*TAU
	var tray=[]
	var foam=[]
	for i in 13:
		var x=float(i)/12.
		var u=x*4.
		var lo=mini(3,floori(u))
		var high=lerpf(v.h[lo][0],v.h[lo+1][0],u-lo)
		var low=lerpf(v.h[lo][1],v.h[lo+1][1],u-lo)
		var p=v.q+side*(x*2.-1.)*v.half
		p.y=high
		var q=Vector3(p.x,low,p.z)
		var edge=g.randf_range(-.059,.056)
		var reach=v.n*(.139+.064*sin(i*4.3))
		var curl=(side*(2.*x-1.))*clampf(v.half*.25,.043,.146)
		var lip=lerpf(.16,.024,.5+.5*cos(i*1.17+phase))
		var points=[p-v.n*.185-UP*.023,p-v.n*.032+UP*.037,p+v.n*edge-UP*.102,
			p.lerp(q,.34)+v.n*edge+side*.034*sin(i*.21+phase),p.lerp(q,.93)+reach*.33+curl*.42,q+reach-UP*.03+curl,q+reach*3.33+curl*1.26-UP*.11]
		var line=[]
		var core=clampf(.18+.27*(1.+sin(i*1.31+phase))+.12*cos(i*3.)+g.randf_range(.0,.18),.05,.99)
		points[1]+=v.n*lip*.39
		points[2].y-=lip
		for k in points.size():line.append(Color(x,core,[.0,.06,.12,.36,.68,.83,1.][k],.4))
		if not grid.is_empty():
			for j in points.size()-1:
				water.wash(grid[j],points[j],points[j+1],marks[j],line[j],line[j+1])
				water.wash(grid[j],points[j+1],grid[j+1],marks[j],line[j+1],marks[j+1])
		grid=points
		marks=line
		var row=[]
		var marks_water=[]
		var q0=q+side*(x*2.-1.)*.36
		for k in 6:
			var e=float(k)/5.
			var at=q0+v.n*(e*(1.08+.175*sin(i*1.55+phase)))
			at.y=maxf(r.height_at(at.x,at.z),r.upper_floor(at+UP*.3))
			if absf(at.y-low)>.61 or r.footing(at).y<.525 or r.camera_blocked(at+UP*.61):
				break
			at.y+=.035
			row.append(at)
			var border=1.-smoothstep(.0,.177,minf(x,1.-x))
			marks_water.append(Color(maxf(e,border),x,core,.5))
		for k in mini(row.size(),tray.size())-1:
			if absf(tray[k].y-row[k].y)>.31 or absf(tray[k+1].y-row[k+1].y)>.31:continue
			water.wash(tray[k],row[k],row[k+1],foam[k],marks_water[k],marks_water[k+1])
			water.wash(tray[k],row[k+1],tray[k+1],foam[k],marks_water[k+1],foam[k+1])
		foam=marks_water
		tray=row
		if not row.is_empty() and (i<3 or i>9):
			var place=row[g.randi_range(0,row.size()-1)]-UP*.066
			var head=g.randf_range(.049,.136)
			firm.stone(place,Vector3(head*1.37,head,head*.96),dark.lerp(mid,g.randf()*.49),6,g.randf()*PI)
		if i==0 or i==12:continue
		for n in 6:
			var root=q+v.n*.16+UP*.061
			var w=g.randf_range(.012,.057)
			var col=Color(g.randf(),g.randf_range(.5,1.),g.randf_range(.34,1.),.2)
			water.tri(root-side*w,root+side*w,root+UP*w*2.11,col)
			water.tri(root-v.n*w,root+v.n*w,root+UP*w*2.11,col)
