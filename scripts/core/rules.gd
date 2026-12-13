class_name Rules
extends RefCounted
## 傷害與加成規則（數值來自設計文件）。

const COUNTER_ADV := 1.3
const COUNTER_DIS := 0.7
const HEIGHT_UP_STEP := 0.1
const HEIGHT_UP_CAP := 1.3
const HEIGHT_DOWN_STEP := 0.9
const SIDE_MULT := 1.15
const BACK_MULT := 1.3
const IMPACT_RATIO := 0.1  # 撞擊 / 每級跌落：最大 HP 的 10%
const ARCHER_HIGH_GROUND := 2  # 弓手站在此高度以上射程 +1


static func counter_mult(attacker_job: String, defender_job: String) -> float:
	if Jobs.counters(attacker_job, defender_job):
		return COUNTER_ADV
	if Jobs.counters(defender_job, attacker_job):
		return COUNTER_DIS
	return 1.0


## dh = 攻擊方高度 - 防守方高度
static func height_mult(dh: int) -> float:
	if dh > 0:
		return minf(1.0 + HEIGHT_UP_STEP * dh, HEIGHT_UP_CAP)
	if dh < 0:
		return pow(HEIGHT_DOWN_STEP, -dh)
	return 1.0


## 從 from 指向 to 的主要格子方向（四方向之一）。
static func dir_of(from: Vector2i, to: Vector2i) -> Vector2i:
	var d := to - from
	if d == Vector2i.ZERO:
		return Vector2i(1, 0)
	if absi(d.x) >= absi(d.y):
		return Vector2i(signi(d.x), 0)
	return Vector2i(0, signi(d.y))


## 回傳 "front" / "side" / "back"
static func attack_side(attacker_pos: Vector2i, defender_pos: Vector2i, defender_facing: Vector2i) -> String:
	var toward_attacker := dir_of(defender_pos, attacker_pos)
	if toward_attacker == defender_facing:
		return "front"
	if toward_attacker == -defender_facing:
		return "back"
	return "side"


static func side_mult(side: String) -> float:
	match side:
		"back":
			return BACK_MULT
		"side":
			return SIDE_MULT
	return 1.0


static func impact_damage(u: Unit, levels: int = 1) -> int:
	return maxi(1, ceili(u.max_hp * IMPACT_RATIO * levels))


## 回傳 Vector2i(最小射程, 最大射程)
static func attack_range(u: Unit, map: BattleMap, use_skill: bool) -> Vector2i:
	var rmin := u.range_min
	var rmax := u.range_max
	if u.job == "archer" and map.height_at(u.pos) >= ARCHER_HIGH_GROUND:
		rmax += 1
	if use_skill and not u.skill.is_empty():
		rmax += int(u.skill.get("range_bonus", 0))
	return Vector2i(rmin, rmax)


static func skill_kind(u: Unit, use_skill: bool) -> String:
	if use_skill and not u.skill.is_empty():
		return u.skill.get("kind", "phys")
	return "mag" if u.magic_attack else "phys"


## 傷害預覽：{damage, counter, height, side, side_mult, kill, push}
static func preview(attacker: Unit, defender: Unit, map: BattleMap, use_skill: bool) -> Dictionary:
	var kind := skill_kind(attacker, use_skill)
	if kind == "heal":
		var amount := mini(int(round(attacker.mag * float(attacker.skill.get("power", 1.0)))), defender.max_hp - defender.hp)
		return {"heal": amount}
	var power: float = float(attacker.skill.get("power", 1.0)) if use_skill else 1.0
	var a := attacker.mag if kind == "mag" else attacker.atk
	var d := defender.res if kind == "mag" else defender.def
	if kind == "phys":
		d = int(round(d * (1.0 + map.def_bonus(defender.pos))))
	var base := maxf(1.0, (a - d) * power)
	var cm := counter_mult(attacker.job, defender.job)
	var hm := height_mult(map.height_at(attacker.pos) - map.height_at(defender.pos))
	var side := attack_side(attacker.pos, defender.pos, defender.facing)
	var sm := side_mult(side)
	var dmg := maxi(1, int(round(base * cm * hm * sm)))
	return {
		"damage": dmg,
		"counter": cm,
		"height": hm,
		"side": side,
		"side_mult": sm,
		"kill": dmg >= defender.hp,
		"push": int(attacker.skill.get("push", 0)) if use_skill else 0,
	}
