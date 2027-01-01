extends RefCounted
## One guest can revisit a host's earlier save without overwriting their
## backpack, unfinished rescue, letter credit or permanent passport. Store
## exactly two *flat* neighbouring checkpoints, never a recursive history.

var previous:Dictionary={}
var future:Dictionary={}
var restored=false
var returning=false

func reset():
	previous={}
	future={}
	restored=false
	returning=false

func attach(current:Dictionary) -> Dictionary:
	if not previous.is_empty():current["previous"]=previous
	if not future.is_empty():current["future"]=future
	return current

static func _leaf(source:Dictionary) -> Dictionary:
	var state=source.duplicate()
	state.erase("previous")
	state.erase("future")
	return state.duplicate(true)

func pick(saved:Dictionary,room:String,ticket:String,stage:int) -> Dictionary:
	reset()
	if stage<0 or saved.get("session")!=room or saved.get("ticket",ticket)!=ticket or not saved.has("stage"):
		return {}
	var selected=_leaf(saved)
	previous=saved.get("previous",{}).duplicate(true)
	future=saved.get("future",{}).duplicate(true)
	if not future.is_empty() and stage>=future.stage:
		# The room has caught up. Discard temporary inventory. If this phone
		# skipped a stage entirely, Journey advances the real pack as usual.
		previous=selected if selected.stage==future.stage-1 else {}
		selected=future
		future={}
		restored=true
	if selected.stage>stage:
		# The host resumed from an earlier generation, possibly twice.
		# Keep the furthest checkpoint and prefer a contemporary pack.
		if future.is_empty():future=selected
		selected=previous if previous.get("stage")==stage else {}
		previous={}
		returning=true
	elif selected.stage<stage:
		previous=selected.duplicate(true) if selected.stage==stage-1 else {}
	return selected
