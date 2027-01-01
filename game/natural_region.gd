extends RefCounted
## A stable field key for the weather, mineral, habitat and postal systems.
## Depends on physical chart, never the quality, wall clock or player ID.
const COAST=["大退潮","碎船湾","繁殖季","风暴前夕"]
const INLAND=["寻常","丰收","迁徙","急变"]
static func variant(r)->int:
	return posmod(int(r.terrain_seed)*7963+int(r.zone)*3253+int(r.terrain_seed)/113,4)
static func name_of(r)->String:
	return (COAST if r.zone in [0,6] else INLAND)[variant(r)]
static func field_seed(r,salt:int)->int:
	return int(r.terrain_seed)*9967+int(r.zone)*15083+salt*19927
