extends Node
## Walking up to someone and hearing a line. The lines live in talk/lines.txt so
## they can be changed without touching code.

const LINES_PATH := "res://talk/lines.txt"
const REACH := 2.1
const LEAVE := 3.8
const SECONDS := 6.0
const SETTINGS := "user://settings.cfg"
## Written one way, read another.
const READ_AS := {"י״ב": "יוּד בֵּית", "י״א": "יוּד אָלֶף"}

var students: Node3D
var text := ""
var speaker := -1
## Off by the player's own choice; remembered between visits.
var muted := false
## The last sentence handed to the voice, as it was to be read.
var spoken := ""

var _groups := {}
var _decks := {}
var _left := 0.0
var _turn := 0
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


## Start or carry on a conversation with person `index`.
func say(index: int, listener: Vector3) -> void:
	var first := speaker != index
	speaker = index
	students.address(index, listener)
	var kind: String = students.kind_of(index)
	if kind != "student":
		text = _draw_line_from(kind)
	else:
		# Stories and jokes take turns.
		text = _draw_line_from("memory" if _turn % 2 == 0 else "joke")
		_turn += 1
		if first and not _greeted.has(index):
			text = _draw_line_from("hello") + " " + text
			_greeted[index] = true
	# Long enough to be read out to the end.
	_left = clampf(2.5 + text.length() * 0.09, SECONDS, 11.0)
	_speak()


func toggle_mute() -> void:
	muted = not muted
	var settings := ConfigFile.new()
	settings.set_value("talk", "muted", muted)
	settings.save(SETTINGS)
	if muted:
		_hush_voice()


## Aloud, in the device's own Hebrew voice (web/voice.js). Each person keeps a
## slightly different pitch.
func _speak() -> void:
	spoken = ""
	if muted:
		return
	spoken = text
	for written in READ_AS:
		spoken = spoken.replace(written, READ_AS[written])
	var female: bool = students.female_of(speaker)
	var grown: bool = students.kind_of(speaker) != "student"
	var pitch := (1.0 if female else 0.72) if grown else (1.28 if female else 0.95)
	pitch += ((speaker * 37) % 9 - 4) * 0.02
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.kbVoice && window.kbVoice.say(%s, %s, %.2f)"
			% [JSON.stringify(spoken), "true" if female else "false", pitch])


func _hush_voice() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.kbVoice && window.kbVoice.hush()")


func stop() -> void:
	if speaker < 0:
		return
	speaker = -1
	text = ""
	students.hush()
	_hush_voice()


func update(listener: Vector3, delta: float) -> void:
	if speaker < 0:
		return
	_left -= delta
	var at: Vector3 = students.position_of(speaker)
	if _left <= 0.0 or at.distance_to(listener) > LEAVE:
		stop()
	else:
		students.address(speaker, listener)
