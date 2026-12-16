extends Node

signal campaign_loaded
signal campaign_closed
signal state_changed
signal season_changed(season_index: int)
signal pause_changed(paused: bool)
signal toast_requested(msg: String)
signal inspect_requested(target: Dictionary)
signal battle_fx_requested(pos: Vector2, is_naval: bool, won: bool)
signal battle_report_requested(report: Dictionary)
signal victory_reached(v_type: String, summary: String)

const MODES: Array = [
	{"id": "offline", "name": "Offline Campaigns", "sub": "Solo local realms",   "slots": 4},
	{"id": "online",  "name": "Online Realms",     "sub": "Cloud & Turn Sync",   "slots": 4},
	{"id": "friends", "name": "Friends & Co-op",   "sub": "LAN + Room Code Sync","slots": 4},
]

const DIFFICULTIES: Dictionary = {
	"tutorial": {"name": "Tutorial (3 Kingdoms)", "kingdoms": 3,  "mult": 1.35, "ai_rate": 0.65},
	"easy":     {"name": "Easy (6 Kingdoms)",     "kingdoms": 6,  "mult": 1.20, "ai_rate": 0.85},
	"medium":   {"name": "Medium (10 Kingdoms)",  "kingdoms": 10, "mult": 1.00, "ai_rate": 1.00},
	"hard":     {"name": "Hard (14 Kingdoms)",    "kingdoms": 14, "mult": 0.82, "ai_rate": 1.25},
}

const SEASONS: Array = [
	{"id": 0, "name": "Spring", "food_mod": 1.15, "timber_upkeep": 0,  "market": {"timber": 1.00, "stone": 1.00, "iron": 1.00, "food": 1.00}},
	{"id": 1, "name": "Summer", "food_mod": 1.25, "timber_upkeep": 0,  "market": {"timber": 1.00, "stone": 0.95, "iron": 1.05, "food": 0.85}},
	{"id": 2, "name": "Autumn", "food_mod": 1.05, "timber_upkeep": 5,  "market": {"timber": 1.05, "stone": 1.00, "iron": 1.00, "food": 0.95}},
	{"id": 3, "name": "Winter", "food_mod": 0.70, "timber_upkeep": 18, "market": {"timber": 1.25, "stone": 1.10, "iron": 1.05, "food": 1.45}},
]

const BUILDINGS: Array = [
	{"id": "windmill",   "name": "Windmill & Farms", "cat": "economy", "max_lv": 3, "cost": {"timber": 70, "gold": 50},            "yield": {"food": 32},   "pos": Vector2(-10.5, -2.5), "desc": "Animated mill with patterned wheat fields."},
	{"id": "lumber",     "name": "Lumber Mill",      "cat": "economy", "max_lv": 3, "cost": {"gold": 60, "food": 40},              "yield": {"timber": 26}, "pos": Vector2(-11.8, 4.8),  "desc": "Timber yard supplying mainland construction."},
	{"id": "quarry",     "name": "Stone Quarry",     "cat": "economy", "max_lv": 3, "cost": {"timber": 80, "gold": 65},            "yield": {"stone": 22},  "pos": Vector2(-4.5, -7.2),  "desc": "Cuts dressed masonry from northern cliffs."},
	{"id": "forge",      "name": "Iron Forge",       "cat": "economy", "max_lv": 3, "cost": {"timber": 75, "stone": 60, "gold": 80},"yield": {"iron": 18},  "pos": Vector2(-0.8, -6.4),  "desc": "Smelts steel for arms and armor.", "req_tech": "deep_mining"},
	{"id": "market",     "name": "Royal Market",     "cat": "capital", "max_lv": 3, "cost": {"timber": 80, "stone": 50, "gold": 70},"yield": {"gold": 42},  "pos": Vector2(-3.2, 5.2),   "desc": "Bustling square generating trade taxes."},
	{"id": "granary",    "name": "Grand Granary",    "cat": "capital", "max_lv": 2, "cost": {"timber": 90, "stone": 60, "gold": 60},"yield": {"food": 20},  "pos": Vector2(-8.6, 5.4),   "desc": "Cushions harsh winter harvest losses.", "req_tech": "crop_rotation"},
	{"id": "barracks",   "name": "Royal Barracks",   "cat": "capital", "max_lv": 3, "cost": {"timber": 90, "stone": 70, "gold": 85},"defense": 18,         "pos": Vector2(-1.6, 1.5),   "desc": "Trains Foot Soldiers & Shield Defenders."},
	{"id": "stables",    "name": "War Stables",      "cat": "capital", "max_lv": 2, "cost": {"timber": 110,"food": 80, "gold": 100},"defense": 10,         "pos": Vector2(-9.6, 1.2),   "desc": "Breeds mounts for Horse Archers & Knights.", "req_tech": "stirrups"},
	{"id": "walls",      "name": "Curtain Walls",    "cat": "defense", "max_lv": 3, "cost": {"stone": 110,"timber": 50,"gold": 90}, "defense": 45,         "pos": Vector2(-6.0, 1.0),   "desc": "Stone ramparts with hard perimeter collision."},
	{"id": "watchtower", "name": "Pass Watchtower",  "cat": "defense", "max_lv": 3, "cost": {"timber": 65, "stone": 55, "gold": 45},"defense": 30,         "pos": Vector2(14.5, 0.5),   "desc": "Guards Eastern Chokepoint against raids."},
	{"id": "siege_shop", "name": "Siege Workshop",   "cat": "defense", "max_lv": 2, "cost": {"timber": 130,"iron": 60, "gold": 120},"defense": 15,         "pos": Vector2(-6.0, 7.6),   "desc": "Constructs wall-breaking Catapults.", "req_tech": "siegecraft"},
	{"id": "shipyard",   "name": "Lake Shipyard",    "cat": "naval",   "max_lv": 2, "cost": {"timber": 130,"stone": 60,"gold": 100},"yield": {"gold": 18, "food": 16}, "pos": Vector2(4.4, -3.2), "desc": "Builds War Galleys on Central Lake.", "req_tech": "cartography"},
	{"id": "harbor",     "name": "Coastal Harbor",   "cat": "naval",   "max_lv": 2, "cost": {"timber": 150,"stone": 80,"gold": 120},"yield": {"gold": 25, "food": 15}, "pos": Vector2(-21.5, -5.5),"desc": "Launches Transports & Ocean Fleets.", "req_tech": "cartography"},
]

const RUINS: Array = [
	{"id": "west_ruins",  "name": "Westmarch Ruins",   "town_name": "Westmarch Town",  "pos": Vector2(-15.5, -4.0), "cost": {"timber": 110, "stone": 85, "gold": 90},  "yield": {"stone": 18, "gold": 25}, "pop": 420},
	{"id": "south_ruins", "name": "Greenvale Ruins",   "town_name": "Greenvale Town",  "pos": Vector2(-13.0, 10.0), "cost": {"timber": 100, "stone": 75, "gold": 85},  "yield": {"food": 32, "timber": 16},"pop": 480},
	{"id": "river_ruins", "name": "Riverbend Ruins",   "town_name": "Riverbend Port",  "pos": Vector2(-1.5, 11.5),  "cost": {"timber": 120, "stone": 80, "gold": 95},  "yield": {"gold": 35, "food": 18},  "pop": 450},
	{"id": "east_ruins",  "name": "Eastgate Ruins",    "town_name": "Eastgate Fort",   "pos": Vector2(11.5, 6.0),   "cost": {"timber": 115, "stone": 100,"gold": 105}, "yield": {"iron": 18, "gold": 28},  "pop": 390},
]

