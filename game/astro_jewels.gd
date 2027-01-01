extends RefCounted
## Bespoke Royal Nautical Astrolabe & Cloisonne 40-icon renderer.
const SHEETS=[preload("res://astro_regal.png"),preload("res://astro_relief.png"),preload("res://astro_omens.png")]
const SIZES=[Vector2(1152,864),Vector2(1024,1024),Vector2(1152,864)]
const PARTS={
	"send":[0,Rect2(54,57,213,201)],
	"parcel":[0,Rect2(340,69,193,181)],
	"bird":[0,Rect2(611,61,204,188)],
	"bell":[0,Rect2(910,53,169,202)],
	"pot":[0,Rect2(54,333,208,199)],
	"pouch":[0,Rect2(327,337,219,190)],
	"gull":[0,Rect2(654,330,156,212)],
	"shell":[0,Rect2(903,339,181,189)],
	"float":[0,Rect2(58,611,201,204)],
	"meal":[0,Rect2(339,612,196,203)],
	"mail":[0,Rect2(614,627,205,170)],
	"stamp":[0,Rect2(917,623,156,179)],
	"jump":[1,Rect2(58,38,139,183)],
	"grip":[1,Rect2(300,38,167,185)],
	"bag":[1,Rect2(556,39,168,182)],
	"rope":[1,Rect2(811,42,174,179)],
	"settings":[1,Rect2(36,293,184,183)],
	"pause":[1,Rect2(325,302,118,166)],
	"team":[1,Rect2(539,306,202,153)],
	"close":[1,Rect2(813,301,166,167)],
	"glide":[1,Rect2(21,577,214,128)],
	"reach":[1,Rect2(284,584,201,120)],
	"ping":[1,Rect2(575,549,131,183)],
	"view":[1,Rect2(813,541,166,201)],
	"book":[1,Rect2(35,827,186,141)],
	"mount":[1,Rect2(283,815,202,167)],
	"back":[1,Rect2(553,823,177,148)],
	"go":[1,Rect2(827,817,143,160)],
	"heart":[2,Rect2(42,36,204,217)],
	"bolt":[2,Rect2(349,42,160,209)],
	"cross":[2,Rect2(614,38,213,214)],
	"fruit":[2,Rect2(916,37,184,214)],
	"snow":[2,Rect2(51,324,186,218)],
	"flame":[2,Rect2(352,324,160,219)],
	"spores":[2,Rect2(627,327,186,216)],
	"weight":[2,Rect2(914,328,188,209)],
	"drop":[2,Rect2(56,611,176,219)],
	"guard":[2,Rect2(346,613,172,216)],
	"star":[2,Rect2(617,615,207,210)],
	"rain":[2,Rect2(918,614,180,215)],
}

static func paint(u,key:String,x:float,y:float,span:float,tint:Color=Color.WHITE):
	var part=PARTS[key]
	var tex:Texture2D=SHEETS[part[0]]
	var scale_uv=tex.get_size()/SIZES[part[0]]
	var uv:Rect2=part[1]
	var src=Rect2(uv.position*scale_uv,uv.size*scale_uv)
	var size=uv.size*(span/maxf(uv.size.x,uv.size.y))
	var at=Vector2(x,y)-size*0.5
	if span>20.0:
		u.draw_texture_rect_region(tex,Rect2(at+Vector2(0.8,span*0.045),size),src,Color(0.03,0.08,0.12,0.78*tint.a))
	u.draw_texture_rect_region(tex,Rect2(at,size),src,tint)
