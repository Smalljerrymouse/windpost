extends RefCounted
## Local weathering for a solo outing. Displace only existing height samples.
## The renderer, hand projections, slopes and loot all see the same triangles.
## All unmodified assets retain their indices. These changes are runtime-only.
const H=Vector3(1,0,1)
const V=Vector3.UP
var stride:int
var cell:float
var x0:float
var z0:float
var last_row:int
var protected=PackedByteArray()
var fixed=PackedByteArray()
var random=RandomNumberGenerator.new()
var pockets=[]
var headlands=[]
var supplements=[]
var hollows=[]
var deep=[]
var sheltered=[]
var scree=[]
var heights:PackedFloat32Array
var changed=0

func _protect(p:Vector3,radius:float):
	var xp=(p.x-x0)/cell
	var zp=(z0-p.z)/cell
	var extent=(radius+2.14)/cell
	for z in range(maxi(0,ceili(zp-extent)),mini(last_row,floori(zp+extent))+1):
		var half=sqrt(maxf(0.,extent*extent-(z-zp)*(z-zp)))
		var off=z*stride
		for x in range(maxi(0,ceili(xp-half)),mini(stride-1,floori(xp+half))+1):
			protected[off+x]=1

func _reserve(j):
	var r=j.r
	protected.resize(heights.size())
	for c in r.camps:_protect(c.p,10.)
	for t in r.tiles:
		if t.kind=="camp":continue
		if t.kind in ["spring","crack","hazard"]:_protect(t.p,2.2)
		else:_protect(t.p,.25)
	for h in r.hazards:_protect(r.tiles[h.id].p,2.8)
	for b in r.bridges:
		var n=maxi(1,ceili(b.from.distance_to(b.to)/1.8))
		for a in n+1:_protect(r.bridge_point(b,a/float(n)),2.3)
	for f in r.refuges+r.squalls:_protect(f.p,f.radius+.4)
	for letter in j.express:_protect(letter.p,3.)
	for h in j.wild.hazards:
		_protect(h.root,2.)
		for pos in [h.a,h.p,h.b]:_protect(pos,h.radius+1.3)
	for site in r.get_meta("risk_sites",[]):_protect(site.p,4.5)
	for a in r.passages:
		var xmin=maxi(0,floori((a.x-a.w-4.-x0)/cell))
		var xmax=mini(stride-1,ceili((a.x+a.w+4.-x0)/cell))
		for z in range(maxi(0,floori((z0-a.z-a.l-4.)/cell)),mini(last_row,ceili((z0-a.z+a.l+4.)/cell))+1):
			for x in range(xmin,xmax+1):protected[z*stride+x]=1
	var prev=r.camps[0].p
	# Existing verified routes are exclusion zones, never placement guides.
	for p in r.safe_line:
		var n=ceili(((p-prev)*H).length()/1.8)
		for u in n:_protect(prev.lerp(p,u/float(n)),2.45)
		prev=p
	# Raising a hollow just outside a boulder's footprint doesn't affect
	# that rock. Keep the full exclusion for a new ledge or a hill, but
	# use the exact clearance of the stone for the small talus fill.
	fixed=protected.duplicate()
	for t in r.tiles:
		if t.item>0 or t.get("sign",false):_protect(t.p,2.2)
	if r.grottes!=null:
		for a in r.grottes.roofs:_protect(a.p,a.radius+.65)
	if r.tors!=null:
		for b in r.tors.list:
			# Reserve the actual convex footprint, rather than an entire
			# strip of the mountain front at the widest point of a rock.
			if b.bound<5.3:_protect(b.center,b.bound+.28)
			else:
				for k in b.edge:
					var a=b.top[k]
					var delta=a-b.center
					_protect(a,.78)
					var n=maxi(1,ceili((delta*H).length()/3.1))
					for u in range(1,n):_protect(b.center+delta*(u/float(n)),.78)

func _world(ix:int,iz:int)->Vector3:
	return Vector3(x0+ix*cell,heights[iz*stride+ix],z0-iz*cell)

func _clear(r,x:int,z:int)->bool:
	var i=x+stride*z
	if protected[i]!=0:return false
	if r.tors==null:return true
	var p=_world(x,z)
	return r.tors.highest(p.x,p.z)<-999.