const RIVAL_TEMPLATES: Array = [
	# 5 Physical 3D Map Strongholds
	{"id": "ironvale",   "name": "Kingdom of Ironvale",   "ruler": "Lord Draven",    "on_map": true,  "naval": false, "pos": Vector2(31.5, 0.5),    "color": "roof_rival",  "army": 140, "fort": 70,  "fleet": 0,  "rel": -10, "loot": {"gold": 240, "iron": 90, "stone": 80}},
	{"id": "stormreach", "name": "Stormreach Isles",      "ruler": "Admiral Vex",    "on_map": true,  "naval": true,  "pos": Vector2(-33.0, -13.0), "color": "roof_purple", "army": 150, "fort": 65,  "fleet": 75, "rel": -5,  "loot": {"gold": 300, "timber": 110, "iron": 75}},
	{"id": "frosthold",  "name": "Frosthold Dominion",    "ruler": "Jarlsyn II",     "on_map": true,  "naval": false, "pos": Vector2(26.5, -10.5),  "color": "roof_cyan",   "army": 175, "fort": 85,  "fleet": 0,  "rel": 5,   "loot": {"gold": 260, "stone": 110, "iron": 95}},
	{"id": "sunspire",   "name": "Sunspire Empire",       "ruler": "Empress Solis",  "on_map": true,  "naval": false, "pos": Vector2(41.0, -7.0),   "color": "roof_gold",   "army": 210, "fort": 100, "fleet": 0,  "rel": 10,  "loot": {"gold": 350, "gold_inc": 35, "stone": 90}},
	{"id": "coralcrown", "name": "Coral Crown Republic",  "ruler": "Doge Maris",     "on_map": true,  "naval": true,  "pos": Vector2(16.0, 21.5),   "color": "roof_teal",   "army": 165, "fort": 75,  "fleet": 90, "rel": 15,  "loot": {"gold": 320, "food": 130, "timber": 90}},
	# 8 Outer Realm AI Kingdoms (for Medium 10 & Hard 14 tiers)
	{"id": "ashenmark",  "name": "Ashenmark Barony",      "ruler": "Baron Kael",     "on_map": false, "naval": false, "pos": Vector2(48.0, 12.0),   "color": "roof_rival",  "army": 155, "fort": 60,  "fleet": 0,  "rel": 0,   "loot": {"gold": 190, "iron": 60}},
	{"id": "verdan",     "name": "Verdan Duchy",          "ruler": "Duchess Lyra",   "on_map": false, "naval": false, "pos": Vector2(48.0, -16.0),  "color": "roof_teal",   "army": 145, "fort": 55,  "fleet": 0,  "rel": 20,  "loot": {"gold": 180, "food": 90}},
	{"id": "obsidian",   "name": "Obsidian Khanate",      "ruler": "Khan Torgut",    "on_map": false, "naval": false, "pos": Vector2(49.0, 2.0),    "color": "roof_purple", "army": 225, "fort": 90,  "fleet": 0,  "rel": -25, "loot": {"gold": 280, "iron": 110}},
	{"id": "valoria",    "name": "Free City of Valoria",  "ruler": "Consul Aric",    "on_map": false, "naval": true,  "pos": Vector2(-42.0, 14.0),  "color": "roof_gold",   "army": 160, "fort": 70,  "fleet": 60, "rel": 25,  "loot": {"gold": 260, "timber": 80}},
	{"id": "thornkeep",  "name": "Thornkeep March",       "ruler": "Warden Garrick", "on_map": false, "naval": false, "pos": Vector2(44.0, 18.0),   "color": "roof_cyan",   "army": 180, "fort": 80,  "fleet": 0,  "rel": -10, "loot": {"gold": 220, "stone": 90}},
	{"id": "silverport", "name": "Silverport League",     "ruler": "Captain Orla",   "on_map": false, "naval": true,  "pos": Vector2(-42.0, -22.0), "color": "roof_teal",   "army": 170, "fort": 65,  "fleet": 85, "rel": 15,  "loot": {"gold": 290, "food": 80}},
	{"id": "dreadspire", "name": "Dreadspire Order",      "ruler": "Grandmaster Mal","on_map": false, "naval": false, "pos": Vector2(49.0, -20.0),  "color": "roof_purple", "army": 240, "fort": 110, "fleet": 0,  "rel": -30, "loot": {"gold": 340, "iron": 120}},
	{"id": "ambercoast", "name": "Ambercoast Sultanate",  "ruler": "Sultan Tariq",   "on_map": false, "naval": true,  "pos": Vector2(36.0, 24.0),   "color": "roof_gold",   "army": 200, "fort": 85,  "fleet": 95, "rel": 10,  "loot": {"gold": 330, "gold_inc": 30}},
]

const SUPPLY_CRATES: Array = [
	{"id": "winter_rations", "name": "Winter Ration Pack", "cost": 95,  "grant": {"food": 135},              "tag": "+135 Food"},
	{"id": "timber_convoy",  "name": "Builder's Convoy",   "cost": 135, "grant": {"timber": 105, "stone": 65},"tag": "+105 Timber +65 Stone"},
	{"id": "iron_shipment",  "name": "Armory Ore Crate",   "cost": 150, "grant": {"iron": 80},               "tag": "+80 Iron"},
	{"id": "trade_charter",  "name": "Merchant Charter",   "cost": 120, "charter_turns": 4, "charter_gold": 48, "tag": "+48 Gold x 4 Turns"},
]

const UNITS: Array = [
	{"id": "soldier",      "name": "Foot Soldier",    "atk": 12, "def": 10, "spd": 2, "upkeep": 2, "siege": 2,  "naval": false, "cost": {"gold": 35, "food": 20, "iron": 5},   "req_bld": "", "req_tech": ""},
	{"id": "defender",     "name": "Shield Defender", "atk": 8,  "def": 22, "spd": 1, "upkeep": 2, "siege": 1,  "naval": false, "cost": {"gold": 45, "food": 20, "iron": 12},  "req_bld": "barracks", "req_tech": ""},
	{"id": "horse_archer", "name": "Horse Archer",    "atk": 19, "def": 10, "spd": 4, "upkeep": 3, "siege": 3,  "naval": false, "cost": {"gold": 65, "food": 35, "timber": 15},"req_bld": "stables", "req_tech": ""},
	{"id": "knight",       "name": "Heavy Knight",    "atk": 28, "def": 24, "spd": 3, "upkeep": 4, "siege": 6,  "naval": false, "cost": {"gold": 90, "food": 40, "iron": 25},  "req_bld": "stables", "req_tech": "steel_smelting"},
	{"id": "catapult",     "name": "Siege Catapult",  "atk": 38, "def": 6,  "spd": 1, "upkeep": 2, "siege": 45, "naval": false, "cost": {"gold": 110,"timber": 70,"iron": 20}, "req_bld": "siege_shop", "req_tech": ""},
	{"id": "galley",       "name": "War Galley",      "atk": 26, "def": 19, "spd": 3, "upkeep": 3, "siege": 12, "naval": true,  "cost": {"gold": 100,"timber": 85,"iron": 15}, "req_bld": "shipyard", "req_tech": ""},
	{"id": "transport",    "name": "Transport Ship",  "atk": 8,  "def": 14, "spd": 3, "upkeep": 2, "siege": 0,  "naval": true,  "cost": {"gold": 80, "timber": 95,"food": 20}, "req_bld": "harbor", "req_tech": ""},
]

