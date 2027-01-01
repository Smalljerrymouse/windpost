extends RefCounted
## A cliff has several independent surfaces at a given X/Z. Keep the
## nearest underside, highest reachable floor and grip face separately.
const Tor=preload("res://tor.gd")
const CELL=9.
const SPAN=24.
const VOID=Vector2(10000.,-10000.)
var list=[]
var tags=[]
var detours_ready=false
var detours=[]
var bins={}
var occupied={}
var g=RandomNumberGenerator.new()
var _query=Vector3.INF
var _hit=VOID
var _n=Vector3.UP
var _side=null
var _top=null
var _ceil=null
var _empty=[]
var _recipe=[]

func nearby(pos:Vector3):
	return bins.get(Vector2i(floori(pos.x/CELL),floori(pos.z/CELL)),_empty)

func highest(x:float,z:float)->float:
	var pos=Vector3(x,0.,z)
	var y=-10000.
	for tor in nearby(pos):y=maxf(y,tor.span(pos).y)
	return y

func _probe(pos:Vector3):
	if pos==_query:return
	_query=pos
	_hit=VOID
	_n=Vector3.UP
	_side=null
	_top=null
	_ceil=null
	for stone in nearby(pos):
		var band:Vector2=stone.span(pos)
		if band.y< -9000.:continue
		if pos.y>=band.y-.37:
			if band.y>_hit.y:
				_hit.y=band.y
				_n=stone.normal
				_top=stone
		else:
			if band.x<_hit.x:
				_hit.x=band.x
				_ceil=stone
			if pos.y+1.54>band.x and (_side==null or band.y<_side.span(pos).y):
				_side=stone

func ceiling(pos:Vector3)->float:
	_probe(pos)
	return _hit.x

func upper(pos:Vector3)->float:
	_probe(pos)
	return _hit.y

func normal(pos:Vector3)->Vector3:
	_probe(pos)
	return _n

func wall_at(pos:Vector3):
	_probe(pos)
	return _side

func underfoot(pos:Vector3):
	_probe(pos)
	return _top

func blocks(pos:Vector3)->bool:
	for tor in nearby(pos):
		var band:Vector2=tor.span(pos)
		if pos.y>band.x-.17 and pos.y<band.y+.20:return true
	return false

func append(stone,tag:String="rock"):
	stone.idx=list.size()
	list.append(stone)
	tags.append(tag)
	_query=Vector3.INF
	var p:Vector3=stone.center
	var size=stone.bound+.01
	for i in range(floori((p.x-size)/CELL),floori((p.x+size)/CELL)+1):
		for j in range(floori((p.z-size)/CELL),floori((p.z+size)/CELL)+1):
			var key=Vector2i(i,j)
			if not bins.has(key): bins[key]=[]
			bins[key].append(stone)

# During an unloaded solo terrain build, only the newly appended suffix
# can be rolled back. Never rewrite an existing block or attachment id.
func rewind(prefix:int):
	assert(prefix>=0 and prefix<=list.size())
	for key in bins.keys():
		var bucket=bins[key]
		while not bucket.is_empty() and bucket[-1].idx>=prefix:bucket.pop_back()
		if bucket.is_empty():bins.erase(key)
	list.resize(prefix)
	tags.resize(prefix)
	_query=Vector3.INF
	_ceil=null
	_top=null
	_side=null

func make(p:Vector3,w:float,d:float,h:float,angle:float,id:int,tag:String="rock"):
	var stone=Tor.new()
	stone.build(p,w,d,h,angle,id)
	append(stone,tag)
	return stone

func seed_cliffs(r):
	if r.walls[0].has("rock_pack"):
		for a in r.walls[0].rock_pack:
			make(a[0],a[1],a[2],a[3],a[4],a[5])
		return
	g.seed=r.terrain_seed*92573+47243
	_protect(r)
	for k in 4:
		if r.walls[k].has("basin_kind"):continue
		if k==r.citadel:
			_raise_wall(r,k)
			_apron(r,k)
		_scatter(r,k)
	r.walls[0]["rock_pack"]=_recipe
	occupied.clear()

func _guard(p:Vector3,sz:float):
	var pos=Vector4(p.x,p.y,p.z,sz)
	var key=Vector2i(floori(p.x/SPAN),floori(p.z/SPAN))
	if not occupied.has(key):occupied[key]=[]
	occupied[key].append(pos)

func _protect(r):
	for c in r.camps:_guard(c.p,10.0)
	for t in r.tiles:
		if t.item>0 or t.kind in ["spring","hazard","crack"]:_guard(t.p,1.92)
	for h in r.hazards:_guard(r.tiles[h.id].p,2.75)
	var prev=r.camps[0].p
	for p in r.safe_line:
		var n=ceili(Vector2(p.x-prev.x,p.z-prev.z).length()/1.9)
		for i in n:
			var pos=prev.lerp(p,i/float(n))
			_guard(r.point(pos.x,pos.z),2.3)
		prev=p
	for b in r.bridges:
		for j in 23:_guard(r.bridge_point(b,j/22.),2.21)

