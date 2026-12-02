class_name BossTypingEngine
extends RefCounted
## Engine pencocokan ketikan keyboard (diadaptasi dari TypingEngine Beat the Ads).
## Mengunci 1 target combo aktif begitu huruf pertama cocok, reset jika salah ketik.

signal combo_locked(combo: TypingCombo)
signal combo_updated(combo: TypingCombo)
signal combo_completed(combo: TypingCombo)
signal combo_failed(combo: TypingCombo, wrong_key: String)

var _combos: Array[TypingCombo] = []
var _active_combo: TypingCombo = null


func clear() -> void:
	_combos.clear()
	_active_combo = null


func register_combo(combo: TypingCombo) -> void:
	if combo != null and not _combos.has(combo):
		_combos.append(combo)


func unregister_combo(combo: TypingCombo) -> void:
	if combo == null:
		return
	if _active_combo == combo:
		_active_combo = null
	_combos.erase(combo)


func get_active_combo() -> TypingCombo:
	return _active_combo


func get_used_first_keys() -> Array[String]:
	var used: Array[String] = []
	for c in _combos:
		var fk := c.first_key()
		if fk != "" and not used.has(fk):
			used.append(fk)
	return used


func process_key(key_token: String) -> void:
	var k := key_token.strip_edges().to_upper()
	if k.is_empty():
		return

	# 1. Jika sudah mengunci satu popup, cocokkan huruf berikutnya pada popup tersebut
	if _active_combo != null:
		if not _combos.has(_active_combo):
			_active_combo = null
		else:
			if k == _active_combo.expected_key():
				var finished := _active_combo.advance()
				if finished:
					var done := _active_combo
					_combos.erase(done)
					_active_combo = null
					combo_completed.emit(done)
				else:
					combo_updated.emit(_active_combo)
				return
			else:
				var failed := _active_combo
				failed.reset()
				_active_combo = null
				combo_failed.emit(failed, k)
				return

	# 2. Belum ada target aktif -> cari popup yang huruf awalnya cocok
	for c in _combos:
		if c.first_key() == k:
			_active_combo = c
			combo_locked.emit(c)
			var finished := c.advance()
			if finished:
				_combos.erase(c)
				_active_combo = null
				combo_completed.emit(c)
			else:
				combo_updated.emit(c)
			return

	# 3. Tidak ada satupun popup yang cocok dengan huruf tersebut
	combo_failed.emit(null, k)
