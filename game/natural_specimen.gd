extends RefCounted
## Tide specimens, precipitates and alpine rosettes, sculpted in metres.
## A model is made once per chapter and instanced on real surface normals.
const B=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const TONES=[
	["8f6e67","ddae77","fff0cf","f07c52","589b74"],
	["834433","dc8a49","ffe69d","ffa029","be4f21"],
	["3b3958","897ca8","abe9fd","be90fd","4ea990"],
	["47718d","92cede","fffbef","b5fafa","6094c5"],
	["392849","8b788d","fffbc6","ffd58c","68b1af"],
	["774554","bf8378","fff6db","ffbd6a","8d9660"],
	["334950","6e9b86","ffe4ab","ff7850","34937d"],
	["813b2f","ca683d","fff0b9","e5b274","99623c"],
	["3c282e","91614a","ffeab0","e98b42","70aa4d"],
	["26182d","5c434a","ffd179","de743b","b7a142"],
	["223451","53758b","e0fdff","6ed9ff","4b96ba"]]
var dark:Color
var stone:Color
var ivory:Color
var nectar:Color
var moss:Color
var zone:int
var m
var g=RandomNumberGenerator.new()

func make(id:int,k:int)->ArrayMesh:
	zone=id
	var palette=TONES[id]
	dark=Color(palette[0])
	stone=Color(palette[1])
	ivory=Color(palette[2])
	nectar=Color(palette[3])
	moss=Color(palette[4])
	m=B.new()
	g.seed=id*1357+k*19+6851
	match k:
		0:_gravel()
		1:_flint()
		2:_mount()
		3:_bloom()
		4:_scree()
		5:_frond()
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=m.vertices
	data[Mesh.ARRAY_COLOR]=m.colors
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	m=null
	return mesh

func _ray(a:float)->Vector3:
	return Vector3(cos(a),0,sin(a))

func _smooth_pebble(p:Vector3, rx:float, ry:float, rz:float, yaw:float, sides:int, c_lo:Color, c_hi:Color):
	# Smooth rounded water-worn pebble (avoids harsh 4-sided pyramid look!)
	var ca=cos(yaw); var sa=sin(yaw)
	var crest=p+Vector3(-rx*0.14*ca, ry, -rx*0.14*sa)
	for i in sides:
		var t0=TAU*float(i)/sides
		var t1=TAU*float(i+1)/sides
		var v0=Vector3(cos(t0)*rx*ca-sin(t0)*rz*sa, 0.0, cos(t0)*rx*sa+sin(t0)*rz*ca)
		var v1=Vector3(cos(t1)*rx*ca-sin(t1)*rz*sa, 0.0, cos(t1)*rx*sa+sin(t1)*rz*ca)
		var f0=0.88+0.14*cos(t0-0.8)
		var f1=0.88+0.14*cos(t1-0.8)
		var a1=p+v0*0.62+U*(ry*0.72); var b1=p+v1*0.62+U*(ry*0.72)
		var a2=p+v0-U*(ry*0.28);      var b2=p+v1-U*(ry*0.28)
		m.wash(crest, a1, b1, c_hi, c_hi*f0, c_hi*f1)
		m.band(a1, b1, b2, a2, c_hi*f0, c_lo*f1)

func _gravel():
	# Seven organically varied smooth river/mountain pebbles + nestled micro-grit
	for i in 7:
		var r=.092 if i==0 else (g.randf_range(.036,.064) if i<4 else g.randf_range(.018,.034))
		var p=Vector3.ZERO if i==0 else _ray(i*2.39996+g.randf_range(-.3,.3))*(.062+i*.034)
		var tone=dark.lerp(stone,g.randf_range(.16,.92))
		if i==2 or i==5: tone=tone.lerp(ivory,.48)
		elif i==4 and zone in [0,2,6,8]: tone=tone.lerp(moss,.32)
		var yaw=g.randf()*TAU
		var sides=7 if i==0 else (6 if i<4 else 5)
		_smooth_pebble(p, r*1.32, r*(.34+.12*(i%2)), r*(.78+.14*(i%3)), yaw, sides, tone*.66, tone*1.08)

func _flint():
	# Four chiseled stratified shale/flint plates with crisp cleaved quartz rims & splinters
	for i in 4:
		var a=.65*i+.2
		var side=.032+.064*(1.-.22*i)
		var p=_ray(i*2.15)*(.02+.055*i)+Z*g.randf_range(-.04,.04)
		var c=stone.lerp(dark,.16+.24*i)
		var u=p+U*side*.72+X*.024
		var far:Vector3
		var close:Vector3
		var segs=7 if i<2 else 5
		for j in segs+1:
			var ang=a+TAU*float(j)/segs
			var d=_ray(ang)*Vector3(1.38,0,.78)
			var low=p+side*d-U*.028
			var top=u+side*.78*d
			if j>0:
				var body=c*(.78+.22*cos(j*.9))
				var mid_a=close.lerp(far,.68)
				var mid_b=low.lerp(top,.68)
				m.band(close,low,mid_b,mid_a,body*.62,body)
				m.band(mid_a,mid_b,top,far,body,body.lerp(ivory,.42 if j<4 else .14))
				m.tri(top,u,far,c.lerp(ivory,.18))
			close=low
			far=top