func _free(r,p:Vector3,w:float,d:float,h:float,angle:float)->bool:
	var size=maxf(w,d)*1.39
	if p.z+size> -4. or p.z-size< -r.DEPTH+5. or absf(p.x)+size>-r.X0-3.:return false
	if r.biome==0 and p.z+size> -58.:return false
	for a in r.passages:
		if absf(p.x-a.x)<a.w+size and absf(p.z-a.z)<a.l+size:return false
	for a in r.grottes.roofs:
		var wide=a.radius+size*.84
		if Vector2(a.p.x-p.x,a.p.z-p.z).length_squared()<wide*wide and absf(a.p.y-p.y)<h+10.0:return false
	for a in list:
		var q=p-a.center
		var near=(size+a.bound)*.225
		if q.length_squared()<near*near:return false
	var c=cos(angle)
	var s=sin(angle)
	var radius=size+11.
	for i in range(floori((p.x-radius)/SPAN),floori((p.x+radius)/SPAN)+1):
		for j in range(floori((p.z-radius)/SPAN),floori((p.z+radius)/SPAN)+1):
			for pt in occupied.get(Vector2i(i,j),_empty):
				if pt.y>p.y+h+1. or pt.y+3.9<p.y-h:continue
				var x=pt.x-p.x
				var z=pt.z-p.z
				if absf(x*c-z*s)>w+pt.w or absf(z*c+x*s)>d+pt.w:continue
				return false
	return true

func _place(r,p:Vector3,w:float,d:float,h:float,angle:float)->bool:
	if not _free(r,p,w,d,h,angle):return false
	var stamp=g.randi_range(100,18145297)
	var stone=Tor.new()
	stone.build(p,w,d,h,angle,stamp)
	var roots=0
	var exposed=0
	var clear=0
	for i in stone.top.size():
		var v:Vector3=stone.top[i]
		var ft=r.height_at(v.x,v.z)
		if ft>stone.bottom[i].y+.14:roots+=1
		if v.y>ft+.5 and v.y>highest(v.x,v.z)+.1:
			exposed+=1
			if stone.bottom[i].y>ft+3.1:clear+=1
	if roots<maxi(4,int(stone.top.size()*.24)) or exposed<stone.top.size()*.195:return false
	append(stone)
	_recipe.append([p,w,d,h,angle,stamp])
	return true

func _raise_wall(r,k):
	var w=r.walls[k]
	var y=r._camp_y[k]
	var gain=r.segment_y[k]
	var left=clampf(w.direct*.42,-20.,20.)
	# Stagger centres in both height and lateral reach; we do not make
	# horizontal rows. The first solid face at the chosen height gives us
	# a real attachment irrespective of the convexity of the cliff.
	for band in 3:
		var goal=[34,57,48][band]+g.randi_range(-4,6)
		var count=0
		for j in goal*9:
			if count>=goal:break
			var x=clampf(left+g.randf_range(-105.,105.),-114.,114.)
			var fraction=g.randf_range(.15,1.12)
			if j%3==0 and band>0:
				x=clampf(w.direct+g.randf_range(-48.,48.),-90.,90.)
			var altitude=y+gain*fraction
			var along=maxf(w.d-51.,r.segment_z[k]+16.)
			var last=minf(r.segment_z[k+1]-12.,w.d+49.)
			var surface=-INF
			while along<last:
				var a=r.height_at(x,-along)
				if a>=altitude:
					var b=r.height_at(x,-along+1.9)
					var dist=1.9*clampf((a-altitude)/maxf(a-b,.01),.0,1.)
					surface=along-dist
					break
				along+=1.9
			if not is_finite(surface):continue
			var rx=g.randf_range([10.,5.,2.3][band],[23.,12.9,7.1][band])
			var rz=g.randf_range([10.8,5.6,2.65][band],[21.7,13.8,7.2][band])
			var hy=g.randf_range([9.1,4.5,1.7][band],[22.1,11.8,6.5][band])
			if band==0 and j%5==2:hy*=.46
			var azimuth=g.randf_range(-.87,.87)
			var fore=g.randf_range(-.34,.09) if j%5!=2 else g.randf_range(.06,.53)
			var pos=Vector3(x,altitude,-surface+rz*fore)
			if _place(r,pos,rx,rz,hy,azimuth):count+=1

func _apron(r,k):
	var w=r.walls[k]
	var success=0
	for j in 240:
		if success>=47:break
		var d=clampf(w.d-g.randf_range(14.,65.),r.segment_z[k]+24.,w.d-5.)
		var x=clampf(w.direct+g.randf_range(-93.,93.),-123.,123.)
		var p:Vector3=r.point(x,-d)
		var size=g.randf_range(2.6,10.5)
		var height=size*g.randf_range(.51,1.16)
		p.y-=height*g.randf_range(.13,.67)
		if _place(r,p,size,size*g.randf_range(.7,1.49),height,g.randf_range(-1.5,1.5)):success+=1

func _scatter(r,k):
	var front=r.segment_z[k]
	var n=g.randi_range(19,31)
	if k==r.citadel:n=16
	var success=0
	for j in n*7:
		if success>=n:break
		var d=front+r.dry_span(k)*g.randf_range(.049,.956)
		if r.biome==0 and d<62.:continue
		var x=clampf(r.trail_x(-d)+g.randf_range(-75.,75.),-117.,117.)
		var p:Vector3=r.point(x,-d)
		var normal:Vector3=r.normal_at(x,-d)
		var out=Vector3(normal.x,.0,normal.z).normalized()
		var dims=g.randf_range(2.54,7.41)
		var rx=dims*g.randf_range(.73,1.48)
		var rz=dims*g.randf_range(.82,1.32)
		var hy=dims*g.randf_range(.42,1.13)
		if normal.y<.675:
			p+=out*rz*g.randf_range(.02,.64)
			p.y+=hy*g.randf_range(-.28,.35)
		else:
			if j%4==0:continue
			p.y-=hy*g.randf_range(.03,.58)
		if _place(r,p,rx,rz,hy,g.randf_range(-1.55,1.55)):success+=1
