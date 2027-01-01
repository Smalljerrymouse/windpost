extends "res://world.gd"
var seasons=preload("res://seasons_weather.gd").new()
## Full mountain environment. This scene owns no terrain collisions; the
## field mesh and player share the height sampler supplied by the route.
const Woods=preload("res://massif_green.gd")
const Climate=preload("res://massif_climate.gd")
var climate=Climate.new()
var natural=preload("res://natural_rock.gd").new()
var air=preload("res://natural_sky.gd").new()
var beds=preload("res://natural_beds.gd").new()
var patches=preload("res://natural_features.gd").new()
var rims=preload("res://natural_rim.gd").new()
var fronts=preload("res://massif_fronts.gd").new()
var zone:int
var foliage=Woods.new()
var layout_code:int
var layout_stage:int
var trunks=[]
var reserved=[]
var geology_mat:ShaderMaterial
var horizon=preload("res://massif_horizon.gd").new()
var tide
var lighthouse
var arrival=preload("res://massif_arrival.gd").new()
var beach
var stations=preload("res://massif_camps.gd").new()
var shade_requests=[]
var fire_nodes=[]
var camp_flora_mat:ShaderMaterial
var stoves={}
var station_frames={}
var mail_floats=preload("res://station_float.gd").new()
var lee=preload("res://lee_verge.gd").new()
var wind_silk=preload("res://wind_silk.gd").new()
var bluffs=[]
var basins=[]
var side_seed=FastNoiseLite.new()
var high_range=Vector2(34,304)
var low_range=Vector2(24,216)

func haze_span(low:bool):
	return horizon.span(low_range if low else high_range)

func build(ridge):
	route=ridge
	biome=route.biome
	zone=route.zone if route.zone>=0 and route.zone%6==biome else biome
	# Relay codes and subsequent laps may use the same verified terrain.
	# Bake the environment from the source chart, never the session number.
	layout_code=route.CHART_ID+route.expedition_index if route.from_atlas else route.code
	layout_stage=route.biome if route.from_atlas else route.stage
	rng.seed=layout_code*3749+layout_stage*87179+618
	side_seed.seed=int(rng.randi()%2147483647)
	side_seed.frequency=0.047
	side_seed.fractal_octaves=3
	for s in Climate.PAINTS[zone]: pal.append(Color(s))
	if route.shore():
		high_range=Vector2(12,route.DEPTH+125.)
		low_range=Vector2(12,route.DEPTH+93.)
	if zone in [1,7,9]: sun_position=Vector3(0.64,0.93,-0.77).normalized()
	elif biome==5: sun_position=Vector3(0.49,0.314,-1).normalized()
	elif biome==4: sun_position=Vector3(-0.6,0.48,-1).normalized()
	else: sun_position=Vector3(0.53,0.51,-1.0).normalized()
	_setup_environment()
	air.install(self)
	sky_ink.set_shader_parameter("night",1.0 if zone==4 else 0.0)
	if zone in [9,10]:
		sky_ink.set_shader_parameter("sun_col",_rgb(Color("ffb35d" if zone==9 else "c6ebff")))
	geology_mat=terrain_mat.duplicate()
	if route.shore():
		var source=preload("res://shader_depot.gd").take(MAT_CODE.replace("smoothstep(haze.x,haze.y,d)*0.91","(0.145*smoothstep(14.0,135.0,d)+0.56*smoothstep(19.0,haze.y-56.,d))"))
		geology_mat.shader=source
		geology_mat.set_shader_parameter("mist",_rgb(pal[2]))
	geology_mat.set_shader_parameter("haze",high_range)
	terrain_mat.set_shader_parameter("haze",high_range)
	pm.set_shader_parameter("haze",high_range)
	backdrop_mat.set_shader_parameter("haze",Vector2(855,951))
	panorama=_group("Cirque")
	mid=_group("Wildlands")
	near_clouds=_group("SeaOfClouds")
	fog_sea=_group("RisingFront")
	extras=_group("MailOverlook")
	animations=_group("Breeze")
	points=_group("Weather")
	horizon.build(self)
	_bluffs()
	if route.shore():
		tide=preload("res://massif_tide.gd").new()
		tide.build(self)
		beach=preload("res://massif_shore.gd").new()
		beach.build(self)
	if route.shore() or biome==5:
		lighthouse=preload("res://massif_lighthouse.gd").new()
		lighthouse.build(self)
	if route.get("grottes")!=null:
		for q in route.grottes.roofs:
			reserved.append([q.p,q.radius+1.8])
	if route.living!=null:
		for patch in route.living.keepouts:reserved.append(patch)
	if route.get("tors")!=null:
		for block in route.tors.list:
			reserved.append([block.center,block.bound+.65])
	# Skip the bed between the islands even before the water and stepping
	# stones have been built. A scattering of the usual ground foliage
	# above the falls would signal a safe landing to a jumping player.
	for k in route.walls.size():
		var wall=route.walls[k]
		if not wall.has("basin_kind"):continue
		var box=Rect2(-119.,11.-route.segment_z[k+1],238.,route.segment_z[k+1]-route.segment_z[k]-22.)
		basins.append([box,wall.get("water",-9999.)])
		for pad in wall.get("islands",[]):
			reserved.append([pad.p,maxf(pad.rx,pad.rz)+2.04])
	stations.setup(self)
	_stations()
	climate.install(self)
	places=preload("res://massif_places.gd").new()
	places.install(self)
	arrival.install(self)
	places.prepare_flight()
	fronts.install(self)
	wind_silk.install(self)
	lee.install(self)
	preload("res://wind_pear.gd").install(self)
	stations.finish(self)
	foliage.install(self)
	natural.install(self)
	beds.install(self)
	patches.install(self)
	rims.build(self)
	seasons.install(self)
	if horizon.storm_mat:
		horizon.storm_mat.set_shader_parameter("billows",sky_ink.get_shader_parameter("turbulence"))
	# Install the exact same obstacles on the host and every client before
	# the first movement or camera update. Quality only changes rendering.
	route.register_forest(trunks)
	tick(0,0,Vector3.ZERO,{},-9999,preload("res://field_quality.gd").applied_low())

