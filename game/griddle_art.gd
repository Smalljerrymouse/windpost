extends RefCounted
## Clip-on travelling griddle. Origin is the fire's ground mark, in metres.
## The seat and the cooking surface share the stove's vertical axis.
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const FLOOR_Y=1.122
const IRON=Color("253747")
const SLATE=Color("485763")
const TIN=Color("aac6d3")
const LIGHT=Color("e1ecdf")
const SEA=Color("147185")
const NAVY=Color("104761")
const COPPER=Color("bb6436")
const BURN=Color("713b2e")
const HONEY=Color("efaa5d")
const CORAL=Color("dc4939")
static var _finish:StandardMaterial3D
var _points=PackedVector3Array()
var _normal=PackedVector3Array()
var _tints=PackedColorArray()
var _faces=PackedInt32Array()

func _vertex(pos,n,ink):
	_points.append(pos)
	_normal.append(n)
	var sky=.5+.5*n.y
	var sheen=pow(maxf(0.,n.dot(Vector3(-.48,.58,.656))),12.)
	var glaze=ink.lerp(TIN,.09*sky*(1.-absf(n.y))).lerp(LIGHT,.19*sheen)
	var luminance=.73+.26*sky+.07*n.x
	_tints.append(Color(glaze.r*luminance,glaze.g*luminance,glaze.b*luminance,1.))

# A turned section may run inwards or downwards as well as up. The
# recessed socket fits over both the five- and eleven-sided lid handles.
func _turn(origin,up,axis,profile,count):
	var ortho=axis.cross(up)
	for k in range(profile.size()-1):
		var row=profile[k]
		var nxt=profile[k+1]
		var s=Vector2(nxt[1]-row[1],row[0]-nxt[0]).normalized()
		var first=_points.size()
		for i in count:
			var t=i*TAU/count
			var d=axis*cos(t)+ortho*sin(t)
			var n=d*s.x+up*s.y
			_vertex(origin+up*row[1]+d*row[0],n,row[2])
			_vertex(origin+up*nxt[1]+d*nxt[0],n,row[3] if row.size()>3 else row[2])
			var a=first+2*i
			var b=first+2*((i+1)%count)
			if row[0]>0.:_faces.append_array([a,b,b+1])
			if nxt[0]>0.:_faces.append_array([a,b+1,a+1])

func _ear(sign_:float):
	var out=X*sign_
	var p=out*.232+U*1.11
	# Rolled hinge, copper ferrules and a pale axle peeking out at each end.
	_turn(p,Z,X,[[0.,-.051,TIN],[.007,-.051,HONEY],[.011,-.045,COPPER],
		[.011,-.030,NAVY],[.009,-.028,SEA],[.009,.028,NAVY],
		[.011,.03,COPPER],[.011,.045,HONEY],[.007,.051,TIN],[0.,.051]],7)
	var arc=[p-Z*.038,p+out*.019-Z*.043,p+out*.031-Z*.031+U*.003,
		p+out*.034+U*.004,p+out*.031+Z*.031+U*.003,p+out*.019+Z*.043,p+Z*.038]
	var start=_points.size()
	for i in arc.size():
		var tangent=(arc[mini(i+1,6)]-arc[maxi(i-1,0)]).normalized()
		var y=tangent.cross(out).normalized()
		var across=y.cross(tangent)
		for j in 6:
			var a=TAU*j/6.
			var n=y*cos(a)+across*sin(a)
			var grip=i>=2 and i<=4
			_vertex(arc[i]+n*(.008 if grip else .0065),n,TIN if grip else HONEY)
			if i:
				var b=start+6*i+j
				var c=start+6*i+(j+1)%6
				_faces.append_array([b-6,c-6,c,b-6,c,b])
	# Tube ends are captured inside the hinge barrels.

func _wing(a,b,c,d,normal):
	var peak=(a+b+c+d)*.25+normal*.0033
	for pair in [[a,b,LIGHT],[b,c,HONEY],[c,d,TIN],[d,a,COPPER]]:
		var n=(peak-pair[0]).cross(pair[1]-pair[0]).normalized()
		var first=_points.size()
		for v in [pair[0],pair[1],peak]:_vertex(v,n,pair[2])
		_faces.append_array([first,first+1,first+2])

func _seal(side:float):
	var out=Z*side
	var p=out*.229+U*1.11
	for s in [-1.,1.]:
		var a=X*s*side
		_wing(p+a*.009+U*.0035,p+a*.044+U*.009-out*.004,
			p+a*.036-U*.0005-out*.003,p+a*.011-U*.0045,out)
	_turn(p,out,X,[[0.,-.005,IRON],[.012,-.005,COPPER],[.012,.003,HONEY],
		[.009,.005,CORAL],[0.,.006]],10)

func plate()->ArrayMesh:
	_points.clear()
	_normal.clear()
	_tints.clear()
	_faces.clear()
	# Continuous pressed pan, from the underside touching the handle peak,
	# down round the foot and back over the shallow rolled lip to the centre.
	_turn(Vector3.ZERO,U,X,[
		[0.,1.088,IRON],[.083,1.088,BURN],[.083,1.026,BURN],
		[.075,1.003,IRON],[.091,1.003,COPPER,HONEY],[.096,1.012,IRON,NAVY],
		[.091,1.024,SEA,NAVY],[.091,1.064,COPPER,HONEY],[.102,1.077,BURN,COPPER],
		[.191,1.089,COPPER,HONEY],[.221,1.097,IRON,NAVY],[.23,1.103,NAVY,SEA],
		[.23,1.117,SEA,TIN],[.234,1.121,TIN,LIGHT],[.232,1.128,LIGHT,TIN],
		[.221,1.128,TIN,IRON],[.213,FLOOR_Y,IRON,SLATE],
		[.201,FLOOR_Y,COPPER,HONEY],[.198,FLOOR_Y,SLATE,IRON.lerp(SLATE,.57)],
		[.112,FLOOR_Y,IRON.lerp(SLATE,.57),SLATE],[0.,FLOOR_Y]],24)
	for side in [-1.,1.]:
		_ear(side)
		_seal(side)
	if not _finish:
		_finish=StandardMaterial3D.new()
		_finish.vertex_color_use_as_albedo=true
		_finish.vertex_color_is_srgb=true
		_finish.roughness=.53
		_finish.metallic_specular=.24
		_finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=_points
	data[Mesh.ARRAY_NORMAL]=_normal
	data[Mesh.ARRAY_COLOR]=_tints
	data[Mesh.ARRAY_INDEX]=_faces
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,_finish)
	return mesh
