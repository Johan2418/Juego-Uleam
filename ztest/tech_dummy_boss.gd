extends "res://scripts/tech/tech_boss.gd"
## Minimal tech boss for ztest/tech_base_test only (never in tech_data.ORDER or the hub).
## Phase 1 pokes, phase 2 pokes harder; the overdrive spawns a helper that lives until _cleanup().

static var cleanup_calls := 0
static var finale_runs := 0


func kind() -> String:
	return "tech_dummy"


func display_name() -> String:
	return "DUMMY"


func accent() -> Color:
	return Color("ff66cc")


func facts() -> Array:
	return ["Dato uno del muñeco.", "Dato dos del muñeco.", "Dato tres del muñeco."]


func attacks(p: int) -> Array[String]:
	var out: Array[String] = ["poke"]
	if p >= 2:
		out = ["poke2"]
	return out


func _do_attack(_name: String) -> void:
	await get_tree().create_timer(0.6, false).timeout


func _overdrive() -> void:
	var h := Node2D.new()
	h.name = "DummyHelper"
	spawn_helper(h, global_position + Vector2(80, 0))
	await get_tree().create_timer(1.2, false).timeout


func _finale() -> void:
	finale_runs += 1
	await get_tree().create_timer(0.4).timeout


func _cleanup() -> void:
	cleanup_calls += 1
	super._cleanup()
