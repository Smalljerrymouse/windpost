extends RefCounted
## Tiny, non-interactive inclusions. Everything taller than a step is
## either a real solid, foliage or a thin icicle hanging off the edge.
const U=Vector3.UP
const H=Vector3(1,0,1)
const HANG=[Color("638d38"),Color("d69245"),Color("438677"),Color("7acee6"),
	Color("558897"),Color("d69a65"),Color("679358"),Color("b58b51"),Color("749936")]
var rng=RandomNumberGenerator.new()

func _f(a:float,b:float)->float:return rng.randf_range(a,b)

func _leaf(m,p:Vector3,d:Vector3,s:Vector3,color:Color,length:float):
	var shoulder=p+d*length*.43-U*length*.057
	var tip=p+d*length*.69-U*length*.57
	m.wash(p,shoulder+s*length*.12,tip,color*.62,color*1.16,color*.88)
	m.wash(p,shoulder-s*length*.105,tip,color*.51,color*.93,color*.77)

func _veil(m,t,i:int,zone:int,scale_:float):
	var a=t.top[t.edge[i]]
	var b=t.top[t.edge[i-1]]
	var side=((b-a)*H).normalized()
	var out=side.cross(U)
	if out.dot(a-t.center)<0.:out=-out
	var length=a.distance_to(b)
	var shade=HANG[zone]
	if zone==3:
		# Small transparent-looking fringes only. No false stepping surface.
		for k in rng.randi_range(3,7):
			var p=a.lerp(b,_f(.06,.94))
			var q=p-U*scale_*_f(.23,.88)+out*.035
			var e=side*_f(.036,.121)
			var ridge=p+out*_f(.047,.139)
			var glow=Color("c7f4fb")
			m.wash(p-e,ridge,q,shade*.9,glow,shade)
			m.wash(p+e,ridge,q,shade*.87,shade,glow)
		return
	var depth=clampf(length*.23,.47,1.13)
	var seed=_f(.1,.77)
	var pos=a.lerp(b,seed)+out*.026
	var last=pos
	var count=rng.randi_range(3,6)
	for i0 in count:
		var next=pos+out*_f(.013,.064)+side*_f(-.1,.1)-U*.23*depth
		var tip=shade.lerp(Color("add574"),_f(.09,.42))
		m.band(pos-side*.017,pos+side*.017,next+side*.014,next-side*.014,shade*.71,shade)
		_leaf(m,next,(out*.53+side*(1. if i0%2 else -1.)).normalized(),out+.29*side,tip,_f(.23,.58))
		last=pos
		pos=next
	_leaf(m,last,out,side,shade*1.21,.43)

func _druse(m,root:Vector3,out:Vector3,side:Vector3,v:float,zone:int):
	var color=Color("5cc8cd").lerp(Color("ae90e1"),rng.randf()) if zone==2 else Color("c398e1").lerp(Color("6dc1bd"),rng.randf())
	for k in 4:
		var p=root+side*_f(-.26,.26)*v
		var height=(.43 if k==2 else _f(.12,.31))*v
		var end=p+U*height+out*height*.4+side*_f(-.12,.12)
		var edge=side*v*.087
		var b=p+out*v*.113
		m.wash(p-edge,b,end,color*.41,color*.64,color*1.43)
		m.wash(b,p+edge,end,color*.58,color*.86,color*1.24)

func _chips(m,t,here:Vector3,d:Vector3,axis:Vector3,size:float,zone:int,shade:Color):
	var h=t.span(here)
	if h.y< -9000. or t.normal.y<.65:return
	var normal=t.normal
	var p=Vector3(here.x,h.y+.012,here.z)
	var q=d.slide(normal).normalized()*size
	var v=axis.slide(normal).normalized()*size*_f(.34,.82)
	var high=p+normal*minf(.152,size*.34)
	var a=p+q*.67
	var b=p+v*.81
	var c=p-q*.48
	var e=p-v
	var tint=shade.lerp(Color("e6f6fa"),.44) if zone==3 else shade
	var body=shade*.47
	# A thin bed of contact shade keeps the crest attached to the surface.
	m.quad(a,b,c-v*.19,e-q*.23,body)
	m.wash(a,b,high,body,shade*.8,tint*1.12)
	m.wash(b,c,high,tint,tint*.83,tint*1.08)
	m.wash(c,e,high,shade*.61,shade*.68,tint*.96)
	m.wash(e,a,high,shade*.52,shade*.42,tint*.84)

func draw(m,t,r,zone:int,rock:Color):
	if t.bound<2.4:return
	rng.seed=r.terrain_seed*97+t.idx*57193+201
	var n=t.edge.size()
	var i=rng.randi_range(0,n-1)
	var edge=t.top[t.edge[i]]
	var side=((edge-t.top[t.edge[i-1]])*H).normalized()
	var out=side.cross(U)
	if out.dot(edge-t.center)<0.:out=-out
	var scale_=clampf(t.bound*.158,.75,1.46)
	var head=t.top[1+i]
	if r.height_at(head.x,head.z)>head.y or r.roof(head)<head.y+.69:return
	var humid=zone in [0,2,6,8]
	if (humid or zone==3) and rng.randf()<(.69 if zone in [2,3] else .35):
		var center=edge.lerp(t.top[t.edge[i-1]],.5)
		if r.height_at(center.x,center.z)<center.y-1.98:_veil(m,t,i,zone,scale_)
	if zone in [2,4] and rng.randf()<.31:
		_druse(m,head-U*.042,out,side,scale_,zone)
	elif humid and rng.randf()<.67:
		var fern=HANG[zone]
		for leaf in 7:
			var tip=out.rotated(U,_f(-2.,2.))
			var v=(tip+U*_f(.53,1.26)).normalized()
			_leaf(m,head-U*.032,v+U*.59,U.cross(tip),fern.lerp(Color("b5eb99"),_f(.18,.65)),_f(.51,1.09))
	var dark=rock*.92
	if zone==3:dark=Color("75a5b6")
	if zone==2:dark=Color("417171")
	for k in rng.randi_range(2,5):
		var p=head+side*_f(-.83,1.4)+out*_f(-.48,.72)
		_chips(m,t,p,out,side,_f(.15,.67)*scale_,zone,dark*_f(.83,1.22))