func _set_height(i:int,h:float):
	var new_h=snappedf(h,.015625)
	if absf(heights[i]-new_h)>.001:
		heights[i]=new_h
		changed+=1

func _headland(r):
	# Detect an extended, uninterrupted gentle approach in the departure
	# direction. Keep the luggage area, the shore and every island intact.
	if r.walls[0].has("basin_kind"):return
	var center=roundi(-x0/cell)
	var zfirst=ceili((z0+5.)/cell)
	var finish=zfirst
	for z in range(zfirst,floori((z0+69.)/cell)):
		var p=_world(center,z)
		var before=heights[(z-1)*stride+center]
		# A traverse or a descent can be easy despite a steep normal.
		# Test the actual component in the direction of travel here.
		var grade=p.y-before
		if grade>cell*.94 or grade< -cell*1.05 or r.roof(p)<p.y+2. or r.upper_floor(p)>p.y+.18:break
		finish=z
	if (finish-zfirst)*cell<28.:return
	var pool=[]
	for z in range(ceili((z0+(24. if r.shore() else 18.))/cell),finish-1):
		for x in range(center-2,center+3):
			var p=_world(x,z)
			if r.shore() and p.y<.72:continue
			if p.y<-.85 or r.normal_at(p.x+.06,p.z-.06).y<.63:continue
			if not _clear(r,x,z):continue
			# Leave space on the far side to find the base of the larger wall.
			var rank=random.randf()*1.7-absf(x-center)*.64-.135*absf(p.z+(32. if r.shore() else 26.))
			for dx in range(-3,4):
				for dz in range(-2,3):
					if protected[(z+dz)*stride+x+dx]==0:rank+=.145
			pool.append([rank,x,z])
	pool.sort_custom(func(a,b):return a[0]>b[0])
	for candidate in pool:
		var x=candidate[1]
		var z=candidate[2]
		var origin=_world(x,z)
		var side=1. if random.randi()%2 else -1.
		var angle=side*random.randf_range(.22,.64)
		var peak=random.randf_range(4.7,7.25)
		var width=random.randf_range(6.1,9.2)
		var depth=random.randf_range(3.34,4.55)
		var edits=[]
		var valid=true
		var high=0.
		var blocks=false
		# An asymmetric fold, with a shallow shoulder on one side. There
		# is never a wall across the whole approach.
		for dz in range(-6,7):
			for dx in range(-8,9):
				var point=_world(x+dx,z+dz)
				var v=Vector2(dx,-dz).rotated(angle)*cell
				var along=v.x*side/width
				var across=(v.y+.94*sin(5.7*along))/depth
				var d=sqrt(along*along+across*across)
				if d>=1.:continue
				var n=(z+dz)*stride+x+dx
				if not _clear(r,x+dx,z+dz):
					if d<.35:valid=false
					continue
				var shift=(1.-smoothstep(.19,1.,d))*peak*(1.-.37*smoothstep(-.4,.58,along))
				var end=point.y+shift*(.94+.09*sin(dx*1.44+dz*2.1))
				if absf(dx+x-center)<=1 and shift>2.45:blocks=true
				high=maxf(high,shift)
				edits.append([n,end])
		if not valid or not blocks or high<3.35 or edits.size()<14:continue
		for e in edits:_set_height(e[0],e[1])
		headlands.append(_world(x,z))
		_protect(origin,width+1.)
		return