func _shell():
	var base=-Z*.074
	var a:Vector3
	var b:Vector3
	for i in 15:
		var t=float(i)/14.
		var theta=(t-.5)*1.73
		var fan=Z*cos(theta)+X*sin(theta)
		var slope=sin(t*PI)
		var rib=.009 if i%2 else 0.
		var low=base+fan*(.159+.014*slope-rib*.38)-U*.004
		var crest=base+fan*.105+U*(.052*slope+rib*.74)
		if i>0:
			var tone=nectar.lerp(ivory,.41+.18*slope+(.24 if i%2 else 0.))
			m.wash(base,b,crest,stone,tone*.84,tone)
			m.band(b,crest,low,a,tone,ivory*(.91+.07*slope))
			m.tri(base,a,low,stone*.75)
		a=low
		b=crest
	m.tri(base-X*.038,base+Z*.041,base+X*.038,nectar.lerp(ivory,.77))
	m.stone(base,Vector3(.032,.012,.019),stone.lerp(ivory,.59),5)

func _star(p:Vector3,r:float):
	var top=p+U*r*.265
	for i in 5:
		var v=_ray(i*TAU/5.)
		var edge=v.cross(U)*r
		var toe=p+v*r*(.88+.11*sin(i*6.738))+edge*.09+U*.003
		var left=p+v*r*.304-edge*.21-U*.009
		var right=p+v*r*.304+edge*.21-U*.009
		var tip=p.lerp(toe,.73)+U*.014
		m.wash(top,left,tip,nectar*1.12,nectar*.75,nectar)
		m.wash(top,right,tip,nectar,nectar*.83,nectar*1.14)
		m.tri(tip,toe,left,nectar*.79)
		m.tri(tip,right,toe,nectar)
		m.stone(top.lerp(tip,.54),Vector3.ONE*r*.041,ivory,4)

func _crust():
	for i in 6:
		var p=_ray(i*2.42)*(.015+i*.025)
		var r=g.randf_range(.029,.061)
		for j in 5:
			var a=_ray(j*TAU/5.)*r
			var b=_ray((j+1)*TAU/5.)*r
			var u=p+U*r*(1.+.08*(i%2))+Z*.007
			var c=ivory.lerp(stone,.04+.08*j)
			m.band(p+a-U*.026,p+b-U*.026,u+.56*b,u+.56*a,stone*.6,c)
			m.band(u+.56*a,u+.56*b,u+.37*b,u+.37*a,c,ivory)
			m.wash(u+.37*a,u+.37*b,u-U*r*.13,dark*.82,dark*.93,dark*.32)

func _fan(p:Vector3,ax:Vector3,width:float,rise:float,col:Color):
	var dir=ax.normalized()
	var across=dir.cross(U).normalized()
	var last:Vector3
	var edge:Vector3
	for i in 7:
		var a=(i-3)*.39
		var b=dir*cos(a)+across*sin(a)
		var flare=p+b*width*(.64+.11*cos(a*2.))+U*rise*.73
		var tip=p+b*width*(.91+.1*sin(i*2.03))+U*rise
		if i:
			m.wash(p,last,flare,dark,col*.82,col)
			m.band(last,flare,tip,edge,col,col.lerp(ivory,.76))
			m.wash(p,edge,tip,dark*.64,stone*.83,stone)
		last=flare
		edge=tip

func _crystals(tint:Color,count:int,scale:float):
	for i in count:
		var a=2.39*i+.21
		var r=.049*scale*g.randf_range(.69,1.15)
		var h=scale*(.268-.027*i)*g.randf_range(.91,1.08)
		var root=_ray(a)*i*.027*scale-U*.044*scale
		var neck=root+U*h+_ray(a)*i*.034*scale
		var tip=neck+U*r*1.37+_ray(a)*r*.48
		for j in 5:
			var x=_ray(a+j*TAU/5.)*r
			var z=_ray(a+(j+1)*TAU/5.)*r
			var side=tint.lerp(ivory,.09+.21*(1.+sin(a+j*2.2)))
			var lo=tint.lerp(dark,.48)
			var stem=root.lerp(neck,.48)
			m.band(root+x,root+z,stem+.94*z,stem+.94*x,lo*.79,side*.86)
			m.band(stem+.94*x,stem+.94*z,neck+.79*z,neck+.79*x,side*.93,side)
			m.wash(neck+.79*x,neck+.79*z,tip,side,side.lerp(ivory,.61),ivory)

