extends Node
## Walking up to someone and hearing a line, or a short back and forth between
## them and the player. The lines live in talk/lines.txt so they can be changed
## without touching code.

const LINES_PATH := "res://talk/lines.txt"
const REACH := 2.1
const LEAVE := 3.8
const SECONDS := 6.0
const SETTINGS := "user://settings.cfg"
## How each line is to be read, and the name a recording of it carries.
const SPEECH_PATH := "res://talk/speech.txt"
## The lines that have a recording and how long it lasts, written by
## tools/add_voices.py. The sound itself is fetched by web/voice.js when needed.
const RECORDED_PATH := "res://talk/recorded.txt"
## Words that take the smile off a face.
const SAD_WORDS := ["חבל", "עצוב", "נורא"]
## Between the turns of an exchange, and before the player's own turns.
const NEXT := " // "
const MINE := "אני: "
## North-east of the front fence is the street; the school is behind it.
const OUTSIDE_Z := 25.0
## What each kind of person talks about, in turn: at school, and in the street.
## A group is named with " m" or " f" for the voice it was written for, or
## without either when anyone can say it.
const INSIDE_TALK := {"student": ["school"], "teacher": ["teacher", "grown"], "guard": ["gate", "grown"],
	"neighbour": ["grown"],
	"barber": ["grown"], "kiosk": ["kiosk"], "pizza": ["pizza"], "video": ["video"], "window": ["window"]}
const STREET_TALK := {"student": ["street", "street", "school"]}

var students: Node3D
var text := ""
var speaker := -1
## Off by the player's own choice; remembered between visits.
var muted := false
## The last thing handed to the voice, as it was to be read.
var spoken := ""
## The name of the recording being played, empty when there is none.
var playing := ""

var _speech := {}  # line as shown -> [id, line with vowel points]
var _recorded := {}  # id -> seconds
var _parts: Array[String] = []  # the shown lines that make up `text`
var _clip_left := 0.0
var _poll := 0.0

var _groups := {}
var _decks := {}
var _left := 0.0
## How many times each kind has been spoken to, at school and outside.
var _counts := {}
## The turns of the exchange still to come, and how many have been said.
var _rest: Array = []
var _said := 0
var _mood := "smile"
var _greeted := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var settings := ConfigFile.new()
	if settings.load(SETTINGS) == OK:
		muted = settings.get_value("talk", "muted", false)
	var group := ""
	for raw in FileAccess.get_file_as_string(LINES_PATH).split("\n"):
		var line := raw.strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("[") and line.ends_with("]"):
			group = line.substr(1, line.length() - 2)
			_groups[group] = []
		elif not group.is_empty():
			_groups[group].append(line)
	for raw in FileAccess.get_file_as_string(SPEECH_PATH).split("\n"):
		var cells := _cells(raw.strip_edges())
		if cells.size() == 3 and not raw.begins_with("#"):
			_speech[cells[1]] = [cells[0], cells[2]]
	for raw in FileAccess.get_file_as_string(RECORDED_PATH).split("\n"):
		var cells := raw.strip_edges().split("|")
		if cells.size() == 2 and not raw.begins_with("#"):
			_recorded[cells[0]] = cells[1].to_float()


## A row of speech.txt cut in three at its bars, leaving the {a|b} choices whole.
static func _cells(row: String) -> PackedStringArray:
	var cells := PackedStringArray()
	var depth := 0
	var from := 0
	for i in row.length():
		match row[i]:
			"{":
				depth += 1
			"}":
				depth -= 1
			"|":
				if depth == 0 and cells.size() < 2:
					cells.append(row.substr(from, i - from))
					from = i + 1
	cells.append(row.substr(from))
	return cells


## {for a man|for a woman}, chosen by who is being spoken to.
static func worded(line: String, female: bool) -> String:
	var out := line
	while out.contains("{"):
		var from := out.find("{")
		var to := out.find("}", from)
		if to < 0:
			break
		var choice := out.substr(from + 1, to - from - 1).split("|")
		out = out.left(from) + choice[1 if female and choice.size() > 1 else 0] + out.substr(to + 1)
	return out


## Lines of a group come out in a shuffled order, each once before any repeats.
func _draw_line_from(group: String) -> String:
	if not _groups.has(group) or _groups[group].is_empty():
		return ""
	if not _decks.has(group) or _decks[group].is_empty():
		var deck: Array = _groups[group].duplicate()
		for i in range(deck.size() - 1, 0, -1):
			var j := _rng.randi() % (i + 1)
			var held = deck[i]
			deck[i] = deck[j]
			deck[j] = held
		_decks[group] = deck
	return _decks[group].pop_back()


## The groups among `names` that this voice has lines in.
func _cycle(names: Array, female: bool) -> Array:
	var out: Array = []
	for name: String in names:
		var voiced := name + (" f" if female else " m")
		if _groups.has(voiced):
			out.append(voiced)
		elif _groups.has(name):
			out.append(name)
	return out if not out.is_empty() else ["grown f" if female else "grown m"]