# Check only the six neighbours joined by edges in the actual triangle
# mesh. A low opposite corner of a quad can be separated by a high ridge.
# Flood to the spill saddle of a *small closed* pocket. Through gullies,
# crossing basins, protected content and normal climb faces are untouched.
func _pocket(ridge,i:int,edges:PackedInt32Array):
	var base:float=heights[i]
	var rim=base
	var known={i:true}
	var here=i
	var next={}
	var highest=base+23.
	while true:
		for off in edges:
			var q=here+off
			if known.has(q) or next.has(q):continue
			next[q]=heights[q]
		var low=INF
		var index=-1
		for q in next:
			if next[q]<low:
				index=q
				low=next[q]
		if index<0:return
		if low<rim-1.35:break
		if low>=highest or absi(index%stride-i%stride)>5 or absi(index/stride-i/stride)>5 or known.size()>=48:
			rim=clampf(low,rim,highest)
			break
		next.erase(index)
		here=index
		known[index]=true
		rim=maxf(rim,low)
	if rim-base<5.7:return
	# A blocked bowl can still collect lost gear. Resolve these after
	# all deposits, so filled gravel and an old kit can't coincide.
	var hollow=_world(i%stride,i/stride)
	var head=ridge.roof(hollow)-base
	if head>22. and rim-base>8.3:
		deep.append({"p":hollow,"i":i,"depth":rim-base})
	if head>3.25 and head<32. and absf(hollow.x)<87. and rim-base<16.:
		hollows.append([hollow,base,rim])
	# A little less than one scramble below the lowest escape. For a
	# larger hollow this forms a slanted snow drift or apron of gravel.
	# Keep the saddle's shape and the walls above it.
	var level=rim-1.65
	var apron=[]
	for q:int in known:
		if heights[q]>=level:continue
		if protected[q]:return
		var ground=_world(q%stride,q/stride)
		var delta=level-heights[q]
		if ridge.tors!=null or ridge.grottes!=null:
			# The surrounding triangles share this vertex. Protect their
			# overhead clearance too, not only the centre of the pocket.
			for off in [0,-stride,1-stride,-1,1,stride-1,stride]:
				var v=_world((q+off)%stride,(q+off)/stride)
				# At v the current vertex contributes no displacement. Some
				# cliff roots already intersect the hillside there.
				for fraction in [0.,.5,.75]:
					var u=ground.lerp(v,fraction)
					var roof=ridge.roof(u)
					var lift=lerpf(delta,maxf(0.,level-v.y),fraction)
					if roof<u.y+lift+2.61 and (fraction<.74 or roof>u.y+1.49):return
		var dx=q%stride-i%stride
		var dz=q/stride-i/stride
		apron.append([q,level+.11*dx-.09*dz+.105*sin(.77*q)])
	if apron.is_empty():return
	for change in apron:
		if change[1]>heights[change[0]]:_set_height(change[0],change[1])
	scree.append({"p":_world(i%stride,i/stride),"was":base,"nodes":apron.size(),"rim":rim})

func _talus(r):
	var edges=PackedInt32Array([-stride,1-stride,-1,1,stride-1,stride])
	var margin=maxi(7,ceili((-119.-x0)/cell))
	var first=ceili((z0+10.)/cell)
	var last=floori((r.segment_z[4]+z0-10.)/cell)
	for z in range(first,last+1):
		var skip=false
		for w in r.walls:
			if w.has("basin_kind") and z*cell-z0>w.approach-10. and z*cell-z0<w.exit+10.:
				skip=true
				break
		if skip:continue
		var start=z*stride
		for i:int in range(start+margin,start+stride-margin):
			var y:float=heights[i]
			if y>=heights[i-1] or y>heights[i+1] or protected[i]!=0:continue
			if y>=heights[i-stride] or y>heights[i+stride]:continue
			if y>heights[i-stride+1] or y>heights[i+stride-1]:continue
			_pocket(r,i,edges)

func _priority(r,part:int,x:int,a:int,b:int,candidates:Array):
	var diff=heights[b*stride+x]-heights[a*stride+x]
	if diff<13.8 or b-a<2:return
	var take=heights[a*stride+x]+random.randf_range(6.4,10.8)
	var i=a
	while i<b-1 and (heights[(i+1)*stride+x]+heights[i*stride+x])*.5<take-1.8:i+=1
	for dz in [0,-1,1]:
		var z=clampi(i+dz,a,b-1)
		var k=z*stride+x
		if protected[k] or protected[k+1] or protected[k+stride] or protected[k+stride+1]:continue
		var level=.25*(heights[k]+heights[k+stride]+heights[k+1]+heights[k+stride+1])
		if level<r.camps[part].p.y-6. or level>r.camps[part+1].p.y+10.:continue
		var height=level-heights[a*stride+x]
		if height<4.3 or height>13.1 or diff-height<3.5:continue
		var size=absf(x0+x*cell)
		var merit=clampf(diff,13.,28.)*.18-absf(height-8.6)*.42-size*.023+random.randf_range(.3,2.3)
		if size<43.:merit+=.5
		candidates.append([merit,x,z,diff,level,height])
		break

