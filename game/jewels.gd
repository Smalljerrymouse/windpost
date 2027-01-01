extends RefCounted
## Bounds in original art pixels. Each sheet is mipmapped at import.
## Rescale both axes independently as the importer may round either one.
const SHEETS=[preload("res://courier_regal.png"),preload("res://courier_relief.png"),preload("res://courier_omens.png")]
const SIZES=[Vector2(1448,1086),Vector2(1254,1254),Vector2(1448,1086)]
const PARTS={
	"send":[0,Rect2(1,5,370,339)],
	"parcel":[0,Rect2(393,98,314,246)],
	"bird":[0,Rect2(716,14,378,321)],
	"bell":[0,Rect2(1123,4,296,352)],
	"pot":[0,Rect2(3,367,361,332)],
	"pouch":[0,Rect2(369,377,339,316)],
	"gull":[0,Rect2(764,355,319,348)],
	"shell":[0,Rect2(1098,393,341,310)],
	"float":[0,Rect2(2,719,366,360)],
	"meal":[0,Rect2(381,719,337,332)],
	"mail":[0,Rect2(733,772,349,246)],
	"stamp":[0,Rect2(1099,755,340,271)],
	"jump":[1,Rect2(31,14,256,286)],
	"grip":[1,Rect2(349,1,232,305)],
	"bag":[1,Rect2(645,2,282,305)],
	"rope":[1,Rect2(956,19,279,286)],
	"settings":[1,Rect2(12,324,295,291)],
	"pause":[1,Rect2(366,332,206,271)],
	"team":[1,Rect2(632,323,305,293)],
	"close":[1,Rect2(957,326,280,284)],
	"glide":[1,Rect2(1,670,310,238)],
	"reach":[1,Rect2(313,686,317,196)],
	"ping":[1,Rect2(667,634,224,299)],
	"view":[1,Rect2(951,618,290,319)],
	"book":[1,Rect2(2,974,309,225)],
	"mount":[1,Rect2(317,961,304,255)],
	"back":[1,Rect2(629,967,308,252)],
	"go":[1,Rect2(970,947,256,285)],
	"heart":[2,Rect2(39,10,340,326)],
	"bolt":[2,Rect2(455,2,235,340)],
	"cross":[2,Rect2(741,5,335,332)],
	"fruit":[2,Rect2(1110,11,306,317)],
	"snow":[2,Rect2(35,350,334,347)],
	"flame":[2,Rect2(411,349,290,348)],
	"spores":[2,Rect2(748,359,313,337)],
	"weight":[2,Rect2(1088,357,342,327)],
	"drop":[2,Rect2(56,717,256,349)],
	"guard":[2,Rect2(382,706,313,361)],
	"star":[2,Rect2(725,712,345,339)],
	"rain":[2,Rect2(1136,715,257,352)],
}

static func paint(u,key:String,x:float,y:float,span:float,tint:Color=Color.WHITE):
	var part=PARTS[key]
	var tex:Texture2D=SHEETS[part[0]]
	var scale_uv=tex.get_size()/SIZES[part[0]]
	var uv:Rect2=part[1]
	var src=Rect2(uv.position*scale_uv,uv.size*scale_uv)
	var size=uv.size*(span/maxf(uv.size.x,uv.size.y))
	var at=Vector2(x,y)-size*.5
	if span>21.:
		u.draw_texture_rect_region(tex,Rect2(at+Vector2(.4,span*.036),size),src,Color(.025,.064,.107,.86*tint.a))
	u.draw_texture_rect_region(tex,Rect2(at,size),src,tint)

