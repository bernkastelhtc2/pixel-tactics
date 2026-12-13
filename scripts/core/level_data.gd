class_name LevelData
extends RefCounted
## 原型關卡：「斷崖前哨」。全部為原創角色。

const TERRAIN := [
	"..gg......",
	".gg..r....",
	".......r..",
	"ww..g....c",
	"www.gg...c",
	"..ww...r..",
	"...ww...g.",
	"......ggg.",
	".r........",
	"cc........",
]

const HEIGHTS := [
	"0001122333",
	"0001122333",
	"0000112233",
	"0000011222",
	"0000001111",
	"1100000011",
	"2100000000",
	"2100000000",
	"1100000000",
	"0000000000",
]


static func make_map() -> BattleMap:
	return BattleMap.new(TERRAIN, HEIGHTS)


static func make_units() -> Array:
	var defs := [
		{"id": "lise", "name": "莉瑟", "job": "sword", "hp": 62, "atk": 31, "def": 13, "mag": 5, "res": 9,
			"pos": Vector2i(2, 7), "facing": Vector2i(0, -1),
			"skill": {"name": "破甲斬", "kind": "phys", "power": 1.5, "cooldown": 3, "desc": "1.5 倍傷害"}},
		{"id": "garon", "name": "卡隆", "job": "lance", "hp": 72, "atk": 28, "def": 17, "mag": 3, "res": 7,
			"pos": Vector2i(3, 8), "facing": Vector2i(0, -1),
			"skill": {"name": "突刺擊退", "kind": "phys", "power": 1.1, "push": 1, "cooldown": 2, "desc": "1.1 倍傷害並擊退 1 格"}},
		{"id": "sayo", "name": "小夜", "job": "archer", "hp": 46, "atk": 29, "def": 8, "mag": 6, "res": 9,
			"pos": Vector2i(0, 7), "facing": Vector2i(1, 0),
			"skill": {"name": "穿雲箭", "kind": "phys", "power": 1.4, "range_bonus": 1, "cooldown": 3, "desc": "1.4 倍傷害，射程 +1"}},
		{"id": "mira", "name": "米菈", "job": "healer", "hp": 44, "atk": 10, "def": 8, "mag": 22, "res": 15,
			"pos": Vector2i(2, 8), "facing": Vector2i(0, -1), "magic_attack": true,
			"skill": {"name": "治癒之光", "kind": "heal", "power": 1.3, "cooldown": 0, "desc": "回復同伴 HP"}},

		{"id": "k1", "name": "黑盔騎兵", "job": "cavalry", "team": Unit.ENEMY, "hp": 56, "atk": 28, "def": 13, "mag": 3, "res": 6,
			"pos": Vector2i(6, 3), "facing": Vector2i(-1, 0),
			"skill": {"name": "衝鋒", "kind": "phys", "power": 1.3, "cooldown": 3}},
		{"id": "k2", "name": "黑盔騎兵", "job": "cavalry", "team": Unit.ENEMY, "hp": 56, "atk": 28, "def": 13, "mag": 3, "res": 6,
			"pos": Vector2i(6, 5), "facing": Vector2i(-1, 0),
			"skill": {"name": "衝鋒", "kind": "phys", "power": 1.3, "cooldown": 3}},
		{"id": "f1", "name": "鴉翼騎", "job": "flier", "team": Unit.ENEMY, "hp": 46, "atk": 26, "def": 10, "mag": 5, "res": 10,
			"pos": Vector2i(5, 0), "facing": Vector2i(0, 1)},
		{"id": "s1", "name": "傭兵劍客", "job": "sword", "team": Unit.ENEMY, "hp": 52, "atk": 26, "def": 11, "mag": 3, "res": 6,
			"pos": Vector2i(8, 6), "facing": Vector2i(-1, 0)},
		{"id": "boss", "name": "守將葛雷德", "job": "lance", "team": Unit.ENEMY, "hp": 95, "atk": 32, "def": 18, "mag": 5, "res": 10,
			"pos": Vector2i(8, 1), "facing": Vector2i(-1, 0), "boss": true, "move": 3,
			"skill": {"name": "旋槍", "kind": "phys", "power": 1.3, "push": 1, "cooldown": 3}},
	]
	var out: Array = []
	for d in defs:
		out.append(Unit.create(d))
	return out