const SCOUT_REGIONS: Array = [
	{"id": "west_ruins",  "name": "Westmarch Ruins",     "turns": 1, "cost": 30, "pos": Vector2(-15.5, -4.0), "reward": {"stone": 80, "gold": 65},   "intel": "Capturable ruins — tap on map to rebuild!"},
	{"id": "south_ruins", "name": "Greenvale Ruins",     "turns": 1, "cost": 30, "pos": Vector2(-13.0, 10.0), "reward": {"food": 95, "timber": 70},  "intel": "Fertile valley ruins with old millstones."},
	{"id": "central_lake","name": "Central Lake",        "turns": 1, "cost": 40, "pos": Vector2(7.5, -3.2),   "reward": {"gold": 90, "food": 60},    "intel": "Tap Central Lake to construct Lake Palace!"},
	{"id": "east_pass",   "name": "Eastern Chokepoint",  "turns": 2, "cost": 50, "pos": Vector2(18.5, 0.5),   "reward": {"iron": 60, "gold": 95},    "intel": "Land bridge to Ironvale, Frosthold & Sunspire."},
	{"id": "north_peaks", "name": "Northern Peaks",      "turns": 2, "cost": 55, "pos": Vector2(2.0, -13.0),  "reward": {"iron": 90, "stone": 95},   "intel": "High snow peaks rich in iron ore."},
	{"id": "overseas",    "name": "Stormreach Isles",    "turns": 2, "cost": 75, "pos": Vector2(-33.0, -13.0),"reward": {"gold": 185,"iron": 75, "timber": 85}, "intel": "Naval invasion target — build Transports & Galleys!", "req_tech": "navigation"},
]

const TECHS: Array = [
	{"id": "crop_rotation",  "branch": "agri", "tier": 1, "name": "Crop Rotation",    "turns": 1, "cost": 70,  "bonus": "+15% Food · Unlocks Granary",    "req": ""},
	{"id": "windmill_eng",   "branch": "agri", "tier": 2, "name": "Windmill Gears",   "turns": 2, "cost": 130, "bonus": "+25% Windmill food yield",       "req": "crop_rotation"},
	{"id": "deep_mining",    "branch": "ind",  "tier": 1, "name": "Deep Mining",      "turns": 1, "cost": 75,  "bonus": "Unlocks Iron Forge · +20% Stone","req": ""},
	{"id": "steel_smelting", "branch": "ind",  "tier": 2, "name": "Steel Smelting",   "turns": 2, "cost": 150, "bonus": "Unlocks Knights · +25% Iron",    "req": "deep_mining"},
	{"id": "shield_wall",    "branch": "mil",  "tier": 1, "name": "Shield Wall",      "turns": 1, "cost": 80,  "bonus": "+20% Army Defense",              "req": ""},
	{"id": "stirrups",       "branch": "mil",  "tier": 2, "name": "Stirrup & Saddle", "turns": 2, "cost": 135, "bonus": "Unlocks War Stables & Archers",  "req": "shield_wall"},
	{"id": "siegecraft",     "branch": "mil",  "tier": 3, "name": "Siege Mechanics",  "turns": 3, "cost": 190, "bonus": "Unlocks Catapults (+Siege Power)","req": "stirrups"},
	{"id": "pathfinding",    "branch": "exp",  "tier": 1, "name": "Pathfinding",      "turns": 1, "cost": 65,  "bonus": "+1 Scout Party (3 max)",         "req": ""},
	{"id": "cartography",    "branch": "exp",  "tier": 2, "name": "Cartography",      "turns": 2, "cost": 130, "bonus": "Unlocks Shipyard & Harbor",      "req": "pathfinding"},
	{"id": "navigation",     "branch": "exp",  "tier": 3, "name": "Ocean Navigation", "turns": 3, "cost": 185, "bonus": "+25% Naval Combat · Ocean Routes","req": "cartography"},
	{"id": "coinage",        "branch": "gov",  "tier": 1, "name": "Royal Coinage",    "turns": 1, "cost": 80,  "bonus": "+20% Gold tax income",           "req": ""},
	{"id": "trade_guilds",   "branch": "gov",  "tier": 2, "name": "Trade Guilds",     "turns": 2, "cost": 145, "bonus": "-15% Supply Shop · +Trade Gold", "req": "coinage"},
]

var active_slot: String = ""
var data: Dictionary = {}
var is_paused: bool = false
var time_mode: String = "cycle"
var day_phase: float = 0.25

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://saves")
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)

func is_in_campaign() -> bool:
	return not data.is_empty() and active_slot != ""

func make_slot_key(mode: String, slot_idx: int) -> String:
	return "%s_slot_%d" % [mode, slot_idx]

func get_time_label() -> String:
	if day_phase < 0.55: return "Day"
	elif day_phase < 0.75: return "Evening"
	return "Night"

func cycle_time_mode() -> String:
	AudioFX.play("click")
	var order: Array = ["cycle", "day", "evening", "night"]
	var idx: int = order.find(time_mode)
	time_mode = str(order[(idx + 1) % order.size()])
	if time_mode == "day": day_phase = 0.25
	elif time_mode == "evening": day_phase = 0.64
	elif time_mode == "night": day_phase = 0.88
	toast_requested.emit("Lighting: %s" % time_mode.capitalize())
	state_changed.emit()
	return time_mode

func set_paused(flag: bool) -> void:
	is_paused = flag
	pause_changed.emit(is_paused)

func list_slots_for_mode(mode: String) -> Array:
	var out: Array = []
	for i in range(1, 5):
		var key: String = make_slot_key(mode, i)
		out.append({"slot_index": i, "slot_key": key, "mode": mode, "data": peek_slot(key)})
	return out

func peek_slot(slot_key: String) -> Dictionary:
	var path: String = "user://saves/%s.json" % slot_key
	if not FileAccess.file_exists(path): return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null: return {}
	var txt: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

func _build_initial_rivals(kingdom_count: int) -> Array:
	var rival_count: int = maxi(2, mini(RIVAL_TEMPLATES.size(), kingdom_count - 1))
	var out: Array = []
	for i in range(rival_count):
		var t: Dictionary = RIVAL_TEMPLATES[i]
		out.append({
			"id": t["id"],
			"name": t["name"],
			"ruler": t["ruler"],
			"on_map": t["on_map"],
			"naval": t["naval"],
			"px": float(t["pos"].x),
			"pz": float(t["pos"].y),
			"color": t["color"],
			"army": int(t["army"]),
			"fort": int(t["fort"]),
			"fleet": int(t["fleet"]),
			"rel": int(t["rel"]),
			"status": "neutral", # neutral | peace | allied | war | conquered
			"trade_pact": false,
			"garrison": 0,
			"loot": t["loot"],
		})
	return out

