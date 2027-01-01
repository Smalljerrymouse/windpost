extends RefCounted
## A language belongs to the local passport. Room packets, saved badges and
## action keys retain their original values, even with a mixed-language crew.
const En=preload("res://english_catalog.gd")
const POOL_LIMIT:=512
var english:=false
var _parts:Dictionary={}
var _templates:Dictionary={}
var _recent:Dictionary={}
var _mixed:=RegEx.create_from_string("[一-龥「」，。！？、（）]")

func select(language:String,view:Node):
	english=language=="en"
	if english and _parts.is_empty():_index()
	if view==null:return
	# A ship can already be in view when its local passenger changes language.
	view.set_meta(&"windpost_catalog",self)
	for sign in view.find_children("*","Label3D",true,false):
		if sign.has_method("localize_sign"):sign.localize_sign(self)

func _index():
	var patterns={}
	for packet in En.FORMATS:
		var source:String=packet[0]
		var k:int=source.unicode_at(0)
		if k==37:k=48 # A numeric placeholder at the start
		if not _templates.has(k):_templates[k]=[]
		_templates[k].append([RegEx.create_from_string(packet[1]),packet[2]])
		patterns[source]=true
	for source in En.TEXT:
		if patterns.has(source) or source.contains("\n"):continue
		var k:int=source.unicode_at(0)
		if not _parts.has(k):_parts[k]=[]
		_parts[k].append(source)
	for k in _parts:
		_parts[k].sort_custom(func(a:String,b:String):return a.length()>b.length())

func render(raw:String)->String:
	if not english or raw.is_empty():return raw
	if En.TEXT.has(raw):return En.TEXT[raw]
	if _recent.has(raw):return _recent[raw]
	if not _mixed.search(raw):return raw
	# Notices can combine a crew call sign, a live amount and an item, or
	# contain a whole letter. Match a formatted phrase before its fragments.
	var result:=""
	var i:=0
	while i<raw.length():
		var head:=raw.unicode_at(i)
		var group:=48 if head>=48 and head<=57 else head
		var prev:=i
		if _templates.has(group):
			for rule in _templates[group]:
				var m:RegExMatch=rule[0].search(raw,i)
				if m==null or m.get_start()!=i:continue
				var fmt:Array=rule[1]
				result+=fmt[0]
				for j in range(1,fmt.size()):
					var arg:=m.get_string(j)
					result+=(render(arg) if arg.length()<raw.length() else arg)+fmt[j]
				i=m.get_end()
				break
			if i!=prev:continue
		if _parts.has(head):
			for part in _parts[head]:
				if raw.substr(i,part.length())!=part:continue
				result+=En.TEXT[part]
				i+=part.length()
				break
			if i!=prev:continue
		result+=raw[i]
		i+=1
	if _recent.size()>=POOL_LIMIT:_recent.clear()
	_recent[raw]=result
	return result