## Start or carry on a conversation with person `index`.
func say(index: int, listener: Vector3) -> void:
	var first := speaker != index
	speaker = index
	students.address(index, listener)
	# Pressing again in the middle of an exchange moves it on.
	if not first and not _rest.is_empty():
		_next_turn()
		return
	var kind: String = students.kind_of(index)
	var outside: bool = (students.position_of(index) as Vector3).z > OUTSIDE_Z
	var talk: Dictionary = STREET_TALK if outside and STREET_TALK.has(kind) else INSIDE_TALK
	var cycle := _cycle(talk.get(kind, INSIDE_TALK["student"]), students.female_of(index))
	var key := "%s %s" % [kind, outside]
	var count: int = _counts.get(key, 0)
	_counts[key] = count + 1
	_rest = Array(_draw_line_from(cycle[count % cycle.size()]).split(NEXT))
	_said = 0
	var hello := ""
	if first and kind == "student" and not _greeted.has(index):
		hello = _draw_line_from("hello")
		_greeted[index] = true
	_next_turn(hello)


## The next turn of the exchange: theirs, then the player's, and so on.
func _next_turn(hello := "") -> void:
	var mine := _said % 2 == 1
	_said += 1
	var female: bool = students.female_of(speaker)
	_parts.clear()
	if not hello.is_empty():
		_parts.append(hello)
	_parts.append(_rest.pop_front())
	var shown := _parts.map(func(line: String) -> String: return worded(line, female))
	text = (MINE if mine else "") + " ".join(shown)
	# The font has no Hebrew geresh of its own, and a browser lends it none.
	text = text.replace("\u05f3", "’").replace("\u05f4", "”")
	# Long enough to be read out to the end, at an unhurried pace.
	if _rest.is_empty():
		_left = clampf(3.0 + text.length() * 0.1, SECONDS, 13.0)
	else:
		_left = clampf(2.5 + text.length() * 0.1, 3.5, 11.0)
	_mood = _mood_of(text)
	students.feel(_mood, not mine)
	_speak(mine)


## Told from the way a line ends and the words in it.
static func _mood_of(line: String) -> String:
	for word in SAD_WORDS:
		if line.contains(word):
			return "sad"
	if line.ends_with("!"):
		return "laugh"
	return "ask" if line.ends_with("?") else "smile"


func toggle_mute() -> void:
	muted = not muted
	var settings := ConfigFile.new()
	settings.set_value("talk", "muted", muted)
	settings.save(SETTINGS)
	if muted:
		_hush_voice()


## The name of the recording of what is being said, empty when it has none.
func _recording() -> String:
	if _parts.size() != 1 or not _speech.has(_parts[0]):
		return ""
	var id: String = _speech[_parts[0]][0]
	return id if _recorded.has(id) else ""


## A line as it should sound: with vowel points, worded for who it is said by or to.
func reading(line: String, female: bool) -> String:
	return worded(_speech[line][1] if _speech.has(line) else line, female)


## Aloud (web/voice.js): the ready-made recording of the line if there is one,
## otherwise, or when it fails to load, the device's own Hebrew voice, only
## slightly higher or lower by character.
## `mine` is the player's own turn, in a young man's voice.
func _speak(mine := false) -> void:
	_hush_voice()
	spoken = ""
	if muted:
		return
	var other: bool = students.female_of(speaker)
	var female := other and not mine
	# The {a|b} choices go by the one being spoken to, whoever is speaking.
	var said: Array = _parts.map(func(line: String) -> String: return reading(line, other))
	spoken = " ".join(said)
	var grown: bool = students.kind_of(speaker) != "student" and not mine
	var pitch := (1.0 if female else 0.9) if grown else (1.07 if female else 0.97)
	pitch += 0.0 if mine else ((speaker * 37) % 5 - 2) * 0.02
	var how := "%s, %s, %.2f" % [JSON.stringify(spoken), "true" if female else "false", pitch]
	playing = _recording()
	if not playing.is_empty():
		_clip_left = _recorded[playing]
		_poll = 0.0
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.kbVoice && window.kbVoice.play(%s, %.2f, %s)"
				% [JSON.stringify(playing), _clip_left, how])
	elif OS.has_feature("web"):
		JavaScriptBridge.eval("window.kbVoice && window.kbVoice.say(%s)" % how)


## While a recording is on, the face speaks exactly as long as it is heard and
## the words stay up until it is over.
func _follow_recording(delta: float) -> void:
	if playing.is_empty():
		return
	_left = maxf(_left, 0.8)
	_clip_left -= delta
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = 0.1
	var state := 2
	if OS.has_feature("web"):
		state = int(JavaScriptBridge.eval("window.kbVoice ? window.kbVoice.state() : 0"))
	else:  # nothing is heard outside a browser; keep the same time
		state = 2 if _clip_left > 0.0 else 0
	students.feel(_mood, state >= 2)
	if state == 0 or state == 3:  # over, or read by the device voice instead
		playing = ""


func _hush_voice() -> void:
	playing = ""
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.kbVoice && window.kbVoice.hush()")


func stop() -> void:
	if speaker < 0:
		return
	speaker = -1
	text = ""
	_rest.clear()
	students.hush()
	_hush_voice()


func update(listener: Vector3, delta: float) -> void:
	if speaker < 0:
		return
	_left -= delta
	_follow_recording(delta)
	var at: Vector3 = students.position_of(speaker)
	if at.distance_to(listener) > LEAVE or (_left <= 0.0 and _rest.is_empty()):
		stop()
		return
	students.address(speaker, listener)
	if _left <= 0.0:
		_next_turn()
