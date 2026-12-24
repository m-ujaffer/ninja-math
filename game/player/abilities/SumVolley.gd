class_name SumVolley
extends RefCounted

## Power of Sumwood Grove (+): throw one shuriken per point of the answer.
## The count is the lesson ("8 + 5 = 13 shurikens!"), so it's shown big on
## screen; damage per shuriken scales so huge answers don't one-shot bosses.

const MAX_VISIBLE := 20

static func cast(player: Node3D, answer: int, power_mult: float) -> int:
	var count: int = clampi(answer, 1, MAX_VISIBLE)
	# Keep total damage roughly proportional to answer but bounded.
	var total_damage := int(round((6.0 + answer * 0.6) * power_mult))
	var per := maxi(1, int(ceil(float(total_damage) / count)))
	var enemies: Array = player.get_tree().get_nodes_in_group("enemies").filter(func(e): return e.is_alive())
	enemies.sort_custom(func(a, b): return player.global_position.distance_to(a.global_position) < player.global_position.distance_to(b.global_position))
	for i in count:
		var s := Shuriken.new()
		s.damage = per
		if not enemies.is_empty():
			s.target = enemies[i % enemies.size()]
		var ang := TAU * i / count
		s.velocity = Vector3(cos(ang), 0.35, sin(ang)) * 7.0
		player.get_parent().add_child(s)
		s.global_position = player.global_position + Vector3(0, 1.0, 0)
	Fx.popup_text(player.get_parent(), player.global_position + Vector3(0, 2.2, 0), "%d SHURIKENS!" % answer, Color("ffd27a"), 64)
	return count
