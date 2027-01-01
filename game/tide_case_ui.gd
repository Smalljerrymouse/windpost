extends RefCounted
var selected=-1
var to=0

func reset():
	selected=-1
	to=0

func _recipients(j)->Array:
	var crew=[j.id]
	for id in j.players:
		if id!=j.id and j.cargo.can_send(j,j.id,id):crew.append(id)
	return crew

func focus(j,tile:int):
	if selected!=tile:
		selected=tile
		to=j.id

# Bind the tile, seal and recipient on press. A teammate walking away must never
# turn a gift into a self-pickup, even during the frame of a room update.
func key(tile:int,side:int)->String:
	return "seal|%d|%d|%d"%[tile,to,side]

func activate(u,k:String):
	var j=u.sim
	if not j.running or j.aboard or u.page!="play":return
	var tile=int(k.get_slice("|",1))
	if tile<0 or tile!=j.cargo.nearby(j):return
	focus(j,tile)
	if k.begins_with("recipient|"):
		var crew=_recipients(j)
		to=crew[(crew.find(to)+1)%crew.size()]
		return
	if k.get_slice_count("|")!=4 or int(k.get_slice("|",2))!=to:return
	if not j.cargo.can_send(j,j.id,to):
		u.say("收件人走远了")
		return
	var side=int(k.get_slice("|",3))
	if side in [0,1]:j.command("unseal",{"tile":tile,"target":to,"hidden":bool(side)})

func pick(u,point:Vector2,tile:int)->String:
	var obj=u.view.drops.get(tile)
	if not is_instance_valid(obj) or not obj.visible:return ""
	var cam=u.view.cam
	var eye=cam.project_ray_origin(point)
	var origin=obj.to_local(eye)
	var end=obj.to_local(eye+cam.project_ray_normal(point)*15.)
	var hit=obj.BOUNDS.intersects_segment(origin,end)
	if hit==null or absf(hit.x)<.052:return ""
	focus(u.sim,tile)
	return key(tile,int(hit.x>0))

func draw(u,tile:int):
	var j=u.sim
	focus(j,tile)
	var crew=_recipients(j)
	var enabled=to in crew
	var y=u.bottom-59.
	if crew.size()>1 or not enabled:
		var name="自己" if to==j.id else j.player_name(to) if enabled else "收件人走远了"
		u.action_chip("recipient|"+str(tile),u.X-108,y-99,216,"给 "+name+"   →" if enabled else name,false,49)
	for i in 2:
		var a=u.X+(i-.5)*211.
		var known=i==0 or j.cargo.insight>j.clock
		var id=j.r.tiles[tile].item if i==0 else j.cargo.crates[tile]
		var action=key(tile,i)
		var tint=Color("ffab60") if i==0 else u.AQUA
		u.circle(a,y,34,u.TEAL if u.active(action) else u.GLASS)
		u.rim(a,y,34,tint,3.)
		if known:u.atlas(u.loot,id-1,a,y,57)
		else:
			u.ct(a,y,"?",30,tint)
			if "gull" in j.pouch.slots and j.pouch.nearby(j,j.id):
				u.ct(a,y+46,j.cargo.clue(j,tile),16,u.LIGHT,3,u.INK)
		if enabled:u.hit(action,a-52,y-39,104,78)
