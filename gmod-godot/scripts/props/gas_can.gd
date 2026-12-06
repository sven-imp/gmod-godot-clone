class_name GasCan
extends ExplosiveBarrel

## Small explosive fuel container. It inherits the barrel chain-reaction behavior.

func _ready() -> void:
	super._ready()
	max_health = 28.0
	health = max_health
