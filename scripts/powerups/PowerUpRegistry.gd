class_name PowerUpRegistry
extends RefCounted

## Central Strategy Registry — register new power-ups here cleanly.

var _strategies: Dictionary = {}

func _init() -> void:
	register("BOMB", BombStrategy.new())
	register("LIGHTNING", LightningStrategy.new())
	register("RAINBOW", RainbowStrategy.new())

func register(special_id: String, strategy: PowerUpStrategy) -> void:
	_strategies[special_id] = strategy

func get_strategy(special_id: String) -> PowerUpStrategy:
	return _strategies.get(special_id, null) as PowerUpStrategy
