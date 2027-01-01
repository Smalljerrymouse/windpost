extends "res://deck_art.gd"
## Damage is confined to the stranded liner. Metres in ship space, +X is
## starboard, -Z towards the bow. The ordinary lobby never builds this mesh.
const Model=preload("res://deck_art.gd")
const DEEP=Color("0e2739")
const SCAR=Color("543f43")
const COAL=Color("1e3444")
const HELM=Color("146071")
const SEAL=Color("cf4231")
const LEMON=Color("ffca45")
const PEARL=Color("fffde2")
const SHADOW=Color("975f42")
const SHELL=Color("adced2")
const FOAM=Color("effff6")
const CLOTH=Color("ef5b39")
const SPRAY="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
void vertex(){
	// Trail raises the liner by 0.48 m for each metre of tide. Recover the
	// horizontal waterline in ship space so foam never tilts with the wreck.
	float keel=MODEL_MATRIX[3].y-10.*MODEL_MATRIX[1].y;
	float sea=-1.8+(keel+4.1)/.48;
	float crest=sin(VERTEX.z*2.3+TIME*(TAU*(991./3600.))+VERTEX.x*.71);
	VERTEX.x+=.109*crest;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y=(sea-p.y+.067+.011*crest)/MODEL_MATRIX[1].y;
}
void fragment(){
	ALBEDO=COLOR.rgb;
}
"""

func install(ship:Node3D,paint:Material,shade:Material):
	_raking_damage()
	_liferafts()
	_spars()
	_pavilion()
	_deck_furniture()
	_salvage()
	_nameplate(ship)
	emit(ship,paint,"Stranding")
	_shadows(ship,shade)
	_surf(ship)

# A split in the planking runs aft from the point of impact and tears
# through three courses of windows. Exposed plates fold out into the light.
func _skin(z:float,y:float,rise:=0.)->Vector3:
	return Vector3(15.04+.078*y-.009*y*y+rise,y,z)

func _raking_damage():
	var cuts=[
		[-21.82,.11,.912],[-22.43,-.45,.768],[-21.99,-1.05,1.041],
		[-22.68,-1.93,1.173],[-23.66,-2.28,.95],[-23.33,-2.92,1.098],
		[-24.51,-3.62,1.36],[-24.23,-4.21,1.196],[-25.37,-4.96,.781],
		[-25.07,-5.59,.607],[-26.76,-6.52,.64],[-26.99,-7.61,.08]]
	var prev=[]
	for i in cuts.size():
		var data=cuts[i]
		var y=data[1]
		var z=data[0]
		var w=data[2]
		var a=_skin(z+w+.11,y,.113)
		var b=_skin(z+w*.694,y,.092)
		var c=_skin(z-w*.721,y,.107)
		var d=_skin(z-w-.23,y,.118)
		var edge=[a,b,c,d]
		if i:
			var glint=Color("95654c") if i%2==0 else WOOD
			band(prev[0],a,b,prev[1],glint,SCAR)
			band(prev[1],b,c,prev[2],COAL,Color("0d1b28"))
			band(prev[2],c,d,prev[3],INK,glint)
			var flap=a.lerp(prev[0],.46)+X*(.271+.392*absf(cos(i)))+Z*(.147+.214*sin(11*i))
			var lip=prev[0]+Z*(.203+absf(sin(i*.637))*.62)
			tri(a,flap,prev[0],SHELL if i%3 else HELM)
			tri(a,lip,flap,HULL if i%3 else GLASS)
			var spike=d.lerp(prev[3],.325)+X*(.352-.168*sin(i*.98))-Z*.243
			tri(prev[3],spike,d,BRASS if i in [1,10] else ROCK)
			tri(d,spike,d-Z*.526,HULL if i%3 else IVORY)
			if i in [2,5,8]:
				var end=b.lerp(c,.69)+U*.108+X*.084
				pole(b+X*.044,end,.071,.037,Color("b38e71"),4,false)
		prev=edge
	for seam in [[-22.19,-1.94,1],[-24.74,-2.92,-1],[-23.01,-4.21,1],[-26.01,-4.97,-1]]:
		var p=_skin(seam[0],seam[1],.145)
		var mid=p+Z*seam[2]*1.214-U*.537
		var q=p+Z*seam[2]*2.03-U*.339-X*.126
		tri(p+U*.143,p-U*.077,mid,SCAR)
		tri(mid,mid+U*.108,q,DEEP)
	for beam in [[-22.322,-2.897,-1.,.236],[-25.423,-3.934,1.,-.317],[-24.64,-5.383,-1.,-.466]]:
		var a=_skin(beam[0],beam[1],.131)
		var b=a+Z*beam[2]*.637+U*beam[3]+X*.416
		var c=b+Z*beam[2]*.371-U*.269+X*.066
		pole(a,b,.109,.113,SHELL,4,false)
		pole(b,c,.11,.082,ROCK,4,false)
		pole(c,c+Z*beam[2]*.168+U*.087,.089,.015,BRASS,4)
	# Opening in the rail, splintered teak and two bent stanchions.
	rail(Vector3(14.6,0,-12.),Vector3(14.6,0,-19.72),false)
	rail(Vector3(14.6,0,-23.93),Vector3(14.6,0,-26.),false)
	for pair in [[-19.72,1.],[-23.93,-1.]]:
		var a=Vector3(14.6,0,pair[0])
		var b=a+Vector3(.372,.874,-.393*pair[1])
		var c=b+Vector3(.906,-.768,-.77*pair[1])
		pole(a,b,.077,.072,IVORY,5)
		pole(b+Z*.298*pair[1],c,.093,.071,IVORY,5)
		pole(a.lerp(b,.43),c-U*.361,.059,.047,INK,4,false)
	var a=Vector3(15.28,.129,-20.761)
	var b=Vector3(15.277,.127,-22.923)
	var q=Vector3(10.441,.053,-20.591)
	tri(a,b,q,SCAR)
	tri(a-X*.076+U*.011,b+Z*.218+U*.015,q+X*.336+U*.026,DEEP)
	for i in 6:
		var t=float(i)/6.
		var p=a.lerp(q,t)
		tri(p+U*.076,p-X*.319-Z*.672+U*.216,p+X*.254,PLANK if i%2 else WOOD)
	# Torn deck fittings are still hanging from a davit.
	pole(Vector3(14.6,.96,-19.721),Vector3(15.551,.74,-19.571),.081,.089,BRASS,5)
	_cable(Vector3(15.551,.74,-19.571),Vector3(15.86,-4.67,-19.241),.478,.047,WOOD)
	_ring(Vector3(15.86,-5.261,-19.241),U,Z,.62,.152)
	_cable(Vector3(15.38,.403,-23.312),Vector3(15.49,-6.014,-27.05),1.34,.041,DEEP)

const ROCK=Color("637781")

func _cable(a:Vector3,b:Vector3,sag:float,r:float,c:Color):
	var last=a
	for i in range(1,10):
		var t=float(i)/9.
		var p=a.lerp(b,t)-U*4.*t*(1.-t)*sag
		pole(last,p,r,r,c,4,false)
		last=p

func _ring(p:Vector3,a:Vector3,b:Vector3,r:float,w:float):
	var last=p+a*r
	for i in range(1,17):
		var t=TAU*i/16.
		var q=p+(cos(t)*a+sin(t)*b)*r
		pole(last,q,w,w,IVORY if i%4==1 else CLOTH,5,false)
		last=q

func _liferafts():
	for j in 3:
		var p=Vector3(15.495,-3.287,4.5-9.8*j)
		quad(p-U*.067-Z*2.681,p+U*.068-Z*2.68,p+U*.068+Z*2.686,p-U*.067+Z*2.69,INK)
		for s in [-1.,1.]:
			var q=p+Z*s*2.104
			pole(q-X*.892+U*2.264,q+X*.137+U*2.201,.096,.083,INK,4)
			pole(q+X*.137+U*2.201,q-U*.359,.067,.065,WOOD,4)
			pole(q-X*.856+U*1.386,q+X*.136+U*2.146,.059,.056,BRASS,4)
			pole(q-U*.356,q-X*.079+U*.429,.116,.111,PEARL,4)
		for k in 5:
			var a=p+Z*((k-2)*.66)-X*.103+U*.469
			box(a,Vector3(.114,.136,.467),HELM)

func _spars():
	# A snapped starboard spar is caught in the rigging. Its upper end
	# carries the torn red-and-navy mail pennant, still above the pool.
	var base=Vector3(8.576,1.09,-30.263)
	var snap=base+Vector3(.159,1.53,.331)
	var top=Vector3(9.02,9.47,-17.153)
	var d=(top-snap).normalized()
	pole(base,snap,.352,.274,IVORY,8)
	pole(base+U*.043,base+U*.345,.465,.429,INK,8)
	pole(snap,top,.224,.157,IVORY,8)
	pole(snap-U*.117,snap+U*.157,.332,.311,WOOD)
	pole(snap-X*.124,snap+Vector3(-.237,1.092,.124),.152,.02,PLANK)
	for t in [.06,.356,.783,.967]:
		var p=snap.lerp(top,t)
		pole(p-d*.103,p+d*.105,.236,.236,BRASS if t>.5 else INK,7,false)
	octa(top,Vector3.ONE*.329,RIM)
	var spar=snap.lerp(top,.806)
	var axis=(Z*.984-U*.153).normalized()
	pole(spar-axis*3.24,spar+axis*3.77,.119,.107,WOOD,6)
	var mid=spar+axis*1.387+X*.192-U*.169
	var a=mid-axis*1.809
	var b=mid+axis*1.809
	var c=b-U*3.042+Z*.264
	var e=a-U*3.054+Z*.253
	band(a,b,c,e,SEAL,CLOTH)
	quad(a,b,b-U*.239+X*.037,a-U*.239+X*.037,INK)
	tri(c,e,c-U*.92+Z*.158,SEAL)
	tri(c-X*.003,e,e-U*.913+Z*.117,CLOTH)
	tri(c.lerp(e,.723),e-X*.019,e-U*1.279+Z*.107,BRASS)
	var face=mid-U*1.679+X*.113+Z*.115
	quad(face-axis*1.172+U*.63,face+axis*1.172+U*.63,face+axis*1.172-U*.63,face-axis*1.172-U*.63,IVORY)
	var wax=face+X*.044-U*.151
	for s in [-1,1]:
		var p=face+axis*1.142*s+U*.619+X*.041
		quad(p,p-U*.174,wax-U*.129,wax,INK)
	pole(wax+X*.056,wax+X*.101,.22,.236,CITRUS,10)
	_cable(top,spar+axis*3.71,.534,.055,DEEP)
	_cable(top,spar-axis*3.18,.223,.052,DEEP)
	_cable(top-d*.479,Vector3(14.6,.974,-26.362),1.534,.057,WOOD)
	_cable(spar-axis*3.181,Vector3(9.,6.04,-34.5),2.42,.054,DEEP)
	_cable(spar+axis*3.682,Vector3(12.738,.196,-13.096),.76,.046,WOOD)
	cord(Vector3(9.408,5.183,-6.),spar+axis*3.667,1.836,9)
	cord(Vector3(-9.409,5.183,-6.),Vector3(-9.,6.1,-34.5),2.327,16)
	_cable(Vector3(9.4,5.154,-6.),Vector3(11.531,.071,-10.05),.59,.058,WOOD)
	# A detached section of the spar has pierced the glazed end of the lounge.
	var broken=Vector3(5.916,8.401,-1.339)
	var foot=Vector3(10.865,.131,-8.991)
	pole(foot,broken,.118,.189,WOOD,6)
	pole(broken,broken+Vector3(-.633,.946,1.049),.194,.063,PLANK,5)
	pole(broken,broken+Vector3(-.64,.764,.509),.109,.011,WOOD,5)

func _pavilion():
	# Brass clock over the promenade, draped awning, laurel carpet and a
	# row of small divans set the same scale as the interactive salon.
	var p=Vector3(9.758,5.173,.021)
	pole(p-X*.371,p,.951,.954,BRASS,16)
	pole(p,p+X*.06,.827,.827,INK,16)
	rosette(p+X*.097,Z*.714,U*.714,[RIM,IVORY])
	for s in [-1.,1.]:
		for j in 3:
			var f=p+U*(.24-j*.239)+Z*s*1.061
			quad(f+U*.172,f+U*.169+Z*s*(1.911-j*.411),f+Z*s*(1.579-j*.411),f,RIM)
		var anchor=Vector3(9.44,5.083,6.*s)
		cord(p+Z*s*.854,anchor,.569,7,true)
		_cable(anchor,Vector3(8.193,3.082,3.981*s),1.173,.04,INK)
		var q=Vector3(7.51,.113,4.18*s)
		_palm(q,Vector3(-.406,2.466,-.339))
	for i in 3:
		var q=Vector3(5.427,0.,(i-1)*3.184)
		disk(q+U*.043,1.263,1.842,SHADOW,9)
		box(q+U*.317,Vector3(1.266,.519,2.61),HELM)
		box(q+U*.59,Vector3(1.312,.157,2.783),RIM)
		box(q+U*.856+X*.42,Vector3(.361,.804,2.671),JADE)
		for s in [-1.,1.]:
			box(q-X*.097+U*.731+Z*s*.622,Vector3(1.2,.221,1.183),IVORY)
			box(q+U*.817+Z*s*1.342,Vector3(1.35,.646,.191),LAGOON)
	var c=U*.041
	disk(c,4.22,4.22,BRASS,26)
	disk(c+U*.022,4.038,4.038,LAGOON,26)
	orbit(c+U*.047,X*3.788,Z*3.788,.949,IVORY,26)
	rosette(c+U*.068,X*3.272,Z*3.272,[RIM,IVORY])
	var chart=Vector3(0.,0.,-8.69)
	disk(chart+U*.043,2.679,2.716,HELM,16)
	pole(chart,chart+U*1.196,1.013,1.497,WOOD,10)
	pole(chart+U*1.131,chart+U*1.259,1.576,1.521,RIM,12)
	pole(chart+U*1.276,chart+U*1.692,.91,.471,JADE,7)
	pole(chart+U*1.61,chart+U*2.044,.464,.018,PEARL,7)
	for j in 6:
		var x=9.413
		var z=5.89-j*2.052
		var w=Vector3(x,4.931,z)
		pole(w-U*.393,w,.069,.047,INK,4)
		octa(w-U*.564,Vector3(.196,.341,.196),LEMON)
	# The broad ramps are picked out by dark runners and gold treads.
	for s in [-1.,1.]:
		var q=Z*(8. if s>0. else -27.6)+U*.066
		var tip=q+U*2.24+Z*5.6*s
		quad(q-X*3.117,q+X*3.117,tip+X*3.117,tip-X*3.117,HELM)
		for j in 13:
			var ledge=q.lerp(tip,j/13.)+U*.023
			var end=ledge+U*.021+Z*.053*s
			var w=14.46-1.17*maxf(0.,j/13.-.538)
			quad(ledge-X*w,ledge+X*w,end+X*w,end-X*w,BRASS if j%4==0 else PLANK)
		for side in [-1.,1.]:
			var f=q+X*3.51*side
			var g=tip+X*3.51*side
			rail(f,g,false)
	# Low pilothouse skylight above the row of salon windows.
	for side in [-1.,1.]:
		var o=Vector3(3.601*side,4.649,16.813)
		for j in range(5):
			box(o+Z*(j-2)*1.077,Vector3(.181,1.641,.141),IVORY)

func _palm(p:Vector3,delta:Vector3):
	disk(p-X*.316-U*.068,.94,.819,SHADOW,9)
	pole(p,p+U*.786,.581,.686,IVORY,8)
	pole(p+U*.741,p+U*.909,.728,.707,INK,8)
	var crown=p+U*.773+delta
	pole(p+U*.877,crown,.164,.096,WOOD,6)
	for i in 11:
		var t=TAU*i/11.
		var d=X*cos(t)+Z*sin(t)
		var edge=d.cross(U)*.311
		var q=crown+d*(1.401+.251*cos(9*i))-U*(.347+.484*sin(4*i))
		var mid=crown.lerp(q,.536)+U*.476
		var c=Color("28a172") if i%3 else Color("8cc84a")
		band(crown,mid+edge,q,mid,c*.867,c)
		band(crown,mid,q,mid-edge,c*.63,c*.91)

func _deck_furniture():
	# Lido. One umbrella survives. The other has toppled against the railing.
	var p=Vector3(-6.691,0,-21.013)
	_parasol(p,Vector3(.412,3.277,-.316),LAGOON)
	_parasol(Vector3(6.853,0,-15.048),Vector3(1.03,2.961,-.131),ROSE)
	_parasol(Vector3(8.162,0,-22.625),Vector3(2.913,1.984,-.757),CITRUS)
	for i in 4:
		var q=Vector3(-6.83 if i<2 else 7.669,0.,-15.754-(i%2)*2.26-4.183*int(i<2))
		if i==2: q.z+=2.101
		var a=q-X
		var b=q+X
		var tint=[ROSE,LAGOON,HELM,ROSE][i]
		disk(q+U*.035,1.571,.613,SHADOW,8)
		for s in [-1.,1.]:
			var d=Z*.429*s
			pole(a+d,a+d+U*.496,.062,.061,INK,4,false)
			pole(b+d,b+d+U*.496,.062,.061,INK,4,false)
			pole(a+d+U*.426,b+d+U*.426,.073,.073,WOOD,4,false)
		for j in 5:
			var d=Z*(j-2.5)*.172+U*.519
			var r=d+Z*.172
			var c=tint if j%2 else IVORY
			quad(a+d,a+r,b+r,b+d,c)
			var back=b+U*.763+X*.49
			quad(b+d,b+r,back+r,back+d,c)
	for a in [[1.143,-20.359],[-1.153,-15.459]]:
		_ring(Vector3(a[0],.037,a[1]),X,Z,.696,.192)
	# Local wave crests are much cheaper than a second pool shader.
	for j in 25:
		var a=Vector3(2.66*cos(j*3.311),-.027,-19.+4.867*sin(j*2.27))
		surface(a,.048+.029*absf(cos(j)),.241+.529*absf(sin(27*j)),PEARL if j%2 else JADE,.14)
	_palm(Vector3(-7.11,.116,-11.024),Vector3(-.362,2.113,.418))
	_palm(Vector3(6.857,.116,-26.517),Vector3(2.498,1.283,-.471))
	var p0=Vector3(0,2.257,-39.758)
	disk(p0,3.825,3.823,LAGOON,21)
	orbit(p0+U*.027,X*3.78,Z*3.78,.93,RIM,21)
	for side in [-1.,1.]:
		var q=p0+X*.971*side
		pole(q,q+U*2.844,.196,.166,IVORY)
	box(p0+U*2.8,Vector3(2.638,.242,.47),BRASS)
	pole(p0+U*1.276,p0+U*2.603,.677,.29,RIM,10)

func _parasol(p:Vector3,rise:Vector3,tint:Color):
	disk(p+U*.032,1.622,1.739,SHADOW,10)
	pole(p,p+rise,.083,.061,WOOD,6)
	var a=rise.cross(Z).normalized()
	var b=rise.normalized().cross(a)
	var top=p+rise
	var last=top-0.199*rise+a*1.947
	for i in range(1,13):
		var t=i*TAU/12.
		var q=top-.199*rise+(a*cos(t)+b*sin(t))*1.947
		var c=tint if i%2 else PEARL
		tri(top,last,q,c)
		quad(last,q,q-rise*.057,last-rise*.057,c*.798)
		pole(last,q,.031,.033,BRASS,4,false)
		last=q

func _salvage():
	for spec in [
		[11.513,0.,.311,1.59,.11],[12.589,0.,-1.682,1.874,.201],
		[12.172,1.874,-1.716,1.31,-.103],[11.593,0.,-4.527,1.462,-.34],
		[12.867,0.,-7.077,1.131,.366],[10.731,0.,-9.047,1.351,-.267],
		[6.768,2.24,17.989,1.894,.117],[9.01,2.24,15.419,1.469,-.187],
		[-10.606,0.,-15.181,2.296,.066],[-10.627,0.,-17.674,2.541,-.024],
		[-10.602,2.541,-17.677,1.657,.143],[8.523,2.24,-35.773,2.111,.148]]:
		_crate(Vector3(spec[0],spec[1],spec[2]),spec[3],spec[4])
	for j in 13:
		var q=Vector3(10.147+3.281*sin(2.61*j),.153+.049*j,-7.746-1.724*cos(1.032*j)-.578*j)
		q.y=.069+(.029*j)
		box(q,Vector3(.17,.093,1.477+absf(sin(11*j))),PLANK if j%3 else WOOD,.63*j)
	for i in 5:
		var p=Vector3(10.173+.577*sin(3.518*i),.073,-11.537+i*.69)
		surface(p,.667,.484,PEARL,.31*i)
		disk(p+U*.011,.092,.092,ROSE,6)

func _crate(q:Vector3,edge:float,yaw:float):
	var p=q+U*edge*.5
	var tint=Color("bb7144") if yaw>0. else HELM
	var f=X.rotated(U,yaw)
	var n=Z.rotated(U,yaw)
	if q.y<.1 or is_equal_approx(q.y,2.24): disk(q+U*.051,edge*.803,edge*.79,SHADOW,8)
	box(p,Vector3.ONE*edge,tint,yaw)
	for s in [-1.,1.]:
		box(p+U*edge*.437*s,Vector3(1.055,.112,1.051)*edge,INK,yaw)
		box(p+n*s*edge*.312,Vector3(1.086,1.094,.062)*edge,RIM,yaw)
	var front=p+f*.506*edge
	quad(front-n*.214*edge-U*.143*edge,front+n*.214*edge-U*.143*edge,front+n*.214*edge+U*.143*edge,front-n*.214*edge+U*.143*edge,IVORY)

func _nameplate(ship:Node3D):
	var p=Vector3(14.978,-2.268,-29.324)
	box(p,Vector3(.184,1.696,4.861),BRASS)
	box(p+X*.092,Vector3(.127,1.489,4.684),INK)
	for s in [-1.,1.]:
		rosette(p+X*.176+Z*1.904*s,Z*.211,U*.302,[RIM,PEARL],4)
	var letters=preload("res://ship_lettering.gd").new()
	letters.name="VesselName"
	if ResourceLoader.exists("res://RidgeSans.otf"): letters.font=load("res://RidgeSans.otf")
	letters.font_size=64
	letters.pixel_size=.0173
	letters.outline_size=0
	letters.double_sided=false
	letters.modulate=PEARL
	letters.caption="晴海号"
	letters.position=p+X*.189
	letters.rotation.y=PI*.5
	letters.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ship.add_child(letters)

func _shadows(ship:Node3D,shade:Material):
	# One translucent batch, constrained to the flat sections of the deck.
	var m=Model.new()
	var dim=Color(.071,.128,.211,.209)
	var cool=Color(.09,.164,.222,.333)
	var across=Vector3(-2.611,0.,.361)
	for k in 4:
		var z=6.-4.*k
		var p=Vector3(9.402,.113,z)
		m.pavement(p,p+across,.781,cool)
		m.disk(p,.734,.749,cool,8)
		m.pavement(p+across,p+across-X*16.12,.317,dim)
	for j in 9:
		var q=Vector3(6.69-1.79*j,.119,5.894)
		m.pavement(q,q-Z*11.861,.169,dim)
	m.pavement(Vector3(6.63,.124,5.891),Vector3(6.63,.124,-5.897),.579,cool)
	m.pavement(Vector3(10.89,.077,-8.934),Vector3(3.227,.077,-1.737),.317,dim)
	m.pavement(Vector3(7.469,.073,-27.259),Vector3(4.191,.073,-17.013),.432,dim)
	m.pavement(Vector3(4.186,.073,-15.642),Vector3(4.186,.073,-23.846),.301,dim)
	for p in [Vector3(5.446,.071,-14.611),Vector3(-7.689,.071,-20.46),Vector3(8.906,.071,-22.528)]:
		m.disk(p,1.749,1.801,dim,11)
	m.emit(ship,shade,"DeckShadows")

func _surf(ship:Node3D):
	var m=Model.new()
	var last=[]
	for i in 120:
		var z=20.91-.501*i
		var r=14.474-.151*maxf(0.,z-12.44)-.056*maxf(0.,-z-12.)
		r-=.413*maxf(0.,-z-30.)+.528*maxf(0.,z-17.91)
		var fade=smoothstep(0.,12.,minf(i,119-i))
		var a=Vector3(r-.757,0.,z)
		var b=Vector3(r-.757+fade*(1.378+.181*sin(.69*i)+.311*cos(i*.462)),0.,z)
		var c=Vector3(r-.757+fade*(2.077+.234*sin(.983*i)+.232*cos(.214*i)),0.,z)
		var q=Vector3(r-.757+fade*(2.973+.653*cos(4.112*i)),0.,z)
		if i:
			m.band(last[0],a,b,last[1],Color("65e2e8"),FOAM)
			m.band(last[1],b,c,last[2],Color("93e6ec"),Color("187fc1"))
			if i%8==1 and fade>.1: m.tri(c,q,last[2],Color("b2eff5"))
			if i%3==0 and fade>.3: m.surface(q+X*.419,.148,1.159,FOAM,.499*cos(i))
			if i%3==1 and fade>.7: m.surface(q+X*1.082,.191,.517,Color("69d2ed"),.39)
		last=[a,b,c]
	var surf=ShaderMaterial.new()
	surf.shader=preload("res://shader_depot.gd").take(SPRAY)
	var foam=m.emit(ship,surf,"Spindrift")
	foam.extra_cull_margin=13.
