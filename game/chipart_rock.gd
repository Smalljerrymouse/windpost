extends RefCounted
## Talus for Windpost. Unit-space silhouettes only. Physics, instance transforms
## and warning cues remain with the caller. One opaque draw per chip.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
# Clockwise quarry outlines in the X/Z plane, ordered as seen from above.
# A projecting corner, a split shoulder and a bite out of the bedding edge.
const LEDGES=[
	[-94,-31, -49,-85, 24,-85, 94,-18, 82,43, 44,83, 26,68, -31,76, -91,44],
	[-98,-38, -36,-63, 47,-53, 97,8, 56,56, 15,47, -35,72, -83,47],
	[-71,-50, 12,-81, 84,-30, 65,16, 86,34, 22,85, -56,49, -81,3],
	[-72,-71, 26,-82, 72,-47, 83,21, 13,82, -34,62, -41,31, -79,21, -88,-15],
	[-98,-5, -39,-62, 61,-59, 96,-37, 66,18, 5,62, -19,49, -74,38],
	[-84,-37, -44,-74, 42,-52, 68,-9, 50,0, 77,57, -42,70, -81,19],
	[-99,-19, -64,-55, 54,-64, 92,-11, 77,24, 95,51, 34,68, -37,49, -89,19],
	[-90,-62, -4,-76, 53,-40, 86,25, 37,67, -19,49, -85,62, -72,34],
	[-81,-20, -12,-64, 24,-48, 53,-58, 99,-16, 83,39, 19,66, -71,38],
	[-88,-29, -57,-76, 26,-86, 87,-41, 71,8, 86,38, 12,76, -64,54, -95,6],
	[-94,-3, -46,-79, 22,-55, 81,-63, 76,11, 37,78, -44,65, -63,34],
	[-51,-69, 32,-57, 91,7, 36,59, -6,41, -39,75, -83,6, -62,-28],
	[-94,-19, -48,-68, 36,-68, 95,-15, 57,62, 19,51, -45,70, -87,53],
	[-87,-50, -16,-62, 36,-31, 57,-43, 94,-2, 58,62, -18,39, -68,16],
	[-87,-2, -57,-53, 21,-71, 37,-41, 75,-27, 67,67, -17,58, -38,34],
]
# Height, crown taper, upper shear X/Z, tilt of the exposed split, bedding dip.
const FORMS=[
	[.78,.72,.04,-.15,.30,-.08,.29], [.53,.87,.11,.08,-.33,.2,-.12], [.91,.56,-.18,-.12,.31,.17,.32],
	[.99,.48,-.29,.15,-.49,.25,-.22], [.61,.71,.135,.07,.31,-.13,.27], [1.09,.43,.24,-.21,.40,-.42,-.27],
	[.60,.81,-.08,.13,.29,.18,.27], [.73,.66,-.13,-.04,-.47,.03,-.27], [.44,.86,.15,.0,.16,.08,-.15],
	[.83,.74,.03,.09,-.29,.21,-.23], [.62,.54,-.16,.12,.52,-.18,.31], [.91,.68,.11,.17,-.38,-.33,-.18],
	[.72,.68,.18,-.19,.41,-.17,.38], [.48,.83,.19,.07,-.29,-.33,-.24], [.92,.49,-.22,-.04,-.5,.16,.48],
]
# Local terrain field, shadow, freshly split rock, rind, ore, vein margin, crown.
const STONE={
	1:["sandstone","86382c","cb6933","e99b48","ffda73","975233","ffc065"],
	3:["ice","275979","519fbf","a3e2f2","e2fbff","4389ae","c7edf3"],
	7:["sandstone","773332","b6563a","d47f58","f5d3a7","9b533b","da9364"],
	9:["cinder","35293a","69505a","946254","ff9756","99432c","bb8265"],
	10:["slate","303a59","61648a","948db7","b3d7dc","3e4563","999aae"]
}
const PROGRAM="""
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform vec3 seam;
uniform vec3 patina;
uniform float damp;
uniform float banded;
varying vec3 local;
void vertex(){
	local=VERTEX;
}
void fragment(){
	vec4 rock=texture(field,UV);
	float beds=local.y-0.24*local.x+0.16*local.z;
	vec4 grit=texture(field,vec2(local.x+.34*local.z,beds)*vec2(.32,.83)+UV*.33);
	float grain=(rock.r-.5)*.40+(grit.r-.5)*.25;
	float fleck=smoothstep(.61,.84,rock.a+grit.r*.18);
	float shelf=smoothstep(.07,.28,abs(fract(beds*3.3+rock.r*.27)-.5));
	vec3 c=COLOR.rgb*(.945+grain+.085*fleck+.12*banded*(shelf-.48));
	float mineral=smoothstep(.38,.64,rock.r*.41+grit.r*.43+.24*rock.a);
	float inclusion=COLOR.a*mineral;
	float joint=abs(dot(local,vec3(-.58,.49,.34))+.049+.143*(rock.r-.5)+.062*(grit.a-.5));
	float trace=(1.-smoothstep(.012,.056,joint))*(.28+.72*mineral);
	c=mix(c,patina,clamp((.5-grit.r)*.63,0.,.22));
	c=mix(c,seam*(.96+grain),clamp(inclusion+.72*trace,0.,.91));
	if(!OUTPUT_IS_SRGB){ c=pow(max(c,vec3(.001)),vec3(2.2)); }
	ALBEDO=clamp(c,vec3(0.),vec3(1.));
	ROUGHNESS=clamp(.85-damp*.47+grain*.36,.28,.98);
	SPECULAR=.19+.17*damp;
}
"""
static var _shader:Shader
static var _materials={}
func _surface(z:int)->ShaderMaterial:
	if not _materials.has(z):
		if _shader==null:
			_shader=Shader.new()
			_shader.code=PROGRAM
		var m=ShaderMaterial.new()
		m.shader=_shader
		m.set_shader_parameter("field",load("res://lite_earth_"+STONE[z][0]+".png"))
		var hue=Color(STONE[z][4])
		var stain=Color(STONE[z][1])
		m.set_shader_parameter("seam",Vector3(hue.r,hue.g,hue.b))
		m.set_shader_parameter("patina",Vector3(stain.r,stain.g,stain.b))
		m.set_shader_parameter("damp",1. if z==3 else (.31 if z==10 else .0))
		m.set_shader_parameter("banded",1. if z in [7,10] else .17)
		_materials[z]=m
	return _materials[z]

