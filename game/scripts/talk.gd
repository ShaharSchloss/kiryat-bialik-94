extends Node
## Walking up to someone and hearing a line. The lines live in talk/lines.txt so
## they can be changed without touching code.

const LINES_PATH := "res://talk/lines.txt"
const REACH := 2.1
const LEAVE := 3.8
const SECONDS := 6.0
const SETTINGS := "user://settings.cfg"
## How each line is to be read, and the name a recording of it would carry.
const SPEECH_PATH := "res://talk/speech.txt"
const AUDIO_DIR := "res://talk/audio/"

var students: Node3D
var text := ""
var speaker := -1
## Off by the player's own choice; remembered between visits.
var muted := false
## The last thing handed to the voice, as it was to be read.
var spoken := ""
## The ready-made recording being played, empty when the device voice reads.
var playing := ""

var _speech := {}  # line as shown -> [id, line with vowel points]
var _parts: Array[String] = []  # the shown lines that make up `text`
var _player: AudioStreamPlayer
var _queue: Array[AudioStream] = []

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
	for raw in FileAccess.get_file_as_string(SPEECH_PATH).split("\n"):
		var cells := raw.strip_edges().split("|", true, 2)
		if cells.size() == 3 and not raw.begins_with("#"):
			_speech[cells[1]] = [cells[0], cells[2]]
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_player.finished.connect(_play_next)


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
	_parts.clear()
	if kind != "student":
		_parts.append(_draw_line_from(kind))
	else:
		# The talk of the day every other time, stories and jokes in between.
		_parts.append(_draw_line_from(["topic", "memory", "topic", "joke"][_turn % 4]))
		_turn += 1
		if first and not _greeted.has(index):
			_parts.push_front(_draw_line_from("hello"))
			_greeted[index] = true
	text = " ".join(_parts)
	# Long enough to be read out to the end, at an unhurried pace.
	_left = clampf(3.0 + text.length() * 0.1, SECONDS, 13.0)
	_speak()


func toggle_mute() -> void:
	muted = not muted
	var settings := ConfigFile.new()
	settings.set_value("talk", "muted", muted)
	settings.save(SETTINGS)
	if muted:
		_hush_voice()


## The recording of a line, if one has been added: <id>_f or <id>_m for a woman's
## or a man's voice, or plain <id> for either.
func _recording(line: String, female: bool) -> String:
	if not _speech.has(line):
		return ""
	var id: String = _speech[line][0]
	for name in [id + ("_f" if female else "_m"), id]:
		for ext in ["ogg", "mp3", "wav"]:
			var path := "%s%s.%s" % [AUDIO_DIR, name, ext]
			if ResourceLoader.exists(path):
				return path
	return ""


## A line as it should sound: with vowel points, worded for who is speaking.
func reading(line: String, female: bool) -> String:
	var out: String = _speech[line][1] if _speech.has(line) else line
	while out.contains("{"):
		var from := out.find("{")
		var to := out.find("}", from)
		if to < 0:
			break
		var choice := out.substr(from + 1, to - from - 1).split("|")
		out = out.left(from) + choice[1 if female and choice.size() > 1 else 0] + out.substr(to + 1)
	return out


## Aloud: ready-made recordings when every part has one, otherwise the device's
## own Hebrew voice (web/voice.js), only slightly higher or lower by character.
func _speak() -> void:
	_hush_voice()
	spoken = ""
	if muted:
		return
	var female: bool = students.female_of(speaker)
	var files := _parts.map(func(line: String) -> String: return _recording(line, female))
	if not files.has(""):
		playing = files[0]
		for path in files:
			_queue.append(load(path))
		_play_next()
		return
	var said: Array = _parts.map(func(line: String) -> String: return reading(line, female))
	spoken = " ".join(said)
	var grown: bool = students.kind_of(speaker) != "student"
	var pitch := (1.0 if female else 0.9) if grown else (1.07 if female else 0.97)
	pitch += ((speaker * 37) % 5 - 2) * 0.02
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.kbVoice && window.kbVoice.say(%s, %s, %.2f)"
			% [JSON.stringify(spoken), "true" if female else "false", pitch])


func _play_next() -> void:
	if _queue.is_empty():
		playing = ""
		return
	_player.stream = _queue.pop_front()
	_player.play()


func _hush_voice() -> void:
	_queue.clear()
	playing = ""
	if _player:
		_player.stop()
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
