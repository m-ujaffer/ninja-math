extends Node

## Temporary entry point for M0. M1 replaces this with the Sumwood vertical
## slice; M5 with the Hub. Prints a sample problem so a headless smoke run
## proves the autoloads and math layer load cleanly.

func _ready() -> void:
	var engine := MathEngine.new()
	var problem := engine.generate(GameState.problem_settings(), GameState.mastery)
	print("Ninja Numbers 3D — M0 OK. Mode=%s tier=%d sample: %s choices=%s" % [
		GameState.mode, GameState.current_tier(), problem["text"], problem["choices"]])
	$Label.text = "Ninja Numbers: The Shattered Abacus\n(M0 scaffold — vertical slice coming in M1)\n\nSample: %s" % problem["text"]
