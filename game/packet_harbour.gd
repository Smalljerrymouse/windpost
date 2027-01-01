extends "res://packet_bay.gd"
## The off-ship scenery of the waiting room & outbound roadstead vista.
## Sculpted Mediterranean-alpine archipelago, masonry lighthouse, cliffside mail village,
## and atmospheric golden-hour coastal shader. Zero collision or gameplay changes.
const INK=Color("243b4f")
const BLUE=Color("2f647b")
const TINT=Color("6fb4b5")
const FOAM=Color("e4f7f0")
const SAIL_OFFSETS=[3.39,.36,5.19]
const CREAM=Color("fff2d4")
const TILE=Color("c9563e")
const SAGE=Color("427e68")
const WARM=Color("ffd77a")
const ROPE=Color("6f4e45")
const SHALE=Color("687c82")
const CLAY=Color("b69c7e")
const PINE=Color("2f6356")
const PINE_HI=Color("5f9b63")
const SUN_LEAF=Color("85b868")
const LIMESTONE=Color("d7c29e")
const BASALT=Color("35515e")
const BLOSSOM=Color("d95b68")
const LAMP_GLOW=Color("ffe59442")

const ISLAND_SHADER="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D cloth : filter_linear_mipmap,repeat_enable;
uniform vec3 sun = vec3(0.684,0.077,0.73);
uniform float tide = 0.0;
uniform bool simple = false;
varying vec3 wpos;
varying vec4 vcol;

void vertex(){
	wpos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	vcol=COLOR;
}

void fragment(){
	vec3 col=vcol.rgb;
	vec3 to_eye=CAMERA_POSITION_WORLD-wpos;
	float dist=length(to_eye);
	vec3 eye=to_eye/max(0.001,dist);
	vec3 sdir=normalize(sun);

	// Low alpha (<0.55) marks self-luminous Fresnel lantern & sunset windows
	if(vcol.a<0.55){
		vec3 glow=mix(col,vec3(1.0,0.92,0.62),0.55)*1.24;
		float haze_l=smoothstep(135.0,390.0,dist)*0.45;
		ALBEDO=mix(glow,vec3(1.0,0.88,0.68),haze_l);
	}else{
		// Geometric facet normal (flipped cleanly to face camera for double-sided meshes)
		vec3 n=normalize(cross(dFdx(wpos),dFdy(wpos)));
		if(dot(n,eye)<0.0) n=-n;

		// World-space coastal sedimentary strata + painterly micro-grain
		float h=wpos.y-(-10.0);
		float grain=0.5;
		if(!simple){
			vec2 tri_uv=vec2(wpos.x+wpos.z,wpos.y*1.85)*0.042;
			float g1=texture(cloth,tri_uv).g;
			float g2=texture(cloth,wpos.xz*0.022+vec2(0.17,0.31)).a;
			float strata=sin(h*2.15+g2*5.2)*0.5+0.5;
			float vertical_wall=1.0-abs(n.y);
			grain=mix(g1,strata,0.52*vertical_wall);
			// Richer sedimentary cliff banding & sunlit botanical variation
			col*=(0.84+0.30*grain);
			col=mix(col,col*vec3(1.08,0.95,0.82),vertical_wall*smoothstep(0.55,0.92,strata)*0.22);
		}

		// Three-tone golden-hour painterly lighting: warm sunset key + rich sapphire shadow + sky bounce
		float ndl=dot(n,sdir);
		float wrap_sun=smoothstep(-0.36,0.85,ndl);
		float up_hem=n.y*0.5+0.5;
		vec3 key_tint=mix(vec3(0.46,0.65,0.82),vec3(1.14,0.97,0.80),wrap_sun);
		vec3 sky_fill=mix(vec3(0.70,0.81,0.90),vec3(1.05,0.99,0.91),up_hem);
		col*=mix(sky_fill,key_tint,0.78);

		// Warm sunset rim grazing cliff edges, roofs, lighthouse & mountain shoulders
		float sun_align=max(0.0,dot(-eye,sdir));
		float rim=pow(1.0-max(0.0,dot(n,eye)),2.2)*smoothstep(-0.15,0.7,ndl+0.35);
		col+=vec3(0.28,0.18,0.09)*rim*(0.50+0.80*sun_align)*(1.0-smoothstep(180.0,380.0,dist));

		// Wet tide-line & lively animated coastal surf collar right at y == SEA (-10.0)
		if(h<1.55 && dist<310.0){
			float wet=1.0-smoothstep(-0.1,0.95,h);
			col*=mix(1.0,0.62,wet*0.88);
			float wave_n=simple?0.5:texture(cloth,wpos.xz*0.052+vec2(tide*0.015,-tide*0.012)).a;
			float surge=0.14*sin(tide*1.85+wpos.x*0.17+wpos.z*0.14+wave_n*4.5);
			float foam_band=1.0-smoothstep(0.0,0.44,abs(h-0.08-surge));
			float lace=smoothstep(0.26,0.76,wave_n+0.24*(1.0-h));
			float near_fade=1.0-smoothstep(190.0,305.0,dist);
			col=mix(col,vec3(0.90,0.99,0.96),foam_band*lace*0.86*near_fade);
		}

		// Dreamy aerial perspective: keeps village (~125m) & hero lighthouse (~195m) rich & crisp,
		// while blending distant 240m..440m archipelago peaks smoothly into the golden-peach horizon!
		vec3 view_dir=-eye;
		float d_sun=length(normalize(vec3(view_dir.x,max(view_dir.y,0.0),view_dir.z))-sdir);
		float warmth=1.0/(1.0+d_sun*d_sun*8.5);
		vec3 haze_lo=mix(vec3(0.66,0.83,0.90),vec3(0.99,0.82,0.63),warmth);
		vec3 haze_hi=mix(vec3(0.46,0.70,0.83),vec3(0.94,0.78,0.65),warmth*0.85);
		float elev=clamp(h/62.0,0.0,1.0);
		vec3 haze_col=mix(haze_lo,haze_hi,smoothstep(0.0,0.78,elev));
		float base_mist=(1.0-smoothstep(0.0,22.0,h))*smoothstep(225.0,360.0,dist)*0.30;
		float far_haze=clamp(smoothstep(195.0,455.0,dist)*0.68+base_mist,0.0,0.76);
		col=mix(col,haze_col,far_haze);

		ALBEDO=col;
	}
}
"""

const CLOUD_SOFT_SHADER="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never;
uniform sampler2D cloth : filter_linear_mipmap,repeat_enable;
uniform vec3 sun = vec3(0.684,0.077,0.73);
varying vec3 wpos;
varying vec4 vcol;
void vertex(){
	wpos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	vcol=COLOR;
}
void fragment(){
	vec3 dir=normalize(wpos-CAMERA_POSITION_WORLD);
	float d=length(dir-normalize(sun));
	float warmth=1.0/(1.0+d*d*8.0);
	float wisp=texture(cloth,wpos.xz*0.009+vec2(0.0,wpos.y*0.015)).g;
	vec3 warm_rim=mix(vec3(0.84,0.91,0.96),vec3(1.0,0.88,0.72),warmth);
	ALBEDO=mix(vcol.rgb,warm_rim,0.52+0.28*warmth);
	ALPHA=vcol.a*smoothstep(0.32,0.78,wisp)*0.22;
}
"""

