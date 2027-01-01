extends Node3D
## The brass-and-glass liner, local waterline -10 m, forward along -Z.
## A scenery-only vessel uses the same hull and superstructure, waterline 0.
const Museum=preload("res://deck_museum.gd")
const Garden=preload("res://packet_garden.gd")
const Fit=preload("res://deck_fittings.gd")
const Mirror=preload("res://deck_mirror.gd")
const Lobby=preload("res://deck_lobby.gd")
const Art=preload("res://deck_art.gd")
const Sea=preload("res://deck_sea.gd")
const Deck=preload("res://deck.gd")
const IVORY=Art.IVORY
const HULL=Art.HULL
const INK=Art.INK
const RIM=Art.RIM
const BRASS=Art.BRASS
const WOOD=Art.WOOD
const LAGOON=Art.LAGOON
const JADE=Art.JADE
const ROSE=Art.ROSE
const GLASS=Art.GLASS
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const Vessel=preload("res://packet_hull.gd")
const Lido=preload("res://packet_lido.gd")
const Bridge=preload("res://packet_bridge.gd")
const Flags=preload("res://packet_flags.gd")
const Office=preload("res://packet_office.gd")
const Craft=preload("res://packet_craft.gd")
const Arcade=preload("res://packet_arcade.gd")
const Paint=preload("res://packet_paint.gd")
const Forms=preload("res://packet_forms.gd")
var forms
var finish
var silver:ShaderMaterial
var bell_chasing:MeshInstance3D
var canvas:ShaderMaterial
var hull_shell:MeshInstance3D
var route
var sea
var ship:Node3D
var opaque:ShaderMaterial
var clear:ShaderMaterial
var wood_mat:ShaderMaterial
var flat:ShaderMaterial
var shade:StandardMaterial3D
var shoals=false
var museum:Node3D
var journal
func show_achievements(book):
	journal=book
	if is_instance_valid(museum): museum.show_achievements(book)

var buoys=[]
var pool_mail:Node3D
var upper_ornaments=[]
var indoors=false
var on_landing=false

func build(r,harbour=null):
	route=r
	sea=harbour if harbour!=null else preload("res://packet_harbour.gd").new()
	sea.name="Ocean"
	add_child(sea)
	sea.setup()
	finish=Paint.new()
	opaque=finish.enamel
	clear=finish.prism
	flat=sea.sky_mat
	wood_mat=finish.teak
	_shade()
	ship=Node3D.new()
	ship.name="Promenade"
	add_child(ship)
	canvas=Sea.paint(Flags.CANVAS)
	var casing=preload("res://packet_silver.gd")
	silver=casing.silver()
	var swatches=[opaque,finish.marine,clear,wood_mat,finish.inlay,flat,shade,sea.pool,canvas,silver]
	forms=Forms.acquire(route)
	forms.reuse(swatches+[sea.morning,sea.ocean,sea.birds_mat,sea.dry,sea.glass])
	if forms.pieces.is_empty():
		_structure(false)
		_furnish()
		_stations()
		_sun()
		casing.new().build(self,silver)
		forms.remember(self,swatches)
	else:
		forms.instance(self,swatches)
	bell_chasing=ship.get_node("BellChasing")
	Vessel.paint_name(hull_shell)
	for part in ship.get_children():
		if part.name not in [&"Hull",&"Teak"]: upper_ornaments.append(part)
	if harbour!=null:
		harbour.facade(self)
		return
	museum=Museum.new()
	museum.name="Museum"
	ship.add_child(museum)
	museum.build(route,sea.dry,sea.glass,flat)
	var stairs=museum.get_node_or_null("HonourStairs")
	if stairs is MeshInstance3D:stairs.material_override=opaque
	if journal: museum.show_achievements(journal)

func build_wreck():
	route=Deck.new()
	route.build(1,-1,1)
	shoals=true
	opaque=Sea.paint(Sea.CLOUD)
	flat=opaque
	wood_mat=opaque
	clear=Sea.paint(Sea.GLASS)
	_shade()
	ship=Node3D.new()
	ship.name="OceanLiner"
	ship.position.y=10
	add_child(ship)
	_structure(true)
	var wreckage=preload("res://deck_wreck.gd").new()
	wreckage.install(ship,opaque,shade)
	return self