func in_basin(x:float,z:float,margin:float=0.)->bool:
	for basin in basins:
		if basin[0].grow(margin).has_point(Vector2(x,z)):return true
	return false

func path_near(x:float,z:float,d:float)->bool:
	var prev=Vector2.ZERO
	var at=Vector2(x,z)
	for q in route.safe_line:
		if not route.rugged and prev.y<z-d: break
		var next=Vector2(q.x,q.z)
		if minf(q.z,prev.y)<z+d and maxf(q.z,prev.y)>z-d and at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,prev,next))<d*d: return true
		prev=next
	return false

func _beacon(m,p:Vector3,h:float):
	# Keep the inhabited weather masts. A full-size tower on a separate
	# foundation leaves the centre of the summit camp clear in both directions.
	if h>9.0: super._beacon(m,p,h)

func _camp_mast(t):
	if t.row==0: return t.p+Vector3(4.37,0,-0.81)
	return super._camp_mast(t)

func _tree(m,p:Vector3,h:float,light:Color,dark:Color,snow:bool=false,hero:bool=false):
	if p.z> -6.0:
		p.x+=signf(p.x)*1.13
		p.z-=0.41
	if zone>=6:
		var model=MeshBatch.new()
		preload("res://massif_botany.gd").plant(model,zone,0 if p.x<=_camp_origin_x else 1,pal)
		for v in model.vertices: m.vertices.append(p+v*h)
		m.colors.append_array(model.colors)
	elif biome==0 or biome==3:
		super._tree(m,p,h,light,dark,snow,hero)
	else:
		stations.emblem(m,p,h)
	shade_requests.append([p,h*0.65,true])