var island_mat:ShaderMaterial
var cloud_soft_mat:ShaderMaterial

func setup():
	super.setup()
	_attach_scenic_shaders()

func _attach_scenic_shaders():
	island_mat=paint(ISLAND_SHADER)
	island_mat.set_shader_parameter("cloth",load(Grain))
	island_mat.set_shader_parameter("sun",_active_sun())
	var road=get_node_or_null("Roadstead")
	if road is MeshInstance3D:
		road.material_override=island_mat
	cloud_soft_mat=paint(CLOUD_SOFT_SHADER)
	cloud_soft_mat.set_shader_parameter("cloth",load(Grain))
	cloud_soft_mat.set_shader_parameter("sun",_active_sun())
	if is_instance_valid(clouds) and clouds is MeshInstance3D:
		clouds.material_override=cloud_soft_mat

func _active_sun()->Vector3:
	if morning!=null:
		var s=morning.get_shader_parameter("sun")
		if s is Vector3 and s.length_squared()>0.01:
			return s.normalized()
		var k=morning.get_shader_parameter("key")
		if k is Vector3 and k.length_squared()>0.01:
			return k.normalized()
	return KEY.normalized()

func _islands():
	var m=Craft.new()
	# Angular gaps leave the bow channel and its silhouette clear.
	_range(m,-1.36,1.16,301.,[0,13,28,24,39,65,58,64,46,29,34,18,7,0])
	_range(m,.938,1.04,327.,[0,11,18,32,46,37,21,34,31,17,7,0])
	_range(m,2.67,1.99,312.,[0,12,32,44,36,52,49,35,31,19,38,49,45,24,12,0])
	_range(m,-2.68,1.13,254.,[0,12,18,27,52,57,40,24,19,0])
	_range(m,-1.71,1.36,175.,[0,14,19,29,26,36,43,31,28,9,7,0])
	_range(m,.389,1.186,194.,[0,6,17,21,29,27,36,32,14,19,15,15,9,7,0])
	_range(m,2.526,1.28,186.,[0,12,23,21,19,17,11,14,21,17,9,0])
	# Portside mail quay. The cap of the long outcrop supports a settlement.
	var port=Vector3(-81.,SEA,-27.)
	_headland(m,port,Vector2(24.,38.),3.8,-X*1.8,24)
	_quay(m,port)
	# The striped landfall light and a lower green pierhead light at the stern.
	_station(m,Vector3(66.,SEA,-75.),1.)
	_station(m,Vector3(-71.,SEA,42.),-1.)
	var east=Vector3(96.,SEA,15.)
	_headland(m,east,Vector2(28.,32.),5.1,X*4.57,24)
	for patch in [[8.,.8,7.,12.,12.],[-3.,2.,-5.,11.,12.],[5.,3.1,-9.,9.,14.],[4.,4.,2.,6.,11.]]:
		var p=east+Vector3(patch[0],patch[1],patch[2])
		_bluff(m,p,patch[3],patch[4],8.)
	for i in 10:
		var q=east+Vector3(-12.+i*.71,5.06,i*3.51-15.07)
		_canopy(m,q,3.42+1.04*sin(i*1.56))
	for j in 3:
		var q=east+Vector3(-12.+j*.76,5.04,5.32+j*5.)
		_hut(m,q,-X,6.,4.17,3.97+j*.24,[TILE,BLUE,TILE][j])
	_palm(m,east+Vector3(-14.,5.,3.),6.695)
	_cypress(m,east+Vector3(-15.,5.0,-4.),6.4)
	_cypress(m,east+Vector3(-13.,5.0,12.),5.8)
	_bluff(m,east-X*16.-Z*15.,10.744,7.458,8.69)
	_bluff(m,east-X*21.-Z*9.,6.363,4.748,7.632)
	# Wave-cut stacks near the western entrance.
	var stack=Vector3(-57.,SEA,-99.)
	_headland(m,stack,Vector2(15.,10.),1.67,Vector3.ZERO,16)
	_bluff(m,stack,7.,11.,6.)
	_bluff(m,stack+Vector3(8.,0,1.13),3.54,7.3,4.2)
	_bluff(m,stack+Vector3(-11.,0,1.1),3.27,5.32,2.65)
	_bluff(m,stack+Vector3(17.9,-.4,-.62),1.91,3.93,2.03)
	m.emit(self,sky_mat,"Roadstead")

static func _catmull(p0:float,p1:float,p2:float,p3:float,t:float)->float:
	var t2=t*t
	var t3=t2*t
	return 0.5*((2.0*p1)+(-p0+p2)*t+(2.0*p0-5.0*p1+4.0*p2-p3)*t2+(-p0+3.0*p1-3.0*p2+p3)*t3)