func _shade():
	shade=StandardMaterial3D.new()
	shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.vertex_color_use_as_albedo=true
	shade.cull_mode=BaseMaterial3D.CULL_DISABLED
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.render_priority=-2

func _emit(m,material:Material,key:String,cast=false):
	if not shoals and ship.has_node(key):key+="Starboard"
	var node=m.emit(ship,material,key)
	if node!=null and cast and not shoals:
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	return node

func _outline(y:float,w:float,stretch:float=1.0):
	var ring=PackedVector3Array()
	for s in [-1,1]:
		for i in Deck.HULL.size():
			var k=Deck.HULL[i if s<0 else Deck.HULL.size()-1-i]
			ring.append(Vector3(k[1]*s*w,y,(k[0]+14.5)*stretch-14.5))
	return ring

func _structure(detail_off:bool):
	var hull=Art.new() if detail_off else Vessel.new()
	var trim=Art.new() if detail_off else Craft.new()
	var boards=Art.new()
	var glass=Art.new()
	var deck=Art.new()
	if detail_off:
		_wreck_shell(hull)
	else:
		hull.form(route)
	var limits=[Deck.AFT,19.0,14.0,13.6,8.0,Deck.STAIR_HEAD,-12.0,-26.0,-27.6,-31.0,-33.2,-39.0,-47.0,Deck.FORE]
	for i in range(1,limits.size()):
		var z=limits[i-1]
		var z1=limits[i]
		if not detail_off and z in [Deck.STAIR_HEAD,-27.6]:
			_emit(trim,opaque,"QuarterRails" if z>0 else "PromenadeRails")
			trim=Craft.new()
		var y=route._level(0,z)
		var y1=route._level(0,z1)
		var left=route.width_at(z)
		var right=route.width_at(z1)
		var a=Vector3(-left,y,z)
		var b=Vector3(left,y,z)
		var c=Vector3(right,y1,z1)
		var d=Vector3(-right,y1,z1)
		var teak=Color("ce9465")
		if z==-12:
			_pool(boards,trim,glass,detail_off)
		elif z==8.0 and not detail_off:
			for side in [-1,1]:
				var mid=Vector3((Deck.STAIR_X+left)*.5*side,0,(z+z1)*.5)
				boards.surface(mid,left-Deck.STAIR_X,z-z1,teak)
		elif absf(y-y1)<.01:
			boards.quad(a,b,c,d,teak)
		for pair in [[a,d],[c,b]]:
			var p=pair[0]
			var q=pair[1]
			if p.y>0.01 or q.y>0.01:
				hull.band(Vector3(p.x,-.05,p.z),Vector3(q.x,-.05,q.z),q,p,HULL*(.86 if detail_off else .957),HULL)
			var offset=X*signf(p.x)*.20
			var raise=U*.006 if not detail_off else Vector3.ZERO
			trim.quad(p+raise,q+raise,q-offset*2+raise,p-offset*2+raise,IVORY)
			if not (shoals and p.x>0 and z==-12.0):
				trim.rail(p-offset,q-offset,not detail_off)
			trim.pole(p-offset*2,q-offset*2,.043,.043,BRASS,5,false)
	for k in [Deck.FORE,Deck.AFT]:
		var a=Vector3(route.width_at(k),Deck.RISE,k)
		var b=Vector3(-route.width_at(k),Deck.RISE,k)
		hull.band(Vector3(a.x,-.032,k),Vector3(b.x,-.032,k),b,a,HULL*(.79 if detail_off else .944),HULL)
		trim.rail(a,b,not detail_off)
	if detail_off:_wreck_boats(hull)
	else:
		_emit(trim,opaque,"FocslRails")
		trim=Craft.new()
	_stairs(boards,trim,8.0,1.0,detail_off)
	if not detail_off:
		_emit(trim,opaque,"AftSteps")
		trim=Craft.new()
	_stairs(boards,trim,-27.6,-1.0,detail_off)
	if detail_off:
		_atrium(deck,trim,glass,true)
		_stern(deck,trim,glass,true)
		_masts(deck,trim,true)
	else:
		var frame=Arcade.new()
		frame.build(frame,glass)
		_emit(frame,opaque,"Arcade")
		var aft=Bridge.new()
		var flags=Flags.new()
		flags.trim=aft
		aft.build(aft,flags)
		_emit(aft,opaque,"Pilothouse")
		flags.trim=trim
		flags.foremast(trim)
		_emit(flags,canvas,"Pennants",false)
	hull_shell=_emit(hull,opaque if detail_off else finish.marine,"Hull",false)
	_emit(boards,wood_mat,"Teak",false)
	_emit(deck,opaque,"Architecture",true)
	_emit(trim,opaque,"Filigree" if detail_off else "Forecastle")
	_emit(glass,clear,"Glass",false)

