extends Node

# Simple audio manager - generates tones procedurally since we have no audio files
var audio_player: AudioStreamPlayer2D

func _ready() -> void:
	audio_player = AudioStreamPlayer2D.new()
	add_child(audio_player)

func play_tone(frequency: float, duration: float, volume: float = -10.0) -> void:
	var stream = AudioStreamGenerator.new()
	stream.mix_rate = 22050
	audio_player.stream = stream
	audio_player.volume_db = volume
	audio_player.play()

func play_transform_chime() -> void:
	# Will play when we have audio files
	pass

func play_hit() -> void:
	# Will play when we have audio files
	pass

func play_collect() -> void:
	# Will play when we have audio files
	pass