# Sculpted alpine-coastal mountain ranges with smooth Catmull-Rom ridges,
# pine-forested foothills, coastal cliff spurs, and offshore sea-stacks.
func _range(m,a,span,radius,profile):
	var outer=radius>200.
	var previous=[]
	var steps=6
	var pcount=profile.size()
	var n=(pcount-1)*steps
	var phase=radius*.146+a*2.3
	for j in n+1:
		var i=mini(pcount-2,j/steps)
		var t=float(j)/steps-i
		var h0=float(profile[maxi(0,i-1)])
		var h1=float(profile[i])
		var h2=float(profile[mini(pcount-1,i+1)])
		var h3=float(profile[mini(pcount-1,i+2)])
		var h=maxf(0.0,_catmull(h0,h1,h2,h3,t))
		var edge_taper=smoothstep(0.0,0.08,float(j)/n)*smoothstep(1.0,0.92,float(j)/n)
		h*=edge_taper

		var theta=a+span*float(j)/n
		var dir=X*sin(theta)-Z*cos(theta)
		var tangent=Z*sin(theta)+X*cos(theta)
		var bar=sin(j*.47+phase)
		var angle=.62*bar+.24*sin(1.42*j+phase*.7)+.14*cos(2.65*j)
		var peak=h*(1.+.045*sin(2.1*j+span)+.055*cos(1.18*j+phase))
		var d=radius+10.5*cos(.24*j+span)+5.5*sin(.78*j+phase)
		var p=U*SEA+dir*d
		var exposed=.5+.5*cos(phase+.68*j)

		# 6 sculptural elevation ribs from wave-washed coastal cliff toe to sweeping crest (smooth non-spiky contours!)
		var ridge=p+U*peak+tangent*(1.6*sin(.54*j+phase))
		var upper=p+U*(peak*(.75+.035*angle))-dir*(8.8+2.6*sin(.42*j))+tangent*(2.0*bar)
		var shoulder=p+U*(peak*(.48+.04*angle))-dir*(18.2+3.4*cos(.35*j+phase))+tangent*(2.2*sin(.48*j))
		var forest=p+U*(peak*(.23+.035*angle)+minf(peak*.16,2.0))-dir*(28.2+3.8*sin(.31*j+phase))+tangent*(1.6*cos(.42*j))
		var cliff=p+U*(minf(peak*.12,2.8)+.65*smoothstep(2.0,12.0,peak))-dir*(35.8+3.2*cos(.38*j))+tangent*(1.2*bar)
		var shore=p-dir*(42.5+3.8*sin(.32*j+phase))-U*1.35

		# Rich coastal-alpine mineral & pine palette (warmer sandstone cliffs + lush teal pine foothills)
		var c_base=BASALT.lerp(SHALE,.40+.20*exposed)
		var c_cliff=SHALE.lerp(CLAY,.48+.24*exposed)
		var c_forest=PINE.lerp(SAGE,.46+.26*exposed)
		var c_mid=Color("587f8e").lerp(CLAY,.36+.22*exposed) if not outer else Color("638ca2").lerp(LIMESTONE,.30+.20*exposed)
		var c_upper=Color("7498ab").lerp(LIMESTONE,.42+.24*exposed)
		var c_crest=Color("8eaec0").lerp(CREAM,.38+.24*exposed)
		if peak>34.0:
			c_crest=c_crest.lerp(Color("f4f2e8"),clampf((peak-34.0)/42.0,0.0,0.52))

		var now=[shore,cliff,forest,shoulder,upper,ridge,c_base,c_cliff,c_forest,c_mid,c_upper,c_crest]
		if j:
			# Clean continuous quad strata with zero spiky pinched artifacts
			m.band(previous[0],shore,cliff,previous[1],previous[6],c_cliff)
			m.band(previous[1],cliff,forest,previous[2],previous[7],c_forest)
			m.band(previous[2],forest,shoulder,previous[3],previous[8],c_mid)
			m.band(previous[3],shoulder,upper,previous[4],previous[9],c_upper)
			m.band(previous[4],upper,ridge,previous[5],previous[10],c_crest)

			# Subtle sunlit quartz/limestone crest catch-light on tall summits
			if peak>30.0 and (j%4==1):
				var v0=ridge-dir*.18
				var v1=previous[5].lerp(ridge,.55)-dir*.15
				var v2=upper.lerp(ridge,.45)-dir*.20
				m.wash(v0,v1,v2,CREAM.lerp(c_crest,.35),c_crest,c_upper)

			# Occasional nearshore coastal islets / rocky sea-stacks grounding the foothills
			if not outer and peak>14.0 and j%11==5 and j>7 and j<n-7:
				var stack_p=shore-dir*(8.5+4.5*exposed)+U*1.35
				_sea_stack(m,stack_p,4.2+2.8*exposed,2.8+3.6*exposed,phase+j)
		previous=now

# Sculpted rocky coastal sea-stack with tapered strata and optional pine tuft
func _sea_stack(m,p:Vector3,r:float,h:float,seed_v:float):
	var segs=10
	var base=[]
	var mid=[]
	var top=[]
	for k in segs:
		var a=TAU*k/segs
		var w=0.84+0.22*sin(a*3.0+seed_v)+0.12*cos(a*5.0-seed_v)
		var d=Vector3(cos(a)*r*w,0.0,sin(a)*r*w*0.86)
		base.append(p+d*1.18-U*1.1)
		mid.append(p+d*0.86+U*(h*0.48+0.35*sin(k*2.1+seed_v)))
		top.append(p+d*0.44+U*(h*0.88+0.25*cos(k*1.7+seed_v)))
	var peak=p+U*h
	for k in segs:
		var a0=base[k-1]; var b0=base[k]
		var a1=mid[k-1];  var b1=mid[k]
		var a2=top[k-1];  var b2=top[k]
		m.band(a0,b0,b1,a1,BASALT,SHALE)
		m.band(a1,b1,b2,a2,SHALE,CLAY)
		m.wash(a2,b2,peak,CLAY,CLAY.lerp(PINE_HI,.45),PINE_HI)
	if h>4.5:
		_canopy(m,peak-U*0.4,2.4)

# Smooth stratified coastal headland with undercut tide shelf, layered sandstone cliffs,
# natural domed emerald meadow crown, and weathered reef boulder courses.
func _headland(m,p,r,h,lean,n):
	var segs=maxi(n,24)
	var ring=[]
	var phase=p.z*.13+p.x*.07
	for i in segs:
		var a=TAU*float(i)/segs
		var d=Vector3(cos(a)*r.x,0.0,sin(a)*r.y)
		var wave=0.95+0.095*cos(3.0*a+phase)+0.055*sin(5.0*a-phase*.6)+0.032*cos(7.0*a+phase*.3)
		var shore_p=p+d*(wave*1.08)-U*0.95
		var ledge_p=p+d*(wave*1.01)+U*(0.42+0.18*sin(4.0*a+phase))
		var cliff_mid=p+d*(wave*0.91)+lean*0.45+U*(h*0.52+0.22*cos(5.0*a+phase))
		var rim_p=p+d*(wave*0.80)+lean*0.92+U*(h+0.18*sin(3.0*a+phase))
		var meadow_in=p+d*(wave*0.44)+lean+U*(h+0.68+0.26*cos(2.0*a+phase))
		ring.append([shore_p,ledge_p,cliff_mid,rim_p,meadow_in])
	var crown_ctr=p+lean+U*(h+1.05)
	for i in segs:
		var a=ring[i-1]
		var b=ring[i]
		# 4 sculpted coastal strata bands: wet basalt -> slate cliff -> sandstone bluff -> lush meadow dome
		m.band(a[0],b[0],b[1],a[1],BASALT,SHALE*.88)
		m.band(a[1],b[1],b[2],a[2],SHALE*.92,CLAY*.94)
		m.band(a[2],b[2],b[3],a[3],CLAY,LIMESTONE)
		m.band(a[3],b[3],b[4],a[4],PINE_HI*.92,Color("73ad68"))
		m.tri(a[4],b[4],crown_ctr,Color("82ba70"))
		# Sculpted coastal reef boulders & cliffside grass tussocks around the waterline
		var k1=0.5+0.5*sin(float(i)*1.37+phase)
		if i%3==0:
			var bpos=a[1].lerp(b[1],0.45)-U*0.25
			var br=1.35+1.75*k1
			var bh=0.85+1.45*k1
			_boulder(m,bpos,Vector3(br,bh,br*0.82),SHALE.lerp(CLAY,k1*0.45),phase+i)
			if k1>0.52:
				var out_dir=(a[0]-p).normalized()
				_boulder(m,bpos+out_dir*(br*0.85)-U*0.2,Vector3(br*0.62,bh*0.52,br*0.58),BASALT.lerp(SHALE,0.5),phase+i*1.9)
		if i%4==1 and h>2.8:
			var bush_p=a[3].lerp(b[3],0.5)+U*0.1
			_shrub(m,bush_p,1.1+0.6*k1,PINE_HI if i%8==1 else SAGE)

