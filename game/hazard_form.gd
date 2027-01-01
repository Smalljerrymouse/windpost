extends Node3D
const Workshop=preload("res://hazard_workshop.gd")
const U=Vector3.UP
const O=Vector3.ZERO
const V=Vector3.ONE
var anchor=Vector3.ZERO
var slot=-1
var variant=0
var kind=0
var radius=0.
var slope_basis=Basis.IDENTITY
var world_a=O
var world_b=O
var world_root=O
var a:Vector3
var b:Vector3
var angle=0.
var axis:Vector3
var side:Vector3
var handle:Vector3
var ceiling=5.6
var offsets=[]
var turns=[]
var pieces=[]
var body:MeshInstance3D
var warning:MeshInstance3D
var active:MeshInstance3D
var seal:MeshInstance3D
var done:MeshInstance3D
var solved_shape:MeshInstance3D
var wake:MeshInstance3D
var pulse:MeshInstance3D
var _last_phase=-1
var _last_level=-1
var _released=false
var _settled=-100.
var _updated=-100.

func matches(data)->bool:
	return data.seed==variant and data.p==anchor and data.id==slot and data.kind==kind and data.root==world_root and data.a==world_a and data.b==world_b and data.radius==radius

func assemble(data,r,mat):
	variant=data.seed
	world_a=data.a
	world_b=data.b
	world_root=data.root
	anchor=data.p
	slot=data.id
	kind=data.kind
	position=anchor
	var kit=Workshop.new()
	kit.make(data,r)
	radius=kit.radius
	if kind in [2,4,7,9]:
		var sx=clampf((kit.land(Vector3.RIGHT*1.47).y-kit.land(Vector3.LEFT*1.47).y)/2.94,-.7,.7)
		var sz=clampf((kit.land(Vector3.BACK*1.47).y-kit.land(Vector3.FORWARD*1.47).y)/2.94,-.7,.7)
		slope_basis=Basis(Vector3(1.,sx,0.),U,Vector3(0.,sz,1.))
	a=kit.a
	b=kit.b
	angle=kit.angle
	axis=kit.axis
	side=kit.side
	ceiling=kit.ceiling
	handle=kit.root+U*.54
	offsets=kit.offsets
	turns=kit.turns
	body=kit.base.emit(self,mat,"Ground")
	for i in 4: pieces.append(kit.moving[i].emit(self,mat,"Moving"+str(i)))
	warning=kit.warning.emit(self,mat,"WindUp")
	active=kit.arrest.emit(self,mat,"Contact")
	seal=kit.seal.emit(self,mat,"ReleaseKnot")
	done=kit.done.emit(self,mat,"Safe")
	solved_shape=kit.after_solution().emit(self,mat,"Restored")
	wake=kit.wake.emit(self,mat,"Released")
	pulse=kit.pulse.emit(self,mat,"Impact")
	_released=data.get("solved",false)
	visible=false

static func _pose(part,show_:bool,p:Vector3=O,rot:Vector3=O,size:Vector3=V):
	if part==null: return
	if part.visible!=show_: part.visible=show_
	if show_: part.transform=Transform3D(Basis.from_euler(rot).scaled_local(size),p)

func _on_slope(part):
	if part and part.visible:part.basis=slope_basis*part.basis