var _p=PackedVector3Array()
var _n=PackedVector3Array()
var _c=PackedColorArray()
var _uv=PackedVector2Array()
var _start=Vector2.ZERO
var _u=Vector3.RIGHT
var _v=Vector3.BACK
func _facet(a:Vector3,b:Vector3,c:Vector3,lo:Color,mid:Color,hi:Color):
	var n=(c-a).cross(b-a).normalized()
	for point in [a,b,c]:
		_p.append(point)
		_n.append(n)
		_uv.append(_start+.41*Vector2(_u.dot(point),_v.dot(point)))
	_c.append(lo)
	_c.append(mid)
	_c.append(hi)

func model(zone:int,idx:int)->ArrayMesh:
	var z=zone if STONE.has(zone) else 7
	var j=[1,3,7,9,10].find(z)*3+clampi(idx,0,2)
	var poly=LEDGES[j]
	var count=poly.size()/2
	var f=FORMS[j]
	var h=f[0]
	var slide=X*f[2]+Z*f[3]
	var tint=STONE[z]
	var dark=Color(tint[1])
	var raw=Color(tint[2])
	var crust=Color(tint[3])
	var rim=Color(tint[5])
	var top=Color(tint[6])
	var ribs=[]
	var strength=[]
	_start=Vector2(.11*j,.31*j)
	# Two offset bedding planes around a pinched inclusion. The cleaved
	# roof and worn sole have unrelated extents and independent break angles.
	for i in count:
		var edge=Vector3(poly[2*i]*.01,0.,poly[2*i+1]*.01)
		var a=sin(2.43*i+5.21*j)
		var b=cos(4.76*i-1.72*j)
		var s=.5+.5*sin(i*TAU/count+1.52*j)
		var bottom=-h*(.86-.11*edge.z-.18*edge.x+.06*b)
		var split=h*(edge.x*f[6]+.16*edge.z+.132*a-.047+.087*b)
		var thickness=h*(.055+.27*s*s)*(.96+.51*b)
		var cap=edge*(f[1]+.094*b)+slide
		var height=h*(1.+f[4]*cap.x+f[5]*cap.z+.054*a)
		height=maxf(height,split+thickness+.205*h)
		var foot=edge*(.69+.111*a)-slide*.31
		var shoulder=maxf(split+thickness+.094*h,height-h*(.22+.087*a+.10*b))
		var seam=edge*(.947+.055*b)+U*split
		var lower=edge*(.926-.05*b)-slide*.21+U*(bottom+h*(.27+.092*b))
		var upper=edge*(.88+.067*a)+slide*.39+U*shoulder
		var band=seam+U*thickness-edge*.012
		var shelf=upper.lerp(cap+U*height,.75-.16*b)+edge*(.041+.022*a)
		ribs.append([foot+U*bottom,lower,seam-edge*.014-U*.065*h,seam,band,
			band+edge*.017+U*.058*h,upper,shelf,cap+U*height])
		strength.append(s)
	var low_center=-U*h*.893-slide*.25
	var high_center=U*h*1.017+slide
	var rotation=Basis.from_euler(Vector3(.17*sin(j*3.7),j*.64,.24*cos(j*1.77)))
	low_center=rotation*low_center
	high_center=rotation*high_center
	for row in ribs:
		for i in row.size():row[i]=rotation*row[i]
	var bounds=AABB(low_center,Vector3.ZERO).expand(high_center)
	for row in ribs:
		for p in row:bounds=bounds.expand(p)
	var pivot=bounds.get_center()
	var scale_=0.
	for row in ribs:
		for p in row:scale_=maxf(scale_,p.distance_to(pivot))
	var turn=Basis.IDENTITY.scaled(Vector3.ONE*(1.088/scale_))
	var center=turn*(pivot)
	high_center=turn*high_center-center
	low_center=turn*low_center-center
	for row in ribs:
		for i in row.size():row[i]=turn*row[i]-center
	_p.clear()
	_n.clear()
	_c.clear()
	_uv.clear()
	for i in count:
		var row=ribs[i]
		var next=ribs[(i+1)%count]
		_u=(next[3]-row[3]).normalized()
		_v=rotation.y
		var f1=.95+.088*cos(i*3.41+j*2.16)
		var shell=crust.lerp(raw,.27+.16*cos(1.13*i-j))
		var bright=Color(tint[4])
		var light=top.lerp(crust,.19+.16*sin(i*2.414))
		var vein=shell.lerp(rim,.26)
		var fresh=raw.lerp(bright,.33+.14*sin(4.1*i+j))
		# Different colours on opposite sides of a fracture keep the
		# strata distinct after mip filtering at hand-sized scale.
		var strips=[[dark,fresh],[fresh.lerp(raw,.47),raw.lerp(crust,.21)],[raw,vein],[vein,shell],
			[shell,shell],[shell,crust],[crust,light],[light.lerp(bright,.29),top]]
		for k in 8:
			var a=row[k]
			var b=next[k]
			var c=next[k+1]
			var d=row[k+1]
			var lower=strips[k][0].darkened(.055)
			var upper=strips[k][1]
			_facet(a,b,c,lower,lower,upper)
			_facet(a,c,d,lower,upper,upper)
		# The grain runs across each broken end without resetting at a fan edge.
		_u=rotation.x
		_v=rotation.z
		var underside=raw.lerp(bright,.26 if z==9 else .13)
		_facet(low_center,next[0],row[0],raw,underside,underside)
		_facet(high_center,row[8],next[8],top,top,top)
		for k in range(_c.size()-54,_c.size()):
			var part=(k-(_c.size()-54))/6
			var paint=_c[k]*(1. if part==8 else f1)
			var alpha=.0
			if part==3:alpha=.44+.53*strength[i]
			elif part==4 or part==2:alpha=.22*strength[i]
			elif part==7 or part==0:alpha=.49*strength[i]
			elif part==8:alpha=.18 if z!=9 else .36
			_c[k]=Color(paint.r,paint.g,paint.b,alpha)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=_p
	data[Mesh.ARRAY_NORMAL]=_n
	data[Mesh.ARRAY_COLOR]=_c
	data[Mesh.ARRAY_TEX_UV]=_uv
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,_surface(z))
	return mesh
