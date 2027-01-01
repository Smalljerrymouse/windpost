extends RefCounted
## A narrow band of hard stone exposed on a taller, softer face. The shoe
## edge can take some load while both hands remain on the parent polygon.
## It isn't a platform, a save point, or a way to catch a free fall.
const H=Vector3(1,0,1)
const U=Vector3.UP
const Holds=preload("res://climb_holds.gd")
const TOE=.183
const TOL=.178
var grip_points=[Vector3.INF,Vector3.INF]
var grip_count=0
var dice=RandomNumberGenerator.new()

func _open(r,rock,p:Vector3,out:Vector3)->bool:
	var a=p+out*.048-U*TOE
	if r.height_at(a.x,a.z)>a.y-1.18 or r.upper_floor(a)>a.y-1.18:return false
	if r.roof(a)<a.y+2.34:return false
	var body=a+out*.41
	if r.height_at(body.x,body.z)>body.y-.22 or r.upper_floor(body)>body.y-.23 or r.roof(body)<body.y+2.1:return false
	if not Holds.edge(self,r,rock,a) or grip_count!=2:return false
	return rock.outward.dot(out)>.98

func _test(r,stone,i:int,offers:Array):
	var ring=stone.edge
	var a=ring[i]
	var b=ring[(i+1)%ring.size()]
	var m:Vector3=stone.top[a]
	var n:Vector3=stone.top[b]
	var width=((n-m)*H).length()
	if width<1.7:return
	var side=((n-m)*H)/width
	var out=Vector3(-side.z,0,side.x)
	if out.z<-.58:return
	var at=dice.randf_range(.405,.595)
	var lip=m.lerp(n,at)
	var half=minf(dice.randf_range(.88,1.92),width*minf(at,1.-at)-.12)
	if half<.69:return
	var mouth=lip+out*.38
	var foot=maxf(r.height_at(mouth.x,mouth.z),lerpf(stone.bottom[a].y,stone.bottom[b].y,at)-.69)
	var height=lip.y-foot
	if height<9.1:return
	var t=r._area(-lip.z)
	if r.walls[t].has("basin_kind") or -lip.z<r.segment_z[t]+7. or -lip.z>r.segment_z[t+1]-7.:return
	# When one shelf masks a second, test the little open window BETWEEN
	# them. Never assume the highest polygon in the column can be stood on.
	var options=[clampf(height*dice.randf_range(.44,.67),5.1,10.4)]
	if height>16.:options.append(height-dice.randf_range(5.7,9.8))
	if height>23.:options.append(height*dice.randf_range(.4,.64))
	for h in options:
		var p=Vector3(lip.x,foot+h,lip.z)
		if not _open(r,stone,p,out):continue
		var base=maxf(r.height_at(mouth.x,mouth.z),r.upper_floor(p+out*.35))
		var rise=p.y-base
		if rise<3.2:continue
		if not _open(r,stone,p+side*half*.78,out) or not _open(r,stone,p-side*half*.78,out):continue
		var merit=1.86*out.z+half*.75-absf(rise-8.2)*.096+dice.randf_range(0.,1.5)
		offers.append({"p":p,"out":out,"side":side,"half":half,"rise":rise,"edge":stone.idx,
			"rank":merit,"part":t})
		break

