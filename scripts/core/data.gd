extends RefCounted
## 全部游戏内容。想加牌、加怪、改数值，改这个文件即可。

# type: attack / skill / power / status
# fx 的写法见 effect_text()；up 是升级后覆盖的字段。
const CARDS := {
	# 起始牌
	"slash": {"name": "边军劈砍", "cost": 1, "type": "attack", "rarity": "starter", "fx": [["dmg", 6]], "up": {"fx": [["dmg", 9]]}},
	"guard": {"name": "举盾", "cost": 1, "type": "skill", "rarity": "starter", "fx": [["block", 5]], "up": {"fx": [["block", 8]]}},
	"shield_bash": {"name": "盾缘猛击", "cost": 2, "type": "attack", "rarity": "starter", "fx": [["dmg", 8], ["block", 5], ["rage", 1], ["stun", 20]], "up": {"fx": [["dmg", 11], ["block", 7], ["rage", 2], ["stun", 30]]}},
	# 控制
	"w_concuss": {"name": "震盾敲击", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg", 5], ["stun", 35]], "up": {"fx": [["dmg", 7], ["stun", 45]]}},
	"w_skull": {"name": "裂颅重锤", "cost": 2, "type": "attack", "rarity": "uncommon", "fx": [["dmg", 9], ["stun", 65]], "up": {"fx": [["dmg", 12], ["stun", 80]]}},
	"w_stomp": {"name": "撼地踏步", "cost": 2, "type": "attack", "rarity": "uncommon", "fx": [["dmg_all", 7], ["stun_all", 40]], "up": {"fx": [["dmg_all", 9], ["stun_all", 50]]}},
	"w_roar": {"name": "止戈雷喝", "cost": 3, "type": "attack", "rarity": "rare", "fx": [["dmg_all", 8], ["stun_all", 100]], "exhaust": true, "up": {"cost": 2}},
	# 普通
	"twin_cut": {"name": "双刃连斩", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg", 4, 2]], "up": {"fx": [["dmg", 6, 2]]}},
	"sweep": {"name": "横扫阵列", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg_all", 7]], "up": {"fx": [["dmg_all", 10]]}},
	"brace": {"name": "稳固架势", "cost": 1, "type": "skill", "rarity": "common", "fx": [["block", 8]], "up": {"fx": [["block", 11]]}},
	"taunt": {"name": "挑衅", "cost": 1, "type": "skill", "rarity": "common", "fx": [["block", 5], ["rage", 2]], "up": {"fx": [["block", 7], ["rage", 3]]}},
	"sunder": {"name": "碎甲重锤", "cost": 2, "type": "attack", "rarity": "common", "fx": [["dmg", 9], ["vuln", 2]], "up": {"fx": [["dmg", 12], ["vuln", 3]]}},
	"fallback": {"name": "交替掩护", "cost": 1, "type": "skill", "rarity": "common", "fx": [["block", 6], ["draw", 1]], "up": {"fx": [["block", 9], ["draw", 1]]}},
	"hamstring": {"name": "绊腿扫击", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg", 7], ["weak", 2]], "up": {"fx": [["dmg", 9], ["weak", 3]]}},
	"hot_blood": {"name": "热血上涌", "cost": 0, "type": "skill", "rarity": "common", "fx": [["lose_hp", 3], ["energy", 2]], "exhaust": true, "up": {"fx": [["lose_hp", 2], ["energy", 2]]}},
	"shield_ram": {"name": "盾墙推进", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg_block"]], "up": {"cost": 0}},
	"lunge": {"name": "突进刺击", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg", 7], ["draw", 1]], "up": {"fx": [["dmg", 10], ["draw", 1]]}},
	"wrath_blow": {"name": "怒意一击", "cost": 1, "rage_cost": 2, "type": "attack", "rarity": "common", "fx": [["dmg", 16]], "up": {"fx": [["dmg", 22]]}},
	# 罕见
	"unleash": {"name": "怒火倾泻", "cost": 1, "type": "attack", "rarity": "uncommon", "fx": [["rage_dmg", 5]], "up": {"fx": [["rage_dmg", 7]]}},
	"iron_wall": {"name": "铁壁", "cost": 2, "type": "skill", "rarity": "uncommon", "fx": [["block", 15]], "up": {"fx": [["block", 20]]}},
	"war_cry": {"name": "战吼", "cost": 1, "type": "power", "rarity": "uncommon", "fx": [["str", 2]], "up": {"fx": [["str", 3]]}},
	"quake": {"name": "震地", "cost": 2, "type": "attack", "rarity": "uncommon", "fx": [["dmg_all", 10], ["weak_all", 1]], "up": {"fx": [["dmg_all", 14], ["weak_all", 2]]}},
	"momentum": {"name": "攻守一体", "cost": 1, "type": "power", "rarity": "uncommon", "fx": [["power", "momentum", 2]], "up": {"fx": [["power", "momentum", 3]]}},
	"smolder": {"name": "怒意暗燃", "cost": 1, "type": "power", "rarity": "uncommon", "fx": [["power", "fury", 1]], "up": {"cost": 0}},
	"spiked": {"name": "尖刺甲胄", "cost": 1, "type": "power", "rarity": "uncommon", "fx": [["power", "thorns", 3]], "up": {"fx": [["power", "thorns", 5]]}},
	"bandage": {"name": "战地包扎", "cost": 1, "type": "skill", "rarity": "uncommon", "fx": [["heal", 5]], "exhaust": true, "up": {"fx": [["heal", 8]]}},
	"regroup": {"name": "整顿军备", "cost": 1, "type": "skill", "rarity": "uncommon", "fx": [["draw", 3]], "up": {"cost": 0}},
	"execute": {"name": "终结裁决", "cost": 1, "type": "attack", "rarity": "uncommon", "fx": [["dmg_exec", 9]], "up": {"fx": [["dmg_exec", 13]]}},
	# 稀有
	"bulwark": {"name": "不灭壁垒", "cost": 2, "type": "power", "rarity": "rare", "fx": [["power", "bulwark", 4]], "up": {"fx": [["power", "bulwark", 6]]}},
	"wyrm_cleave": {"name": "屠龙重劈", "cost": 3, "type": "attack", "rarity": "rare", "fx": [["dmg", 30]], "up": {"fx": [["dmg", 40]]}},
	"warlord": {"name": "统帅之姿", "cost": 3, "type": "power", "rarity": "rare", "fx": [["power", "ritual", 2]], "up": {"cost": 2}},
	"whirlwind": {"name": "钢铁风暴", "cost": 1, "rage_cost": 4, "type": "attack", "rarity": "rare", "fx": [["dmg_all", 22]], "up": {"fx": [["dmg_all", 30]]}},
	"last_stand": {"name": "背水死战", "cost": 1, "type": "skill", "rarity": "rare", "fx": [["lose_hp", 6], ["str", 4]], "exhaust": true, "up": {"fx": [["lose_hp", 4], ["str", 5]]}},
	"charge": {"name": "无畏冲锋", "cost": 2, "type": "attack", "rarity": "rare", "fx": [["dmg", 13], ["block", 13]], "up": {"fx": [["dmg", 17], ["block", 17]]}},
	"command": {"name": "军团号令", "cost": 0, "type": "skill", "rarity": "rare", "fx": [["energy", 2], ["draw", 2]], "exhaust": true, "up": {"fx": [["energy", 2], ["draw", 3]]}},
	# 状态牌（不可打出）
	"daze": {"name": "眩晕孢子", "cost": -1, "type": "status", "rarity": "status", "fx": []},
	"burn": {"name": "余烬灼伤", "cost": -1, "type": "status", "rarity": "status", "fx": [], "end_turn_damage": 2},

	# ---------- 法师 ----------
	# element 决定图标、特效和音效
	"m_spark": {"name": "火花弹", "class": "mage", "element": "fire", "cost": 1, "type": "attack", "rarity": "starter", "fx": [["dmg", 4], ["burn", 3]], "up": {"fx": [["dmg", 6], ["burn", 4]]}},
	"m_frost": {"name": "霜刺", "class": "mage", "element": "frost", "cost": 1, "type": "attack", "rarity": "starter", "fx": [["dmg", 3], ["freeze", 25]], "up": {"fx": [["dmg", 5], ["freeze", 35]]}},
	"m_ward": {"name": "奥术屏障", "class": "mage", "cost": 1, "type": "skill", "rarity": "starter", "fx": [["block", 5]], "up": {"fx": [["block", 8]]}},
	# 普通
	"m_fireball": {"name": "炎爆球", "class": "mage", "element": "fire", "cost": 2, "type": "attack", "rarity": "common", "fx": [["dmg", 9], ["burn", 4]], "up": {"fx": [["dmg", 12], ["burn", 6]]}},
	"m_dart": {"name": "炽羽箭", "class": "mage", "element": "fire", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg", 5], ["burn", 3]], "up": {"fx": [["dmg", 7], ["burn", 4]]}},
	"m_kindling": {"name": "引燃", "class": "mage", "element": "fire", "cost": 1, "type": "skill", "rarity": "common", "fx": [["burn", 7]], "up": {"fx": [["burn", 10]]}},
	"m_icebolt": {"name": "寒晶矢", "class": "mage", "element": "frost", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg", 5], ["freeze", 35]], "up": {"fx": [["dmg", 7], ["freeze", 45]]}},
	"m_shards": {"name": "碎晶连射", "class": "mage", "element": "frost", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg", 3, 2], ["weak", 2]], "up": {"fx": [["dmg", 4, 2], ["weak", 3]]}},
	"m_melt": {"name": "熔甲焰", "class": "mage", "element": "fire", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg", 6], ["vuln", 2]], "up": {"fx": [["dmg", 8], ["vuln", 3]]}},
	"m_flamewave": {"name": "焰浪", "class": "mage", "element": "fire", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg_all", 3], ["burn_all", 3]], "up": {"fx": [["dmg_all", 5], ["burn_all", 4]]}},
	"m_rime": {"name": "霜环", "class": "mage", "element": "frost", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg_all", 4], ["weak_all", 1]], "up": {"fx": [["dmg_all", 6], ["weak_all", 2]]}},
	"m_icemail": {"name": "凝霜护甲", "class": "mage", "element": "frost", "cost": 1, "type": "skill", "rarity": "common", "fx": [["block", 8]], "up": {"fx": [["block", 11]]}},
	"m_study": {"name": "速读咒卷", "class": "mage", "cost": 1, "type": "skill", "rarity": "common", "fx": [["block", 4], ["draw", 2]], "up": {"fx": [["block", 6], ["draw", 2]]}},
	# 罕见
	"m_stoke": {"name": "添薪", "class": "mage", "element": "fire", "cost": 1, "type": "skill", "rarity": "uncommon", "fx": [["burn_double"]], "exhaust": true, "up": {"cost": 0}},
	"m_detonate": {"name": "爆燃", "class": "mage", "element": "fire", "cost": 1, "type": "attack", "rarity": "uncommon", "fx": [["dmg_burn", 2]], "up": {"fx": [["dmg_burn", 3]]}},
	"m_deepfreeze": {"name": "深寒", "class": "mage", "element": "frost", "cost": 2, "type": "attack", "rarity": "uncommon", "fx": [["dmg", 9], ["freeze", 65]], "up": {"fx": [["dmg", 12], ["freeze", 80]]}},
	"m_shatter": {"name": "碎冰", "class": "mage", "element": "frost", "cost": 1, "type": "attack", "rarity": "uncommon", "fx": [["dmg_shatter", 8]], "up": {"fx": [["dmg_shatter", 11]]}},
	"m_firestorm": {"name": "焚野", "class": "mage", "element": "fire", "cost": 2, "type": "attack", "rarity": "uncommon", "fx": [["dmg_all", 6], ["burn_all", 4]], "up": {"fx": [["dmg_all", 9], ["burn_all", 6]]}},
	"m_whiteout": {"name": "凛风雪幕", "class": "mage", "element": "frost", "cost": 2, "type": "attack", "rarity": "uncommon", "fx": [["dmg_all", 7], ["freeze_all", 40]], "up": {"fx": [["dmg_all", 9], ["freeze_all", 50]]}},
	"m_attune_fire": {"name": "火焰亲和", "class": "mage", "element": "fire", "cost": 1, "type": "power", "rarity": "uncommon", "fx": [["power", "kindle", 1]], "up": {"fx": [["power", "kindle", 2]]}},
	"m_attune_frost": {"name": "寒霜亲和", "class": "mage", "element": "frost", "cost": 1, "type": "power", "rarity": "uncommon", "fx": [["power", "chill", 15]], "up": {"fx": [["power", "chill", 25]]}},
	"m_frostskin": {"name": "霜肤", "class": "mage", "element": "frost", "cost": 1, "type": "power", "rarity": "uncommon", "fx": [["power", "bulwark", 3]], "up": {"fx": [["power", "bulwark", 5]]}},
	# 稀有
	"m_meteor": {"name": "陨火天降", "class": "mage", "element": "fire", "cost": 3, "type": "attack", "rarity": "rare", "fx": [["dmg_all", 14], ["burn_all", 7]], "up": {"fx": [["dmg_all", 19], ["burn_all", 10]]}},
	"m_stillness": {"name": "万籁冰封", "class": "mage", "element": "frost", "cost": 3, "type": "attack", "rarity": "rare", "fx": [["dmg_all", 8], ["freeze_all", 100]], "exhaust": true, "up": {"cost": 2}},
	"m_wildfire": {"name": "燎原之势", "class": "mage", "element": "fire", "cost": 2, "type": "power", "rarity": "rare", "fx": [["power", "wildfire", 3]], "up": {"fx": [["power", "wildfire", 4]]}},
	"m_duality": {"name": "冰火同契", "class": "mage", "element": "fire", "cost": 2, "type": "attack", "rarity": "rare", "fx": [["dmg", 10], ["burn", 7], ["freeze", 40]], "up": {"fx": [["dmg", 13], ["burn", 9], ["freeze", 50]]}},
	"m_surge": {"name": "奥能涌流", "class": "mage", "cost": 0, "type": "skill", "rarity": "rare", "fx": [["energy", 2], ["draw", 1]], "exhaust": true, "up": {"fx": [["energy", 2], ["draw", 3]]}},

	# ---------- 弓手 ----------
	# element: arrow 普通箭 / pierce 穿甲箭 / heavy 重箭 / volley 箭雨
	"r_shot": {"name": "短弓速射", "class": "ranger", "element": "arrow", "cost": 1, "type": "attack", "rarity": "starter", "fx": [["dmg", 6]], "up": {"fx": [["dmg", 9]]}},
	"r_dodge": {"name": "侧身闪避", "class": "ranger", "cost": 1, "type": "skill", "rarity": "starter", "fx": [["block", 5]], "up": {"fx": [["block", 8]]}},
	"r_mark": {"name": "标记猎物", "class": "ranger", "element": "arrow", "cost": 1, "type": "attack", "rarity": "starter", "fx": [["dmg", 3], ["mark", 2], ["bind", 25]], "up": {"fx": [["dmg", 5], ["mark", 3], ["bind", 35]]}},
	# 控制与削弱
	"r_net": {"name": "缠网箭", "class": "ranger", "element": "arrow", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg", 5], ["bind", 35]], "up": {"fx": [["dmg", 7], ["bind", 45]]}},
	"r_smoke": {"name": "呛烟箭", "class": "ranger", "element": "volley", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg_all", 4], ["weak_all", 1]], "up": {"fx": [["dmg_all", 6], ["weak_all", 2]]}},
	"r_pin": {"name": "钉影箭", "class": "ranger", "element": "heavy", "cost": 2, "type": "attack", "rarity": "uncommon", "fx": [["dmg", 9], ["bind", 65]], "up": {"fx": [["dmg", 12], ["bind", 80]]}},
	"r_trap": {"name": "陷索箭阵", "class": "ranger", "element": "volley", "cost": 2, "type": "attack", "rarity": "uncommon", "fx": [["dmg_all", 7], ["bind_all", 40]], "up": {"fx": [["dmg_all", 9], ["bind_all", 50]]}},
	"r_skynet": {"name": "天罗地网", "class": "ranger", "element": "volley", "cost": 3, "type": "attack", "rarity": "rare", "fx": [["dmg_all", 8], ["bind_all", 100]], "exhaust": true, "up": {"cost": 2}},
	"r_aim": {"name": "屏息瞄准", "class": "ranger", "cost": 1, "type": "skill", "rarity": "starter", "fx": [["aim", 3], ["draw", 1]], "up": {"fx": [["aim", 5], ["draw", 1]]}},
	# 普通
	"r_double": {"name": "连珠箭", "class": "ranger", "element": "arrow", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg", 4, 2]], "up": {"fx": [["dmg", 5, 2]]}},
	"r_triple": {"name": "三星连射", "class": "ranger", "element": "arrow", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg", 3, 3]], "up": {"fx": [["dmg", 4, 3]]}},
	"r_pierce": {"name": "穿甲箭", "class": "ranger", "element": "pierce", "cost": 1, "type": "attack", "rarity": "common", "fx": [["pierce", 8]], "up": {"fx": [["pierce", 11]]}},
	"r_heavy": {"name": "满弦重箭", "class": "ranger", "element": "heavy", "cost": 2, "type": "attack", "rarity": "common", "fx": [["dmg", 15]], "up": {"fx": [["dmg", 20]]}},
	"r_volley": {"name": "箭雨", "class": "ranger", "element": "volley", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg_all", 5]], "up": {"fx": [["dmg_all", 7]]}},
	"r_spray": {"name": "散射", "class": "ranger", "element": "arrow", "cost": 1, "type": "attack", "rarity": "common", "fx": [["dmg_random", 3, 4]], "up": {"fx": [["dmg_random", 4, 4]]}},
	"r_falcon": {"name": "猎鹰示踪", "class": "ranger", "cost": 1, "type": "skill", "rarity": "common", "fx": [["mark", 3], ["draw", 1]], "up": {"fx": [["mark", 4], ["draw", 1]]}},
	"r_roll": {"name": "翻滚取位", "class": "ranger", "cost": 1, "type": "skill", "rarity": "common", "fx": [["block", 6], ["aim", 2]], "up": {"fx": [["block", 9], ["aim", 3]]}},
	"r_cloak": {"name": "林影斗篷", "class": "ranger", "cost": 1, "type": "skill", "rarity": "common", "fx": [["block", 8]], "up": {"fx": [["block", 11]]}},
	"r_quick": {"name": "快手抽箭", "class": "ranger", "cost": 0, "type": "skill", "rarity": "common", "fx": [["draw", 1], ["aim", 1]], "up": {"fx": [["draw", 2], ["aim", 2]]}},
	# 罕见
	"r_weakpoint": {"name": "破绽射击", "class": "ranger", "element": "heavy", "cost": 1, "type": "attack", "rarity": "uncommon", "fx": [["dmg_mark", 7, 3]], "up": {"fx": [["dmg_mark", 10, 3]]}},
	"r_focus": {"name": "凝神", "class": "ranger", "cost": 1, "type": "skill", "rarity": "uncommon", "fx": [["aim", 6]], "up": {"fx": [["aim", 9]]}},
	"r_skewer": {"name": "贯日箭", "class": "ranger", "element": "pierce", "cost": 2, "type": "attack", "rarity": "uncommon", "fx": [["pierce", 18]], "up": {"fx": [["pierce", 24]]}},
	"r_storm": {"name": "漫天箭幕", "class": "ranger", "element": "volley", "cost": 2, "type": "attack", "rarity": "uncommon", "fx": [["dmg_all", 9], ["mark_all", 2]], "up": {"fx": [["dmg_all", 12], ["mark_all", 3]]}},
	"r_hamper": {"name": "缚足箭", "class": "ranger", "element": "arrow", "cost": 1, "type": "attack", "rarity": "uncommon", "fx": [["dmg", 6], ["weak", 2]], "up": {"fx": [["dmg", 8], ["weak", 3]]}},
	"r_rend": {"name": "裂甲箭", "class": "ranger", "element": "pierce", "cost": 1, "type": "attack", "rarity": "uncommon", "fx": [["pierce", 5], ["vuln", 2]], "up": {"fx": [["pierce", 7], ["vuln", 3]]}},
	"r_instinct": {"name": "猎手直觉", "class": "ranger", "cost": 1, "type": "power", "rarity": "uncommon", "fx": [["power", "tracker", 1]], "up": {"fx": [["power", "tracker", 2]]}},
	"r_snare": {"name": "绊索陷阱", "class": "ranger", "cost": 1, "type": "power", "rarity": "uncommon", "fx": [["power", "thorns", 3]], "up": {"fx": [["power", "thorns", 5]]}},
	"r_windstep": {"name": "风行步", "class": "ranger", "cost": 1, "type": "power", "rarity": "uncommon", "fx": [["power", "momentum", 2]], "up": {"fx": [["power", "momentum", 3]]}},
	# 稀有
	"r_thousand": {"name": "千羽齐发", "class": "ranger", "element": "arrow", "cost": 3, "type": "attack", "rarity": "rare", "fx": [["dmg_random", 4, 8]], "up": {"fx": [["dmg_random", 5, 8]]}},
	"r_sunfall": {"name": "落日一箭", "class": "ranger", "element": "heavy", "cost": 3, "type": "attack", "rarity": "rare", "fx": [["dmg", 32]], "up": {"fx": [["dmg", 42]]}},
	"r_steady": {"name": "稳如磐石", "class": "ranger", "cost": 2, "type": "power", "rarity": "rare", "fx": [["power", "steady", 2]], "up": {"fx": [["power", "steady", 3]]}},
	"r_eagle": {"name": "鹰之视界", "class": "ranger", "cost": 1, "type": "skill", "rarity": "rare", "fx": [["mark_all", 4]], "exhaust": true, "up": {"cost": 0}},
	"r_barrage": {"name": "极速连射", "class": "ranger", "element": "arrow", "cost": 2, "type": "attack", "rarity": "rare", "fx": [["dmg", 4, 5]], "up": {"fx": [["dmg", 5, 5]]}},
}

const STARTER_DECK := ["slash", "slash", "slash", "slash", "slash", "guard", "guard", "guard", "guard", "shield_bash"]

const HEROES := {
	"warrior": {"name": "誓盾卫士", "hp": 75, "relic": "veteran_badge", "deck": STARTER_DECK, "art": "hero", "color": "8f9bb0",
		"desc": "厚血量与格挡。挨打积攒怒气，再用怒气打出重击。",
		"win": "蚀月王座崩塌了，烬冠回到了王国手中。", "lose": "盾牌落在了半路上。下一位远征者会走得更远。"},
	"mage": {"name": "烬语法师", "hp": 60, "relic": "ember_tome",
		"deck": ["m_spark", "m_spark", "m_spark", "m_spark", "m_frost", "m_frost", "m_ward", "m_ward", "m_ward", "m_ward"],
		"art": "mage", "color": "5b63b8",
		"desc": "灼烧层层叠加，冰霜冻住敌人。身板较脆。",
		"win": "火与霜撕开了蚀月，烬冠回到了王国手中。", "lose": "法杖的微光熄在了半路上。下一位远征者会走得更远。"},
	"ranger": {"name": "逐风弓手", "hp": 68, "relic": "hawk_ring",
		"deck": ["r_shot", "r_shot", "r_shot", "r_shot", "r_dodge", "r_dodge", "r_dodge", "r_dodge", "r_mark", "r_aim"],
		"art": "ranger", "color": "4f8a55",
		"desc": "多段箭矢配合猎印，屏息蓄势后一击制敌。",
		"win": "最后一支箭穿过蚀月，烬冠回到了王国手中。", "lose": "弓弦断在了半路上。下一位远征者会走得更远。"},
}

const RELICS := {
	"veteran_badge": {"name": "老兵徽记", "desc": "每场战斗开始时获得 2 点怒气。", "pool": false},
	"ember_tome": {"name": "余烬手札", "desc": "每场战斗开始时，所有敌人获得 1 层灼烧。", "pool": false},
	"hawk_ring": {"name": "鹰羽扳指", "desc": "每场战斗开始时，所有敌人获得 2 层猎印。", "pool": false},
	"bronze_charm": {"name": "青铜护符", "desc": "每场战斗开始时获得 8 点格挡。"},
	"giant_belt": {"name": "巨人腰带", "desc": "最大生命 +12。"},
	"scout_pack": {"name": "斥候行囊", "desc": "每场战斗第一回合多抽 2 张牌。"},
	"whetstone": {"name": "矮炉磨石", "desc": "每场战斗开始时获得 1 点力量。"},
	"lucky_coin": {"name": "双面金币", "desc": "战斗获得的金币增加 50%。"},
	"camp_spice": {"name": "行军香料", "desc": "在营地休息时多回复 10 点生命。"},
	"wyrm_scale": {"name": "幼龙鳞片", "desc": "每场战斗开始时获得 2 点荆棘。"},
	"war_drum": {"name": "战鼓", "desc": "每逢第 3、6、9… 回合额外获得 1 点能量。"},
	"leech_blade": {"name": "饮血匕首", "desc": "每场战斗胜利后回复 5 点生命。"},
}

# 招式: atk 伤害[次数] / block / str / vuln / weak / card 牌id 数量
const ENEMIES := {
	"mire_stalker": {"name": "沼地掠食兽", "tier": "normal", "hp": [40, 46], "art": "beast", "color": "4e7d4a", "moves": [
		[["atk", 10]], [["atk", 6], ["block", 6]], [["str", 2]]]},
	"deserter": {"name": "锈甲逃兵", "tier": "normal", "hp": [44, 50], "art": "soldier", "color": "8a6a4f", "moves": [
		[["atk", 8]], [["block", 8], ["atk", 4]], [["atk", 3, 3]]]},
	"ash_bat": {"name": "灰烬蝠", "tier": "weak", "hp": [18, 22], "art": "bat", "color": "7a5a78", "moves": [
		[["atk", 6]], [["atk", 3, 2]], [["weak", 1]]]},
	"footman": {"name": "腐骨步卒", "tier": "weak", "hp": [24, 28], "art": "skeleton", "color": "c9c3a8", "moves": [
		[["atk", 7]], [["block", 7]], [["atk", 9]]]},
	"bandit": {"name": "隘口劫匪", "tier": "normal", "hp": [30, 34], "art": "soldier", "color": "7b4040", "moves": [
		[["atk", 8]], [["vuln", 2]], [["atk", 10]]]},
	"archer": {"name": "劫匪弓手", "tier": "weak", "hp": [22, 26], "art": "soldier", "color": "55703f", "moves": [
		[["atk", 4, 2]], [["atk", 9]], [["block", 6]]]},
	"shambler": {"name": "瘴菇行者", "tier": "normal", "hp": [36, 42], "art": "mushroom", "color": "9a5d9e", "moves": [
		[["card", "daze", 2]], [["atk", 10]], [["atk", 6], ["weak", 1]]]},
	"ironjaw": {"name": "铁颚督军", "tier": "elite", "hp": [84, 90], "art": "brute", "color": "6d7b45", "moves": [
		[["str", 2], ["block", 8]], [["atk", 12]], [["atk", 5, 3]], [["atk", 9], ["vuln", 2]]]},
	"warden": {"name": "墓穴看守者", "tier": "elite", "hp": [92, 100], "art": "golem", "color": "5f7385", "moves": [
		[["card", "burn", 2], ["block", 10]], [["atk", 18]], [["atk", 7, 2]], [["block", 14], ["str", 2]]]},
	"kazan": {"name": "熔喉古龙·卡萨恩", "tier": "boss", "hp": [170, 170], "art": "dragon", "color": "b5432f", "moves": [
		[["card", "burn", 2], ["vuln", 1]], [["atk", 7, 2]], [["block", 12], ["str", 2]], [["atk", 18]], [["atk", 4, 3]]]},

	# ---------- 第二章 ----------
	"frost_wisp": {"name": "霜魂", "tier": "weak", "hp": [32, 38], "art": "wisp", "color": "7fc4e8", "moves": [
		[["atk", 10]], [["atk", 5, 2]], [["weak", 1], ["atk", 6]]]},
	"ice_beetle": {"name": "冰壳甲虫", "tier": "weak", "hp": [40, 46], "art": "beetle", "color": "4f7fa8", "moves": [
		[["block", 12]], [["atk", 12]], [["block", 8], ["atk", 7]]]},
	"snow_wolf": {"name": "雪原恶狼", "tier": "normal", "hp": [58, 66], "art": "beast", "color": "b9c7d6", "moves": [
		[["atk", 14]], [["atk", 8, 2]], [["str", 3]]]},
	"raider": {"name": "雪岭斧手", "tier": "normal", "hp": [66, 74], "art": "soldier", "color": "4f6d8f", "moves": [
		[["atk", 16]], [["block", 10], ["str", 2]], [["atk", 11], ["vuln", 1]]]},
	"frost_bear": {"name": "霜牙巨熊", "tier": "elite", "hp": [132, 142], "art": "brute", "color": "a9bccd", "moves": [
		[["str", 2], ["block", 12]], [["atk", 20]], [["atk", 9, 2]], [["atk", 13], ["weak", 2]]]},
	"frozen_knight": {"name": "封冻骑士", "tier": "elite", "hp": [140, 150], "art": "golem", "color": "6fa9cc", "moves": [
		[["block", 18], ["str", 2]], [["atk", 23]], [["atk", 8, 3]], [["card", "daze", 2], ["atk", 10]]]},
	"frost_queen": {"name": "霜冠女巫·瑟琳", "tier": "boss", "hp": [290, 290], "art": "witch", "color": "5b8fd0", "moves": [
		[["card", "daze", 2], ["weak", 2]], [["atk", 12, 2]], [["block", 22], ["str", 2]], [["atk", 26]], [["atk", 7, 3], ["vuln", 1]]]},

	# ---------- 第三章 ----------
	"shade": {"name": "蚀影仆从", "tier": "weak", "hp": [46, 52], "art": "wisp", "color": "7a4fb0", "moves": [
		[["atk", 13]], [["atk", 6, 3]], [["vuln", 2]]]},
	"gargoyle": {"name": "石翼像", "tier": "weak", "hp": [52, 60], "art": "bat", "color": "7d808c", "moves": [
		[["block", 14]], [["atk", 16]], [["atk", 9, 2]]]},
	"hex_lantern": {"name": "缚魂灯", "tier": "normal", "hp": [78, 86], "art": "lantern", "color": "8a6fb8", "moves": [
		[["card", "burn", 2]], [["atk", 17]], [["str", 3], ["block", 10]]]},
	"oath_breaker": {"name": "堕誓卫", "tier": "normal", "hp": [88, 98], "art": "soldier", "color": "6a3a6a", "moves": [
		[["atk", 20]], [["block", 16], ["atk", 10]], [["atk", 8, 3]]]},
	"void_hound": {"name": "虚影猎犬", "tier": "normal", "hp": [74, 82], "art": "beast", "color": "4a3a66", "moves": [
		[["atk", 10, 2]], [["str", 3]], [["atk", 18], ["weak", 1]]]},
	"executioner": {"name": "蚀月处刑者", "tier": "elite", "hp": [180, 190], "art": "brute", "color": "6b3350", "moves": [
		[["str", 3], ["block", 14]], [["atk", 26]], [["atk", 10, 3]], [["atk", 17], ["vuln", 2]]]},
	"colossus": {"name": "黑曜巨像", "tier": "elite", "hp": [196, 206], "art": "golem", "color": "453a66", "moves": [
		[["card", "burn", 3], ["block", 20]], [["atk", 30]], [["atk", 13, 2]], [["block", 20], ["str", 3]]]},
	"eclipse_king": {"name": "蚀月君王·摩亘", "tier": "boss", "hp": [380, 380], "art": "king", "color": "4b2d63", "moves": [
		[["str", 2], ["card", "daze", 2]], [["atk", 14, 2]], [["block", 26], ["vuln", 2]], [["atk", 32]], [["atk", 8, 4]], [["weak", 2], ["atk", 15]]]},

	# ---------- 副本首领 ----------
	"crypt_spider": {"name": "幽矿蛛后", "tier": "dungeon", "hp": [118, 126], "art": "spider", "color": "6b4a78", "moves": [
		[["card", "daze", 1], ["weak", 1]], [["atk", 13]], [["atk", 5, 3]], [["block", 12], ["str", 2]]]},
	"abyss_serpent": {"name": "盘渊冰蟒", "tier": "dungeon", "hp": [200, 210], "art": "serpent", "color": "4a8fb5", "moves": [
		[["atk", 19]], [["weak", 2], ["atk", 10]], [["atk", 8, 3]], [["block", 20], ["str", 2]]]},
	"sleepless_eye": {"name": "无寐之瞳", "tier": "dungeon", "hp": [260, 270], "art": "eye", "color": "8a3f6a", "moves": [
		[["vuln", 2], ["card", "burn", 2]], [["atk", 26]], [["atk", 9, 3]], [["block", 24], ["str", 3]]]},
}

# 章节。easy 用于前 3 层遭遇，hard 用于之后。gold_mult / loot_mult 让后面的章节金币更多、装备品质更好。
const ACTS := [
	{"name": "熔喉山道", "music": "combat", "hp_mult": 1.3, "atk_mult": 1.0, "gold_mult": 1.0, "loot_mult": [1.0, 1.0, 1.0, 1.0, 1.0],
		"easy": [["mire_stalker"], ["deserter"], ["ash_bat", "ash_bat"], ["footman", "ash_bat"]],
		"hard": [["bandit", "archer"], ["footman", "footman"], ["shambler", "ash_bat"], ["deserter", "ash_bat"], ["mire_stalker", "footman"], ["ash_bat", "ash_bat", "ash_bat"]],
		"elite": [["ironjaw"], ["warden"]], "boss": ["kazan"],
		"dungeon": {"name": "废弃矿坑", "boss": ["crypt_spider"]},
		"outro": "古龙倒下了，但烬冠早已被带往北方。"},
	{"name": "霜痕雪原", "music": "combat2", "hp_mult": 1.56, "atk_mult": 1.1, "gold_mult": 1.3, "loot_mult": [0.6, 0.9, 1.5, 1.8, 2.0],
		"easy": [["snow_wolf"], ["frost_wisp", "ice_beetle"], ["raider"], ["frost_wisp", "frost_wisp"]],
		"hard": [["raider", "frost_wisp"], ["snow_wolf", "ice_beetle"], ["ice_beetle", "ice_beetle", "frost_wisp"], ["snow_wolf", "frost_wisp"], ["raider", "ice_beetle"]],
		"elite": [["frost_bear"], ["frozen_knight"]], "boss": ["frost_queen"],
		"dungeon": {"name": "冰封裂隙", "boss": ["abyss_serpent"]},
		"outro": "霜冠碎裂，通往蚀月王庭的门开了。"},
	{"name": "蚀月王庭", "music": "combat3", "hp_mult": 1.82, "atk_mult": 1.25, "gold_mult": 1.6, "loot_mult": [0.35, 0.7, 1.8, 2.8, 3.0],
		"easy": [["oath_breaker"], ["shade", "gargoyle"], ["void_hound"], ["hex_lantern"]],
		"hard": [["oath_breaker", "shade"], ["void_hound", "gargoyle"], ["hex_lantern", "shade"], ["shade", "shade", "gargoyle"], ["void_hound", "hex_lantern"]],
		"elite": [["executioner"], ["colossus"]], "boss": ["eclipse_king"],
		"dungeon": {"name": "沉影地宫", "boss": ["sleepless_eye"]},
		"outro": ""},
]

# 副本里的怪物在本章倍率之上再乘一次
const DUNGEON_MULT := {"hp": 1.2, "atk": 1.1}

# ---------- 等级 ----------

const MAX_LEVEL := 30
# 每升几级，该属性 +1；生命上限固定每级 +1
const LEVELS_PER_POINT := {"attack": 2, "defense": 1}
# 打赢后按每只怪物的等级给经验
const XP := {"weak": 6, "normal": 8, "elite": 22, "boss": 50, "dungeon": 40}
# 没有等级字段的旧存档，按每走过一层补这么多经验
const LEGACY_XP_PER_FLOOR := 9
# 敌人随玩家等级增强：倍率 = 1 + 系数 × (等级-1) ^ curve。
# 升级收益在前期最大，所以敌人也是前期涨得快、后期放缓。
const LEVEL_SCALING := {"hp": 0.24, "atk": 0.17, "curve": 0.45}

## 从 level 级升到下一级需要的经验。
static func xp_to_next(level: int) -> int:
	return 6 + level

## level 级提供的某项属性。
static func level_bonus(key: String, level: int) -> int:
	return (level - 1) / LEVELS_PER_POINT[key] if key in LEVELS_PER_POINT else 0

## 升到 level 级、共升了 gained 级时增加的属性。没有增加的项不列出。
static func level_up_text(level: int, gained: int, separator: String) -> String:
	var parts: Array[String] = []
	for key in LEVELS_PER_POINT:
		var delta := level_bonus(key, level) - level_bonus(key, level - gained)
		if delta > 0:
			parts.append("%s +%d" % [STATS[key], delta])
	parts.append("生命上限 +%d" % gained)
	return separator.join(parts)

## 敌人相对 1 级时的倍率，x 是血量，y 是攻击。
static func level_mult(level: int) -> Vector2:
	var steps := pow(level - 1, LEVEL_SCALING.curve)
	return Vector2(1.0 + LEVEL_SCALING.hp * steps, 1.0 + LEVEL_SCALING.atk * steps)

# ---------- 装备 ----------

const SLOTS := {"weapon": "武器", "helmet": "帽子", "armor": "盔甲", "shield": "盾牌", "trinket": "饰品"}
const STATS := {"attack": "攻击力", "defense": "防御力", "regen": "自动回复"}
const MAIN_STAT := {"weapon": "attack", "helmet": "regen", "armor": "defense", "shield": "defense", "trinket": "regen"}

# 按品质从低到高。main: 部位主属性的数值；subs: 额外附带几种属性（各 +1）；price: 卖价。
const RARITIES := [
	{"name": "灰色·粗劣", "color": "9d9d9d", "main": 1, "subs": 0, "price": 12},
	{"name": "绿色·优良", "color": "4cd964", "main": 2, "subs": 0, "price": 25},
	{"name": "蓝色·精良", "color": "4da3ff", "main": 2, "subs": 1, "price": 55},
	{"name": "紫色·史诗", "color": "c07cff", "main": 3, "subs": 1, "price": 110},
	{"name": "橙色·传奇", "color": "ff9a2e", "main": 4, "subs": 2, "price": 240},
	{"name": "红色·神话", "color": "ff3b3b", "main": 5, "subs": 2, "price": 500, "energy": 1},
]
const RED := 5  # 红色只走 LOOT 里单独的 red 概率

const ITEM_NAMES := {
	"weapon": [["锈铁短剑", "缺口手斧"], ["民兵长剑", "猎户弯刀"], ["霜纹战锤", "哨塔阔剑"], ["暮影巨刃", "裂风战斧"], ["熔誓圣刃", "星陨巨锤"], ["赤曜誓约剑", "血月裁决斧"]],
	"helmet": [["破皮帽", "生锈头盔"], ["硬皮盔", "铁皮帽"], ["精钢头盔", "寒铁面盔"], ["暮影头冠", "磐石战盔"], ["长明王冠盔", "古龙角盔"], ["赤曜战冠", "血月角盔"]],
	"armor": [["破布背心", "朽木胸甲"], ["硬皮护甲", "巡卒链衫"], ["精钢胸铠", "寒铁锁甲"], ["暮影板甲", "磐石重铠"], ["长明王城铠", "古龙心鳞甲"], ["赤曜神铠", "血月战甲"]],
	"shield": [["朽木圆盾", "锅盖盾"], ["包铁木盾", "巡卒鸢盾"], ["精钢塔盾", "寒铁重盾"], ["暮影壁垒", "磐石巨盾"], ["长明圣壁", "古龙鳞盾"], ["赤曜壁垒", "血月巨盾"]],
	"trinket": [["裂纹铜戒", "褪色护身绳"], ["草药香囊", "青藤指环"], ["月泉吊坠", "守夜人铜铃"], ["古树嫩芽", "暮色宝珠"], ["不熄烬火石", "长春之心"], ["赤曜之核", "血月指环"]],
}

# 部分职业的装备换一套名字，饰品通用
const HERO_ITEM_NAMES := {
	"mage": {
		"weapon": [["弯柄木杖", "学徒短杖"], ["橡木法杖", "赤铜魔杖"], ["霜晶长杖", "焰纹法杖"], ["暮影权杖", "星轨法杖"], ["熔心古杖", "永冬长杖"], ["赤曜法杖", "血月权杖"]],
		"helmet": [["破尖顶帽", "旧布兜帽"], ["学徒尖帽", "织纹兜帽"], ["秘银额环", "寒丝兜帽"], ["暮影尖帽", "星辉额冠"], ["贤者长明帽", "龙息法冠"], ["赤曜法冠", "血月尖帽"]],
		"armor": [["补丁长袍", "粗麻斗篷"], ["学徒法袍", "织纹短披"], ["秘银纹法袍", "寒丝长衫"], ["暮影法衣", "星辉罩袍"], ["贤者长明袍", "龙息织衣"], ["赤曜法袍", "血月罩衣"]],
		"shield": [["裂纹护盘", "旧咒书封板"], ["橡木法盾", "符文木盘"], ["秘银咒盾", "霜晶护盘"], ["暮影法盾", "星轨护盘"], ["贤者之壁", "永冬冰镜"], ["赤曜法盾", "血月之镜"]],
	},
	"ranger": {
		"weapon": [["开裂短弓", "旧猎弓"], ["紫杉长弓", "牧民角弓"], ["风纹复合弓", "寒铁劲弩"], ["暮影长弓", "裂空角弓"], ["逐日神弓", "千羽长弓"], ["赤曜神弓", "血月长弓"]],
		"helmet": [["破草帽", "旧头巾"], ["猎人皮帽", "巡林兜帽"], ["羽饰皮盔", "银线兜帽"], ["暮影兜帽", "风语羽冠"], ["苍林王者冠", "龙鳞猎盔"], ["赤曜羽冠", "血月兜帽"]],
		"armor": [["磨破的皮背心", "粗布猎装"], ["鞣皮护甲", "巡林短甲"], ["铆钉皮铠", "银线猎装"], ["暮影软甲", "风语轻铠"], ["苍林王者甲", "龙鳞猎铠"], ["赤曜猎铠", "血月软甲"]],
		"shield": [["树皮臂盾", "旧皮护臂"], ["藤编臂盾", "硬木小盾"], ["铆钉臂盾", "银纹圆盾"], ["暮影臂盾", "风语轻盾"], ["苍林王者盾", "龙鳞臂盾"], ["赤曜臂盾", "血月轻盾"]],
	},
}

# 敌人分级掉落。red: 红色装备的独立概率；没中红色时按 chance 掉装备，rarity 是灰绿蓝紫橙的权重。
# 最终首领之后游戏结束，不再结算。
const LOOT := {
	"weak": {"red": 0.01, "chance": 0.2, "gold": [12, 18], "rarity": [62.0, 30.0, 7.0, 1.0, 0.0]},
	"normal": {"red": 0.01, "chance": 0.35, "gold": [22, 32], "rarity": [40.0, 38.0, 17.0, 4.5, 0.5]},
	"elite": {"red": 0.02, "chance": 1.0, "gold": [55, 70], "rarity": [0.0, 25.0, 45.0, 25.0, 5.0]},
	"boss": {"red": 0.03, "chance": 1.0, "gold": [90, 110], "rarity": [0.0, 0.0, 30.0, 52.0, 18.0]},
	# 副本首领必掉绿色到橙色装备
	"dungeon": {"red": 0.0, "chance": 1.0, "gold": [80, 100], "rarity": [0.0, 40.0, 35.0, 18.0, 7.0]},
}

static func item_stats_text(item: Dictionary) -> String:
	var parts: Array[String] = []
	if item.get("energy", 0) > 0:
		parts.append("行动点 +%d" % item.energy)
	for key in STATS:
		if item[key] > 0:
			parts.append("%s +%d" % [STATS[key], item[key]])
	return "  ".join(parts)

# 选项效果: hp / heal / max_hp / gold / relic / add_card / upgrade_random / upgrade_pick / remove_pick
const EVENTS := [
	{"title": "断桥军旗", "text": "断桥尽头插着一面残破的军旗，旗杆下压着一只铁匣。桥板在风里吱呀作响。", "choices": [
		{"label": "冒险取回（失去 7 生命，获得遗物）", "fx": [["hp", -7], ["relic"]]},
		{"label": "敬个礼，离开", "fx": []}]},
	{"title": "流浪铁匠", "text": "一位独臂铁匠在路边支起了炉子。“好钢值好价。”", "choices": [
		{"label": "付 50 金币，升级一张牌", "cost": 50, "fx": [["upgrade_pick"]]},
		{"label": "谢绝", "fx": []}]},
	{"title": "月泉", "text": "林间的泉水泛着银光，水底沉着许多前人的断剑。", "choices": [
		{"label": "饮水（回复 20 生命）", "fx": [["heal", 20]]},
		{"label": "静坐冥想（最大生命 +5）", "fx": [["max_hp", 5]]}]},
	{"title": "遗落的军饷", "text": "翻倒的马车旁散着一箱军饷，箱体还在冒烟。", "choices": [
		{"label": "徒手扒出来（+80 金币，牌组加入一张余烬灼伤）", "fx": [["gold", 80], ["add_card", "burn"]]},
		{"label": "离开", "fx": []}]},
	{"title": "老兵的火堆", "text": "一个白发老兵邀你过两招。“赢不赢不要紧，改掉坏习惯才要紧。”", "choices": [
		{"label": "对练（失去 5 生命，移除一张牌）", "fx": [["hp", -5], ["remove_pick"]]},
		{"label": "听他讲故事（随机升级一张牌）", "fx": [["upgrade_random"]]}]},
]

# 三种控制规则相同（敌人跳过下一回合），只是名称和表现不同
const CONTROLS := {
	"freeze": {"name": "冰冻", "tag": "冻", "color": "8fd8ff"},
	"stun": {"name": "眩晕", "tag": "晕", "color": "ffe27a"},
	"bind": {"name": "束缚", "tag": "缚", "color": "9ee07a"},
}

const POWER_TEXT := {
	"momentum": "每打出一张攻击牌，获得 %d 点格挡",
	"fury": "每回合开始时获得 %d 点怒气",
	"thorns": "受到攻击时反弹 %d 点伤害",
	"bulwark": "回合结束时获得 %d 点格挡",
	"ritual": "每回合开始时获得 %d 点力量",
	"kindle": "每次施加灼烧时额外 +%d 层",
	"chill": "冰冻几率提高 %d%%",
	"wildfire": "每回合开始时，所有敌人灼烧 +%d",
	"tracker": "每次施加猎印时额外 +%d 层",
	"steady": "每回合开始时获得 %d 点蓄势",
}

static func card(inst: Dictionary) -> Dictionary:
	var def: Dictionary = CARDS[inst.id].duplicate(true)
	if inst.get("up", false) and def.has("up"):
		def.merge(def.up, true)
		def.name += "+"
	def.erase("up")
	return def

static func can_upgrade(inst: Dictionary) -> bool:
	return not inst.get("up", false) and CARDS[inst.id].has("up")

## modify 用于在战斗中按力量/虚弱修正显示的伤害数值。
static func describe(def: Dictionary, modify := Callable()) -> String:
	if def.type == "status":
		var s := "无法打出。"
		if def.has("end_turn_damage"):
			s += "回合结束时若在手中，受到 %d 点伤害。" % def.end_turn_damage
		return s
	var lines: Array[String] = []
	if def.get("rage_cost", 0) > 0:
		lines.append("消耗 %d 怒气。" % def.rage_cost)
	for fx in def.fx:
		lines.append(effect_text(fx, modify))
	if def.get("exhaust", false):
		lines.append("消耗。")
	return "\n".join(lines)

## 卡牌上出现的法术状态说明（用作悬停提示）。
static func keyword_help(def: Dictionary) -> String:
	var lines: Array[String] = []
	var kinds: Array = def.fx.map(func(fx): return fx[0])
	if ["burn", "burn_all", "burn_double", "dmg_burn"].any(func(k): return k in kinds):
		lines.append("灼烧：敌人行动前受到等同层数的伤害（无视格挡），然后层数减 1。可叠加。")
	for key in CONTROLS:
		if key in kinds or key + "_all" in kinds or (key == "freeze" and "dmg_shatter" in kinds):
			lines.append("%s：敌人下一回合不能行动，恢复后的那一回合内无法再次控制。首领只吃一半几率。" % CONTROLS[key].name)
	if ["weak", "weak_all"].any(func(k): return k in kinds):
		lines.append("虚弱：敌人的攻击伤害降低 25%，数值是持续回合数。")
	if "vuln" in kinds:
		lines.append("易伤：敌人受到的攻击伤害提高 50%，数值是持续回合数。")
	if ["mark", "mark_all", "dmg_mark"].any(func(k): return k in kinds):
		lines.append("猎印：被攻击牌命中时，每一段额外受到等同层数的伤害。敌人行动后层数减 1。可叠加。")
	if "aim" in kinds:
		lines.append("蓄势：下一张攻击牌的每一段伤害增加，用过后清零。")
	if "pierce" in kinds:
		lines.append("穿透：无视格挡。")
	return "\n".join(lines)

static func effect_text(fx: Array, modify: Callable) -> String:
	var n: int = 0
	if fx.size() > 1 and fx[1] is int:
		n = fx[1]
	if modify.is_valid() and fx[0] in ["dmg", "dmg_all", "dmg_exec", "dmg_shatter", "pierce", "dmg_mark", "dmg_random"]:
		n = modify.call(n)
	match fx[0]:
		"pierce": return "造成 %d 点穿透伤害。" % n
		"dmg_random": return "随机射击 %d 次，每次 %d 点。" % [fx[2], n]
		"dmg_mark": return "造成 %d 点伤害；猎印加成 ×%d。" % [n, fx[2]]
		"mark": return "猎印 +%d。" % n
		"mark_all": return "全体猎印 +%d。" % n
		"aim": return "蓄势 +%d。" % n
		"burn": return "灼烧 +%d。" % n
		"burn_all": return "全体灼烧 +%d。" % n
		"burn_double": return "目标的灼烧层数翻倍。"
		"freeze", "stun", "bind": return "%d%% 几率%s。" % [n, CONTROLS[fx[0]].name]
		"freeze_all", "stun_all", "bind_all":
			var control: String = CONTROLS[fx[0].trim_suffix("_all")].name
			return "%s所有敌人。" % control if n >= 100 else "全体 %d%% %s率。" % [n, control]
		"dmg_burn": return "造成灼烧层数 ×%d 的伤害。" % n
		"dmg_shatter": return "造成 %d 点伤害；目标冰冻时翻倍。" % n
		"dmg":
			var times := " %d 次" % fx[2] if fx.size() > 2 else ""
			return "造成 %d 点伤害%s。" % [n, times]
		"dmg_all": return "全体 %d 点伤害。" % n
		"dmg_block": return "造成等同于当前格挡的伤害。"
		"dmg_exec": return "造成 %d 点伤害；目标生命不足一半时翻倍。" % n
		"rage_dmg": return "消耗全部怒气，每点造成 %d 点伤害。" % n
		"block": return "获得 %d 点格挡。" % n
		"draw": return "抽 %d 张牌。" % n
		"energy": return "获得 %d 点能量。" % n
		"rage": return "获得 %d 点怒气。" % n
		"str": return "获得 %d 点力量。" % n
		"vuln": return "施加 %d 层易伤。" % n
		"weak": return "施加 %d 层虚弱。" % n
		"weak_all": return "所有敌人虚弱 %d 层。" % n
		"heal": return "回复 %d 点生命。" % n
		"lose_hp": return "失去 %d 点生命。" % n
		"power": return POWER_TEXT[fx[1]] % fx[2] + "。"
	return ""
