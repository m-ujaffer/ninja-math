extends Node

# Fire-and-forget one-shot sound playback, replacing Phaser's
# this.sound.play(key, {volume, delay}) cache-backed helper.

func play(path: String, volume: float = 1.0, delay: float = 0.0) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var stream: AudioStream = load(path)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = linear_to_db(volume)
	player.bus = "SFX"
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