# Separate scenery path. Never load the packet boat's deck, light maps
# or ornaments into a coastal wreck.
func _wreck_shell(hull):
	var dark=Color("132e49")
	var hull_layers=[
		[-12.4,0.67,.85,ROSE],[-10.2,0.874,.935,ROSE],[-9.46,.921,.963,dark],
		[-7.11,.945,.984,INK],[-6.87,.953,.985,BRASS],[-6.57,.958,.985,HULL],
		[-5.97,.964,.988,GLASS],[-5.25,.968,.99,IVORY],[-4.39,.974,.994,HULL],
		[-3.62,.979,.994,GLASS],[-2.93,.99,.997,IVORY],[-2.04,.995,.998,HULL],
		[-1.22,1.0,.999,GLASS],[-.35,1.004,1.0,IVORY],[-.14,1.008,1.0,INK],[0,1.0,1.0,RIM]]
	var last=_outline(-12.4,.67,.85)
	for i in range(1,hull_layers.size()):
		var spec=hull_layers[i]
		var next=_outline(spec[0],spec[1],spec[2])
		hull.join(last,next,spec[3],0.79)
		last=next

func _wreck_boats(hull):
	for s in [-1,1]:
		for j in 16:
			var z=11.0-j*2.7
			for k in 3:
				if s>0 and j==k+12: continue
				var y=-1.63-k*2.344
				var w=14.8*(1.006-.014*k)
				var p=Vector3(w*s,y,z)
				hull.box(p,Vector3(.17,.91,.157),HULL)
			if j%2==0 and not (shoals and s>0 and j==14):
				var p=Vector3(s*14.09,-7.88,z)
				hull.pole(p-X*.11*s,p+X*.056*s,.316,.301,RIM,9)
				hull.pole(p+X*.052*s,p+X*.08*s,.246,.237,GLASS,9)
		for j in 3:
			var p=Vector3(14.59*s,-3.29,4.5-9.8*j)
			hull.rounded(p,1.75,.69,6.42,.72,Art.CITRUS)
			hull.rounded(p+U*.38,1.52,.19,5.78,.64,IVORY)
			for k in [-1,1]:
				hull.pole(p+Z*2.09*k,p+Z*2.09*k+U*1.71,.052,.045,IVORY)

func _pool(boards,_trim,_glass,small):
	var p=Z*Deck.POOL_Z
	var gap=3.9
	var long=5.8
	var outer=Art.new() if small else Lido.new()
	var edge=outer.ring_rect(p,7.8,11.6,1.2)
	var lip=outer.ring_rect(p+U*.033,8.41,12.21,1.505)
	var rim=outer.ring_rect(p+U*.038,7.8,11.6,1.2)
	var inner=outer.ring_rect(p-U*.54,5.82,9.62,.21)
	outer.join(inner,edge,Color("3c9faa"))
	outer.cap(inner,p-U*.54,JADE)
	if small:outer.join(lip,rim,IVORY)
	else:outer.coping(p,lip,rim,edge)
	for s in [-1,1]:
		boards.surface(p+s*X*(gap+Deck.LIMIT)/2.0,Deck.LIMIT-gap,14,Color("ce9465"))
		boards.surface(p+Z*s*(7+long)*.5,2*gap,7-long,Color("ce9465"))
	for i in 4:
		var s=1.0 if i==0 or i==3 else -1.0
		var v=1.0 if i<2 else -1.0
		var corner=p+Vector3(gap*s,0,long*v)
		for j in 5: boards.tri(corner,edge[6*i+j],edge[6*i+j+1],Color("ce9465"))
	var water=Art.new()
	water.cap(outer.ring_rect(p-U*.089,7.53,11.33,1.055),p-U*.089,Color("52dbe5"))
	_emit(water,flat if small else sea.pool,"LidoWater",false)
	if not small:
		var letter=Museum.Art.new()
		letter.pool_letter()
		pool_mail=_emit(letter,opaque,"FloatingInvitation",false)
		pool_mail.position=p
		for i in 2:
			var disk=Lido.new()
			disk.float_ring(i)
			var node=_emit(disk,opaque,"RingFloat" if i==0 else "RingFloat2",false)
			buoys.append([node,p+Vector3((-1 if i==0 else 1)*1.78,.047,2.9-i*5.9)])
	_emit(outer,opaque,"PoolRim",false)

