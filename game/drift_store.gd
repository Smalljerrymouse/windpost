extends RefCounted
## Bounded cache of accepted solo rock placements. No meshes, route,
## pilot state, inventory or user-created text. Reuse just the inputs
## to the common visual/contact builder. A cache miss is always safe.
const VERSION=1 # change with scatter, mesh or clearance rules
const MAGIC=0x57504944
const MAX_BYTES=148*1024
const SLOTS=8
const FOLDER="user://wind_rocks/"
const STYLES=["block","wedge","talus","fin","needle","eave"]

static func stamp(r,protected_sites:Dictionary)->Array:
	var roots=[]
	for t in r.tors.list:roots.append([hash(t.top),hash(t.bottom)])
	return [VERSION,r.terrain_seed,r.visible_code(r.code),r.stage,r.zone,r.rugged,
		r.NX,r.NZ,hash(r.values),hash(roots),hash(protected_sites),hash(r.segment_z)]

static func path_for(r)->String:
	var slot=posmod(r.visible_code(r.code),SLOTS)*10+posmod(r.stage,10)
	return FOLDER+"%02d.wpstone"%slot

static func read(path:String,key:Array)->Array:
	if not FileAccess.file_exists(path):return []
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()<18 or f.get_length()>MAX_BYTES or f.get_32()!=MAGIC:return []
	var check=f.get_64()
	var payload=f.get_buffer(f.get_length()-12)
	f.close()
	if check!=hash(payload):return []
	var saved=bytes_to_var(payload)
	if not saved is Array or saved.size()!=4 or saved[0]!=key:return []
	if not saved[1] is Array or saved[1].size()>900:return []
	if not saved[2] is Array or saved[2].size()>4 or not saved[3] is Array or saved[3].size()!=5:return []
	for a in saved[1]:
		if not a is Array or a.size()!=8 or not a[0] is Vector3 or not a[0].is_finite():return []
		for i in range(1,5):
			if not a[i] is float or not is_finite(a[i]) or absf(a[i])>100. or (i<4 and a[i]<.01):return []
		if not a[5] is int or a[6] not in STYLES or not a[7] is int or a[7]<0 or a[7]>3:return []
	return saved

static func save(path:String,key:Array,recipe:Array,trials:Array,fails:Array):
	var payload=var_to_bytes([key,recipe,trials,fails])
	if payload.size()+12>MAX_BYTES:return
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))!=OK:return
	var temp=path+".part"
	var f=FileAccess.open(temp,FileAccess.WRITE)
	if f==null:return
	f.store_32(MAGIC)
	f.store_64(hash(payload))
	f.store_buffer(payload)
	var complete=f.get_error()==OK and f.get_position()==12+payload.size()
	f.close()
	if complete and DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))==OK:return
	# Only our own interrupted write can be discarded; never touch a save.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
