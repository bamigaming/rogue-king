class_name Hit
extends RefCounted
## One entity damaged by a resolution step.

var entity_id: String
var damage := 1
## HP after the hit; 0 means the entity was removed.
var hp_after := 0
## What kind of damage this was (collision recoil never reflects).
var source: int = Types.DamageSource.ATTACK

func _init(p_entity_id: String = "", p_damage := 1, p_hp_after := 0, p_source: int = Types.DamageSource.ATTACK) -> void:
	entity_id = p_entity_id
	damage = p_damage
	hp_after = p_hp_after
	source = p_source

func clone() -> Hit:
	return Hit.new(entity_id, damage, hp_after, source)