func _stairs(boards,trim,z0:float,s:float,simple:bool):
	if simple:
		var a=route.width_at(z0)
		var b=route.width_at(z0+s*5.6)
		boards.quad(Vector3(a,0,z0),Vector3(-a,0,z0),Vector3(-b,2.24,z0+s*5.6),Vector3(b,2.24,z0+s*5.6),IVORY)
		return
	var inlays=Lido.new()
	inlays.stairs(boards,route,z0,s)
	trim.vertices.append_array(inlays.vertices)
	trim.colors.append_array(inlays.colors)

func _atrium(m,trim,glass,simple):
	var zrow=[6.0,2.0,-2.0,-6.0]
	for z in zrow:
		for s in [-1,1]:
			var p=Vector3(9.4*s,0,z)
			m.pole(p,p+U*.39,.52,.465,INK,10)
			m.pole(p+U*.38,p+U*.54,.5,.45,BRASS,10)
			m.pole(p+U*.52,p+U*4.86,.352,.278,IVORY,10)
			m.pole(p+U*4.76,p+U*4.91,.406,.395,BRASS,10)
			m.pole(p+U*4.91,p+U*5.27,.41,.56,HULL,10)
			if not simple:
				for i in 5:
					var d=Vector3(cos(i*TAU/5),0,sin(i*TAU/5))
					trim.pole(p+U*.54+d*.341,p+U*4.78+d*.279,.022,.019,BRASS,4,false)
		var p=Vector3(0,5.25,z)
		m.hoop(p,X*9.4,U*3.75,.164,IVORY,22,0,PI)
		trim.hoop(p-U*.19,X*9.4,U*3.71,.049,BRASS,22,0,PI)
		if not simple:
			for s in [-1,1]:
				var q=p+X*9.4*s-U*2.07
				trim.hoop(q-X*3.31*s,X*3.31*s,U*3.12,.119,IVORY,11,0,PI/2.)
	var first=Vector3(0,5.25,6.0)
	var end=Vector3(0,5.25,-6.0)
	for s in [-1,1]:
		m.box(Vector3(9.4*s,5.22,0),Vector3(.62,.47,12.85),IVORY)
		m.box(Vector3(9.4*s,5.065,0),Vector3(.665,.069,12.86),BRASS)
		for j in 3:
			var z=4.0-j*4.0
			var p=Vector3(9.4*s,0,z)
			glass.quad(p-Z*2+U*2.04,p+Z*2+U*2.04,p+Z*2+U*5.13,p-Z*2+U*5.13,Color(.27,.74,.87,.16))
			trim.hoop(p+U*3.31,Z*2.0,U*1.55,.063,BRASS,11,0,PI)
			trim.pole(p+U*2.04-Z*2,p+U*2.04+Z*2,.056,.056,IVORY)
			trim.pole(p+U*4.15-Z*2,p+U*4.15+Z*2,.036,.036,BRASS)
	for i in range(22):
		var a=PI*i/22
		var b=PI*(i+1)/22
		var t=X*9.4*cos(a)+U*3.75*sin(a)
		var q=X*9.4*cos(b)+U*3.75*sin(b)
		m.pole(first+t,end+t,.123 if i==11 else .045,.123 if i==11 else .045,BRASS if i%3==2 else IVORY,6,false)
		if shoals and i in [4,5,6]:
			var d=Z*(1.53+.42*(i%2))
			glass.tri(first+t,first+q,end+t+d*2.7,Color(.32,.72,.87,.32))
			glass.tri(end+q,end+t,end+q+d,Color(.55,.96,.99,.45))
			trim.pole(end+q,end+q+d,.04,.031,IVORY,4,false)
			continue
		glass.band(first+t,first+q,end+q,end+t,Color(.31,.81,.88,.13+.021*(i%3)),Color(.20,.64,.86,.26))
		if i%2==0:
			glass.quad(first+t,first+t+Z*(-.44),end+q+Z*.08,end+q,Color(.91,.99,1.0,.098))