func update_pose(data,time:float,lod:int,ref_pos:Vector3):
	var phase:int=data.phase
	var solved:bool=data.get("solved",false)
	var hit_t=time-float(data.get("hit_time",-100.))
	if _last_phase==phase and _last_level==lod and solved==_released and hit_t>.46 and time-_settled>.75:
		if lod==0 and phase in [0,3]: return
		if lod<2 and time>=_updated and time-_updated<(.12 if lod==0 else .047): return
	if solved and not _released: _settled=time
	_released=solved
	_last_phase=phase
	_last_level=lod
	_updated=time
	var wait=phase==1
	var live=phase==2
	var rest=phase==3
	var prog=clampf(1.-float(data.left)/maxf(.001,float(data.span)),0.,1.)
	var elapsed=maxf(0.,float(data.span)-float(data.left)) if wait else 0.
	var early=smoothstep(0.,.12,elapsed) if wait else 0.
	var charge=maxf(prog,early*.38) if wait else 0.
	var action=prog if live else 0.
	var moment=time+float(variant%143)*.103
	var quiver=sin(moment*24.)*maxf(charge,early*.55)
	var step=time-_settled
	var opened=clampf(step/.52,0.,1.)
	var tension=1.+.054*sin(moment*3.7)
	var is_hit=hit_t>=0. and hit_t<.46 and not solved
	var flash=smoothstep(0.,.46,hit_t)
	_pose(warning,wait,U*(.046*absf(sin(23.*moment))))
	_pose(active,live)
	# Hinge on the cleat. The bent rope leans towards its trap, so a
	# courier reaching across the lever can still watch the warning motion.
	var facing=world_root-anchor
	var look=atan2(facing.x,facing.z)+.17
	var reach=1.-smoothstep(.62,2.46,ref_pos.distance_to(world_root))
	var lean=-.28-.79*reach+.052*sin(moment*2.)-.06*quiver
	_pose(seal,not solved,handle,Vector3(lean,look+.062*sin(moment*1.5),.06*quiver),Vector3(.78,.81*tension,.87))
	_pose(done,solved,handle,Vector3(0.,opened*TAU,0.),V*(1.+.32*sin(opened*PI)))
	_pose(wake,solved and step>=0. and step<.51 and lod>0,handle+U*opened*.44,U*opened,V*(.26+opened))
	_pose(solved_shape,solved)
	_pose(pulse,is_hit and lod>0,U*(.1+flash*.44),U*flash*.45,V*(.42+flash*radius*.57))
	match kind:
		0:
			for i in 3:
				var gap=.81+.13*sin(moment*2.+i)
				if wait: gap+=charge*.5+.132*quiver
				elif live: gap=lerpf(1.26,.13,smoothstep(0.,.09,action))+.11*maxf(0.,sin(action*19.))*(1.-action)
				elif rest: gap=.09 if solved else lerpf(.09,.75,smoothstep(.97,1.,prog))
				_pose(pieces[i],true,offsets[i]+U*.104,Vector3(-gap,turns[i],0.))
		1:
			_pose(pieces[0],not solved and not rest,U*(.056*charge+.016*sin(moment*5.)))
			for i in 2:
				var f=.81+.22*sin(moment*7.55+i*PI)
				var h=f if live else charge*.241
				_pose(pieces[i+1],live or charge>.09,U*(-.74+h*.841),Vector3(0.,0.,.018*quiver))
			var t=fposmod(moment*1.76,1.)
			_pose(pieces[3],live and lod>0,U*(-1.1+2.*t)+side*.114*t)
		2:
			var size=1.+.061*sin(moment*2.72)+charge*.55
			if live: size=.57+.21*action
			if rest: size=.38 if solved else .58+.4*smoothstep(.7,1.,prog)
			_pose(pieces[0],true,O,Vector3(.072*quiver,0.,.089*quiver),Vector3(size,size*.94,size))
			for i in 2:
				var fog=clampf(.16+action*4.4,.16,1.)*(1.-.4*smoothstep(.82,1.,action))
				_pose(pieces[1+i],live and (i==0 or lod>0),U*(.112+.28*sin(moment*2.+i)),U*(moment*(-.43 if i else .69)),V*fog)
				_on_slope(pieces[1+i])
		3:
			var fallen=smoothstep(0.,.24,action)
			var y=ceiling-(ceiling-1.58)*fallen*fallen
			_pose(pieces[0],not rest and (not live or action<.32),U*y+side*(.151*quiver),Vector3(.088*quiver,.147*sin(moment*1.43),.088*quiver))
			_pose(pieces[1],wait and lod>0,U*(ceiling-2.2-fposmod(moment*2.21,1.)*2.88))
			var smash=clampf((action-.19)*2.6,.0,1.)
			_pose(pieces[2],(live and action>.19) or (rest and not solved and prog<.4),U*(.34*sin(PI*smash)),O,V*(.4+smash*.83 if live else 1.-prog*1.68))
		4:
			for i in 3:
				var radius_=.97-charge*.41 if not live else .54+.52*absf(sin(moment*1.82+i))
				var p=O
				if solved:
					p=handle+U*.19
					radius_=.26
				elif rest:
					var leave=sin(prog*PI)
					p=(handle+U*.52)*minf(1.,leave*4.)
					radius_=1.-.56*minf(1.,leave*4.)
				var speed=(1.71 if live else .63)*(-1. if i==1 else 1.)
				var wing=(.84+.16*sin(moment*15.5+i*1.95))
				_pose(pieces[i],i==0 or lod>0,p+U*(.19+.14*sin(moment*2.8+i)),U*(moment*speed),Vector3(radius_,wing,radius_))
				if not rest: _on_slope(pieces[i])
		5:
			var yaw=atan2(-axis.z,axis.x)
			var pitch=-.87+charge*.72+.08*sin(moment*3.)
			if live: pitch=.062*cos(moment*13.)
			if rest: pitch=1.22 if solved else -1.35
			_pose(pieces[0],true,a+U*1.73,Vector3(0.,yaw,pitch))
			for i in 3:
				var u=fposmod(moment*(.86 if live else .48)+turns[i],1.)
				var p=a.lerp(b,u)
				if solved: p=a.lerp(b,turns[i])+U*u*2.36
				_pose(pieces[i+1],(wait or live or solved) and (i<2 or lod>0),p,O,V*(.25+.75*sin(PI*u)))
		6:
			var shift=turns[0]
			var progress=fposmod(2.*action,1.)
			var lift=-.12+.574*sin(PI*progress) if live else -.86+charge*.683
			_pose(pieces[0],wait or live,shift*(progress*1.45-.69)+U*lift)
			_pose(pieces[1],live and lod>0,shift*(progress*1.46-.67)+U*(lift+.17))
			_pose(pieces[2],not solved)
		7:
			var sink=.16*(1.+sin(moment*1.38))+.273*charge
			if live: sink=.31+.31*smoothstep(.0,.29,action)
			if rest: sink=.431*(1.-prog)
			_pose(pieces[0],not solved,U*(.264-sink),Vector3(.16+quiver*.12,angle,-.278-.4*sink))
			for i in 2:
				var v=moment*(2.18 if live else .36)+charge*2.+i*.22
				_pose(pieces[1+i],not rest and (i==0 or lod>0),U*(.082+.041*sin(v)),U*v)
				_on_slope(pieces[1+i])
		8:
			for i in 4:
				var stretch=.44+.10*sin(moment*2.+i)+.58*charge
				if live: stretch=1.+.143*sin(moment*8.+i)
				if rest: stretch=.176
				var turn=(.082+.274*charge+(.55 if live else 0.))*sin(moment*4.15+i)
				_pose(pieces[i],not solved,offsets[i],U*turn,Vector3(1.,stretch,1.))
		9:
			_pose(pieces[0],not rest,U*(.048+.036*sin(moment*3.)))
			_on_slope(pieces[0])
			for i in 3:
				var u=fposmod(moment*(1.1 if live else .46)+i/3.,1.)
				var p=U*(u*2.67 if live else u*.54)
				var f=.285+charge*.31 if not live else .89
				if solved:
					p=U*(u*1.1)
					f=.385
				_pose(pieces[i+1],(not rest or solved) and (i==0 or (i==1 and live) or lod>0),p,U*(moment+i*2.),V*f*maxf(.17,sin(PI*u)))
		10:
			var pulse_size=.45+.064*sin(moment*2.5)+charge*.71
			_pose(pieces[0],not rest,U*3.113,U*(moment*2.46+charge*5.),V*pulse_size)
			for i in 2:
				var blink=sin(time*46.+i*3.14)>-.62
				_pose(pieces[i+1],(live and blink) or (wait and charge>.77 and blink and i==0))
			_pose(pieces[3],live and action<.52 and sin(time*38.)>-.62)