# Smooth natural wave-worn boulder (higher symmetry & soft shading than 4-sided stone)
func _boulder(m,p:Vector3,s:Vector3,col:Color,seed_v:float):
	var segs=8
	var r0=[]; var r1=[]
	for k in segs:
		var a=TAU*k/segs
		var w=0.86+0.18*sin(a*3.0+seed_v)
		var v=Vector3(cos(a)*s.x*w,0.0,sin(a)*s.z*w)
		r0.append(p+v*1.05-U*s.y*0.35)
		r1.append(p+v*0.74+U*s.y*(0.58+0.12*cos(a*2.0+seed_v)))
	var top=p+U*s.y
	for k in segs:
		m.band(r0[k-1],r0[k],r1[k],r1[k-1],col*.72,col)
		m.tri(r1[k-1],r1[k],top,col*1.08)

# Sculpted terraced coastal limestone bluff with smooth strata & emerald mossy crest
func _bluff(m,p,w,h,l):
	var segs=16
	var strip=[]
	var seed_v=p.x*0.11+p.z*0.17
	for k in segs:
		var t=TAU*float(k)/segs
		var wobble=0.90+0.11*sin(3.0*t+seed_v)+0.06*cos(5.0*t-seed_v)
		var d=Vector3(w*cos(t)*wobble,0.0,l*sin(t)*wobble)
		var base_p=p+d*1.08-U*0.85
		var mid_p=p+d*0.92+U*(h*0.44+0.25*sin(4.0*t+seed_v))
		var brow_p=p+d*0.74-X*w*0.08+U*(h*0.84+0.22*cos(3.0*t+seed_v))
		var cap_in=p+d*0.42-X*w*0.06+U*(h*0.98)
		strip.append([base_p,mid_p,brow_p,cap_in])
	var crown=p-X*w*0.05+U*(h*1.04)
	for k in segs:
		var one=strip[k-1]
		var two=strip[k]
		m.band(one[0],two[0],two[1],one[1],BASALT.lerp(SHALE,.45),SHALE)
		m.band(one[1],two[1],two[2],one[2],CLAY*.90,LIMESTONE)
		m.band(one[2],two[2],two[3],one[3],SAGE,PINE_HI)
		m.tri(one[3],two[3],crown,Color("7bb36c"))

# Lush multi-tiered Mediterranean stone-pine / coastal oak (replaces chunky 5-sided blobs!)
func _canopy(m,p,h):
	var s=maxf(h,1.8)
	var lean=Vector3(sin(p.x*0.3+p.z*0.2)*0.22,0.0,cos(p.z*0.3)*0.18)*s
	var mid=p+U*(s*0.42)+lean*0.45
	var top=p+U*(s*0.76)+lean
	m.pole(p-U*0.35,mid,s*0.095,s*0.068,ROPE,7,false)
	m.pole(mid,top,s*0.068,s*0.042,ROPE,6,false)
	# Forked boughs supporting 6 sculpted overlapping foliage clouds
	var puffs=[
		[Vector3(0.0,0.08,0.0), Vector3(0.68,0.34,0.64), PINE_HI],
		[Vector3(0.36,-0.06,0.22), Vector3(0.52,0.28,0.48), SAGE],
		[Vector3(-0.34,-0.05,0.24), Vector3(0.50,0.28,0.46), PINE],
		[Vector3(0.18,-0.07,-0.34), Vector3(0.50,0.27,0.48), PINE],
		[Vector3(-0.26,-0.04,-0.28), Vector3(0.46,0.26,0.46), SAGE],
		[Vector3(0.06,0.26,0.04), Vector3(0.44,0.22,0.42), SUN_LEAF],
	]
	for pf in puffs:
		var q=top+pf[0]*s
		var rad=pf[1]*s
		_foliage_puff(m,q,rad,pf[2])

func _foliage_puff(m,p:Vector3,r:Vector3,col:Color):
	var segs=9
	var r_bot=[]; var r_mid=[]; var r_top=[]
	for k in segs:
		var a=TAU*k/segs
		var wob=0.90+0.12*sin(a*3.0+p.x)
		var dir=Vector3(cos(a)*r.x*wob,0.0,sin(a)*r.z*wob)
		r_bot.append(p+dir*0.72-U*r.y*0.58)
		r_mid.append(p+dir*1.04+U*r.y*0.04)
		r_top.append(p+dir*0.56+U*r.y*0.72)
	var apex=p+U*r.y
	var under=p-U*r.y*0.72
	for k in segs:
		m.tri(under,r_bot[k],r_bot[k-1],col.darkened(0.28))
		m.band(r_bot[k-1],r_bot[k],r_mid[k],r_mid[k-1],col.darkened(0.18),col)
		m.band(r_mid[k-1],r_mid[k],r_top[k],r_top[k-1],col,col.lightened(0.10))
		m.tri(r_top[k-1],r_top[k],apex,col.lightened(0.16))

# Lush organically ruffled Mediterranean coastal cypress spire (layered foliage tufts, never smooth cones!)
func _cypress(m,p:Vector3,h:float):
	m.pole(p-U*0.3,p+U*h*0.22,h*0.046,h*0.034,ROPE,6,false)
	var tiers=[
		[0.24, 0.21, 0.16, PINE],
		[0.42, 0.19, 0.15, PINE.lerp(SAGE,.35)],
		[0.60, 0.15, 0.14, SAGE],
		[0.76, 0.11, 0.13, SAGE.lerp(PINE_HI,.45)],
		[0.91, 0.065, 0.11, PINE_HI],
	]
	for t in tiers:
		_foliage_puff(m,p+U*h*t[0],Vector3(h*t[1],h*t[2],h*t[1]),t[3])

func _shrub(m,p:Vector3,r:float,col:Color):
	_foliage_puff(m,p+U*r*0.32,Vector3(r,r*0.58,r*0.92),col)

func _bougainvillea(m,p:Vector3,r:float):
	_foliage_puff(m,p+U*r*0.30,Vector3(r*1.05,r*0.52,r*0.95),PINE)
	for off in [Vector3(0.32,0.44,0.22),Vector3(-0.28,0.48,-0.16),Vector3(0.05,0.56,0.08)]:
		_foliage_puff(m,p+off*r,Vector3(r*0.48,r*0.34,r*0.46),BLOSSOM)

# Graceful 5-segment arching ringed coconut palm with 10 curved feathered fronds
func _palm(m,p,h):
	var bend_dir=Vector3(cos(p.z*0.27+p.x*0.19),0.0,sin(p.z*0.27+p.x*0.19)).normalized()
	var prev=p-U*0.35
	var segs=5
	for i in range(1,segs+1):
		var t=float(i)/segs
		var next=p+U*(h*t)+bend_dir*(h*0.22*t*t)
		var ra=lerpf(0.24,0.11,float(i-1)/segs)
		var rb=lerpf(0.24,0.11,t)
		m.pole(prev,next,ra,rb,ROPE.lightened(0.08 if i%2==0 else -0.04),7,false)
		prev=next
	var crown=prev
	# Three cozy coconuts nestled beneath the crown
	for c_i in 3:
		var ca=TAU*c_i/3.0
		_boulder(m,crown+Vector3(cos(ca)*0.22,-0.18,sin(ca)*0.22),Vector3(0.18,0.22,0.18),Color("634029"),c_i)
	# 10 curved feathered fronds in two lush overlapping tiers (upper sunlit, lower arching)
	for tier in 2:
		var count=5
		for j in count:
			var a=TAU*(float(j)+tier*0.5)/count+p.x*0.13
			var dir=Vector3(cos(a),0.0,sin(a))
			var flen=h*(0.44 if tier==0 else 0.52)
			var arch=h*(0.17 if tier==0 else 0.11)
			var drop=h*(0.14 if tier==0 else 0.28)
			var fw=h*0.095
			var col=SUN_LEAF if tier==0 else (PINE_HI if j%2==0 else SAGE)
			m.frond(crown+U*(0.08 if tier==0 else -0.04),dir*flen,arch,drop,fw,col)