# Find short exposed contours crossing steep facets at the foot of the
# tall cliffs. A hold on a separate polygon cannot support a hillside.
# Rather than scattering fixed steps, look for a steep run with enough
# rise before the first easy ground. Select its hard layer in world space.
func _section(r,k,x,z,end,score,field):
	var span=end-z
	var rise=field[end*r.STRIDE+x]-field[z*r.STRIDE+x]
	if rise<8.85 or span<2:return
	var x0=r.X0+r.CELL*x
	var foot=field[z*r.STRIDE+x]
	var budget=1 if rise<18. else 2 if rise<27. else 3
	for layer in range(budget):
		var level=foot+dice.randf_range(5.15,8.84)+layer*dice.randf_range(5.3,7.9)
		if level>=foot+rise-1.6 or level<r.camps[k].p.y-6. or level>r.camps[k+1].p.y+4.:continue
		var step=z
		while step<end and field[(step+1)*r.STRIDE+x]<level:step+=1
		if step>=end:continue
		var bottom=field[step*r.STRIDE+x]
		var h=field[(step+1)*r.STRIDE+x]-bottom
		if h<1.85:continue
		var p=Vector3(x0,level,r.Z0-(step+clampf((level-bottom)/h,.0,1.))*r.CELL)
		var n=r.normal_at(p.x,p.z)
		if n.y>.63 or n.z<.41 or n.y<.04:continue
		var merit=clampf(rise,9.,21.)*.17-absf(x0)*.018+n.z*.83+dice.randf_range(0.,2.4)
		if absf(x0)<40.:merit+=.46
		score.append([merit,p,n,level-foot])

func _bedrock(r):
	var v=r.values
	var s=r.STRIDE
	var first=ceili((-86.-r.X0)/r.CELL)
	var last=floori((86.-r.X0)/r.CELL)
	var stems=[]
	var cols={}
	for k in 4:
		if r.walls[k].has("basin_kind"):continue
		var offers=[]
		var start=ceili((r.segment_z[k]+r.Z0+11.)/r.CELL)
		var finish=floori((r.segment_z[k+1]+r.Z0-8.)/r.CELL)
		for x in range(first,last):
			var low=start
			var h=v[start*s+x]
			for z in range(start+1,finish+1):
				var now=v[z*s+x]
				if now-h<1.38:
					if z-low>2:_section(r,k,x,low,z-1,offers,v)
					low=z
				h=now
			if finish-low>1:_section(r,k,x,low,finish,offers,v)
		offers.sort_custom(func(a,b):return a[0]>b[0])
		var quota=clampi(ceili(r.segment_y[k]*.54),12,51)
		var used=0
		for offer in offers:
			if used>=quota:break
			var p=offer[1]
			if r.upper_floor(p)>p.y-.38 or r.roof(p)<p.y+2.5:continue
			var near=false
			for a in stems:
				if a.p.distance_squared_to(p)<39.:
					near=true
					break
			if near:continue
			var n=offer[2]
			var out=(n*H).normalized()
			var right=U.cross(out)
			var middle=p+out*(TOE*n.y/n.dot(out))
			var foot=r.point(middle.x,middle.z)
			# The step and the shoes can straddle a triangle crease. If the
			# lower face twists away the courier cannot bear weight here.
			# Use the same angle test as the actual stance and try the next
			# contour instead of advertising a false place to rest.
			var toe_face=r.footing(foot)
			if (toe_face*H).normalized().dot(out)<.57 or toe_face.y>.71:continue
			if r.upper_floor(foot)>foot.y or r.roof(foot)<foot.y+1.65:continue
			if absf(foot.y-p.y+TOE)>.066 or not Holds.slope(self,r,foot,null) or grip_count!=2:continue
			var list=[p]
			for sign_ in [-1.,1.]:
				var last_point=p
				var branch=[]
				for i in 5:
					var b=last_point+right*.294*sign_
					for j in 3:
						var dy=r.height_at(b.x,b.z)-p.y
						if absf(dy)<.011:break
						var norm=r.normal_at(b.x,b.z)
						if norm.y>.69 or norm.dot(out)<.59:break
						b+=out*clampf(norm.y*dy/norm.dot(out),-.131,.131)
					var normal=r.normal_at(b.x,b.z)
					if normal.y>.69 or normal.dot(out)<.62 or b.distance_to(last_point)>.39 or absf(r.height_at(b.x,b.z)-p.y)>.028:break
					if r.roof(b)<p.y+1.92 or r.upper_floor(b)>p.y-.12:break
					var mid=b.lerp(last_point,.5)
					if absf(r.height_at(mid.x,mid.z)-p.y)>.135:break
					branch.append(b)
					last_point=b
				if branch.size()<2:
					list.clear()
					break
				if sign_<0.:
					branch.reverse()
					branch.append_array(list)
					list=branch
				else:list.append_array(branch)
			if list.size()<6:continue
			var shelf={"p":p,"out":out,"side":right,"line":list,"part":k,"rise":offer[3],"foot":foot}
			stems.append(shelf)
			for row in range(floori(-p.z/4.)-1,floori(-p.z/4.)+2):
				if not cols.has(row):cols[row]=[]
				cols[row].append(shelf)
			used+=1
	r.set_meta("wind_veins",stems)
	r.set_meta("vein_rows",cols)

