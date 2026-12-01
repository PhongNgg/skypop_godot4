class_name BubblePool
extends Node

## Pre-allocates Bubble instances to eliminate runtime instantiate()/queue_free() GC hitches.

const BUBBLE_SCENE: PackedScene = preload("res://scenes/gameplay/Bubble.tscn")
const INITIAL_CAPACITY: int = 160

var _inactive: Array[Bubble] = []

func _ready() -> void:
	for _i in range(INITIAL_CAPACITY):
		var b: Bubble = _create_pooled_bubble()
		_inactive.append(b)

func _create_pooled_bubble() -> Bubble:
	var b: Bubble = BUBBLE_SCENE.instantiate() as Bubble
	b.visible = false
	b.set_process(false)
	b.finished_lifecycle.connect(_on_bubble_finished)
	add_child(b)
	return b

func acquire(target_parent: Node) -> Bubble:
	var b: Bubble = _inactive.pop_back() if not _inactive.is_empty() else _create_pooled_bubble()
	if b.get_parent() != target_parent:
		b.reparent(target_parent, false)
	b.visible = true
	b.set_process(true)
	return b

func release(b: Bubble) -> void:
	if not is_instance_valid(b):
		return
	b.reset_for_pool()
	if b.get_parent() != self:
		b.reparent(self, false)
	if not _inactive.has(b):
		_inactive.append(b)

func _on_bubble_finished(b: Bubble) -> void:
	release(b)
