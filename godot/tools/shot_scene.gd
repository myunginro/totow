## Screenshot any scene: SCENE=res://ui/choose.tscn SHOT_OUT=/tmp/x.png godot --path . res://tools/shot_scene.tscn
extends Node

var frames := 0


func _ready() -> void:
	add_child(load(OS.get_environment("SCENE")).instantiate())


func _process(_d: float) -> void:
	frames += 1
	if frames == 30:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
		print("saved")
		get_tree().quit()
