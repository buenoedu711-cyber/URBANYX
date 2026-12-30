extends Node3D

const PROJECT_TITLE := "URBANYX"

func _ready() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#17334b")
	sky_material.sky_horizon_color = Color("#8ca9b5")
	sky_material.ground_bottom_color = Color("#273b3c")
	sky_material.ground_horizon_color = Color("#8ca9b5")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	$WorldEnvironment.environment = environment
	print("%s project foundation loaded." % PROJECT_TITLE)
