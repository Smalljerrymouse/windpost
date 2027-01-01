extends RefCounted
## Keep immutable source programs alive for the next leg. Uniforms, palettes,
## textures and per-instance toggles stay in fresh ShaderMaterials per scene.
## Paths use constant source strings from the game. No maps or players here.
static var programs:Dictionary={}
const LIMIT=48

static func take(code:String)->Shader:
	var old=programs.get(code)
	if old!=null:return old
	var shader=Shader.new()
	shader.code=code
	if programs.size()<LIMIT:programs[code]=shader
	return shader
