extends RefCounted
## Horizontal flow at a point, in world coordinates. A ledge overhead
## is not a wall. Test at the object's own height, including in arches.
## Probes are stateless so previews, peers and play use identical cover.
const SAMPLES=[.55,1.38,2.55,4.15,6.30]
const LEAK=[.13,.16,.29,.53,.78]
static func exposure(r,q:Vector3,wind:float)->float:
	if wind==0. or not q.is_finite():return 1.
	var from=-signf(wind)
	for i in SAMPLES.size():
		var u=q+Vector3(from*SAMPLES[i],.035*SAMPLES[i],0.)
		if r.camera_blocked(u):
			# Thin obstacles and a ridge just below the wind get a softer wake.
			if not r.camera_blocked(u+Vector3.UP*.39):return lerpf(LEAK[i],1.,.43)
			return LEAK[i]
	return 1.

static func flow(r,q:Vector3,wind:float)->float:
	return wind*exposure(r,q,wind)
