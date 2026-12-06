class_name Melon
extends PropBase

## A ripe melon prop that splats on impacts and can be eaten with +10 HP.

var _splat_cd: float = 0.0


func _ready() -> void:
	super._ready()
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.18
	pm.friction = 0.62
	physics_material_override = pm


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _splat_cd > 0.0:
		_splat_cd -= delta


func use_interact(player: Node) -> bool:
	if player.has_method("heal"):
		player.heal(10)
		SoundManager.play_ui("ui_spawn", 1.25)
		SandboxManager.notify("Ate Melon (+10 HP)", "info")
		queue_free()
		return true
	return false


func take_damage(amount: float, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if health <= 0.0:
		return
	health -= amount
	if health <= 0.0:
		_splat(hit_pos)
		queue_free()


func _splat(hit_pos: Vector3) -> void:
	SoundManager.play_3d("boing", hit_pos if hit_pos != Vector3.ZERO else global_position, randf_range(0.72, 1.05), -8.0)