func _rest(r,part:int):
	if r.walls[part].has("basin_kind"):return
	var first=ceili((r.segment_z[part]+z0+8.)/cell)
	var last=floori((r.segment_z[part+1]+z0-8.)/cell)
	var candidates=[]
	var low=ceili((-91.-x0)/cell)
	var high=floori((92.-x0)/cell)
	for x:int in range(low,high):
		var base=first
		var current=heights[base*stride+x]
		for z in range(first+1,last+1):
			var y=heights[z*stride+x]
			if y<current+1.33:
				if z-base>2:_priority(r,part,x,base,z-1,candidates)
				base=z
			current=y
		_priority(r,part,x,base,last,candidates)
	candidates.sort_custom(func(a,b):return a[0]>b[0])
	var count=0
	var limit=mini(10,3+int(r.segment_y[part]/16.))
	for site in candidates:
		var x:int=site[1]
		var z:int=site[2]
		var level:float=site[4]
		var ids=[z*stride+x,z*stride+x+1,(z+1)*stride+x,(z+1)*stride+x+1]
		var valid=true
		for k in ids:
			if protected[k] or absf(level-heights[k])>8.3:
				valid=false
				break
			if not _clear(r,k%stride,k/stride):
				valid=false
				break
		if not valid:continue
		# A shallow lateral tilt, with one edge longer or recessed. The
		# top carries weight, while the unaltered back wall stays climbable.
		var tilt=random.randf_range(-.18,.18)
		var wash=random.randf_range(.06,.28)
		var h=level+random.randf_range(-.27,.27)
		var changes=[h-tilt-wash,h+tilt-wash,h-tilt+wash,h+tilt+wash]
		var side=-1 if random.randi()%2 else 2
		var a=x+side
		var left_extra=z*stride+a
		if absf(heights[left_extra]-h)<5.3 and _clear(r,a,z):
			ids.append(left_extra)
			changes.append(h+2.*tilt*signf(side)-.25)
			if _clear(r,a,z+1) and absf(heights[left_extra+stride]-h)<6.2:
				ids.append(left_extra+stride)
				changes.append(h+2.*tilt*signf(side)+wash)
		for i in ids.size():_set_height(ids[i],changes[i])
		var p=(_world(x+1,z)+_world(x,z+1))*.5
		pockets.append({"p":p,"part":part,"rise":site[3],"lift":site[5],"side":signi(side),"width":ids.size()})
		_protect(p,random.randf_range(8.2,12.4))
		count+=1
		if count>=limit:break

func _pocket_gear(r):
	if hollows.is_empty():return
	var best={}
	var scores={}
	for h in hollows:
		var p=h[0]
		if absf(r.height_at(p.x,p.z)-p.y)>.38:continue
		var k=r._area(-p.z)
		if r.walls[k].has("basin_kind") or p.y<r.camps[k].p.y-19.:continue
		if p.y>r.camps[k+1].p.y+2. or r.upper_floor(p)>p.y+.08 or (r.shore() and p.y<1.):continue
		var quiet=true
		for t in r.tiles:
			if t.item and t.p.distance_squared_to(p)<144.:quiet=false
		if not quiet:continue
		var score=(h[2]-p.y)-absf(p.y-r.camps[k].p.y)*.08
		if best.has(k) and score<=scores[k]:continue
		# Look for an exposed low lip a little way up from the bottom.
		# A real interaction ray must reach the object from the hollow.
		var selected=Vector3.INF
		var worth=-1000.
		for side in [X,Z,-X,-Z,(X-Z).normalized(),(Z-X).normalized()]:
			for span in [.86,1.18]:
				var at=p+side*span
				var q=r.point(at.x,at.z)
				if q.y<p.y-.23 or q.y>p.y+1.04 or r.upper_floor(q)>q.y+.04 or r.roof(q)<q.y+1.92:continue
				if not preload("res://lan_paths.gd").hands(r,p,q):continue
				var price=span+r.normal_at(q.x,q.z).y*.68-absf(q.y-p.y-.45)*1.55
				if price>worth:
					worth=price
					selected=q
		if not selected.is_finite():continue
		scores[k]=score
		best[k]=[selected,p]
	for k in best:
		var spot=best[k][0]
		var item=3 if r.zone in [3,4,7] else 20
		var id=_add(r,spot,item,k,771)
		sheltered.append([id,best[k][1]])