func _stern(m,trim,glass,simple):
	var p=Vector3(0,Deck.RISE,16.8)
	m.rounded(p+U*2.15,7.,4.3,5.6,.74,IVORY,6)
	m.rounded(p+U*2.64,7.06,1.42,5.66,.785,GLASS,6)
	m.rounded(p+U*4.26,7.64,.44,6.29,1.09,IVORY,6)
	m.rounded(p+U*4.52,7.34,.127,5.98,.97,RIM)
	m.rounded(p+U*5.33,6.17,1.61,4.62,.79,INK)
	m.rounded(p+U*5.47,6.30,.94,4.83,.82,Color("3991a5"))
	m.rounded(p+U*6.27,6.98,.38,5.37,1.05,IVORY)
	for i in 6:
		var x=(i-2.5)*.94
		for s in [-1,1]:
			m.box(p+Vector3(x,2.66,s*2.84),Vector3(.106,1.45,.115),IVORY)
			m.box(p+Vector3(x,5.43,s*2.432),Vector3(.095,1.23,.12),IVORY)
	for s in [-1,1]:
		var q=p+X*s*1.46+U*6.39
		var u=U*1.0+Z*0.25
		m.pole(q,q+u*.51,1.26,1.21,INK,14)
		m.pole(q+u*.47,q+u*4.72,1.16,1.03,ROSE,14)
		m.pole(q+u*2.59,q+u*3.25,1.181,1.17,IVORY,14)
		m.pole(q+u*4.06,q+u*4.76,1.151,1.18,INK,14)
		m.pole(q+u*4.73,q+u*4.91,1.18,1.15,BRASS,14)
		m.pole(q+u*4.9,q+u*4.924,.99,.99,Color("283746"),14)
		trim.cord(q+u*3.75,p+X*s*10.82+Z*3.8+U*1.7,1.4,12)
	if not simple:
		for s in [-1,1]:
			var q=p+Z*s*2.844
			for x in [-1,1]:
				m.box(q+X*x*.57+U*1.31,Vector3(1.13,2.61,.179),INK)
				m.box(q+X*x*.57+U*1.53,Vector3(.89,1.79,.219),GLASS)
				trim.pole(q+U*.96+X*.194*x+Z*s*.14,q+U*1.46+X*.194*x+Z*s*.14,.037,.037,RIM)

func _masts(m,trim,simple):
	var p=Vector3(0,Deck.RISE,-48.35)
	m.pole(p,p+U*9.01,.141,.072,IVORY,9)
	m.pole(p+U*7.91-X*2.17,p+U*7.91+X*2.17,.069,.062,BRASS)
	m.pole(p+U*8.88,p+U*9.17,.156,.123,RIM,9)
	for s in [-1,1]:
		var q=Vector3(s*9.0,Deck.RISE,-34.5)
		m.pole(q,q+U*4.0,.131,.077,IVORY)
		trim.cord(p+U*7.91+X*2.1*s,q+U*3.88,1.14,17)
		if not simple: trim.cord(q+U*3.97,Vector3(9.37*s,5.24,-6.0),1.47,26,false)
	for s in [-1,1]:
		var c=RIM if s==1 else ROSE
		trim.tri(p+U*9.0,p+U*8.18,p+U*8.55+X*1.69+Z*.54,c)

