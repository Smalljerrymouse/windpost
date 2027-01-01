extends RefCounted
## Seasons Pack D: 4-Tier Mobile Quality Scaling (流畅 vivo Y78+ / 均衡 / 高清 / 极致 iQOO 15 Ultra)
## Works cleanly with existing field_quality.gd and player per-setting overrides.
## Visual-only: never forces realtime reflections, volumetric fog, or extra fullscreen passes.

const FieldQuality=preload("res://field_quality.gd")

# Tier 0 = 流畅 (vivo Y78+ target: minimal shader taps, reduced transparent layers, crisp silhouettes)
# Tier 1 = 均衡 (balanced triplanar rock + basic weather sync)
# Tier 2 = 高清 (full hand-reach micro-fissures, rain runoff streaks, full sky/water harmony)
# Tier 3 = 极致 (iQOO 15 Ultra target: full mineral depth, cloud-sea clarity, rich wet specular)

static func tier_from_low(low:bool)->int:
	return clampi(FieldQuality.level_from_low(low), 0, 3)

static func particle_density_scale(tier:int)->float:
	match clampi(tier, 0, 3):
		0: return 0.36
		1: return 0.58
		2: return 0.82
		_: return 0.94

static func cloud_cover(low:bool)->float:
	var q=tier_from_low(low)
	return 0.0 if q==0 else (0.55 if q==1 else 1.0)

static func apply_budget(w, tier:int):
	var t=clampi(tier, 0, 3)
	if w.terrain_mat!=null:
		w.terrain_mat.set_shader_parameter("seasons_tier", float(t))
	# Low tier (0): minimize transparent veil/extra cloud layers while keeping hazards & silhouettes crisp
	if w.sky_ink!=null:
		w.sky_ink.set_shader_parameter("mantle", 0.0 if t==0 else (0.55 if t==1 else 1.0))
	if w.tide!=null and w.tide.material!=null:
		w.tide.material.set_shader_parameter("simple", 1.0 if t<2 else 0.0)
