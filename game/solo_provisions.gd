extends RefCounted
## One exposed shelf gets loose climbing gear. Prefer a long second pitch,
## not the first generated site. Never add to rows / ground / route IDs.
static func place(r):
	if r.tors==null or r.tors.detours.is_empty() or r.has_meta("shelf_cache"):return
	var best={}
	var high=-INF
	for site in r.tors.detours:
		var climb=site.summit.y-site.exit.y
		if climb>high:
			best=site
			high=climb
	var shoulder=r.tors.list[best.first]
	var ledge:Vector3=best.rest
	var toward:Vector3=(best.exit-ledge)*Vector3(1,0,1)
	ledge+=toward.limit_length(.38)
	ledge.y=shoulder.span(ledge).y
	if ledge.y<best.rest.y-.28 or ledge.y>best.rest.y+.28 or r.roof(ledge)<ledge.y+1.6:return
	# A wet route has more use for chalk. Else the longest pitches get a
	# sling, the shorter ones a choice to eat now or save the honey.
	var item=20 if r.base_weather==2 or r.zone==3 else (2 if high>=4. else 21)
	var id=r.tiles.size()
	r.tiles.append({"id":id,"p":ledge,"rx":1.2,"rz":1.2,"row":r.row_of(ledge.z),
		"lane":3,"kind":"shelf","item":item,"phase":0.,"seed":r.terrain_seed+best.first,
		"sign":false,"bridge":false})
	r.set_meta("shelf_cache",{"id":id,"site":best})
	r._rebuild_cache()
