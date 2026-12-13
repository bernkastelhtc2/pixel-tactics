class_name Unit
extends RefCounted
## 戰場上的一名角色。

const PLAYER := 0
const ENEMY := 1

var id: String = ""
var name: String = ""
var job: String = "sword"
var team: int = PLAYER
var max_hp: int = 1
var hp: int = 1
var atk: int = 0
var def: int = 0
var mag: int = 0
var res: int = 0
var move: int = 4
var range_min: int = 1
var range_max: int = 1
var flying: bool = false
var is_boss: bool = false
var pos: Vector2i = Vector2i.ZERO
var facing: Vector2i = Vector2i(1, 0)
## {name, kind: "phys"|"mag"|"heal", power: float, push: int, cooldown: int, range_bonus: int, desc}
var skill: Dictionary = {}
var skill_cd: int = 0
var acted: bool = false
## 普通攻擊用魔力（治療師、法師）
var magic_attack: bool = false


static func create(d: Dictionary) -> Unit:
	var u := Unit.new()
	var job_data: Dictionary = Jobs.DATA[d["job"]]
	u.id = d.get("id", d["name"])
	u.name = d["name"]
	u.job = d["job"]
	u.team = d.get("team", PLAYER)
	u.max_hp = d["hp"]
	u.hp = d["hp"]
	u.atk = d.get("atk", 0)
	u.def = d.get("def", 0)
	u.mag = d.get("mag", 0)
	u.res = d.get("res", 0)
	u.move = d.get("move", job_data["move"])
	u.range_min = job_data["rmin"]
	u.range_max = job_data["rmax"]
	u.flying = job_data["flying"]
	u.is_boss = d.get("boss", false)
	u.pos = d["pos"]
	u.facing = d.get("facing", Vector2i(1, 0))
	u.skill = d.get("skill", {})
	u.magic_attack = d.get("magic_attack", false)
	return u


func alive() -> bool:
	return hp > 0


func skill_ready() -> bool:
	return not skill.is_empty() and skill_cd <= 0


func is_enemy_of(other: Unit) -> bool:
	return team != other.team
