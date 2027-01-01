extends RefCounted
## Seasons Pack B: 11-Zone Sky, Natural Light, Fog Separation & Water Lighting Harmony.
## Minimal 1-line hook inside massif_climate.gd::_lighting(w, low) right after paint lerp.
## Preserves ship, mail, and frog colors; keeps far silhouettes clearly separated from climbable rock.

# Per-zone subtle artistic refinement:
# [sky_top_tint, fog_tint, daylight_clamp_max, haze_clarity_mul]
const ZONE_TUNING=[
	[Color("e8f7ff"), Color("d8f3f8"), 1.08, 1.06], # 0 晴潮海岸: airy turquoise bay + warm sand separation
	[Color("ffe9c9"), Color("f5d2a8"), 1.06, 1.05], # 1 琥珀断崖: warm ochre side-light + clear canyon depth
	[Color("d2c6eb"), Color("b9aedb"), 1.00, 1.02], # 2 紫晶雨谷: cool purple mist distinct from deep green canopy
	[Color("d9f0ff"), Color("e8f4fc"), 1.04, 1.08], # 3 白鲸冰脊: crisp cyan-blue ice vs warm-white snow
	[Color("1c2f52"), Color("23375a"), 0.98, 1.05], # 4 夜灯天阶: starry deep blue + legible dark-side floor
	[Color("ffedd1"), Color("ffe5c4"), 0.97, 1.10], # 5 朝阳之巅: layered dawn cloud-sea, prevents selfie overexposure
	[Color("d6f1f5"), Color("c8e8f0"), 1.06, 1.06], # 6 海蚀群岛: clear reefs, capes & crisp white surf
	[Color("fff0d4"), Color("f2d5ae"), 1.04, 1.09], # 7 赤岩荒漠: bright dune vs cool shadow clarity
	[Color("cfe3d2"), Color("b8d0c0"), 1.02, 1.04], # 8 巨菌密林: soft canopy dappled light & layered fungi
	[Color("3d3848"), Color("544149"), 0.96, 1.06], # 9 熔火山谷: cool charcoal ridges, avoids full-screen orange wash
	[Color("7e94b0"), Color("8ea2ba"), 1.00, 1.06], # 10 雷暴浮峰: layered storm clouds & cool sky breaks
]

static func tune_lighting(w, paint:Array, low:bool):
	if paint.size()<6: return
	var z=clampi(int(w.zone), 0, 10)
	var cfg=ZONE_TUNING[z]
	var top_tint:Color=cfg[0]
	var fog_tint:Color=cfg[1]
	var max_day:float=cfg[2]
	var clarity_mul:float=cfg[3]
	var mix_amt=0.14 if low else 0.22

	# Gently pull sky zenith & fog mist toward zone-signature depth separation
	paint[0]=paint[0].lerp(Vector3(top_tint.r, top_tint.g, top_tint.b), mix_amt)
	paint[1]=paint[1].lerp(Vector3(fog_tint.r, fog_tint.g, fog_tint.b), mix_amt*0.85)
	paint[2]=paint[2].lerp(Vector3(fog_tint.r, fog_tint.g, fog_tint.b), mix_amt*0.70)

	# Zone 5 (朝阳之巅), Zone 9 (熔火山谷), Zone 4 (夜灯天阶) exposure & contrast guards
	var d:Vector3=paint[3]
	if z==5:
		d=Vector3(minf(d.x, max_day), minf(d.y, max_day), minf(d.z, max_day))
	elif z==9:
		d=Vector3(minf(d.x, 1.02), d.y*0.97, maxf(d.z, d.x*0.74))
	elif z==4:
		d=Vector3(maxf(d.x, 0.44), maxf(d.y, 0.48), maxf(d.z, 0.58))
	paint[3]=d

	# Idempotent haze separation via paint[5].x (massif_climate.gd computes high_range/low_range right after!)
	paint[5]=Vector3(clampf(paint[5].x*clarity_mul, 0.55, 1.18), paint[5].y, paint[5].z)

	# Sync daylight onto inland basin waterways if trail.gd attached a WeakRef
	if w.has_meta("waterways"):
		var ref=w.get_meta("waterways")
		var ww=ref.get_ref() if ref is WeakRef else ref
		if ww!=null and is_instance_valid(ww) and "streams" in ww:
			for s in ww.streams:
				if s.size()>=2 and s[1] is ShaderMaterial:
					s[1].set_shader_parameter("daylight", paint[3])