# ============================================================
# HERO LIGHTHOUSE ISLAND: Masonry Tower + Corbelled Gallery +
# Crystal Fresnel Room + Stone Jetty + Keeper's Cottage + Pines
# ============================================================
func _station(m,p,flag):
	var rock=flag>0
	var f=X*(-flag)
	var side=f.cross(U).normalized()
	var h=5.96 if rock else 4.46
	var factor=1.0 if rock else 0.76
	_headland(m,p,Vector2(23.5,18.5) if rock else Vector2(19.0,16.0),h,-f*1.8,26)
	# Sculpted layered limestone backdrop ledges behind the lighthouse + natural rugged skerry rocks
	_bluff(m,p-Z*6.8-f*9.5,7.4,h+1.6,5.8)
	_bluff(m,p+Z*8.5-f*13.0,6.2,h+2.4,7.6)
	_bluff(m,p+Z*6.0+f*14.5,5.2,h*0.66,5.0)
	# Compact rocky skerries off the lighthouse point (natural coastal reef, not oversized mounds)
	_sea_stack(m,p+f*21.0-Z*10.5,2.8,2.4,1.7)
	_sea_stack(m,p-f*19.5+Z*14.5,3.0,2.8,4.2)

	var floor_pos=p+U*h
	# Cozy stone parapet & curving timber cove jetty on the seaward approach
	var pier_base=p+f*14.5+Z*10.2+U*1.55
	var pier_dir=(f*0.75+Z*0.66).normalized()
	var pier_side=pier_dir.cross(U).normalized()
	m.box(pier_base+pier_dir*4.2+U*0.25,Vector3(8.4,0.34,2.8),Color("b58258"))
	for k in 4:
		var pp=pier_base+pier_dir*(1.2+k*2.3)
		for s in [-1.0,1.0]:
			var post=pp+pier_side*(s*1.22)
			m.pole(post-U*2.4,post+U*0.95,0.16,0.14,ROPE,6,false)
			m.pole(post+U*0.86,post+U*1.04,0.17,0.16,CREAM,5)
	# Winding stone steps ascending from the jetty to the lighthouse terrace
	for st in 5:
		var sp=pier_base.lerp(floor_pos+f*6.0+Z*5.5,float(st)/4.0)
		m.box(sp+U*0.2,Vector3(2.4,0.45,1.8),LIMESTONE.darkened(0.06*st))

	# Lush Mediterranean coastal garden around the lighthouse & cottage
	for v in [Vector3(8.2,0.1,2.6),Vector3(5.8,0.1,-6.4),Vector3(-7.6,0.2,-5.0),Vector3(-4.5,0.3,8.2)]:
		_canopy(m,floor_pos+v,3.4+0.6*sin(v.x))
	_cypress(m,floor_pos+f*5.4-Z*6.2,7.2*factor)
	_cypress(m,floor_pos-f*6.8+Z*6.8,6.5*factor)
	_cypress(m,floor_pos-f*8.2+Z*4.5,5.4*factor)
	_palm(m,floor_pos+Z*7.2+f*5.4,7.1)
	_palm(m,floor_pos-Z*8.0+f*4.2,5.9)
	_bougainvillea(m,floor_pos+f*4.8+Z*3.4,1.65)
	_bougainvillea(m,floor_pos-f*4.2-Z*5.2,1.5)

	# Charming Keeper's Stone Cottage nestled beside the lighthouse
	_hut(m,floor_pos+Z*5.2-f*3.2,f,5.4,5.4,3.95,TILE if rock else SAGE)
	# Low whitewashed stone terrace wall encircling the lighthouse plaza
	var b=floor_pos+f*1.15-Z*2.35
	var u=U*factor
	for k in 14:
		var a0=TAU*k/14.0
		var a1=TAU*(k+1)/14.0
		var w0=b+Vector3(cos(a0),0,sin(a0))*(5.6*factor)
		var w1=b+Vector3(cos(a1),0,sin(a1))*(5.6*factor)
		m.band(w0-u*0.25,w1-u*0.25,w1+u*0.72,w0+u*0.72,CLAY,LIMESTONE)
		m.quad(w0+u*0.72,w1+u*0.72,w1+u*0.72-(w1-b).normalized()*0.38,w0+u*0.72-(w0-b).normalized()*0.38,CREAM)

	# Grand 16-Sided Royal Nautical Masonry Lighthouse
	var hue=TILE if rock else Color("24726d")
	# Bevelled granite plinth + projecting stone stringcourses between crimson/cream bands
	for spec in [
		[-0.35, 0.72, 3.85, 3.48, BASALT],
		[ 0.72, 1.32, 3.44, 3.16, LIMESTONE],
		[ 1.32, 1.56, 3.24, 3.04, CREAM],
		[ 1.56, 4.72, 2.94, 2.54, hue],
		[ 4.72, 4.94, 2.66, 2.58, LIMESTONE],
		[ 4.94, 8.92, 2.54, 2.12, CREAM],
		[ 8.92, 9.14, 2.24, 2.16, LIMESTONE],
		[ 9.14,12.48, 2.12, 1.76, hue],
		[12.48,13.52, 1.76, 1.66, CREAM],
		[13.52,14.12, 1.78, 2.58, INK],
		[14.12,14.38, 2.62, 2.68, Art.RIM],
	]:
		m.pole(b+u*spec[0],b+u*spec[1],spec[2]*factor,spec[3]*factor,spec[4],16,false)

	# 4 carved granite corner buttresses + arched golden-lit lighthouse doorway
	for k in 4:
		var ba=TAU*k/4.0+0.4
		var bd=Vector3(cos(ba),0,sin(ba))*factor
		m.pole(b+bd*3.45-u*0.2,b+bd*2.98+u*1.45,0.48*factor,0.28*factor,LIMESTONE,6)
	var door_pos=b+f*(3.02*factor)+u*1.45
	m.plane(door_pos,side*(0.62*factor),u*(0.96*factor),INK)
	m.plane(door_pos+f*0.04,side*(0.46*factor),u*(0.78*factor),LAMP_GLOW)
	m.box(door_pos+u*(1.05*factor),Vector3(1.5*factor,0.22*factor,0.45*factor),LIMESTONE)

	# 12 Sculpted Stone Corbel Brackets supporting the cantilevered gallery deck
	for k in 12:
		var ca=TAU*k/12.0
		var cd=Vector3(cos(ca),0,sin(ca))*factor
		m.pole(b+cd*1.74+u*13.05,b+cd*2.48+u*13.98,0.16*factor,0.22*factor,LIMESTONE,5,false)

	# Gallery stone floor + 16-post wrought-iron railing with top & mid hoops
	m.disk(b+u*14.38,2.66*factor,2.66*factor,BLUE,16)
	var r_rad=2.48*factor
	for j in 16:
		var a0=TAU*j/16.0
		var a1=TAU*(j+1)/16.0
		var d0=Vector3(cos(a0),0,sin(a0))
		var d1=Vector3(cos(a1),0,sin(a1))
		var p0=b+d0*r_rad
		var p1=b+d1*r_rad
		m.pole(p0+u*14.38,p0+u*15.32,0.052*factor,0.048*factor,INK,4,false)
		m.pole(p0+u*15.30,p1+u*15.30,0.068*factor,0.068*factor,CREAM,4,false)
		m.pole(p0+u*14.84,p1+u*14.84,0.042*factor,0.042*factor,INK,4,false)

	# Luminous Crystal Fresnel Lantern Room (self-luminous LAMP_GLOW core + 8 bronze mullions)
	m.pole(b+u*14.38,b+u*14.78,1.62*factor,1.58*factor,INK,16,false)
	m.pole(b+u*14.78,b+u*16.82,1.44*factor,1.44*factor,LAMP_GLOW,16,false)
	# Internal bright brass Fresnel optic rings
	m.pole(b+u*15.48,b+u*16.12,1.49*factor,1.49*factor,WARM,14,false)
	for i in 8:
		var angle=TAU*i/8.0
		var dir=(X*cos(angle)+Z*sin(angle))*factor
		m.pole(b+dir*1.48+u*14.70,b+dir*1.48+u*16.92,0.078*factor,0.068*factor,INK,5,false)
		# Recessed glowing arched tower windows on the masonry shaft
		if i%2==0:
			for j in 2:
				var at=b+u*(6.35+4.25*j)+dir*(2.40-0.42*j)
				m.plane(at,dir.cross(U)*(0.28*factor),u*(0.52*factor),INK)
				m.plane(at+dir*0.03,dir.cross(U)*(0.19*factor),u*(0.38*factor),LAMP_GLOW)

	# Sculpted Crimson-Copper Domed Cupola + Gilded Finial Sphere + Weathervane Pennant
	m.pole(b+u*16.82,b+u*17.16,1.98*factor,2.14*factor,INK,16,false)
	m.pole(b+u*17.16,b+u*17.95,2.18*factor,1.52*factor,hue,16,false)
	m.pole(b+u*17.95,b+u*18.72,1.52*factor,0.48*factor,hue.lightened(0.08),16,false)
	m.pole(b+u*18.72,b+u*19.12,0.48*factor,0.12*factor,Art.RIM,12,false)
	m.pole(b+u*19.12,b+u*20.65,0.095*factor,0.055*factor,INK,6)
	m.octa(b+u*19.22,Vector3(0.32,0.32,0.32)*factor,Art.RIM)
	m.tri(b+u*20.52,b+u*19.72,b+u*20.22+X*(1.95*factor),TILE)

