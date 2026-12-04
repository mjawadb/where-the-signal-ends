class_name DayHandler
extends Node

var world: Node3D
var player: CharacterBody3D
var cam: Camera3D
var props: Dictionary


func setup(w: Node3D, p: CharacterBody3D, c: Camera3D, pr: Dictionary) -> void:
	world = w
	player = p
	cam = c
	props = pr


func enter_day() -> void:
	pass


func play_morning_orientation() -> void:
	pass


func tick(_delta: float) -> void:
	pass


func handle_interaction(_prop_id: String, _prop_node: Node) -> bool:
	return false


func can_sleep() -> Dictionary:
	return {"allowed": true, "reason": ""}


func apply_lighting(phase: String) -> void:
	world._apply_phase_lighting(phase)
