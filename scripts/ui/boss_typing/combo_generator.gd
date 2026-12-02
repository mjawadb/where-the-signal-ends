class_name BossComboGenerator
extends RefCounted
## Generator kombo tombol bersih & konsisten (tanpa angka & tanpa campur huruf+panah):
## 1. WORD (kata utuh huruf A-Z), 2. LETTERS (deret huruf A-Z acak),
## 3. ARROW_SEQ (urutan panah murni ↑↓←→). Menjamin tombol awal unik di layar.

const LETTER_POOL: Array[String] = [
	"A", "S", "D", "F", "G", "H", "J", "K", "L",
	"Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P",
	"Z", "X", "C", "V", "B", "N", "M"
]

const ARROW_POOL: Array[String] = ["UP", "DOWN", "LEFT", "RIGHT"]

const WORDS_EASY: Array[String] = [
	"OFF", "CUT", "BYE", "END", "OUT", "MUTE", "STOP", "CUTI", "NOPE", "SKIP", "TENANG"
]

const WORDS_MEDIUM: Array[String] = [
	"CUTI", "MUTE", "STOP", "CHAT", "ZOOM", "SLIDE", "EMAIL", "SHIFT", "LIBUR",
	"TIDUR", "KABUR", "REHAT", "CLOSE", "TUTUP", "HAPUS", "SENYAP", "MUTED", "REKAP"
]

const WORDS_HARD: Array[String] = [
	"REVISI", "LEMBUR", "KANTOR", "BLOKIR", "URGENT", "MEETING", "LAPORAN",
	"DEADLINE", "RESIGN", "GHOSTING", "SPRINT", "PROYEK", "OFFLINE", "PESAWAT",
	"REMINDER", "FOLLOWUP", "BURNOUT", "IGNORE", "ESCAPE"
]

const WORDS_EXTREME: Array[String] = [
	"DEADLINE", "OVERTIME", "PRESENTASI", "NOTIFIKASI", "SPREADSHEET",
	"BURNOUT", "FOLLOWUP", "REMINDER", "ZOOMCALL", "GHOSTING", "LIBURAN",
	"REVISIFINAL", "MATIKANHP"
]

var _rng := RandomNumberGenerator.new()
var _next_id: int = 1
var _last_mode: String = ""


func _init() -> void:
	_rng.randomize()


func create_combo(config: BossLevelConfig, forbidden_first: Array[String]) -> TypingCombo:
	# Hanya mode murni: huruf saja (WORD / LETTERS) atau panah saja (ARROW_SEQ). Tanpa angka & tanpa campur!
	var modes: Array[String] = ["WORD", "LETTERS"]
	if config.allow_arrows:
		modes.append("ARROW_SEQ")

	# Hindari pengulangan mode persis sama berturut-turut agar variasi tetap terasa hidup
	var filtered: Array[String] = []
	for m in modes:
		if m != _last_mode:
			filtered.append(m)
	if filtered.is_empty():
		filtered = modes

	var chosen_mode: String = filtered[_rng.randi_range(0, filtered.size() - 1)]
	_last_mode = chosen_mode
	var urgent := config.urgent_chance > 0.0 and _rng.randf() < config.urgent_chance

	var combo: TypingCombo = null
	match chosen_mode:
		"WORD":
			combo = _try_word_combo(config, forbidden_first, urgent)
		"ARROW_SEQ":
			combo = _try_arrow_combo(config, forbidden_first, urgent)
		_:
			combo = _create_letters_combo(config, forbidden_first, urgent)

	if combo == null:
		combo = _create_letters_combo(config, forbidden_first, urgent)
	return combo


func _try_word_combo(config: BossLevelConfig, forbidden_first: Array[String], urgent: bool) -> TypingCombo:
	var bank: Array[String] = WORDS_MEDIUM
	match config.id:
		"easy":
			bank = WORDS_EASY
		"medium":
			bank = WORDS_MEDIUM
		"hard":
			bank = WORDS_HARD
		"extreme":
			bank = WORDS_EXTREME

	var cands: Array[String] = []
	for w in bank:
		if not forbidden_first.has(w.substr(0, 1)):
			cands.append(w)
	if cands.is_empty():
		return null

	var chosen: String = cands[_rng.randi_range(0, cands.size() - 1)]
	var tokens: Array[String] = []
	for i in range(chosen.length()):
		tokens.append(chosen.substr(i, 1))
	return _make(tokens, "WORD", urgent)


func _try_arrow_combo(config: BossLevelConfig, forbidden_first: Array[String], urgent: bool) -> TypingCombo:
	var avail_first: Array[String] = []
	for a in ARROW_POOL:
		if not forbidden_first.has(a):
			avail_first.append(a)
	if avail_first.is_empty():
		return null

	var length := _rng.randi_range(maxi(3, config.key_len_min), mini(6, config.key_len_max))
	var tokens: Array[String] = [avail_first[_rng.randi_range(0, avail_first.size() - 1)]]
	for _i in range(1, length):
		var pick: String = ARROW_POOL[_rng.randi_range(0, ARROW_POOL.size() - 1)]
		tokens.append(pick)
	return _make(tokens, "ARROW_SEQ", urgent)


func _create_letters_combo(config: BossLevelConfig, forbidden_first: Array[String], urgent: bool) -> TypingCombo:
	var length := _rng.randi_range(config.key_len_min, config.key_len_max)
	var avail_first: Array[String] = []
	for k in LETTER_POOL:
		if not forbidden_first.has(k):
			avail_first.append(k)
	if avail_first.is_empty():
		avail_first = LETTER_POOL.duplicate()

	var tokens: Array[String] = [avail_first[_rng.randi_range(0, avail_first.size() - 1)]]
	for _i in range(1, length):
		var pick: String = LETTER_POOL[_rng.randi_range(0, LETTER_POOL.size() - 1)]
		if pick == tokens[tokens.size() - 1]:
			pick = LETTER_POOL[(_rng.randi_range(0, LETTER_POOL.size() - 2) + 1) % LETTER_POOL.size()]
		tokens.append(pick)
	return _make(tokens, "LETTERS", urgent)


func _make(tokens: Array[String], mode: String, urgent: bool) -> TypingCombo:
	var c := TypingCombo.new(_next_id, tokens, mode, urgent)
	_next_id += 1
	return c