func _rosette(amber:bool):
	for i in 10:
		var direction=_ray(TAU*i/10.)
		var edge=direction.cross(U)*(.035 if amber else .018)
		var heart=direction*.057+U*.029
		var tip=direction*(.103+.026*sin(i*9.28))+U*(.081+.054*sin(i*2.33))
		var c=nectar.lerp(ivory,.09+.47*float(i%2)) if amber else ivory
		m.wash(-U*.016,heart+edge,tip,stone,c,c.lerp(ivory,.78))
		m.wash(-U*.016,heart-edge,tip,dark,c*.82,c)
	m.stone(U*.064,Vector3(.043,.038,.043),nectar.lerp(ivory,.28),6)

func _honey():
	for i in 5:
		var p=_ray(2.36*i)*i*.036
		var r=.08-i*.009
		m.pole(p-U*.025,p+U*r,r,r*.67,stone,6,true,.52)
		m.stone(p+U*r*.92,Vector3(.65,.68,.67)*r,nectar.lerp(ivory,.07*i),6)
		m.stone(p+U*r*1.35-X*r*.29,Vector3(.16,.13,.22)*r,ivory,4)

func _fossil():
	var last=X*.014
	for i in range(1,28):
		var p=_ray(i*.526)*(.014+.0041*i)+U*.013
		var size=.011+i*.00072
		m.pole(last,p,size,size*1.08,ivory.lerp(stone,(i%3)*.15),4,false,.67)
		last=p

func _antler(water:bool):
	for i in 4:
		var p=_ray(i*2.39)*.038
		var c=nectar if water else moss
		var a=p+U*.108+_ray(i*2.39)*.073
		m.pole(p-U*.026,a,.025,.017,dark.lerp(c,.51),5,false)
		for j in 3:
			var b=a+U*g.randf_range(.04,.121)+_ray(i+j*2.09)*.062
			var tip=b+U*g.randf_range(.016,.078)+_ray(9.16*i+j)*.031
			m.pole(a,b,.017,.012,c,4,false)
			m.pole(b,tip,.012,.009,c.lerp(ivory,.51),4,true)

func _mount():
	match zone:
		0:_shell()
		1:_honey()
		2:_crystals(nectar,4,1.)
		3:_crystals(Color("78cee0"),5,1.24)
		4:_rosette(false)
		5:_crystals(ivory.lerp(nectar,.41),3,.87)
		6:_star(Vector3.ZERO,.133)
		7:_fossil()
		8:
			for i in 4:_fan(U*(.046*i),_ray(i*1.97),.232-i*.018,.092,nectar.lerp(dark,i*.098))
		9:_crystals(moss,5,.67)
		10:_antler(false)

func _bloom():
	match zone:
		0:_crust()
		1:_rosette(true)
		2,8:
			for i in 4:_fan(U*(.062*i)-Z*.029,_ray(.18*i),.31-i*.048,.047,stone.lerp(nectar,i*.17))
		3,5:_rosette(false)
		4:_crystals(nectar,4,.76)
		6:_antler(true)
		7:_rosette(true)
		9:_honey()
		10:_crystals(ivory,3,.82)

func _scree():
	# Six layered angular talus slabs & nestled gravel splinters
	var c=dark.lerp(stone,.51)
	var bed=ivory if zone==3 else stone.lerp(ivory,.18)
	for i in 6:
		var d=_ray(1.13+i*2.39996)
		var a=.185-i*.024
		var p=d*(.03+i*.078)
		var tone=c.lerp(bed,i*.16)
		if i<2:
			m.stone(p,Vector3(a,a*.52,a*.68),tone,7,i*.66,.74)
		else:
			_smooth_pebble(p, a*1.12, a*.44, a*.72, i*.95, 6, tone*.68, tone*1.06)
		if i==0:
			var cap_c=ivory if zone==3 else (moss.lerp(stone,.45) if zone in [0,2,6,8] else bed)
			_smooth_pebble(p+U*(a*.44), a*.82, a*.22, a*.56, .43, 7, cap_c*.78, cap_c*1.08)

func _frond():
	# Graceful 15-blade arched micro-tuft + delicate nodding seed stems
	var c=moss
	if zone in [1,7,9]:c=stone.lerp(ivory,.21)
	if zone==3:c=ivory.lerp(moss,.21)
	for i in 15:
		var a=i*2.39996
		var side=_ray(a)
		var h=g.randf_range(.115,.295)
		var p=side*(.018+.028*(i%3))-U*.013
		var q=p+U*h*.62+side*h*.36
		var t=q+U*h*.36+side*h*.58
		var l=side.cross(U)*g.randf_range(.010,.025)
		var tip_c=c.lerp(ivory,.48)
		m.wash(p,q+l,t,dark*.78,c,tip_c)
		m.wash(p,q-l,t,dark*.88,c*.76,c.lerp(ivory,.20))
		if i%5==0:
			var s_tip=t+U*.052+side*.03
			m.pole(q,s_tip,.011,.003,ivory.lerp(c,.45),4,false)
			m.stone(s_tip,Vector3(.016,.024,.016),nectar.lerp(ivory,.55),5,a,.92)