# ============================================================
# TERRACED MEDITERRANEAN MAIL VILLAGE & STONE QUAY
# Carefully composed for BOTH the 136 home camera (-X/-Z face)
# and the ship promenade deck (+X face)!
# ============================================================
func _quay(m,p):
	var q=p+U*3.8
	# Sculpted lower sandstone headland shelves (lower & terraced so village shines from ALL sides!)
	var toe=p+X*12.0+Z*24.5
	_bluff(m,toe,6.8,5.2,8.4)
	_boulder(m,toe+X*5.8+Z*2.0,Vector3(4.5,2.1,4.2),SHALE,1.1)
	_boulder(m,toe+X*6.4-Z*3.2,Vector3(2.6,1.4,3.1),SHALE*.85,2.4)
	_boulder(m,toe+X*8.9+Z*4.1,Vector3(2.4,1.3,2.7),BASALT.lerp(SHALE,.6),3.7)

	# Stepped garden cliffs on the -X / -Z seaward flank (graceful height 4.2..6.8m so cottages crown the ridge!)
	_bluff(m,p-X*11.5-Z*14.5,8.2,5.6,11.0)
	_bluff(m,p-X*13.0+Z*4.5,8.4,6.4,11.5)
	_bluff(m,p-X*8.5+Z*22.0,7.5,5.4,9.2)
	# Sea-stacks off the village headland tip
	_sea_stack(m,p-X*23.0-Z*21.0,4.2,4.6,2.1)
	_sea_stack(m,p-X*25.5+Z*12.0,3.6,3.4,5.4)

	# Terraced whitewashed stone retaining wall along the camera-facing cliff crest
	for seg in 6:
		var z0=-18.0+seg*6.2
		var wp=q-X*8.2+Z*z0+U*1.6
		m.box(wp,Vector3(1.2,2.4,6.0),LIMESTONE)
		m.box(wp+U*1.28,Vector3(1.42,0.22,6.2),CREAM)

	# Charming Cliffside Cottages facing BOTH the +X quay AND the -X/-Z sunset bay!
	for spec in [
		[-1.0,-18.0, 6.7, 5.0, 4.5, TILE, X],
		[ 2.0,-11.8, 7.0, 5.4, 6.6, INK,  X],
		[-0.9, -5.2, 6.4, 5.9, 4.8, TILE, X],
		[ 3.5,  2.2, 7.1, 6.7, 7.7, TILE, X],
		[ 0.6,  8.3, 6.4, 4.2, 5.0, BLUE, X],
		[ 1.3, 13.8, 6.4, 5.2, 5.9, SAGE, X],
		# Upper western-terrace cliffside cottages visible right behind the 136 home title!
		[-9.4,-13.5, 5.6, 5.2, 5.2, TILE, -X],
		[-10.2, 2.8, 6.0, 5.6, 5.8, BLUE, -X],
		[-7.6, 17.5, 5.4, 4.8, 4.6, TILE, -X],
	]:
		var elev=2.1 if spec[6]==-X else 0.0
		var where=q+X*spec[0]+Z*spec[1]+U*elev
		_hut(m,where,spec[6],spec[2],spec[3],spec[4],spec[5])

	# Iconic Seaside Post-Office Bell-Tower Campanile crowning the village silhouette!
	var belfry=q-X*5.6-Z*4.2+U*2.4
	m.box(belfry+U*4.2,Vector3(4.2,8.4,4.2),CREAM)
	m.box(belfry+U*6.4,Vector3(4.48,0.28,4.48),LIMESTONE)
	m.box(belfry+U*8.5,Vector3(4.68,0.38,4.68),LIMESTONE)
	# Warm glowing sunset clock/oculus faces on seaward & quay sides of the campanile
	for face_s in [-1.0,1.0]:
		var cp=belfry+X*(face_s*2.14)+U*7.35
		m.ellipse(cp,Z*0.62,U*0.62,INK,10)
		m.ellipse(cp+X*(face_s*0.04),Z*0.46,U*0.46,LAMP_GLOW,10)
	for s1 in [-1.0,1.0]:
		for s2 in [-1.0,1.0]:
			m.pole(belfry+Vector3(s1*1.65,8.5,s2*1.65),belfry+Vector3(s1*1.65,11.1,s2*1.65),0.24,0.22,CREAM,6,false)
			m.pole(belfry+Vector3(s1*2.02,0.0,s2*2.02),belfry+Vector3(s1*2.02,8.5,s2*2.02),0.18,0.16,LIMESTONE,4,false)
	# Warm glowing belfry lantern & hanging brass mail bell
	m.pole(belfry+U*9.1,belfry+U*10.4,0.65,0.42,Art.RIM,10)
	m.octa(belfry+U*9.9,Vector3(0.45,0.55,0.45),LAMP_GLOW)
	m.pole(belfry+U*11.1,belfry+U*13.6,3.05,0.16,TILE,4)
	m.pole(belfry+U*13.5,belfry+U*14.8,0.08,0.05,INK,4)
	m.tri(belfry+U*14.7,belfry+U*14.1,belfry+U*14.4-X*1.3,WARM)

	# Lush Mediterranean cypress spires, stone pines, arching palms & coral bougainvillea!
	for i in 7:
		var t=(i-3.0)*4.8
		_canopy(m,q-X*4.6+Z*t+U*0.6,4.2+0.9*sin(t))
	for cp in [[-12.2,-6.5,7.8],[-11.4,10.5,8.2],[-4.2,-20.5,7.4],[-13.5,-17.0,6.2],[-6.8,11.2,7.1]]:
		_cypress(m,q+X*cp[0]+Z*cp[1]+U*1.8,cp[2])
	for item in [[4.5,-20.5,7.4],[9.3,-9.6,8.1],[8.4,8.1,5.6],[4.1,16.0,5.8],[10.4,16.4,6.2],[-13.8,-2.0,6.8],[-10.6,21.5,6.4]]:
		var base_y=1.6 if item[0]<-9.0 else 0.0
		_palm(m,q+X*item[0]+Z*item[1]+U*base_y,item[2])
	for fl in [[-11.8,-10.0,2.2],[-12.4,6.4,2.4],[-8.4,14.8,2.1],[-6.2,-17.0,1.9]]:
		_bougainvillea(m,q+X*fl[0]+Z*fl[1]+U*fl[2],1.7)
	_canopy(m,q+Vector3(7.0,0.0,20.5),3.1)
	_canopy(m,q+Vector3(2.1,0.0,17.7),3.5)

	# Stone embankment, arched quay seawall, planked timber pier & postal cargo crane
	var abut=p+X*14.68-Z*2.1
	m.box(abut+U*1.488,Vector3(12.,4.54,34.168),Color("826f5d"))
	m.box(abut+U*3.692,Vector3(12.28,.38,34.48),LIMESTONE)
	var deck=abut+U*3.881
	var edge=deck+X*5.537
	m.plane(edge,X*.275,Z*17.111,CREAM)
	m.plane(deck-X*5.479,X*.403,Z*17.111,Color("976d56"))
	for i in 3:
		var cbase=deck+X*(2.63-i*.639)+Z*(11.076+i*1.286)
		var rise=1.667 if i==1 else 1.219
		m.plane(cbase+X*.599+Z*.494,X*1.19,Z*1.171,Color("ae886c"))
		m.box(cbase+U*rise*.5,Vector3(1.316,rise,1.334),[TILE,BLUE,CLAY][i])
		m.box(cbase+U*(rise*.768),Vector3(1.367,.187,1.381),CREAM)
	var quay=abut+X*6.44
	m.plane(quay+X*.802+U*.021,X*1.267,Z*17.047,Color("1f706f"))
	for i in 9:
		var a=quay+Z*((i-4)*3.868)
		m.pole(a-U*.391,a+U*4.281,.339,.363,ROPE,6,false)
		m.pole(a+U*3.914,a+U*4.271,.374,.356,CREAM,6)
	var pier=quay+X*4.786+Z*6.317
	m.box(pier+U*2.27,Vector3(11.338,.566,4.788),ROPE)
	m.box(pier+U*2.609,Vector3(11.4,.132,4.966),Color("e4b484"))
	for k in [-1,1]:
		for i in 4:
			var a=pier+X*(i*3.438-5.16)+Z*k*2.089
			m.pole(a-U*.479,a+U*2.977,.232,.222,ROPE,6,false)
			m.pole(a+U*2.834,a+U*3.117,.228,.233,WARM,5)
	for k in 3:
		var box_p=pier-X*(1.056+k*.963)+U*3.176+Z*(k%2-.5)
		m.box(box_p,Vector3(1.096,1.07,1.074),[CLAY,BLUE,TILE][k])
		m.box(box_p+U*.271,Vector3(1.123,.128,1.103),CREAM)
	var base=abut+X*3.5-Z*7.651+U*3.807
	var mast=base+U*10.265
	var arm=base+X*10.47+Z*5.288+U*7.94
	m.pole(base,mast,.448,.287,ROPE,7)
	m.pole(base+U*1.606,arm,.353,.186,Color("aa5c39"),7)
	m.pole(mast,arm,.057,.049,INK,4,false)
	m.pole(mast,base-X*3.82-Z*3.178,.069,.052,INK,4,false)
	m.pole(arm,arm-U*4.478,.053,.053,INK,4,false)
	m.box(arm-U*4.676,Vector3(.479,.577,.473),Art.BRASS)
	m.tri(mast,mast-U*1.212,mast+X*1.42-Z*.746-U*.532,TILE)

