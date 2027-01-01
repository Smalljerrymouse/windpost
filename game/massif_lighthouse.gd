extends RefCounted
## The lens can be seen from the inlet and the final high pass. The tower
## is sited on a shoulder, never in the middle of the last camp's approach.
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const IVORY=Color("fff1ce")
const CORAL=Color("ec5035")
const INK=Color("26344c")
const GILT=Color("ffb543")
const STONE=Color("697080")
const LENS=Color("fffda4")
const HALO="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_add, depth_draw_never;
uniform float strength;
varying float energy;
void vertex(){
	vec4 anchor=MODELVIEW_MATRIX[3];
	float distance_to_eye=length(anchor.xyz);
	float k=clamp(distance_to_eye*0.052,6.0,31.0);
	vec2 corner=VERTEX.xy*k;
	anchor.z+=3.72;
	anchor.xy+=corner;
	energy=(0.74+0.26*strength)*smoothstep(8.0,30.0,distance_to_eye);
	POSITION=PROJECTION_MATRIX*anchor;
}
void fragment(){
	vec2 q=abs(UV-0.5)*2.0;
	float d=length(q);
	float glow=1.0-smoothstep(0.08,0.98,d);
	float rays=max(0.,1.0-q.x*28.0-q.y)*0.53+max(0.,1.0-q.y*39.0-q.x)*0.86;
	float central=1.0-smoothstep(0.1,0.23,d);
	ALBEDO=mix(vec3(1.0,0.62,0.17),vec3(1.0,1.0,0.74),central);
	ALPHA=energy*min(1.0,0.46*glow*glow+central+rays);
}
"""
var site:Vector3
var lens_center:Vector3  # Survey reference also used to reserve the tree corridor.
var visible_lens:Vector3
var height=36.0
var reach=0.0
var glint:MeshInstance3D
var cap:MeshInstance3D
var lens_mat:ShaderMaterial
var final_peak=false
var guide=null
var flash:MeshInstance3D
var blocks
var grottes

func _height(r,p:Vector3)->float:
	var y=r.height_at(p.x,p.z)
	if blocks!=null:y=maxf(y,blocks.highest(p.x,p.z))
	if grottes!=null:
		var h=grottes.span(p)
		if h.x<p.y+.6:y=maxf(y,h.y)
	return y

func _embedded(p:Vector3,d:float)->bool:
	if blocks!=null:
		for q in blocks.list:
			if Vector2(p.x-q.center.x,p.z-q.center.z).length_squared()<(d+q.bound)**2:return true
	if grottes!=null:
		for q in grottes.roofs:
			if Vector2(p.x-q.p.x,p.z-q.p.z).length_squared()<(d+q.radius)**2:return true
	return false

func build(w):
	var r=w.route
	blocks=r.get("tors")
	grottes=r.get("grottes")
	final_peak=w.biome==5
	var summit=r.camps.back().p
	var best=-INF
	# Test both shoulders. Important for seeds where an intermediate ridge
	# hides half of the summit from the starting beach.
	for side in [-1,1]:
		for gap in [9.2,11.4,14.0,18.3,22.5]:
			for offset in [-7.4,-2.6,2.5]:
				var c=r.point(summit.x+side*gap,summit.z+offset)
				if absf(r.trail_x(c.z)-c.x)<7.4: continue
				if w.path_near(c.x,c.z,8.1) or _embedded(c,5.28): continue
				var occupied=false
				for t in r.tiles:
					if absf(t.p.x-c.x)<6.6 and absf(t.p.z-c.z)<6.6:
						occupied=true
						break
				for a in r.passages:
					if absf(a.x-c.x)<a.w+6.2 and absf(a.z-c.z)<a.l+6.2:
						occupied=true
				if occupied: continue
				var low=c.y
				var high=c.y
				for k in 12:
					var h=r.height_at(c.x+cos(k*PI/6)*4.55,c.z+sin(k*PI/6)*4.55)
					low=minf(h,low)
					high=maxf(h,high)
				var obstruction=-2.0
				var start=Vector3(0,1.84,4.42)
				for k in range(2,150):
					var f=float(k)/151
					var p=start.lerp(c,f)
					obstruction=maxf(obstruction,(_height(r,p)-p.y+0.58)/f)
				var score=-1.81*(high-low)-absf(gap-12.0)*0.36-absf(offset+2.6)*0.39+0.24*(c.y-summit.y)
				score-=maxf(0.0,obstruction-15.0)
				if score>best:
					best=score
					site=c
					reach=obstruction
	if best== -INF:
		site=r.point(summit.x+10.0,summit.z-8.0)
	height=clampf(reach+15.5,37.2 if not final_peak else 41.3,52.7)
	if r.shore():
		if reach>height-3.0:
			height=37.2
		else:
			# A knife edge between the initial coarse survey samples can hide
			# the actual lantern. Refine just this single chosen sightline.
			var start=Vector3(0,1.494,4.356)
			var samples=ceili(start.distance_to(site)*3.3)
			for k in range(1,samples):
				var f=float(k)/samples
				var q=start.lerp(site,f)
				var crest=_height(r,q)
				var tunnel=r.passage_at(q)
				if tunnel!=null: crest=maxf(crest,r.crown_pos(tunnel,q.x,q.z))
				reach=maxf(reach,(crest-q.y+0.45)/f)
			if reach>height-1.2:
				var ceiling=minf(84.0,(start.z-site.z)*0.538+start.y-site.y)
				height=clampf(reach+5.4,37.2,ceiling)
				if reach>=height-3.0: height=37.2
	var body=Batch.new()
	var fine=Batch.new()
	_tower(body,fine,r)
	# Distant walls keep their warm colours against the rest of the mountain.
	var bricked=w.geology_mat.duplicate()
	var mat=preload("res://shader_depot.gd").take(w.MAT_CODE.replace("smoothstep(haze.x,haze.y,d)*0.91","smoothstep(34.0,520.0,d)*0.24"))
	bricked.shader=mat
	bricked.set_shader_parameter("mist",w._rgb(w.pal[2]))
	body.emit(w,bricked,"SummitLighthouse")
	cap=fine.emit(w,w.pm,"LanternHardware")
	w.reserved.append([site,6.7])
	w.trunks.append({"p":site,"radius":3.75})
	w.shade_requests.append([site,8.9,false])
	w.shade_requests.append([site,9.4,true])
	for i in range(1,5):
		w.shade_requests.append([site+Vector3(-2.3*i,0,-1.31*i),5.3-i*0.44,false])
	_light(w)
	if reach>=height-3.0 and r.shore(): _guide(w,r)

func _guide(w,r):
	# Some coastlines have a high outcrop across the harbour sight line.
	# Locate an open-frame harbour light on that shoulder. A square cyan
	# frame and a short pulse distinguish it from the striped summit lamp.
	var start=Vector3(0,1.84,4.42)
	var best=-INF
	for i in range(117):
		var z=-74.0-i/9*8.6
		var x=9.3*((i%9)-4)
		var q=r.place(x,z,4.7)
		if absf(q.x-r.trail_x(q.z))<7.4 or w.path_near(q.x,q.z,6.2): continue
		if r.normal_at(q.x,q.z).y<0.61 or _embedded(q,2.72): continue
		var blocked=false
		for a in r.passages:
			if absf(a.x-q.x)<a.w+5 and absf(a.z-q.z)<a.l+5: blocked=true
		for t in r.tiles:
			if absf(t.p.x-q.x)<5.6 and absf(t.p.z-q.z)<5.6: blocked=true
		if blocked: continue
		var line=0.0
		for k in range(3,52):
			var t=float(k)/52
			var p=start.lerp(q,t)
			line=maxf(line,(_height(r,p)-p.y)/t)
		if line>4.7: continue
		var grade=(q.y+9.8-start.y)/(start.z-q.z)
		var score=-absf(grade-0.424)*68.0-absf(q.x)*0.12-line
		if score>best:
			best=score
			guide=q
	if guide==null: return
	var m=Batch.new()
	var top=guide+U*8.39
	var teal=Color("237686")
	var prev=null
	for j in 5:
		var a=0.25*PI+j*PI*0.5
		var d=Vector3(cos(a),0,sin(a))
		var foot=r.point(guide.x+1.86*d.x,guide.z+1.86*d.z)-U*0.48
		var head=top+d*1.07
		if j<4: m.pole(foot,head,0.22,0.15,teal,6)
		if prev!=null:
			var edge=prev[0].lerp(prev[1],0.41)
			var stem=foot.lerp(head,0.41)
			m.pole(stem,prev[1],0.098,0.089,teal,5,false)
			m.pole(edge,head,0.098,0.089,teal,5,false)
			m.pole(stem,edge,0.148,0.138,INK,5,false)
		prev=[foot,head]
	m.pole(top-U*0.34,top,1.72,1.72,INK,8)
	m.pole(top,top+U*0.47,1.56,1.33,IVORY,8)
	m.pole(top+U*0.47,top+U*0.82,1.33,1.30,teal,8)
	m.pole(top+U*0.82,top+U*2.43,0.98,0.99,LENS,8)
	m.pole(top+U*2.43,top+U*3.41,1.72,0.11,teal,8)
	m.pole(top+U*3.41,top+U*5.73,0.076,0.061,INK,5)
	m.tri(top+U*4.25,top+U*5.73,top+X*3.4+U*5.21,GILT)
	m.emit(w,w.geology_mat,"HarbourSignal")
	w.reserved.append([guide,4.3])
	w.shade_requests.append([guide,3.8,true])
	w.trunks.append({"p":guide,"radius":1.56})
	flash=glint.duplicate()
	w.add_child(flash)
	flash.position=top+U*1.53

func _tower(m,f,r):
	var red=Color("d44328") if final_peak else CORAL
	var under=site-U*1.0
	for j in 14:
		var angle=TAU*j/14
		var d=Vector3(cos(angle),0,sin(angle))
		var q=r.point(site.x+d.x*4.06,site.z+d.z*4.06)
		under.y=minf(under.y,q.y-0.6)
		if absf(q.y-site.y)<1.42:
			f.stone(q+U*0.13,Vector3(0.88,0.63,0.91),STONE.lerp(IVORY,0.22),6,angle)
	m.pole(under,site+U*0.47,4.83,4.38,STONE,16)
	m.pole(site+U*0.47,site+U*0.79,4.42,4.42,INK,16)
	var base=site+U*0.79
	var strut=height-4.07
	lens_center=base+U*strut+U*2.15+U*1.62
	if r.shore() and reach<height-3.0:
		# At the shore the lower, forward first-person eye may look straight
		# into a knife edge. Lift only the visible tower, preserving every
		# placement reference and the position of its original foundation.
		var eye=Vector3(0,1.32,0)
		var n=ceili(eye.distance_to(lens_center)*5.0)
		var lift=0.0
		for i in range(1,n):
			var t=float(i)/n
			var q=eye.lerp(lens_center,t)
			var gap=q.y-_height(r,q)
			if gap<0.20: lift=maxf(lift,(0.66-gap)/t)
		strut+=lift
	for j in range(7):
		var lo=j/7.0
		var hi=(j+1.0)/7.0
		var color=IVORY if j%2==0 else red
		var a=base+U*strut*lo
		var b=base+U*strut*hi
		m.pole(a,b,4.05-1.94*lo,4.05-1.94*hi,color,16,false,0.91)
		if j==0: continue
		# Coastal portholes and a stair spiral.
		var angle=j*PI*0.5
		var dir=Vector3(sin(angle),0,cos(angle))
		var p=a.lerp(b,0.5)+dir*(4.05-1.94*(lo+hi)*0.5)
		f.pole(p-dir*0.12,p+dir*0.10,0.72,0.71,INK,10)
		f.pole(p+dir*0.10,p+dir*0.19,0.54,0.54,GILT,10)
		f.pole(p+dir*0.19,p+dir*0.21,0.44,0.44,Color("7ec9cf"),10)
	for i in range(4):
		var rise=(i+1)*0.198
		f.box(site+U*(rise*0.5)+Z*(5.51-0.36*i),Vector3(2.94-0.08*i,rise,0.42),Color("8a8391"))
	f.box(base+Z*3.96+U*1.54,Vector3(2.38,3.09,0.45),INK)
	f.box(base+Z*4.21+U*1.43,Vector3(1.87,2.85,0.10),red)
	f.box(base+Z*4.24+U*2.04,Vector3(1.27,0.69,0.15),LENS)
	f.box(base+Z*4.29+U*2.04,Vector3(0.071,0.79,0.12),INK)
	f.box(base+Z*4.29+U*2.04,Vector3(1.27,0.074,0.12),INK)
	f.stone(base+Z*4.29+U*1.13+X*0.61,Vector3.ONE*0.118,GILT)
	f.box(base+Z*4.15+U*3.07,Vector3(3.07,0.29,1.29),INK)
	f.box(base+Z*4.13+U*3.24,Vector3(3.24,0.16,1.45),red)
	var gallery=base+U*strut
	m.pole(gallery-U*0.09,gallery+U*0.93,2.17,3.76,INK,16)
	m.pole(gallery+U*0.93,gallery+U*1.28,3.87,3.87,red,16)
	m.pole(gallery+U*1.28,gallery+U*1.63,3.89,3.69,INK,16)
	m.pole(gallery+U*1.63,gallery+U*2.15,2.74,2.51,STONE,16)
	var base_lens=gallery+U*2.15
	visible_lens=base_lens+U*1.62
	m.pole(base_lens,base_lens+U*3.24,2.37,2.37,LENS,12)
	var head=base_lens+U*3.24
	m.pole(head,head+U*0.38,2.95,2.96,INK,16)
	m.pole(head+U*0.38,head+U*0.69,3.19,3.19,GILT,16)
	m.pole(head+U*0.69,head+U*2.87,3.43,0.57,red,16)
	m.pole(head+U*2.87,head+U*3.71,0.58,0.37,INK,8)
	m.pole(head+U*3.71,head+U*6.94,0.12,0.094,GILT,6)
	m.stone(head+U*6.94,Vector3.ONE*0.27,GILT)
	for k in 12:
		var a=TAU*k/12
		var p=Vector3(cos(a),0,sin(a))
		var q=Vector3(cos(a+PI/6),0,sin(a+PI/6))
		m.pole(base_lens+p*2.39,head+p*2.39,0.101,0.101,INK,5,false)
		f.pole(gallery+p*3.61+U*1.61,gallery+p*3.61+U*2.91,0.074,0.066,INK,5,false)
		for h in [2.11,2.88]:
			f.pole(gallery+p*3.61+U*h,gallery+q*3.61+U*h,0.061,0.061,INK,5,false)
	var mast=head+U*6.78
	m.quad(mast,mast+X*3.0-U*0.61,mast+X*3.0-U*2.03,mast-U*1.52,red)
	m.tri(mast+X*3.0-U*0.61,mast+X*5.51-U*0.31,mast+X*3.0-U*1.96,red)
	m.tri(mast+X*3.0-U*2.03,mast+X*5.34-U*2.29,mast+X*3.0-U*0.61,red)

func _light(w):
	var shader=preload("res://shader_depot.gd").take(HALO)
	lens_mat=ShaderMaterial.new()
	lens_mat.shader=shader
	glint=MeshInstance3D.new()
	glint.name="PilotLight"
	var quad=QuadMesh.new()
	quad.size=Vector2(2.0,2.0)
	quad.material=lens_mat
	glint.mesh=quad
	glint.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glint.position=visible_lens
	glint.custom_aabb=AABB(Vector3.ONE*-32.0,Vector3.ONE*64.0)
	w.add_child(glint)

func tick(t:float,p:Vector3,low:bool):
	if flash: flash.visible=fposmod(t,3.86)<0.77
	cap.visible=p.distance_squared_to(site)<(6561 if low else 22801)
	lens_mat.set_shader_parameter("strength",pow(0.5+0.5*cos(2.3*t),5.0))