func _print_shadow(_m,p:Vector3,rx:float,rz:float,_ground:Color,_opacity:float=0.38):
	shade_requests.append([p,maxf(rx,rz)*1.36,false])

func _meadow(m,p:Vector3,ground:Color):
	stations.grounds(m,p,ground)

func _token(m,color:Color):
	preload("res://depot_mail.gd").pennant(m,color)

func _landing_parcel(m,p:Vector3,s:float,card:Color):
	preload("res://depot_mail.gd").parcel(m,p,s,card,1)

func _parcel(m,p:Vector3,s:float,card:Color):
	preload("res://depot_mail.gd").parcel(m,p,s,card,0)

func _station_angle(t)->float:
	return preload("res://tide_arrival.gd").station_yaw(route,t)

var _camp_origin_x=0.0

func _stations():
	for t in route.camps:
		if route.shore() and t.row==0: continue
		rng.seed=123407+layout_code*29+t.row*107
		var turn=Basis(U,_station_angle(t))
		var frame=Transform3D(turn,t.p-turn*t.p)
		station_frames[t.row]=frame
		stations.frame=frame
		var stamps=shade_requests.size()
		var large=MeshBatch.new()
		var fine=MeshBatch.new()
		_camp_origin_x=t.p.x
		stations.kit(self,large,fine,t)
		if not flames.back()[0].has_meta("fire_mat"):
			flames.back()[0].material_override=geology_mat
		fabric.back()[0].material_override=pm
		flames.back()[0].position=frame*flames.back()[0].position
		stoves[t.id]=flames.back()[0].position-U*.14
		fabric.back()[0].position=frame*fabric.back()[0].position
		if t.row>0 and route.has_meta("solo_field"):
			mail_floats.attach(self,fabric.back()[0].position+U*.17,t.phase)
		for i in range(stamps,shade_requests.size()):
			shade_requests[i][0]=frame*shade_requests[i][0]
		var place=large.emit(self,pm,"PostStation")
		place.transform=frame
		if camp_flora_mat==null:
			camp_flora_mat=preload("res://flora_craft.gd").flora_material(self,zone)
		# Gusts bend tips by height above this camp, not altitude. Keep the
		# identical world-space footprint by restoring the origin after batching.
		fine.vertices=Transform3D(Basis.IDENTITY,-t.p)*fine.vertices
		var field=fine.emit(self,camp_flora_mat,"CampFlowers")
		field.transform=Transform3D(turn,t.p)
		field.extra_cull_margin=.22
		fire_nodes.append([place,field,t.p])
		# Two wind pennants at later stations. Leave the central approach clear.
		if t.row>0:
			var flag=MeshBatch.new()
			var start:Vector3=t.p+Vector3(-3.6,0,1.55)
			var end:Vector3=t.p+Vector3(-3.45,0,-1.82)
			flag.pole(start,start+U*2.28,0.061,0.055,WOOD)
			flag.pole(end,end+U*2.65,0.061,0.055,WOOD)
			var origin=start+U*2.27
			var destination=end+U*2.63
			for k in range(7):
				var a=origin.lerp(destination,k/7.0)-U*0.29*sin(k*PI/7)
				var b=origin.lerp(destination,(k+1)/7.0)-U*0.29*sin((k+1)*PI/7)
				flag.pole(a,b,0.018,0.018,WOOD,4,false)
				preload("res://depot_mail.gd").garland(flag,a,b,ORANGE if k%2 else CREAM,k)
			var pennants=flag.emit(self,pm,"Pennants")
			pennants.transform=frame
	stations.frame=Transform3D.IDENTITY

func aims_at_stove(cam:Camera3D,point:Vector2,ground:int)->bool:
	if not stoves.has(ground):return false
	var target=stoves[ground]+U*.76
	if cam.is_position_behind(target):return false
	var eye=cam.project_ray_origin(point)
	var ray=cam.project_ray_normal(point)
	# A low tap on the fire works as well as the lid and both handles.
	var local=eye-stoves[ground]
	var basin=AABB(Vector3(-.46,.56,-.39),Vector3(.92,.56,.78))
	var fire=AABB(Vector3(-.39,.08,-.37),Vector3(.78,.50,.74))
	return basin.intersects_segment(local,local+ray*12.)!=null or fire.intersects_segment(local,local+ray*12.)!=null

