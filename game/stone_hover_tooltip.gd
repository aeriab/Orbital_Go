extends Node2D

@onready var stone_descriptive_image = $StoneDescriptiveImage

func set_descriptive_image(descriptive_image: Texture2D) -> void:
	stone_descriptive_image.texture = descriptive_image
	

func set_invert(invert: bool) -> void:
	var mat := material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("invert", invert)
