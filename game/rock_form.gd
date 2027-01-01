extends "res://tor.gd"
## A weathering pass on the real two-sided stone. Preserve the convex
## footprint and its exact contact topology. Apply one geological dip per
## family, then chip individual rims and bury the heavier side of the base.

enum Shape { PIER, OUTCROP, LINTEL }

func cut(r,p:Vector3,w:float,d:float,h:float,yaw:float,stamp:int,style:String,dip:Vector3,shape:Shape):
	var lintel:=shape==Shape.LINTEL
	var cleft:=shape!=Shape.PIER
	build(p,w,d,h,yaw,stamp,INF,style)
	var along:=Vector3(cos(yaw),0.,-sin(yaw))
	var back:=Vector3(-along.z,0.,along.x)
	var ground:float=r.height_at(p.x,p.z)
	var n:=edge.size()
	var phase:=posmod(stamp,1223)*.00514
	var steep:=style in ["needle","fin"]
	var plate:=style=="block" or style=="isle" or style=="shoulder"
	var ice:bool=r.zone==3
	var bevel:=.59 if steep else (.13 if plate else .3)
	# The outer facets of eroded stone are much less upright than a
	# fresh basalt joint. Opposite faces still offer a usable grip.
	var wear:float=[.91,.39,.78,.91,.69,1.,.83,.31,.96,.22,.77][r.zone]
	if style=="shoulder":wear*=.47
	var height:=minf(h,6.9)
	# A split along bedding may preserve a wedge of the original top.
	# Only that side offers a broad shoulder. On its broken side the
	# climber must keep gripping, traverse, or scramble farther up.
	var preserved:=phase*.73+posmod(stamp,17)*.241
	var sector:=(1.16 if plate else (.65 if steep else .96))+.19*sin(phase)
	if r.zone in [0,3,7]:sector+=.17
	if not lintel:bottom[0].y=minf(bottom[0].y,ground-1.15)
	for i in n:
		var ray:=top[edge[i]]-p
		var vx:=along.dot(ray)/w
		var vz:=back.dot(ray)/d
		var angle:=atan2(vz,vx)
		var tooth:=sin(3.*angle+phase)*.63+sin(5.*angle-phase)*.37
		var intact:=smoothstep(cos(sector+.69),cos(sector),cos(angle-preserved)) if cleft else .0
		var distance:=Vector2(ray.x,ray.z).length()
		var weather:=clampf(.44+.59*cos(phase+angle)+.42*tooth,0.,1.)
		var breakout:=clampf(.61+.41*cos(phase*.53-2.*angle)+.27*tooth,.15,.99)
		var grade:=clampf(ray.dot(dip),-.62*height,.62*height)
		var keel:=clampf(.72+.52*vz+.23*tooth,.16,1.)
		var lip:=height*(bevel+.34*weather)
		var seat:float=minf(ground-.42,r.height_at(ray.x+p.x,ray.z+p.z)-.41)
		seat=maxf(seat,ground-minf(16.3,3.1*h))
		for layer in RINGS:
			var id:int=1+i+layer*n
			var delta:=top[id]-p
			var f:=clampf((delta.x*ray.x+delta.z*ray.z)/(ray.x*ray.x+ray.z*ray.z),0.,1.)
			var v:=top[id]
			var b:=bottom[id]
			var slope:=f*grade
			if lintel:
				# Weather the middle of the arch into a higher soffit.
				# Keep the two ends deep enough to bed into their piers.
				var crossfall:=clampf((absf(vx*f)-.21)*1.4,0.,1.)
				v.y+=slope-.55*lip*f*f-.35*height*breakout*f*f*f
				if layer==3:b.y+=.16*height*weather
				b.y+=slope*.47-crossfall*(.73+.21*tooth)*height
			else:
				# Asymmetric mass: a sheer core, a cracked shoulder and
				# a broader toe. The outer front need not meet the slope.
				var hard:=1.-smoothstep(.08,.96,weather)
				var ramp:=f*f*(.36+.64*f)
				var brow:=lerpf(p.y+h-ramp*lip,v.y,.51 if ice else .69)
				if plate:
					brow=lerpf(p.y+h-ramp*lip,brow,.38)
				elif steep:
					brow-=height*.11*f*(1.-hard)
				v.y=brow+slope+height*(.06*tooth*f+.09*hard*ramp)
				if layer==2:
					var surface:float=r.height_at(b.x,b.z)
					b.y=minf(b.y,maxf(surface-.59,ground-12.7))
				# The outer ring varies per fracture, exposing a broken
				# bevel or a sheer face rather than a row of cylinders.
				var fracture:=f*f*f*wear*breakout
				var target:=p.y-h*(.62-.33*tooth)
				v.y=lerpf(v.y,minf(v.y,target),fracture*.69)
				var mass:=lerpf(.985,keel,.84*f*f)
				b.y=lerpf(b.y,seat,mass)
			if intact>.001:
				var downcut:=minf(.46*h,(.16+.029*tooth)*distance)
				var level:=p.y+h+f*(grade*.27-downcut)-.12*f*f*f
				v.y=lerpf(v.y,level,intact)
			top[id]=v
			b.y=minf(b.y,v.y-.24)
			bottom[id]=b
	_sync_faces()

# Tor chooses the diagonals while building its convex outline. Delay its
# barycentric solve until weathering is complete, then use the unmodified
# Tor routines for every query, normal and ceiling.
func _triangle(i:int,j:int,k:int):
	tri.append(i)
	tri.append(j)
	tri.append(k)

func _sync_faces():
	var order:=tri
	tri=PackedInt32Array()
	for i in range(0,order.size(),3):
		super._triangle(order[i],order[i+1],order[i+2])
