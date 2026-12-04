class_name Enemy
extends CharacterBody2D

signal died

const HIT_FLASH_COLOR := Color(4.0, 4.0, 4.0)
const HIT_FLASH_DURATION := 0.12
const KNOCKBACK_SPEED := 120.0
const KNOCKBACK_DURATION := 0.15

var data: EnemyData
var target: Node2D
var world: GameWorld
## Applied to HP and attack; comes from the map (0017).
var strength := 1.0
## Set by the night: enemies chase and hurt the player only while the player is outside the barrier.
var hunting := false

var _hp: int
var _speed: float
var _damage: int
var _knockback := Vector2.ZERO
var _knockback_left := 0.0

@onready var _sprite: Sprite2D = %Sprite
@onready var _hitbox: Area2D = %Hitbox


func _ready() -> void:
	var day_offset := GameState.day - 1
	_hp = int((data.max_hp + data.hp_growth_per_day * day_offset) * strength)
	_damage = int((data.damage + data.damage_growth_per_day * day_offset) * strength)
	_speed = minf(data.speed + data.speed_growth_per_day * day_offset, data.max_speed)
	_sprite.texture = data.sprite


func _physics_process(delta: float) -> void:
	if _knockback_left > 0.0:
		_knockback_left -= delta
		velocity = _knockback
	elif hunting and target != null:
		velocity = _chase_velocity()
	else:
		velocity = Vector2.ZERO
	if velocity.x != 0.0:
		_sprite.flip_h = velocity.x < 0.0
	move_and_slide()
	if not hunting:
		return
	for body in _hitbox.get_overlapping_bodies():
		if body is Player:
			body.take_hit(_damage, global_position)


func take_damage(amount: int, from: Vector2) -> void:
	_hp -= amount
	_knockback = from.direction_to(global_position) * KNOCKBACK_SPEED
	_knockback_left = KNOCKBACK_DURATION
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, HIT_FLASH_DURATION).from(HIT_FLASH_COLOR)
	if _hp <= 0:
		Audio.play(&"enemy_die")
		died.emit()
		queue_free()
	else:
		Audio.play(&"enemy_hit")


func _chase_velocity() -> Vector2:
	var cell := world.cell_at(global_position)
	if world.flow_field.has(cell):
		return global_position.direction_to(world.cell_center(cell + world.flow_field[cell])) * _speed
	return global_position.direction_to(target.global_position) * _speed