func _bluffs():
	# Match the boundary lattice point for point. The second ring catches
	# the broken sunlit lip; the last two meet below the cloud deck.
	var left=route.X0
	var right=left+route.NX*route.CELL
	var south=route.Z0
	var north=south-route.NZ*route.CELL
	var limits=[Vector2(left,south),Vector2(right,south),Vector2(right,north),Vector2(left,north)]
	for side in range(4):
		var a=limits[side]
		var b=limits[(side+1)%4]
		var count=roundi(a.distance_to(b)/route.CELL)
		var old=[]
		var m=MeshBatch.new()
		var distant=MeshBatch.new()
		for i in range(count+1):
			var v=a.lerp(b,float(i)/count)
			if i==count: v=b
			var top=Vector3(v.x,route.height_at(v.x,v.y),v.y)
			var n=Vector3(v.x-(left+right)*.5,0,v.y-(north+south)*.5).normalized()
			var d=side_seed.get_noise_2d(v.x,v.y)
			var foot=top*Vector3(1,0,1)-U*119
			var shift=side_seed.get_noise_2d(v.x*3,v.y*3)
			var points_on_face=[
				top,
				top+n*(0.44+shift*0.37)-U*(0.67+d*0.41),
				top+n*(1.34+d*2.6)-U*(5.4+shift*3.35),
				top+n*(3.6+d*7.1)-U*(19.0+d*9.0),
				top.lerp(foot,0.5)+n*(21+d*31),
				foot+n*(68+22*d)
			]
			if old:
				var exposed=clampf(0.43+d*0.76+shift*0.36+0.25*n.dot(Vector3(0.9,0,0.4)),0.07,0.9)
				var cliff=pal[6].lerp(pal[5],exposed)
				var rim=pal[7].lerp(cliff,0.49)
				var tint=[rim,cliff*0.94,cliff*0.85,cliff,pal[6],pal[3]]
				distant.band(old[0],points_on_face[0],points_on_face[3],old[3],rim,cliff)
				distant.band(old[3],points_on_face[3],points_on_face[5],old[5],cliff,pal[3])
				for j in range(5):
					var high=tint[j]
					var low=tint[j+1]
					var s=1.0+(d*0.18+shift*0.16)
					m.wash(old[j],points_on_face[j],points_on_face[j+1],high,high,low)
					m.wash(old[j],old[j+1],points_on_face[j+1],high*s,low*s,low*s)
			if i==count or i%76==75 or i==0:
				distant.tri(points_on_face[0],points_on_face[1],points_on_face[2],pal[6])
				distant.tri(points_on_face[0],points_on_face[2],points_on_face[3],pal[6])
				distant.tri(points_on_face[3],points_on_face[4],points_on_face[5],pal[6])
			old=points_on_face
			if i%76==75 or i==count:
				var detailed=m.emit(self,geology_mat,"OuterCrag")
				var simplified=distant.emit(self,geology_mat,"DistantCrag")
				var focus:Vector3=top-Vector3(b.x-a.x,0,b.y-a.y).normalized()*49.0
				bluffs.append([detailed,simplified,focus])
				m=MeshBatch.new()
				distant=MeshBatch.new()