# Storybook Mediterranean coastal cottage with stone plinth, warm sunset-lit paned windows,
# timber eaves, ridge tiles, chimney, and striped harbor awnings.
func _hut(m,p,f,depth,width,h,col):
	var axis=f.cross(U)
	var side=axis*width*.5
	var front=f*depth*.5
	var top=p+U*h
	var eave=top+front*1.16
	var peak=eave+U*width*.36
	var back=peak-front*2.32
	var facade=Color("f5d7ab") if col==TILE else (Color("ebd0b2") if col==BLUE else Color("f8ebd2"))
	var face=p+front
	# Stone foundation plinth grounding the house into uneven coastal cliffs
	m.box(p-U*0.45,Vector3(depth*1.04 if absf(f.x)>0.5 else width*1.04, 1.35, width*1.04 if absf(f.x)>0.5 else depth*1.04),SHALE.lerp(CLAY,0.5))
	# Front & back gable walls
	m.band(face-side,face+side,top+front+side,top+front-side,facade*.78,facade)
	m.tri(top+front-side,top+front+side,peak-front*.16,facade)
	var bface=p-front
	m.band(bface+side,bface-side,top-front-side,top-front+side,facade*.70,facade*.88)
	m.tri(top-front+side,top-front-side,back+front*.16,facade*.88)
	for s in [-1,1]:
		var edge=side*s
		m.band(p-front+edge,p+front+edge,top+front+edge,top-front+edge,CLAY,facade*.86)
		m.quad(eave+edge*1.16,peak,back,eave+edge*1.16-front*2.32,col*(.90+.09*s))
		# Decorative cream fascia & corner quoins
		m.pole(eave+edge*1.16,peak,.155,.142,CREAM,4,false)
		m.pole(eave+edge*1.16-front*2.32,back,.155,.142,CREAM,4,false)
		m.pole(face+edge,face+edge+U*h,.11,.095,CREAM,4,false)
		# Warm sunset-glowing paned windows with shutters & window boxes
		var w=face+f*.028+edge*.55
		for j in (2 if h>5.4 else 1):
			var point=w+U*(1.72+j*2.72)
			m.plane(point,axis*.62,U*.86,BLUE)
			m.plane(point+f*.018,axis*.40,U*.66,LAMP_GLOW if j==1 or col==TILE else WARM)
			m.plane(point+f*.034,U*.068,axis*.50,CREAM)
			m.box(point-U*.52+f*.14,Vector3(0.28,0.22,0.28),BLOSSOM if j==0 else PINE_HI)
	# Ridge-cap terracotta tiles along roof apex
	m.pole(peak,back,0.18,0.18,col.lightened(0.14),5)
	# Arched doorway
	m.plane(face+U*1.32+f*.04,axis*.66,U*1.32,col*.68)
	m.plane(face+U*1.40+f*.055,axis*.34,U*.42,LAMP_GLOW)
	if h>5.4 or col==BLUE:
		var shade=Color("1d7782") if col==TILE else TILE
		for i in 7:
			var a=face+side*(i/3.5-1.)+U*3.16
			var b=a+side/3.5
			var drop=f*1.882-U*.571
			var hue=CREAM if i%2 else shade
			m.quad(a,b,b+drop,a+drop,hue)
			m.quad(a+drop,b+drop,b+drop-U*.316,a+drop-U*.316,hue*.816)
		for dir in [1,-1]:
			var foot=face+side*(dir*.925)+f*1.768
			m.pole(foot,foot+U*2.591,.07,.07,ROPE,4,false)
	# Glowing circular gable oculus window + stone chimney with cap
	var g=face+U*(h+.32)+f*.06
	m.ellipse(g,axis*.44,U*.44,INK,10)
	m.ellipse(g+f*.036,axis*.32,U*.32,LAMP_GLOW,10)
	m.box(top-front*.52-side*.52+U*1.05,Vector3(.72,2.4,.76),Color("b97450"))
	m.box(top-front*.52-side*.52+U*2.32,Vector3(.92,.22,.96),LIMESTONE)