const X=Vector3.RIGHT
const Z=Vector3.BACK
func _add(r,p:Vector3,item:int,part:int,salt=0):
	var id=r.tiles.size()
	r.tiles.append({"id":id,"p":p,"rx":1.24,"rz":1.24,"row":r.row_of(p.z),
		"lane":3,"kind":"shelf","item":item,"phase":0.,"seed":r.terrain_seed+part*353+salt,
		"sign":false,"bridge":false})
	supplements.append(id)
	return id

func _provisions(r):
	var best={}
	for a in pockets:
		var part=a.part
		if a.rise<16. or a.width<5:continue
		if not best.has(part) or absf(a.lift-8.)<absf(best[part].lift-8.):best[part]=a
	var tally=0
	for part in best:
		var a=best[part]
		var p=r.point(a.p.x,a.p.z)
		var can_help=true
		for t in r.tiles:
			if t.item and t.p.distance_squared_to(p)<10.*10.:can_help=false
		if not can_help or r.roof(p)<p.y+2.1 or r.footing(p).y<.89:continue
		var item=20 if r.base_weather==2 or r.zone in [2,3] else (2 if a.rise>23. else 21)
		if a.rise>34. and item!=20:item=21
		_add(r,p,item,part)
		tally+=1
		if tally>=2:break
	_pocket_gear(r)
	if not supplements.is_empty():r._rebuild_cache()

# A little cloud fruit at the mouth of a sunken bowl. Skip filled basins,
# the main slope, nearby loot, and any chamber without an open sky. This is
# a single ordinary item. No detection of the player's need or their route.
func _windfalls(r):
	var reserved={}
	deep.sort_custom(func(a,b):return a.depth>b.depth)
	for spot in deep:
		var p=spot.p
		if absf(p.x)>77. or absf(r.height_at(p.x,p.z)-p.y)>.1:continue
		var part=r._area(-p.z)
		if reserved.has(part) or r.walls[part].has("basin_kind") or r.zone in [3,7,9]:continue
		if p.y<r.camps[part].p.y-12. or p.y>r.camps[part+1].p.y+3. or (r.shore() and p.y<2.):continue
		if r.upper_floor(p)>p.y+.04 or r.roof(p)-p.y<22.:continue
		var empty=true
		for t in r.tiles:
			if t.item and t.p.distance_squared_to(p)<14.*14.:
				empty=false
				break
		if not empty:continue
		var best=-INF
		var choice=Vector3.INF
		for radius in [.79,1.06,1.31,1.57]:
			for i in 20:
				var q=p+X.rotated(V,i*TAU/20.)*radius
				q=r.point(q.x,q.z)
				if q.y<p.y-.08 or q.y>p.y+1.1 or r.upper_floor(q)>q.y+.05 or r.roof(q)<q.y+2.3:continue
				var slope=r.footing(q).y
				if p.distance_squared_to(q)>1.67**2 or slope<.62 or not preload("res://lan_paths.gd").hands(r,p,q):continue
				var score=slope-.83*absf(q.y-p.y-.53)+radius*.25
				if score>best:
					best=score
					choice=q
		if not choice.is_finite():continue
		var id=_add(r,choice,47,part,1401+spot.i)
		r.tiles[id]["windfall"]=true
		sheltered.append([id,p])
		reserved[part]=true

func carve(j):
	var r=j.r
	if not r.has_meta("solo_field") or r.has_meta("wind_cut"):return
	stride=r.STRIDE
	x0=r.X0
	z0=r.Z0
	last_row=r.NZ
	cell=r.CELL
	heights=r.values.duplicate()
	random.seed=r.terrain_seed*27211+1997
	_reserve(j)
	var faults=preload("res://wind_fault.gd").new().break_up(r,self)
	_headland(r)
	var buffer=protected
	protected=fixed
	for p in headlands:_protect(p,10.)
	_talus(r)
	var bank=preload("res://wind_wash.gd").new()
	bank.settle(r,self)
	protected=buffer
	for k in 4:
		random.seed=r.terrain_seed*27211+1997+k*7591
		_rest(r,k)
	r.values=heights
	_provisions(r)
	bank.scatter(r,self)
	_windfalls(r)
	if not supplements.is_empty():r._rebuild_cache()
	r.set_meta("wind_cut",{"faults":faults,"steps":pockets,"talus":scree,"ridges":headlands,"sheltered":sheltered,"loot":supplements,"changed":changed})