func create_new_campaign(mode: String, slot_idx: int, kingdom_name: String, ruler_name: String, difficulty: String, room_code: String = "") -> void:
	var diff_info: Dictionary = DIFFICULTIES.get(difficulty, DIFFICULTIES["medium"])
	var m: float = float(diff_info["mult"])
	var kcount: int = int(diff_info["kingdoms"])
	active_slot = make_slot_key(mode, slot_idx)
	var ruin_map: Dictionary = {}
	for r in RUINS:
		ruin_map[r["id"]] = {"status": "ruin", "garrison": 0, "pop": 0}

	data = {
		"schema": 10,
		"slot_key": active_slot,
		"mode": mode,
		"slot_index": slot_idx,
		"room_code": room_code,
		"kingdom_name": kingdom_name.strip_edges() if kingdom_name.strip_edges() != "" else "Kingdom of Dawnfall",
		"ruler_name": ruler_name.strip_edges() if ruler_name.strip_edges() != "" else "King Faizan I",
		"difficulty": difficulty,
		"kingdoms_count": kcount,
		"year": 1,
		"season_index": 0,
		"turn": 1,
		"res": {
			"gold": int(round(450.0 * m)),
			"timber": int(round(320.0 * m)),
			"stone": int(round(200.0 * m)),
			"iron": int(round(120.0 * m)),
			"food": int(round(400.0 * m)),
		},
		"capital_lv": 1,
		"population": 1200,
		"buildings": {},
		"ruins": ruin_map,
		"lake_palace_lv": 0,
		"army": {"soldier": 12, "defender": 6, "horse_archer": 0, "knight": 0, "catapult": 0, "galley": 0, "transport": 0},
		"army_stance": "garrison",
		"army_pos_x": -5.8,
		"army_pos_z": 4.2,
		"army_target_x": -5.8,
		"army_target_z": 4.2,
		"army_loc_label": "Dawnfall Capital",
		"fleet_pos_x": -22.5,
		"fleet_pos_z": -7.0,
		"fleet_target_x": -22.5,
		"fleet_target_z": -7.0,
		"rivals": _build_initial_rivals(kcount),
		"scouts_done": [],
		"scouts_active": [],
		"techs_done": [],
		"tech_active": null,
		"charters": [],
		"victory_claimed": false,
		"turn_log": [
			{"label": "Year 1 · Season 1 (Spring)", "note": "Founded Dawnfall Capital (%d Kingdoms active). Expand, build fleets, forge alliances, or conquer!" % kcount}
		],
	}
	is_paused = false
	save_active()
	AudioFX.play("horn")
	campaign_loaded.emit()
	season_changed.emit(0)
	state_changed.emit()

func load_slot(slot_key: String) -> bool:
	var rec: Dictionary = peek_slot(slot_key)
	if rec.is_empty(): return false
	active_slot = slot_key
	data = rec
	# Seamless migration from Milestone 1 saves!
	if not data.has("rivals"):
		data["rivals"] = _build_initial_rivals(int(data.get("kingdoms_count", 10)))
	if not data["army"].has("transport"): data["army"]["transport"] = 0
	if not data.has("army_pos_x"):
		data["army_pos_x"] = -5.8; data["army_pos_z"] = 4.2
		data["army_target_x"] = -5.8; data["army_target_z"] = 4.2
		data["army_loc_label"] = "Dawnfall Capital"
	if not data.has("fleet_pos_x"):
		data["fleet_pos_x"] = -22.5; data["fleet_pos_z"] = -7.0
		data["fleet_target_x"] = -22.5; data["fleet_target_z"] = -7.0
	if not data.has("victory_claimed"): data["victory_claimed"] = false
	is_paused = false
	AudioFX.play("click")
	campaign_loaded.emit()
	season_changed.emit(int(data.get("season_index", 0)) % 4)
	state_changed.emit()
	return true

