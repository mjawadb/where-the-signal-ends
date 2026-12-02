class_name DialoguePortraitBank
extends RefCounted
## Pemetaan modular nama pembicara -> tekstur wajah/karakter, mode crop (face vs fullbody),
## serta jenis suara "bla-bla" khas tiap karakter (low / mid / warm / kid / cat).

const TEX_RAKA_STRESSED := preload("res://assets/art/characters/port_mc_stressed.png")
const TEX_RAKA_NEUTRAL := preload("res://assets/art/characters/port_mc_neutral.png")
const TEX_RAKA_HAPPY := preload("res://assets/art/characters/port_mc_happy.png")
const TEX_BOSS := preload("res://assets/art/characters/avatar_boss.png")

const TEX_PAK_BUDI := preload("res://assets/art/characters/npc_pak_budi.png")
const TEX_BU_SARI := preload("res://assets/art/characters/npc_bu_sari.png")
const TEX_PAK_RT := preload("res://assets/art/characters/npc_pak_rt.svg")
const TEX_NENEK_RATNA := preload("res://assets/art/characters/npc_nenek_ratna.svg")
const TEX_BIMA := preload("res://assets/art/characters/npc_kid_bima.svg")
const TEX_MBAH_DARMO := preload("res://assets/art/characters/npc_mbah_darmo.png")
const TEX_PAK_SLAMET := preload("res://assets/art/characters/npc_farmer_slamet.svg")
const TEX_KANG_DIMAS := preload("res://assets/art/characters/npc_kang_dimas.svg")
const TEX_DITO := preload("res://assets/art/characters/npc_dito.png")
const TEX_KANG_ASEP := preload("res://assets/art/characters/npc_kang_asep.png")
const TEX_BANG_JAKA := preload("res://assets/art/characters/npc_bang_jaka.svg")
const TEX_OYEN := preload("res://assets/art/characters/npc_oyen.png")


static func get_speaker_profile(speaker: String) -> Dictionary:
	var s := speaker.to_lower()
	var tex: Texture2D = null
	var is_fullbody: bool = true
	var voice: String = "voice_mid"
	var pitch_base: float = 1.0
	var bg_col: Color = Color(0.92, 0.88, 0.78)

	if s.contains("raka"):
		is_fullbody = false
		voice = "voice_mid"
		pitch_base = 1.02
		bg_col = Color(0.84, 0.90, 0.96)
		if GameManager.stress >= 72:
			tex = TEX_RAKA_STRESSED
		elif GameManager.stress >= 38:
			tex = TEX_RAKA_NEUTRAL
		else:
			tex = TEX_RAKA_HAPPY
	elif s.contains("bos") or s.contains("hendra"):
		tex = TEX_BOSS
		is_fullbody = false
		voice = "voice_low"
		pitch_base = 0.88
		bg_col = Color(0.96, 0.80, 0.78)
	elif s.contains("budi") or s.contains("bengkel"):
		tex = TEX_PAK_BUDI
		voice = "voice_low"
		pitch_base = 0.96
		bg_col = Color(0.94, 0.88, 0.78)
	elif s.contains("sari"):
		tex = TEX_BU_SARI
		voice = "voice_warm"
		pitch_base = 1.02
		bg_col = Color(0.96, 0.88, 0.80)
	elif s.contains("pak rt"):
		tex = TEX_PAK_RT
		voice = "voice_low"
		pitch_base = 0.92
		bg_col = Color(0.88, 0.92, 0.84)
	elif s.contains("ratna") or s.contains("nenek"):
		tex = TEX_NENEK_RATNA
		voice = "voice_warm"
		pitch_base = 0.92
		bg_col = Color(0.92, 0.86, 0.92)
	elif s.contains("bima") or s.contains("rani"):
		tex = TEX_BIMA
		voice = "voice_kid"
		pitch_base = 1.08
		bg_col = Color(0.96, 0.92, 0.76)
	elif s.contains("darmo"):
		tex = TEX_MBAH_DARMO
		voice = "voice_low"
		pitch_base = 0.85
		bg_col = Color(0.88, 0.92, 0.80)
	elif s.contains("slamet"):
		tex = TEX_PAK_SLAMET
		voice = "voice_low"
		pitch_base = 0.94
		bg_col = Color(0.88, 0.92, 0.82)
	elif s.contains("dimas"):
		tex = TEX_KANG_DIMAS
		voice = "voice_mid"
		pitch_base = 0.98
		bg_col = Color(0.86, 0.92, 0.94)
	elif s.contains("dito"):
		tex = TEX_DITO
		voice = "voice_mid"
		pitch_base = 1.10
		bg_col = Color(0.96, 0.90, 0.78)
	elif s.contains("asep"):
		tex = TEX_KANG_ASEP
		voice = "voice_mid"
		pitch_base = 0.94
		bg_col = Color(0.84, 0.92, 0.92)
	elif s.contains("jaka"):
		tex = TEX_BANG_JAKA
		voice = "voice_low"
		pitch_base = 0.98
		bg_col = Color(0.84, 0.86, 0.90)
	elif s.contains("oyen"):
		tex = TEX_OYEN
		is_fullbody = false
		voice = "voice_cat"
		pitch_base = 1.05
		bg_col = Color(0.98, 0.90, 0.76)
	else:
		# Narasi / benda / lokasi (tanpa potret karakter, suara blip halus)
		tex = null
		is_fullbody = false
		voice = "dialogue"
		pitch_base = 1.0

	return {
		"texture": tex,
		"is_fullbody": is_fullbody,
		"voice": voice,
		"pitch": pitch_base,
		"bg_color": bg_col,
	}
