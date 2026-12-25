extends RefCounted
## What the player wears and how their hair is cut: what the shops offer, what
## was chosen, and keeping it on this device between visits.

const PATH := "user://look.cfg"

## [hair_style of character.gd, name]
const CUTS := [[0, "קצר"], [1, "שביל באמצע"], [12, "פטרייה"], [11, "קוצים בג’ל"], [7, "קצוץ"], [3, "ארוך מאחור"],
	[2, "תלתלים"], [6, "אפרו"], [9, "צמות"], [8, "קארה"], [4, "ארוך"], [5, "קוקו"]]
const HAIR_COLORS := [Color(0.05, 0.04, 0.04), Color(0.17, 0.10, 0.06), Color(0.30, 0.18, 0.09), Color(0.47, 0.32, 0.16),
	Color(0.72, 0.54, 0.26), Color(0.88, 0.80, 0.55), Color(0.52, 0.20, 0.07), Color(0.36, 0.05, 0.07)]
const TOPS := [[0, "טי־שירט"], [7, "פולו"], [3, "פסים"], [1, "מכופתרת"], [4, "פלנל"], [2, "סווטשירט"],
	[5, "ג’קט ג’ינס"], [6, "מעיל רוח"]]
const BOTTOMS := [[0, "ג’ינס"], [4, "ג’ינס רחב"], [5, "טרנינג"], [1, "דגמ”ח"], [2, "קצרים"]]
const SHOES := [[0, "ספורט"], [1, "גבוהות"], [2, "מגפיים"], [3, "סנדלים"]]
const SHIRT_COLORS := [Color(0.86, 0.85, 0.80), Color(0.12, 0.12, 0.13), Color(0.52, 0.52, 0.54), Color(0.15, 0.25, 0.55),
	Color(0.45, 0.62, 0.85), Color(0.10, 0.56, 0.56), Color(0.18, 0.45, 0.28), Color(0.95, 0.78, 0.25),
	Color(0.92, 0.46, 0.10), Color(0.75, 0.16, 0.14), Color(0.45, 0.08, 0.14), Color(0.56, 0.36, 0.70)]
const PANTS_COLORS := [Color(0.21, 0.31, 0.50), Color(0.13, 0.22, 0.40), Color(0.52, 0.64, 0.80), Color(0.10, 0.10, 0.11),
	Color(0.52, 0.52, 0.54), Color(0.62, 0.53, 0.36), Color(0.26, 0.30, 0.19), Color(0.45, 0.08, 0.14)]
const SHOE_COLORS := [Color(0.86, 0.85, 0.81), Color(0.11, 0.10, 0.10), Color(0.38, 0.23, 0.13), Color(0.70, 0.12, 0.12),
	Color(0.14, 0.20, 0.42)]
const BAG_COLORS := [Color(0.48, 0.06, 0.07), Color(0.08, 0.14, 0.32), Color(0.06, 0.06, 0.07), Color(0.10, 0.40, 0.36),
	Color(0.62, 0.20, 0.45)]

## Whole outfits, December 1994: name, top, shirt, bottom, pants, shoes, shoe,
## bag (-1 for none). Colours are places in the lists above.
const SETS := [
	["הרגילה", 0, 0, 0, 0, 0, 0, 0],
	["גראנג’", 4, 10, 4, 2, 2, 1, -1],
	["טרנינג", 6, 5, 5, 3, 0, 0, -1],
	["ג’ינס על ג’ינס", 5, 4, 0, 1, 1, 0, -1],
	["היפ הופ", 2, 7, 4, 1, 1, 1, 2],
	["ערב שישי", 1, 0, 0, 3, 2, 1, -1],
	["תנועת נוער", 1, 4, 1, 5, 3, 2, -1],
	["ים", 3, 3, 2, 5, 3, 2, -1],
]

const FRESH := {"hair_style": 1, "hair": 1, "top": 0, "shirt": 0, "bottom": 0, "pants": 0, "shoes": 0, "shoe": 0, "bag": 0}
## The list each colour is a place in.
const COLORS := {"hair": HAIR_COLORS, "shirt": SHIRT_COLORS, "pants": PANTS_COLORS, "shoe": SHOE_COLORS, "bag": BAG_COLORS}
const KINDS := {"hair_style": CUTS, "top": TOPS, "bottom": BOTTOMS, "shoes": SHOES}

## The choice now worn, and a number that grows whenever it changes.
static var worn := FRESH.duplicate()
static var version := 0


static func wear(choice: Dictionary) -> void:
	worn = choice.duplicate()
	version += 1


## As character.gd wants it.
static func look() -> Dictionary:
	return {"hair_style": worn.hair_style, "hair": HAIR_COLORS[worn.hair], "top": worn.top, "shirt": SHIRT_COLORS[worn.shirt],
		"bottom": worn.bottom, "pants": PANTS_COLORS[worn.pants], "shoes": worn.shoes, "shoe": SHOE_COLORS[worn.shoe],
		"bag": BAG_COLORS[worn.bag] if worn.bag >= 0 else null}


static func outfit(index: int, on: Dictionary) -> Dictionary:
	var out := on.duplicate()
	var of: Array = SETS[index]
	for i in 7:
		out[["top", "shirt", "bottom", "pants", "shoes", "shoe", "bag"][i]] = of[i + 1]
	return out


## Which whole outfit this is, -1 for the player's own mix.
static func set_of(choice: Dictionary) -> int:
	for i in SETS.size():
		if outfit(i, choice) == choice:
			return i
	return -1


static func name_of(key: String, value: int) -> String:
	for entry in KINDS[key]:
		if entry[0] == value:
			return entry[1]
	return ""


## The next one along in the list `key` is chosen from.
static func step(key: String, value: int, by: int) -> int:
	if COLORS.has(key):
		var none := 1 if key == "bag" else 0  # a bag can also be left at home
		return posmod(value + none + by, COLORS[key].size() + none) - none
	var list: Array = KINDS[key]
	for i in list.size():
		if list[i][0] == value:
			return list[posmod(i + by, list.size())][0]
	return list[0][0]


static func save() -> void:
	var file := ConfigFile.new()
	for key in worn:
		file.set_value("look", key, worn[key])
	file.save(PATH)


## What was saved, leaving out anything the lists no longer hold.
static func load_saved() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) != OK:
		return
	var choice := FRESH.duplicate()
	for key in choice:
		var value = file.get_value("look", key, choice[key])
		if not value is int:
			continue
		var known: bool = name_of(key, value) != "" if KINDS.has(key) \
			else value >= (-1 if key == "bag" else 0) and value < COLORS[key].size()
		if known:
			choice[key] = value
	wear(choice)
