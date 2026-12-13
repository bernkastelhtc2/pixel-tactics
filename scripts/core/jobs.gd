class_name Jobs
extends RefCounted
## 職業資料與相剋表。

const DATA := {
	"sword":    {"name": "劍士",   "move": 4, "rmin": 1, "rmax": 1, "flying": false},
	"lance":    {"name": "槍兵",   "move": 4, "rmin": 1, "rmax": 1, "flying": false},
	"cavalry":  {"name": "騎士",   "move": 6, "rmin": 1, "rmax": 1, "flying": false},
	"flier":    {"name": "飛騎",   "move": 6, "rmin": 1, "rmax": 1, "flying": true},
	"archer":   {"name": "弓手",   "move": 4, "rmin": 2, "rmax": 4, "flying": false},
	"mage":     {"name": "法師",   "move": 4, "rmin": 2, "rmax": 3, "flying": false},
	"healer":   {"name": "治療師", "move": 4, "rmin": 1, "rmax": 2, "flying": false},
	"assassin": {"name": "刺客",   "move": 5, "rmin": 1, "rmax": 1, "flying": false},
}

## 攻擊方 -> 被它剋制的職業
const COUNTERS := {
	"sword": ["lance"],
	"lance": ["cavalry"],
	"cavalry": ["sword"],
	"archer": ["flier"],
	"assassin": ["archer", "mage", "healer"],
}


static func job_name(job: String) -> String:
	return DATA[job]["name"]


static func counters(attacker_job: String, defender_job: String) -> bool:
	return defender_job in COUNTERS.get(attacker_job, [])