# Soft wispy sunset cloud banks blending seamlessly with outbound_dawn sky shader
func _clouds():
	var m=Art.new()
	for patch in [[-.67,56.,0.85],[-.946,58.,.36],[-2.38,52.,1.12],
			[-2.66,50.,.40],[3.07,46.,.74],[2.82,42.,.32],
			[1.52,48.,1.05],[1.115,56.,.42],[.914,58.,.26],[.267,30.,.68]]:
		var axis=Vector3(cos(patch[0]),0,sin(patch[0]))
		var p=axis.cross(-U)*236.+U*patch[1]
		_cloud_bank(m,p,axis,patch[2],.094)
	clouds=m.emit(self,sky_mat,"Cumulus")

func _gulls():
	var m=Art.new()
	for i in 9:
		var dir=Z if i>4 else -X
		var wing=dir.cross(U)
		var p=dir*(62.+rng.randf_range(-4.,8.))+wing*(i%5-2)*4.6+U*rng.randf_range(15.,21.)
		for side in [-1,1]:
			var a=p+wing*.483*side+U*.21
			var tip=p+wing*1.054*side+dir*.251
			m.wash(p,p+dir*.268,a,Color(.76,.82,.83,0),Color(.99,.97,.9,0),Color(1,.99,.91,.42))
			m.wash(a,p+dir*.268,tip,Color(1,.99,.91,.42),Color(1,.99,.95,0),Color(.57,.65,.73,1))
	flock=m.emit(self,birds_mat,"Gulls")

func _sails():
	for col in [Art.ROSE,Art.LAGOON,Art.CITRUS]:
		var m=Craft.new()
		for side in [-1,1]:
			var prev=[]
			for rib in [[-3.28,.01,.941],[-1.77,.942,.733],[.184,1.162,.663],[1.95,.951,.69],[2.55,.711,.72]]:
				var x=X*side*rib[1]
				var z=Z*rib[0]
				var a=z*.85+x*.587-U*.234
				var b=z*.93+x*.887+U*.326
				var c=z+x*1.011+U*rib[2]
				if prev:
					m.band(prev[0],a,b,prev[1],INK,col)
					m.band(prev[1],b,c,prev[2],Color("c5d3ca"),CREAM)
					m.quad(prev[2],c,c-x*1.011,prev[3],Color("bc8055"))
				prev=[a,b,c,c-x*1.011]
			if side>0:
				m.quad(prev[0],prev[1],prev[1]*Vector3(-1,1,1),prev[0]*Vector3(-1,1,1),INK)
				m.quad(prev[1],prev[2],prev[2]*Vector3(-1,1,1),prev[1]*Vector3(-1,1,1),CREAM)
			m.tri(Z*-3.11+U*.123,Z*.594+X*side*1.449+U*.151,Z*3.89+X*side*1.941+U*.124,FOAM)
		m.pole(U*.579,U*7.412,.084,.051,ROPE,5,false)
		m.pole(U*1.41,U*1.59+Z*2.441+X*.966,.087,.052,ROPE,5,false)
		var a=U*7.018
		var b=U*1.471
		var c=U*1.636+Z*2.41+X*.945
		var puff=U*3.16+Z*1.026+X*.798
		m.wash(a,b,puff,CREAM,Color("f1cfad"),CREAM)
		m.wash(puff,b,c,CREAM,Color("e1cbad"),CREAM)
		m.wash(puff,c,a,CREAM,Color("fffdf2"),CREAM)
		m.wash(U*6.271,-Z*2.872+U*1.151,-Z*.174+U*1.487,col.lightened(.16),col,col.darkened(.16))
		m.tri(U*7.37,U*6.877,U*7.18+Z*1.36,col)
		traffic.append(m.emit(self,sky_mat,"Sail"))
	_position_sails(0.)

func _position_sails(clock:float):
	for i in traffic.size():
		var t=SAIL_OFFSETS[i]+clock*.008
		var yaw=atan2(39.*sin(t),-62.*cos(t))
		traffic[i].position=Vector3(39.*cos(t),SEA+.045*sin(i+1.57*clock),-13.+62.*sin(t))
		traffic[i].rotation=Vector3(.016*sin(1.764*clock+i),yaw,.027*cos(1.32*clock+i))

func update(clock:float,low:bool,indoors:=false):
	var q=int(low)+2*int(indoors)
	if q!=mode:
		if island_mat!=null: island_mat.set_shader_parameter("simple",low)
	super.update(clock,low,indoors)
	if island_mat!=null:
		var s=_active_sun()
		island_mat.set_shader_parameter("tide",clock)
		island_mat.set_shader_parameter("sun",s)
		if cloud_soft_mat!=null:
			cloud_soft_mat.set_shader_parameter("sun",s)
	_position_sails(clock)