func _furnish():
	var contacts=Fit.new()
	var floor_m=preload("res://packet_inlay.gd").new()
	floor_m.salon()
	_emit(floor_m,finish.inlay,"CompassRose",false)
	var salon=Garden.new()
	var orrery=Arcade.new()
	orrery.chandelier()
	_emit(orrery,opaque,"Orrery")
	for p in route.sofas:
		salon.sofa(p)
		contacts.shadow(p+U*.036,.974,1.987)
	_emit(salon,opaque,"WinterGarden")
	for side in [-1,1]:
		var lounge=Garden.new()
		for i in route.shades.size():
			var p=route.shades[i]
			if signf(p.x)!=side: continue
			lounge.parasol(p,i)
			contacts.shadow(p+U*.009,2.414,2.41,.17)
		for i in route.sunbeds.size():
			var p=route.sunbeds[i]
			if signf(p.x)!=side: continue
			lounge.lounger(p,i)
			contacts.shadow(p+U*.009,1.509,.768,.38)
		_emit(lounge,opaque,"Lido")
		var pots=Garden.new()
		for i in route.plants.size():
			var p=route.plants[i]
			if signf(p.x)!=side: continue
			pots.planted(p,i,i%4!=3)
			contacts.shadow(p+U*.033,.975,.969,.409)
		_emit(pots,opaque,"Planters")
		var lamps=Lido.new()
		for p in route.lightposts:
			if signf(p.x)!=side: continue
			lamps.promenade_light(p)
		var rescue=Lido.new()
		for z in [5.26,-8.0,-18.7,-25.1,-37.4]:
			var p=Vector3((route.width_at(z)-.353)*side,route._level(0,z)+.56,z)
			rescue.jackets(p,side,z)
		lamps.vertices.append_array(rescue.vertices)
		lamps.colors.append_array(rescue.colors)
		_emit(lamps,opaque,"Lighting")
		var cargo=preload("res://packet_freight.gd").new()
		for i in route.practice.size():
			var d=route.practice[i]
			if signf(d.p.x)!=side: continue
			cargo.crate(d,i)
			contacts.shadow(Vector3(d.p.x,d.base+.016,d.p.z),d.rx*1.52,d.rz*1.52,.52)
		_emit(cargo,opaque,"Training")
	for i in route.spots.size():
		var p=route.spots[i].p
		contacts.shadow(p+U*.023,2.331 if i==0 else 1.782,1.704 if i==2 else .942,.51)
	_emit(contacts,shade,"AmbientOcclusion",false)