func tick(dt:float, clock:float, player_pos:Vector3, _fallen:Dictionary, fog_height:float, low:bool):
	elapsed=maxf(clock,0.0)
	var gust=route.wind(clock)
	mail_floats.fly(elapsed,gust)
	wind_silk.fly(elapsed,player_pos,low)
	lee.tick(elapsed,player_pos,gust,low)
	if horizon.set_air_gap(player_pos.y-fog_height,terrain_mat):climate.refresh_air()
	climate.tick(self,dt,elapsed,player_pos,gust,low)
	var span=haze_span(low)
	horizon.tick(elapsed,low)
	fronts.tick(elapsed,player_pos,low)
	if lighthouse: lighthouse.tick(elapsed,player_pos,low)
	if tide:
		var sea=route.sea_level(clock)
		tide.tick(clock,sea,low)
		beach.tick(elapsed,player_pos,low)
		terrain_mat.set_shader_parameter("sea",sea)
	if low!=last_low_quality:
		last_low_quality=low
		for mat in [geology_mat,terrain_mat,pm]: mat.set_shader_parameter("haze",span)
	places.tick(elapsed,player_pos,low)
	stations.tick(elapsed,low)
	stations.select_detail(player_pos,low)
	arrival.tick(elapsed,player_pos,low)
	panorama.position=player_pos*Vector3(0.93,0.0 if route.shore() else 0.59,0.93)
	near_clouds.position=player_pos*Vector3(0.84,0.137,0.84)
	# Keep the distant vapour beneath the playable flood even from high
	# summits. In the floating range, the first basin starts below sea level.
	if zone in [8,9,10]:
		near_clouds.position.y=minf(near_clouds.position.y,-25. if zone==10 else 1.9)
	near_clouds.rotation.y=elapsed*0.00071
	fog_sea.visible=horizon.storm_mat!=null and is_finite(fog_height) and fog_height!=-9999.
	if fog_sea.visible:
		fog_sea.position=Vector3(player_pos.x,fog_height,player_pos.z)
		horizon.front(clock,player_pos.y-fog_height,low)
	var cliff_limit=7056.0 if low else 17424.0
	for pair in bluffs:
		var close=pair[2].distance_squared_to(player_pos)<cliff_limit
		pair[0].visible=close
		pair[1].visible=not close
	foliage.tick(elapsed,gust,low,span,player_pos)
	natural.tick(self,low)
	air.tick(self,elapsed,natural.quality)
	beds.tick(self,player_pos,elapsed,low,gust)
	patches.tick(self,player_pos,elapsed,low)
	rims.tick(self,elapsed,gust)
	if camp_flora_mat!=null:
		camp_flora_mat.set_shader_parameter("phase",elapsed)
		camp_flora_mat.set_shader_parameter("gust",gust)
		camp_flora_mat.set_shader_parameter("mist",geology_mat.get_shader_parameter("mist"))
		camp_flora_mat.set_shader_parameter("daylight",geology_mat.get_shader_parameter("daylight"))
		camp_flora_mat.set_shader_parameter("haze",span)
	seasons.tick(self,dt,elapsed,player_pos,gust,low)
	for e in fire_nodes:
		var d=player_pos.distance_squared_to(e[2])
		e[0].visible=d<(22500 if low else 51529)
		e[1].visible=d<(1296 if low else 5329)
	for e in flames:
		var fire=e[0]
		fire.visible=player_pos.distance_squared_to(fire.position)<(5625 if low else 20164)
		if not fire.visible: continue
		if fire.has_meta("fire_mat"):
			var fm:ShaderMaterial=fire.get_meta("fire_mat")
			fm.set_shader_parameter("phase",elapsed+e[1])
			fm.set_shader_parameter("wind",clampf(gust*0.45,-1.2,1.2))
		else:
			fire.scale.y=0.84+0.14*sin(elapsed*9.8+e[1])+0.06*cos(elapsed*15.4)
			fire.rotation.y=elapsed*1.68
	for e in fabric:
		e[0].visible=player_pos.distance_squared_to(e[0].position)<(22500 if low else 51529)
		if not e[0].visible: continue
		var turn=PI*(1.0-smoothstep(-0.53,0.53,gust)) if (route.weather in [1,8,9] or route.stage>=5) and route.mode!=0 else 0.0
		e[0].rotation.y=turn+0.23*sin(4.1*elapsed+e[1])+0.17
		e[0].rotation.z=0.081*sin(7.0*elapsed+e[1])