func delete_slot(slot_key: String) -> void:
	var path: String = "user://saves/%s.json" % slot_key
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func save_active() -> void:
	if not is_in_campaign(): return
	var f: FileAccess = FileAccess.open("user://saves/%s.json" % active_slot, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()

func return_to_hub() -> void:
	save_active()
	is_paused = false
	active_slot = ""
	data = {}
	campaign_closed.emit()

func get_season() -> Dictionary:
	return SEASONS[int(data.get("season_index", 0)) % 4]

func has_tech(tech_id: String) -> bool:
	if tech_id == "": return true
	var done: Array = data.get("techs_done", [])
	return tech_id in done

func get_building_cost(bld: Dictionary, next_lv: int) -> Dictionary:
	var mult: float = 1.0 + float(next_lv - 1) * 0.55
	var out: Dictionary = {}
	for k in bld["cost"].keys():
		out[k] = int(round(float(bld["cost"][k]) * mult))
	return out

func can_afford(cost: Dictionary) -> bool:
	var res: Dictionary = data.get("res", {})
	for k in cost.keys():
		if int(res.get(k, 0)) < int(cost[k]): return false
	return true

func spend(cost: Dictionary) -> void:
	for k in cost.keys():
		data["res"][k] = maxi(0, int(data["res"].get(k, 0)) - int(cost[k]))

func get_market_prices() -> Dictionary:
	var seas: Dictionary = get_season()
	var mmod: Dictionary = seas["market"]
	var disc: float = 0.85 if has_tech("trade_guilds") else 1.0
	var base_p: Dictionary = {"timber": 1.4, "stone": 2.0, "iron": 2.8, "food": 1.2}
	var out: Dictionary = {}
	for k in base_p.keys():
		var bp: float = float(base_p[k]) * float(mmod[k])
		out[k] = {"buy": int(round(50.0 * bp * disc)), "sell": int(round(50.0 * bp * 0.65))}
	return out

func compute_economy() -> Dictionary:
	var seas: Dictionary = get_season()
	var cap_lv: int = int(data.get("capital_lv", 1))
	var inc: Dictionary = {"gold": 40 + cap_lv * 10, "timber": 35, "stone": 20, "iron": 15, "food": 52}
	var defense: int = 30 + cap_lv * 15
	var blds: Dictionary = data.get("buildings", {})

	for b in BUILDINGS:
		var lv: int = int(blds.get(b["id"], 0))
		if lv <= 0: continue
		if b.has("yield"):
			for k in b["yield"].keys():
				var v: int = int(b["yield"][k]) * lv
				if b["id"] == "windmill" and has_tech("windmill_eng"):
					v = int(round(float(v) * 1.25))
				inc[k] = int(inc[k]) + v
		if b.has("defense"):
			defense += int(b["defense"]) * lv

	var rebuilt_count: int = 0
	var ruins_state: Dictionary = data.get("ruins", {})
	for r in RUINS:
		var st: Dictionary = ruins_state.get(r["id"], {})
		if str(st.get("status", "ruin")) == "rebuilt":
			rebuilt_count += 1
			defense += 15 + int(st.get("garrison", 0)) * 2
			for k in r["yield"].keys():
				inc[k] = int(inc[k]) + int(r["yield"][k])

	# Conquered Rivals & Active Trade Pacts / Alliances
	var conquered_count: int = 0
	var allied_count: int = 0
	var war_count: int = 0
	for rv in data.get("rivals", []):
		var rstat: String = str(rv.get("status", "neutral"))
		if rstat == "conquered":
			conquered_count += 1
			inc["gold"] = int(inc["gold"]) + 38
			inc["iron"] = int(inc["iron"]) + 10
		elif rstat == "allied":
			allied_count += 1
			inc["gold"] = int(inc["gold"]) + 18
		elif rstat == "war":
			war_count += 1
		if bool(rv.get("trade_pact", false)) and rstat != "war" and rstat != "conquered":
			inc["gold"] = int(inc["gold"]) + (20 if has_tech("trade_guilds") else 14)

	var lp_lv: int = int(data.get("lake_palace_lv", 0))
	if lp_lv > 0:
		inc["gold"] = int(inc["gold"]) + 45 * lp_lv
		inc["food"] = int(inc["food"]) + 20 * lp_lv
		defense += 35 * lp_lv

	if has_tech("crop_rotation"): inc["food"] = int(round(float(inc["food"]) * 1.15))
	if has_tech("deep_mining"): inc["stone"] = int(round(float(inc["stone"]) * 1.20))
	if has_tech("steel_smelting"): inc["iron"] = int(round(float(inc["iron"]) * 1.25))
	if has_tech("coinage"): inc["gold"] = int(round(float(inc["gold"]) * 1.20))

	for ch in data.get("charters", []):
		inc["gold"] = int(inc["gold"]) + int(ch["gold"])

	var fmod: float = float(seas["food_mod"])
	var gran_lv: int = int(blds.get("granary", 0))
	if int(seas["id"]) == 3 and gran_lv > 0:
		fmod = minf(1.0, fmod + 0.15 * float(gran_lv))
	inc["food"] = int(round(float(inc["food"]) * fmod))
	inc["timber"] = int(inc["timber"]) - int(seas["timber_upkeep"])

	# Land Army, Siege & Naval Fleet Power
	var total_units: int = 0
	var land_power: int = 0
	var siege_power: int = 0
	var naval_power: int = 0
	var food_upkeep: int = 0
	var def_mult: float = 1.20 if has_tech("shield_wall") else 1.0
	var nav_mult: float = 1.25 if has_tech("navigation") else 1.0
	var army: Dictionary = data.get("army", {})
	for u in UNITS:
		var qty: int = int(army.get(u["id"], 0))
		total_units += qty
		food_upkeep += qty * int(u["upkeep"])
		var u_pwr: int = int(round(float(qty) * (float(u["atk"]) + float(u["def"]) * def_mult)))
		if bool(u["naval"]):
			naval_power += int(round(float(u_pwr) * nav_mult))
		else:
			land_power += u_pwr
			siege_power += qty * int(u["siege"])
	inc["food"] = int(inc["food"]) - food_upkeep

	return {
		"inc": inc,
		"defense": defense,
		"total_units": total_units,
		"total_power": land_power + naval_power,
		"land_power": land_power,
		"siege_power": siege_power,
		"naval_power": naval_power,
		"food_upkeep": food_upkeep,
		"rebuilt_count": rebuilt_count,
		"conquered_count": conquered_count,
		"allied_count": allied_count,
		"war_count": war_count,
	}

# ==============================================================================
# BUILDING, ECONOMY, SCOUTING & TECH ACTIONS
# ==============================================================================
func upgrade_capital() -> void:
	var lv: int = int(data.get("capital_lv", 1))
	if lv >= 3:
		toast_requested.emit("Dawnfall Capital Keep is already Max Lv 3")
		return
	var cost: Dictionary = {"gold": 140 * lv, "stone": 120 * lv, "timber": 100 * lv}
	if not can_afford(cost):
		toast_requested.emit("Need %d Gold, %d Stone, %d Timber" % [cost["gold"], cost["stone"], cost["timber"]])
		return
	spend(cost)
	data["capital_lv"] = lv + 1
	data["population"] = int(data["population"]) + 350
	save_active()
	AudioFX.play("build")
	state_changed.emit()
	_check_victory()
	toast_requested.emit("Upgraded Dawnfall Keep to Level %d!" % (lv + 1))

func build_structure(bld_id: String) -> void:
	for b in BUILDINGS:
		if b["id"] == bld_id:
			var cur_lv: int = int(data["buildings"].get(bld_id, 0))
			if cur_lv >= int(b["max_lv"]):
				toast_requested.emit("%s is already Max Lv %d" % [b["name"], b["max_lv"]])
				return
			var req_t: String = str(b.get("req_tech", ""))
			if req_t != "" and not has_tech(req_t):
				toast_requested.emit("Requires Tech: %s" % req_t.replace("_", " ").capitalize())
				return
			var cost: Dictionary = get_building_cost(b, cur_lv + 1)
			if not can_afford(cost):
				toast_requested.emit("Not enough resources for %s" % b["name"])
				return
			spend(cost)
			data["buildings"][bld_id] = cur_lv + 1
			save_active()
			AudioFX.play("build")
			state_changed.emit()
			toast_requested.emit("Built %s Lv %d!" % [b["name"], cur_lv + 1])
			return

func rebuild_ruin(ruin_id: String) -> void:
	for r in RUINS:
		if r["id"] == ruin_id:
			var st: Dictionary = data["ruins"].get(ruin_id, {"status": "ruin", "garrison": 0, "pop": 0})
			if str(st.get("status", "ruin")) == "rebuilt":
				toast_requested.emit("%s is already rebuilt!" % r["town_name"])
				return
			var cost: Dictionary = r["cost"]
			if not can_afford(cost):
				toast_requested.emit("Need Timber %d, Stone %d, Gold %d" % [cost["timber"], cost["stone"], cost["gold"]])
				return
			spend(cost)
			st["status"] = "rebuilt"
			st["pop"] = int(r["pop"])
			st["garrison"] = 5
			data["ruins"][ruin_id] = st
			data["population"] = int(data["population"]) + int(r["pop"])
			save_active()
			AudioFX.play("build")
			state_changed.emit()
			_check_victory()
			toast_requested.emit("Rebuilt %s!" % r["town_name"])
			return

func garrison_town(ruin_id: String) -> void:
	var st: Dictionary = data["ruins"].get(ruin_id, {})
	if str(st.get("status", "ruin")) != "rebuilt":
		toast_requested.emit("Rebuild the ruins first!")
		return
	if int(data["army"].get("soldier", 0)) < 2:
		toast_requested.emit("Need at least 2 Foot Soldiers")
		return
	data["army"]["soldier"] = int(data["army"]["soldier"]) - 2
	st["garrison"] = int(st.get("garrison", 0)) + 2
	data["ruins"][ruin_id] = st
	save_active()
	AudioFX.play("click")
	state_changed.emit()
	toast_requested.emit("Stationed +2 Soldiers in town garrison!")

func build_lake_palace() -> void:
	var lv: int = int(data.get("lake_palace_lv", 0))
	if lv >= 2:
		toast_requested.emit("Central Lake Palace is already Max Lv 2!")
		return
	var cost: Dictionary = {"gold": 180 * (lv + 1), "stone": 140 * (lv + 1), "timber": 140 * (lv + 1)}
	if not can_afford(cost):
		toast_requested.emit("Need Gold %d, Stone %d, Timber %d" % [cost["gold"], cost["stone"], cost["timber"]])
		return
	spend(cost)
	data["lake_palace_lv"] = lv + 1
	save_active()
	AudioFX.play("fanfare")
	state_changed.emit()
	_check_victory()
	toast_requested.emit("Constructed Central Lake Palace Lv %d!" % (lv + 1))

func trade_market(res_key: String, is_buy: bool) -> void:
	var prices: Dictionary = get_market_prices()
	if not prices.has(res_key): return
	var p: Dictionary = prices[res_key]
	if is_buy:
		if int(data["res"]["gold"]) < int(p["buy"]):
			toast_requested.emit("Need %d Gold" % p["buy"])
			return
		data["res"]["gold"] = int(data["res"]["gold"]) - int(p["buy"])
		data["res"][res_key] = int(data["res"][res_key]) + 50
		toast_requested.emit("Bought +50 %s" % res_key.capitalize())
	else:
		if int(data["res"][res_key]) < 50:
			toast_requested.emit("Need 50 %s to sell" % res_key.capitalize())
			return
		data["res"][res_key] = int(data["res"][res_key]) - 50
		data["res"]["gold"] = int(data["res"]["gold"]) + int(p["sell"])
		toast_requested.emit("Sold 50 %s for +%d Gold" % [res_key.capitalize(), p["sell"]])
	AudioFX.play("coin")
	save_active()
	state_changed.emit()

func buy_crate(crate_id: String) -> void:
	var disc: float = 0.85 if has_tech("trade_guilds") else 1.0
	for cr in SUPPLY_CRATES:
		if cr["id"] == crate_id:
			var price: int = int(round(float(cr["cost"]) * disc))
			if int(data["res"]["gold"]) < price:
				toast_requested.emit("Need %d Gold" % price)
				return
			data["res"]["gold"] = int(data["res"]["gold"]) - price
			if cr.has("grant"):
				for k in cr["grant"].keys():
					data["res"][k] = int(data["res"].get(k, 0)) + int(cr["grant"][k])
			if cr.has("charter_turns"):
				data["charters"].append({"name": cr["name"], "turns_left": int(cr["charter_turns"]), "gold": int(cr["charter_gold"])})
			AudioFX.play("coin")
			save_active()
			state_changed.emit()
			toast_requested.emit("Purchased %s!" % cr["name"])
			return

func recruit_unit(unit_id: String, count: int) -> void:
	for u in UNITS:
		if u["id"] == unit_id:
			var rb: String = str(u["req_bld"])
			if rb != "" and int(data["buildings"].get(rb, 0)) <= 0:
				toast_requested.emit("Build %s first" % rb.replace("_", " ").capitalize())
				return
			var rt: String = str(u["req_tech"])
			if rt != "" and not has_tech(rt):
				toast_requested.emit("Research %s first" % rt.replace("_", " ").capitalize())
				return
			var cost: Dictionary = {}
			for k in u["cost"].keys():
				cost[k] = int(u["cost"][k]) * count
			if not can_afford(cost):
				toast_requested.emit("Not enough resources for +%d %s" % [count, u["name"]])
				return
			spend(cost)
			data["army"][unit_id] = int(data["army"].get(unit_id, 0)) + count
			AudioFX.play("splash" if bool(u["naval"]) else "sword")
			save_active()
			state_changed.emit()
			toast_requested.emit("Recruited +%d %s!" % [count, u["name"]])
			return

# ==============================================================================
# STAGE 6 & 7: TACTICAL ARMY MARCHING, LAND SIEGES & NAVAL ISLAND INVASIONS
# ==============================================================================
func march_army_to(pos: Vector2, label: String) -> void:
	data["army_stance"] = "garrison" if label == "Dawnfall Capital" else "field"
	data["army_target_x"] = pos.x
	data["army_target_z"] = pos.y
	data["army_loc_label"] = label
	AudioFX.play("horn")
	save_active()
	state_changed.emit()
	toast_requested.emit("Marching Field Army to %s!" % label)

func set_army_stance(stance: String) -> void:
	if stance == "field":
		march_army_to(Vector2(17.5, 0.5), "Eastern Chokepoint")
	else:
		march_army_to(Vector2(-5.8, 4.2), "Dawnfall Capital")

func get_rival(rival_id: String) -> Dictionary:
	for rv in data.get("rivals", []):
		if str(rv["id"]) == rival_id:
			return rv
	return {}

func _apply_land_casualties(loss_ratio: float) -> Dictionary:
	var lost: Dictionary = {}
	var army: Dictionary = data["army"]
	for ut in ["soldier", "defender", "horse_archer", "knight", "catapult"]:
		var qty: int = int(army.get(ut, 0))
		if qty <= 0: continue
		var l: int = mini(qty, int(round(float(qty) * loss_ratio)))
		if l > 0:
			army[ut] = qty - l
			lost[ut] = l
	return lost

func _apply_naval_casualties(loss_ratio: float) -> int:
	var g: int = int(data["army"].get("galley", 0))
	var l: int = mini(g, int(round(float(g) * loss_ratio)))
	data["army"]["galley"] = g - l
	return l

func attack_rival(rival_id: String) -> void:
	var rv: Dictionary = get_rival(rival_id)
	if rv.is_empty():
		return
	if str(rv["status"]) == "conquered":
		toast_requested.emit("%s is already under Dawnfall rule!" % rv["name"])
		return

	var econ: Dictionary = compute_economy()
	var is_naval: bool = bool(rv["naval"])
	var rpos := Vector2(float(rv["px"]), float(rv["pz"]))

	if int(econ["land_power"]) < 40:
		toast_requested.emit("Recruit a stronger land army before assaulting!")
		return

	if is_naval:
		var transports: int = int(data["army"].get("transport", 0))
		var galleys: int = int(data["army"].get("galley", 0))
		if transports < 1:
			toast_requested.emit("Build a Coastal Harbor & at least 1 Transport Ship to invade islands!")
			return
		if galleys < 1:
			toast_requested.emit("Build at least 1 War Galley to escort your Naval Invasion!")
			return
		# Sail 3D Naval Fleet to target island!
		data["fleet_target_x"] = rpos.x + (5.5 if rpos.x < 0.0 else -5.5)
		data["fleet_target_z"] = rpos.y + 3.5
		AudioFX.play("splash")
	else:
		# March 3D Land Army across Eastern Chokepoint!
		data["army_stance"] = "field"
		data["army_target_x"] = rpos.x - 3.2
		data["army_target_z"] = rpos.y + 1.5
		data["army_loc_label"] = "Besieging " + str(rv["name"])

	rv["status"] = "war"
	rv["rel"] = -80
	rv["trade_pact"] = false

	# Phase 1 (Naval Sea Lane Battle if Overseas Island)
	var naval_note: String = ""
	var ships_lost: int = 0
	if is_naval:
		var p_nav: int = int(econ["naval_power"])
		var e_nav: int = int(rv["fleet"])
		if p_nav < e_nav:
			ships_lost = _apply_naval_casualties(0.35)
			rv["fleet"] = maxi(15, e_nav - int(round(float(p_nav) * 0.55)))
			AudioFX.play("siege")
			battle_fx_requested.emit(rpos, true, false)
			save_active()
			state_changed.emit()
			battle_report_requested.emit({
				"title": "NAVAL BLOCKADE — REPULSED",
				"won": false,
				"summary": "Enemy fleet at %s (%d Naval Power) repulsed your escort (%d Power) before troops could land.\nEnemy fleet weakened to %d. Lost %d War Galley(s)." % [rv["name"], e_nav, p_nav, rv["fleet"], ships_lost]
			})
			return
		else:
			ships_lost = _apply_naval_casualties(0.15)
			rv["fleet"] = 0
			naval_note = "Naval Escort smashed enemy fleet (lost %d Galley). Beachhead established!\n" % ships_lost

	# Phase 2: Land Assault & Siege Mechanics (Catapults shred Fort Defense!)
	var p_land: int = int(econ["land_power"])
	var p_siege: int = int(econ["siege_power"])
	var eff_fort: int = maxi(0, int(rv["fort"]) - p_siege)
	var enemy_total: int = int(rv["army"]) + eff_fort
	var won: bool = p_land >= enemy_total

	AudioFX.play("siege" if p_siege > 20 else "sword")
	battle_fx_requested.emit(rpos, is_naval, won)

	if won:
		var loss_r: float = clampf(float(enemy_total) / maxf(1.0, float(p_land) * 2.4), 0.08, 0.42)
		var lost: Dictionary = _apply_land_casualties(loss_r)
		rv["status"] = "conquered"
		rv["army"] = 0
		rv["fort"] = 35
		rv["garrison"] = 8
		data["population"] = int(data["population"]) + 650

		var loot_parts: Array = []
		var loot_d: Dictionary = rv["loot"]
		for lk in loot_d.keys():
			if data["res"].has(lk):
				data["res"][lk] = int(data["res"][lk]) + int(loot_d[lk])
				loot_parts.append("+%d %s" % [int(loot_d[lk]), str(lk).capitalize()])

		var msg: String = "%sYour Assault (%d Power, %d Siege) breached %s (%d Army + %d Fort -> %d after siege)!\nCitadel captured! Plunder: %s.\nCasualties: %s" % [
			naval_note, p_land, p_siege, rv["name"], int(rv["army"]) + enemy_total - eff_fort, int(rv["fort"]), eff_fort,
			", ".join(loot_parts), str(lost) if not lost.is_empty() else "Minimal"
		]
		data["turn_log"].insert(0, {"label": "CONQUEST: %s" % rv["name"], "note": "Captured citadel and plundered %s." % ", ".join(loot_parts)})
		AudioFX.play("fanfare")
		save_active()
		state_changed.emit()
		battle_report_requested.emit({"title": "VICTORY — %s CONQUERED!" % str(rv["name"]).to_upper(), "won": true, "summary": msg})
		_check_victory()
	else:
		var lost: Dictionary = _apply_land_casualties(0.32)
		var dmg: int = int(round(float(p_land) * 0.55))
		rv["army"] = maxi(25, int(rv["army"]) - dmg)
		rv["fort"] = maxi(15, int(rv["fort"]) - int(round(float(p_siege) * 0.6)))
		var msg: String = "%s%s held the walls (%d total defense vs your %d Power).\nYour siege still weakened them to %d Army / %d Fort.\nTip: Bring Siege Catapults or Knights! Casualties: %s" % [
			naval_note, rv["name"], enemy_total, p_land, rv["army"], rv["fort"], str(lost)
		]
		save_active()
		state_changed.emit()
		battle_report_requested.emit({"title": "SIEGE REPULSED AT %s" % str(rv["name"]).to_upper(), "won": false, "summary": msg})

# ==============================================================================
# STAGE 9: DIPLOMACY SYSTEM
# ==============================================================================
func diplomacy_action(rival_id: String, action: String) -> void:
	var rv: Dictionary = get_rival(rival_id)
	if rv.is_empty() or str(rv["status"]) == "conquered":
		return
	var rname: String = str(rv["name"])
	match action:
		"trade":
			if str(rv["status"]) == "war":
				toast_requested.emit("Cannot trade while at War with %s" % rname)
				return
			if bool(rv["trade_pact"]):
				toast_requested.emit("Trade Pact already active with %s" % rname)
				return
			if int(data["res"]["gold"]) < 60:
				toast_requested.emit("Need 60 Gold to establish Trade Pact")
				return
			data["res"]["gold"] = int(data["res"]["gold"]) - 60
			rv["trade_pact"] = true
			rv["rel"] = mini(100, int(rv["rel"]) + 20)
			AudioFX.play("coin")
			toast_requested.emit("Signed Trade Pact with %s (+Gold/turn)!" % rname)
		"alliance":
			if str(rv["status"]) == "war":
				toast_requested.emit("Make Peace before proposing Alliance")
				return
			if int(data["res"]["gold"]) < 120:
				toast_requested.emit("Need 120 Gold gift for Royal Alliance")
				return
			data["res"]["gold"] = int(data["res"]["gold"]) - 120
			rv["rel"] = mini(100, int(rv["rel"]) + 35)
			if int(rv["rel"]) >= 25:
				rv["status"] = "allied"
				AudioFX.play("fanfare")
				toast_requested.emit("Royal Alliance forged with %s!" % rname)
				_check_victory()
			else:
				AudioFX.play("click")
				toast_requested.emit("%s accepted your gift (Relations %d — needs 25+ for Alliance)" % [rname, rv["rel"]])
		"peace":
			if str(rv["status"]) != "war":
				return
			if int(data["res"]["gold"]) < 90:
				toast_requested.emit("Need 90 Gold war reparations for Peace Treaty")
				return
			data["res"]["gold"] = int(data["res"]["gold"]) - 90
			rv["status"] = "peace"
			rv["rel"] = 0
			AudioFX.play("click")
			toast_requested.emit("Peace Treaty signed with %s!" % rname)
		"tribute":
			var econ: Dictionary = compute_economy()
			if int(econ["total_power"]) > int(rv["army"]) * 1.4:
				data["res"]["gold"] = int(data["res"]["gold"]) + 95
				rv["rel"] = maxi(-100, int(rv["rel"]) - 25)
				AudioFX.play("coin")
				toast_requested.emit("%s feared your army and paid +95 Gold tribute!" % rname)
			else:
				rv["rel"] = maxi(-100, int(rv["rel"]) - 20)
				AudioFX.play("alert")
				toast_requested.emit("%s mocked your demand! Build a stronger army." % rname)
		"war":
			rv["status"] = "war"
			rv["trade_pact"] = false
			rv["rel"] = -80
			AudioFX.play("horn")
			toast_requested.emit("Declared War on %s!" % rname)
	save_active()
	state_changed.emit()

# ==============================================================================
# SCOUTS, TECH & MANUAL END TURN WITH AI KINGDOM SIMULATION
# ==============================================================================
func dispatch_scout(reg_id: String) -> void:
	if reg_id in data["scouts_done"]:
		toast_requested.emit("Already scouted")
		return
	for m in data["scouts_active"]:
		if m["id"] == reg_id:
			toast_requested.emit("Scout already en route")
			return
	var max_s: int = 3 if has_tech("pathfinding") else 2
	if data["scouts_active"].size() >= max_s:
		toast_requested.emit("All %d Scout Parties busy" % max_s)
		return
	for r in SCOUT_REGIONS:
		if r["id"] == reg_id:
			var rt: String = str(r.get("req_tech", ""))
			if rt != "" and not has_tech(rt):
				toast_requested.emit("Requires Tech: %s" % rt.replace("_", " ").capitalize())
				return
			if int(data["res"]["gold"]) < int(r["cost"]):
				toast_requested.emit("Need %d Gold" % r["cost"])
				return
			data["res"]["gold"] = int(data["res"]["gold"]) - int(r["cost"])
			data["scouts_active"].append({"id": reg_id, "turns_left": int(r["turns"]), "total": int(r["turns"])})
			AudioFX.play("horn")
			save_active()
			state_changed.emit()
			toast_requested.emit("Dispatched scout to %s (%dt)" % [r["name"], r["turns"]])
			return

func start_tech(tech_id: String) -> void:
	if tech_id in data["techs_done"]:
		toast_requested.emit("Already researched")
		return
	if data["tech_active"] != null:
		toast_requested.emit("Finish current research first")
		return
	for t in TECHS:
		if t["id"] == tech_id:
			var req: String = str(t["req"])
			if req != "" and not has_tech(req):
				toast_requested.emit("Requires %s first" % req.replace("_", " ").capitalize())
				return
			if int(data["res"]["gold"]) < int(t["cost"]):
				toast_requested.emit("Need %d Gold" % t["cost"])
				return
			data["res"]["gold"] = int(data["res"]["gold"]) - int(t["cost"])
			data["tech_active"] = {"id": tech_id, "turns_left": int(t["turns"]), "total": int(t["turns"])}
			AudioFX.play("click")
			save_active()
			state_changed.emit()
			toast_requested.emit("Studying %s (%dt)" % [t["name"], t["turns"]])
			return

func _process_ai_kingdoms(notes: Array) -> void:
	var diff_info: Dictionary = DIFFICULTIES.get(str(data.get("difficulty", "medium")), DIFFICULTIES["medium"])
	var rate: float = float(diff_info["ai_rate"])
	var econ: Dictionary = compute_economy()
	var turn_n: int = int(data.get("turn", 1))

	for rv in data.get("rivals", []):
		var st: String = str(rv["status"])
		if st == "conquered":
			continue
		# AI steady growth
		rv["army"] = mini(420, int(rv["army"]) + int(round(8.0 * rate)))
		if bool(rv["naval"]) and int(rv["fleet"]) > 0:
			rv["fleet"] = mini(220, int(rv["fleet"]) + int(round(4.0 * rate)))

		# Hostile AI may declare war on Medium/Hard after Turn 6 if relations are bad
		if st == "neutral" and int(rv["rel"]) <= -20 and turn_n >= 6 and (turn_n % 4 == 0) and rate >= 1.0:
			rv["status"] = "war"
			notes.append("WAR ALERT: %s declared war!" % rv["name"])
			AudioFX.play("alert")
		elif st == "war" and (turn_n % 3 == 0):
			# AI launches a raid against your Eastern Chokepoint / Realm Defense!
			var raid_pwr: int = int(round(float(rv["army"]) * 0.42))
			var your_def: int = int(econ["defense"]) + int(round(float(econ["land_power"]) * 0.5))
			if your_def >= raid_pwr:
				rv["army"] = maxi(40, int(rv["army"]) - 25)
				notes.append("Defense held! Repelled %s raid (%d vs %d Def)." % [rv["name"], raid_pwr, your_def])
			else:
				var stolen: int = mini(int(data["res"]["gold"]), 65)
				data["res"]["gold"] = int(data["res"]["gold"]) - stolen
				notes.append("RAID: %s raided borders (-%d Gold). Fortify Walls/Watchtowers!" % [rv["name"], stolen])
				AudioFX.play("alert")

func _check_victory() -> void:
	if bool(data.get("victory_claimed", false)):
		return
	var rivals: Array = data.get("rivals", [])
	var map_rivals_total: int = 0
	var map_rivals_conq: int = 0
	var all_allied_or_conq: bool = not rivals.is_empty()

	for rv in rivals:
		var st: String = str(rv["status"])
		if bool(rv["on_map"]):
			map_rivals_total += 1
			if st == "conquered":
				map_rivals_conq += 1
		if st != "allied" and st != "conquered":
			all_allied_or_conq = false

	var econ: Dictionary = compute_economy()
	if map_rivals_total > 0 and map_rivals_conq >= map_rivals_total:
		data["victory_claimed"] = true
		save_active()
		AudioFX.play("fanfare")
		victory_reached.emit("DOMINATION VICTORY", "You conquered every rival stronghold across the continents and seas by Year %d · Season %d!" % [data["year"], data["turn"]])
	elif int(data.get("capital_lv", 1)) >= 3 and int(data.get("lake_palace_lv", 0)) >= 2 and int(econ["rebuilt_count"]) >= 4 and data["techs_done"].size() >= 6:
		data["victory_claimed"] = true
		save_active()
		AudioFX.play("fanfare")
		victory_reached.emit("GRAND REALM VICTORY", "Dawnfall stands supreme: Lv 3 Keep, Grand Lake Palace Lv 2, all 4 Towns rebuilt & 6+ Technologies mastered!")
	elif all_allied_or_conq:
		data["victory_claimed"] = true
		save_active()
		AudioFX.play("fanfare")
		victory_reached.emit("COALITION VICTORY", "Every sovereign kingdom across the realm stands united under Dawnfall's banner by Year %d!" % data["year"])

func end_turn() -> void:
	if not is_in_campaign() or is_paused:
		return
	var prev_seas: Dictionary = get_season()
	data["turn"] = int(data["turn"]) + 1
	data["season_index"] = (int(data["season_index"]) + 1) % 4
	if int(data["season_index"]) == 0:
		data["year"] = int(data["year"]) + 1
	var cur_seas: Dictionary = get_season()

	var econ: Dictionary = compute_economy()
	var inc: Dictionary = econ["inc"]
	for k in inc.keys():
		data["res"][k] = maxi(0, int(data["res"].get(k, 0)) + int(inc[k]))
	data["population"] = int(data["population"]) + maxi(12, int(round(maxf(0.0, float(inc["food"])) * 0.45)))

	var next_ch: Array = []
	for ch in data.get("charters", []):
		var rem: int = int(ch["turns_left"]) - 1
		if rem > 0:
			next_ch.append({"name": ch["name"], "turns_left": rem, "gold": int(ch["gold"])})
	data["charters"] = next_ch

	var notes: Array = ["%s -> %s | Gold %+d, Timber %+d, Stone %+d, Iron %+d, Food %+d" % [
		prev_seas["name"], cur_seas["name"], inc["gold"], inc["timber"], inc["stone"], inc["iron"], inc["food"]
	]]

	if data["tech_active"] != null:
		data["tech_active"]["turns_left"] = int(data["tech_active"]["turns_left"]) - 1
		if int(data["tech_active"]["turns_left"]) <= 0:
			var done_id: String = str(data["tech_active"]["id"])
			data["techs_done"].append(done_id)
			data["tech_active"] = null
			notes.append("Tech Completed: %s" % done_id.replace("_", " ").capitalize())
			AudioFX.play("fanfare")

	var next_scouts: Array = []
	for m in data.get("scouts_active", []):
		m["turns_left"] = int(m["turns_left"]) - 1
		if int(m["turns_left"]) <= 0:
			data["scouts_done"].append(m["id"])
			for r in SCOUT_REGIONS:
				if r["id"] == m["id"]:
					for rk in r["reward"].keys():
						data["res"][rk] = int(data["res"].get(rk, 0)) + int(r["reward"][rk])
					notes.append("Scouted %s!" % r["name"])
		else:
			next_scouts.append(m)
	data["scouts_active"] = next_scouts

	# Stage 8: Run AI Rival Kingdoms
	_process_ai_kingdoms(notes)

	var log_entry: Dictionary = {
		"label": "Year %d · Season %d (%s)" % [data["year"], data["turn"], cur_seas["name"]],
		"note": " · ".join(notes)
	}
	data["turn_log"].insert(0, log_entry)
	if data["turn_log"].size() > 25:
		data["turn_log"].resize(25)

	AudioFX.play("horn")
	save_active()
	if NetSync.is_connected_lan:
		NetSync.broadcast_turn_state()
	season_changed.emit(int(data["season_index"]))
	state_changed.emit()
	_check_victory()
	toast_requested.emit(log_entry["label"])