# One low-poly silhouette pass for the furniture. Narrow trim, lettering,
# and ornamental surfaces are lit by shadows without redrawing their mesh.
func _sun():
	var m=Lobby.new()
	# The floor already carries baked light. Cast inexpensive proxies onto
	# characters and fittings instead of all the railings and curved mouldings.
	var base=Bridge.BASE
	m.box(base+U*1.62,Vector3(6.86,3.22,5.489),INK)
	m.box(base+U*3.749,Vector3(8.962,.706,7.388),INK)
	m.box(base+U*5.37,Vector3(7.239,2.54,5.814),INK)
	m.box(U*8.998,Vector3(1.491,.241,12.11),INK)
	for s in [-1,1]:
		var funnel=base+X*s*1.586+U*6.75-Z*.419
		m.pole(funnel,funnel+(U+Z*.23)*5.49,1.22,1.161,INK,10)
		for z in [-6.,-2.,2.,6.]:
			var q=Vector3(s*9.4,0,z)
			m.pole(q,q+U*5.11,.283,.271,INK,6)
		m.box(Vector3(s*9.4,5.,0),Vector3(.419,.428,12.721),INK)
		var old=Vector3(0.,5.55,s*6.12)
		for i in range(1,12):
			var f=i/11.
			var a=Vector3(s*9.36*f,5.55-2.23*(1.-sqrt(1.-f*f)),s*6.12)
			m.quad(old,a,a+U*.25,old+U*.25,INK)
			old=a
	for p in route.sofas:
		m.box(p+U*.405,Vector3(1.021,.413,2.649),INK)
		m.box(p+U*.895+X*.361*signf(p.x),Vector3(.316,.693,2.441),INK)
	for p in route.shades:
		m.pole(p,p+U*3.108,.048,.043,INK,4)
		m.pole(p+U*2.888,p+U*3.109,1.803,.042,INK,12)
	for p in route.sunbeds:
		m.box(p+U*.348,Vector3(2.103,.122,.766),INK)
	for i in route.plants.size():
		var p=route.plants[i]
		m.pole(p,p+U*.748,.454,.514,INK,7)
		if i%4==3 or i%3==1: continue
		var q=p+U*2.411
		m.pole(p+U*.721,q,.129,.082,INK,5)
		for j in 9:
			var t=TAU*j/9.+2.1*i
			var d=Vector3(cos(t),0,sin(t))
			var tip=q+d*(.681+.16*cos(41*j))-U*.287*cos(5*j)
			var mid=q.lerp(tip,.5)+U*(.28+.31*sin(j*12.7))
			var wing=d.cross(U)*.226
			m.quad(q,mid+wing,tip,mid-wing,INK)
	for p in route.lightposts:
		m.pole(p,p+U*2.59,.064,.053,INK,4)
		m.pole(p+U*2.493,p+U*3.101,.111,.219,INK,5)
	for d in route.practice:
		var h=d.p.y-d.base
		m.box(d.p-U*(h*.50+.014),Vector3(d.rx*1.96,h,d.rz*1.96),INK)
	var desk=route.spots[0].p
	m.box(desk+U*.507,Vector3(3.059,.986,1.039),INK)
	m.panel(desk+U*1.026-Z*.31,.939,.733,INK,INK)
	m.panel(route.spots[1].p+U*.181,.983,1.641,INK,INK)
	var chart=route.spots[2].p
	m.pole(chart,chart+U*1.083,1.037,1.369,INK,12)
	var bell=route.spots[3].p
	m.pole(bell+U*1.436,bell+U*2.689,.615,.224,INK,8)
	m.arch(bell,.916,2.872,.149,INK,10)
	m.box(bell+U*2.886,Vector3(2.493,.231,.331),INK)
	for sign_x in [-1.,1.]:
		var p=Vector3(sign_x*(Deck.STAIR_X+.108),0,Deck.STAIR_HEAD)
		m.pole(p,p+U*3.598,.119,.126,INK,5)
	m.box(Z*Deck.STAIR_HEAD+U*3.129,Vector3(5.656,.868,.215),INK)
	var silhouette=_emit(m,opaque,"SunSilhouettes")
	silhouette.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

var mirror_frame:Node3D
var glass_camera
var pendulum:Node3D

func _decorate(m,key:String):
	var parts=Office.new()
	parts.call(key)
	m.vertices.append_array(parts.vertices)
	m.colors.append_array(parts.colors)

func _stations():
	var anchors=route.spots
	for i in 4:
		var m=Office.Vanity.new() if i==1 else Lobby.new()
		var key=anchors[i].key
		m.call("bell_house" if i==3 else key)
		_decorate(m,"bell_house" if i==3 else key)
		var shape=_emit(m,opaque,key.capitalize())
		shape.position=anchors[i].p
		if i==1: mirror_frame=shape
	var bell=Lobby.new()
	bell.bell()
	_decorate(bell,"bell")
	pendulum=_emit(bell,opaque,"ShipsBell")
	pendulum.position=anchors[3].p+U*2.711
	for s in [-1,1]:
		var shop=Lobby.new()
		var key="luggage" if s<0 else "clothes"
		shop.call(key)
		_decorate(shop,key)
		var node=_emit(shop,opaque,key.capitalize())
		node.position=Vector3(s*6.95,0,-4.2)

