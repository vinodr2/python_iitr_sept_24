extends Node
## Generic object pool — a cornerstone of the performance strategy.
##
## Spawning/freeing nodes every frame (projectiles, coins, particles, enemies)
## causes GC-style hitches and allocation spikes on mobile. Instead we pre-
## instantiate scenes and recycle them, which keeps frame time flat at 60 FPS.
##
## Usage:
##   ObjectPoolManager.prewarm("res://scenes/projectiles/EnergyBall.tscn", 32)
##   var ball = ObjectPoolManager.acquire("res://scenes/projectiles/EnergyBall.tscn")
##   ...later...
##   ObjectPoolManager.release(ball)
##
## Pooled scenes should implement `pool_reset()` (called on acquire) and may
## implement `pool_sleep()` (called on release) to reset their own state.

var _pools: Dictionary = {}        ## scene_path -> Array[Node] of free instances
var _scenes: Dictionary = {}       ## scene_path -> PackedScene (cached)
var _container: Node

func _ready() -> void:
	_container = Node.new()
	_container.name = "PooledObjects"
	add_child(_container)

## Pre-instantiate `count` copies of a scene so first use never hitches.
func prewarm(scene_path: String, count: int) -> void:
	var pool: Array = _pools.get(scene_path, [])
	for i in count:
		pool.append(_instantiate(scene_path))
	_pools[scene_path] = pool

## Get a ready-to-use instance. Grows the pool on demand if empty.
func acquire(scene_path: String) -> Node:
	var pool: Array = _pools.get(scene_path, [])
	var node: Node
	if pool.is_empty():
		node = _instantiate(scene_path)
	else:
		node = pool.pop_back()
	node.set_meta("_pooled_from", scene_path)
	if node.has_method("pool_reset"):
		node.call("pool_reset")
	node.process_mode = Node.PROCESS_MODE_INHERIT
	node.visible = true
	return node

## Acquire an instance and reparent it under `parent` (e.g. the active level),
## preserving its global transform. Use this instead of acquire()+add_child so
## callers never hit "node already has a parent" from the pool container.
func acquire_into(scene_path: String, parent: Node) -> Node:
	var node := acquire(scene_path)
	if node.get_parent() != parent:
		if node.get_parent():
			node.reparent(parent)
		else:
			parent.add_child(node)
	return node

## Return an instance to its pool for reuse.
func release(node: Node) -> void:
	if not is_instance_valid(node):
		return
	var scene_path: String = node.get_meta("_pooled_from", "")
	if node.has_method("pool_sleep"):
		node.call("pool_sleep")
	node.visible = false
	node.process_mode = Node.PROCESS_MODE_DISABLED
	if node.get_parent() != _container:
		if node.get_parent():
			node.get_parent().remove_child(node)
		_container.add_child(node)
	var pool: Array = _pools.get(scene_path, [])
	pool.append(node)
	_pools[scene_path] = pool

func clear(scene_path: String) -> void:
	for n in _pools.get(scene_path, []):
		if is_instance_valid(n):
			n.queue_free()
	_pools.erase(scene_path)

func clear_all() -> void:
	for key in _pools.keys():
		clear(key)

func _instantiate(scene_path: String) -> Node:
	if not _scenes.has(scene_path):
		_scenes[scene_path] = load(scene_path)
	var node: Node = (_scenes[scene_path] as PackedScene).instantiate()
	node.process_mode = Node.PROCESS_MODE_DISABLED
	node.visible = false
	_container.add_child(node)
	# Ensure freshly pre-warmed nodes are fully asleep (e.g. Area2D monitoring
	# off) so they can't fire callbacks while parked in the pool.
	if node.has_method("pool_sleep"):
		node.call("pool_sleep")
	return node
