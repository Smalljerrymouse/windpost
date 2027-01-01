extends Label3D
## Keep ship and gallery signs inside their original physical frames.
var _catalog
var _pixel:=0.0
var caption:String="":
	set(value):
		caption=value
		if is_node_ready():localize_sign(_catalog)
		else:text=value

func _ready():
	_pixel=pixel_size
	var root=get_parent()
	while root!=null and not root.has_meta(&"windpost_catalog"):root=root.get_parent()
	if root!=null:localize_sign(root.get_meta(&"windpost_catalog"))

func localize_sign(catalog):
	_catalog=catalog
	if _pixel<=0.:return
	text=caption if not _catalog else _catalog.render(caption)
	pixel_size=_pixel
	if not font or text==caption:return
	var raw=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var translated=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	if raw>0. and translated>raw:pixel_size=_pixel*raw/translated