func fit_mirror(character_node):
	var first=not is_instance_valid(glass_camera)
	if first:
		glass_camera=Mirror.new()
		mirror_frame.add_child(glass_camera)
		glass_camera.setup()
		glass_camera.glass.mesh.material=finish.portrait(glass_camera.stage.get_texture())
	glass_camera.fit(character_node)
	if first and is_instance_valid(character_node) and character_node.is_inside_tree():
		# Prepare one offscreen portrait during boarding. Without this pass
		# the first visible reflection can block the middle of a turn.
		# No changes to the player, mirror frustum, input, or outfit.
		var pose=character_node.global_transform.affine_inverse()
		pose.origin+=Vector3(0.,-.89,2.75)
		for pair in glass_camera.proxies:
			pair[1].transform=pose*pair[0].global_transform
		glass_camera.stage.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(dt:float,clock:float,player_pos:Vector3,fallen:Dictionary,fog:float,low:bool):
	if shoals: return
	var lens=get_viewport().get_camera_3d()
	var room=route.in_museum(player_pos) and not route.on_stairs(player_pos)
	if room and lens:
		# Wardrobe and departure portraits can be requested from below.
		# The view driver installs the bow shot after this scenery tick.
		var rig=lens.get_parent()
		var session=rig.get("sim") if rig else null
		if (rig and rig.get("showcase")==true) or (session and session.get("photo_left") and session.photo_left>0.):
			room=false
		elif lens.global_position.z< -28. and lens.global_position.y>1.:
			room=false
	var hide_upper=room and (player_pos.z<Deck.STAIR_FOOT or absf(player_pos.x)>6.2)
	if indoors!=hide_upper or on_landing!=room:
		indoors=hide_upper
		on_landing=room
		# Only the central vault and the near end of the promenade can be
		# seen looking up the well from the lower landing.
		for part in upper_ornaments:
			part.visible=not indoors and (not room or part.name in [&"SaloonSilver",&"Arcade",&"Glass",&"Orrery",&"AftSteps",&"SunSilhouettes",&"PromenadeRails",&"CompassRose",&"WinterGarden",&"Chart",&"Passport",&"Wardrobe"])
	sea.update(clock,low,indoors)
	if finish.current!=int(low):silver.set_shader_parameter("simple",low)
	finish.quality(low)
	canvas.set_shader_parameter("clock",clock)
	finish.marine.set_shader_parameter("tide",clock)
	# The shell is completely obscured from the centre of the open deck.
	if lens:
		var q=lens.global_position
		hull_shell.visible=room or q.y<route._level(q.x,q.z)+.33 or absf(q.x)>route.width_at(q.z)-1.47 or q.z<-50.38 or q.z>21.45
	var swimming=player_pos.y<-.112 and player_pos.z<-12.95 and player_pos.z>-25.15
	sea.pool.set_shader_parameter("visitor",Vector2(player_pos.x,player_pos.z) if swimming and not low else Vector2(92.,92.))
	if museum: museum.update(clock,player_pos,low)
	# The actual wall and floor must still be behind the gallery windows
	# when the lens passes outboard while the player remains on deck.
	if museum and lens and hull_shell.visible:
		var eye=lens.global_position
		if absf(eye.x)>Deck.LIMIT or eye.z<Deck.FORE or eye.z>Deck.AFT:
			museum.room.visible=true
	pool_mail.position=Vector3(.281*sin(.52*clock),-.017+.022*cos(clock*1.91),Deck.POOL_Z+.561*cos(.44*clock))
	pool_mail.rotation=Vector3(.127*sin(1.68*clock),.272+.19*sin(.65*clock),.072*cos(1.143*clock))
	if is_instance_valid(glass_camera): glass_camera.update(dt,low)
	pendulum.rotation.z=.035*sin(clock*1.94)
	bell_chasing.transform=pendulum.transform
	for part in buoys:
		part[0].position=part[1]+Vector3(sin(clock*.57)*.081,.021*sin(clock*1.47),.127*cos(clock*.49))
		part[0].rotation=Vector3(.061*sin(clock*1.21),clock*.066,.039*cos(clock*1.71))
	if not indoors:
		sea.pool.set_shader_parameter("letter",Vector2(pool_mail.position.x,pool_mail.position.z))
		sea.pool.set_shader_parameter("red_buoy",Vector2(buoys[0][0].position.x,buoys[0][0].position.z))
		sea.pool.set_shader_parameter("blue_buoy",Vector2(buoys[1][0].position.x,buoys[1][0].position.z))