static func hillside(a,r,dt):
	if not a.solo_footwork or a.grip_count!=2 or a.exhausted or a.wall<0 or a.tor_grip>=0 or a.p.y<a.fog_floor:return false
	if not r.has_meta("vein_rows"):return false
	var rows=r.get_meta("vein_rows")
	for s in rows.get(floori(-a.p.z/4.),[]):
		if absf(a.p.y+TOE-s.p.y)>.204 or a.p.distance_squared_to(s.p)>3.5:continue
		if a.slope_dir.dot(s.out)>-.57:continue
		for i in range(1,s.line.size()-1):
			var q=s.line[i]
			var v=a.p-q
			if absf(v.dot(s.side))>.204 or absf(v.dot(s.out))>.29:continue
			if a.p.distance_squared_to(q)>.217:continue
			return _recover(a,s.p.y,dt)
	return false

static func _recover(a,y,dt):
	a.toe_level=y
	a.toe_seconds+=dt
	if a.toe_seconds>.29:
		# Weight transfer gives about one short pitch, never a full bar.
		var cap=minf(56.,a.max_stam()*.78)
		if a.stam<cap:a.stam=minf(cap,a.stam+dt*(13. if a.powder>0. else 10.5))
	return true

func lay(r):
	if not r.has_meta("solo_field") or r.has_meta("wind_seams"):return
	dice.seed=r.terrain_seed*5237+786
	_bedrock(r)
	if r.tors==null:return
	dice.seed=r.terrain_seed*739+3119
	var choices=[]
	for rock in r.tors.list:
		if rock.bound<2.6 or r.tors.tags[rock.idx]!="rock":continue
		for i in rock.edge.size():_test(r,rock,i,choices)
	choices.sort_custom(func(a,b):return a.rank>b.rank)
	var rows={}
	var count=[0,0,0,0]
	var picked=[]
	for offer in choices:
		if count[offer.part]>=65:continue
		var id=offer.edge
		if rows.has(id) and rows[id].size()>=3:continue
		var near=false
		for s in picked:
			if s.p.distance_squared_to(offer.p)<29.:
				near=true
				break
		if near:continue
		var limit=rows.get(id,[])
		limit.append(offer)
		rows[id]=limit
		picked.append(offer)
		count[offer.part]+=1
	r.set_meta("wind_seams",rows)

# Only a planted, neutral grip may transfer weight to the feet. A real
# input, a one-hand catch or leaving the band immediately ends the rest.
static func settle(a,r,dt)->bool:
	if not a.solo_footwork or a.grip_count!=2 or a.exhausted or a.wall<0 or a.tor_grip<0:return false
	if not r.has_meta("wind_seams") or a.p.y<a.fog_floor:return false
	var groups=r.get_meta("wind_seams")
	if not groups.has(a.tor_grip):return false
	for s in groups[a.tor_grip]:
		var d=a.p-s.p
		if absf(d.y+TOE)>TOL or absf(d.dot(s.side))>s.half-.28:continue
		if absf(d.dot(s.out)-.048)>.033 or a.slope_dir.dot(s.out)>-.975:continue
		return _recover(a,s.p.y,dt)
	return false
