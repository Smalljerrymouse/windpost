extends "res://item_mesh.gd"
## Rounded profiles for supplies. Reuse the shared poles and cap indices.
func egg(p:Vector3,r:Vector3,col:Color,sides:=10,rows:=6,rot:=Vector3.ZERO,soft:=.73):
	var radius=maxf(maxf(r.x,r.y),r.z)
	var n=sides
	var m=rows
	if radius>.142:
		n=maxi(16,n)
		m=maxi(10,m)
	elif radius>.07:
		n=maxi(10,n)
		m=maxi(6,m)
	super.egg(p,r,col,n,m,rot,1. if soft>.49 else soft)

func lathe(p:Vector3,rings:Array,shades:Array,sides:=10,mat:=Basis.IDENTITY):
	var peak=0.
	for ring in rings:peak=maxf(peak,ring.x)
	var n=sides
	if peak>.12 and n>=10:n=maxi(n,18)
	elif peak>.056 and n>=8:n=maxi(n,12)
	super.lathe(p,rings,shades,n,mat)
