extends Node3D

const GRID := 11.8
const BLOCK_STEP := GRID * 3.0
const ROAD := preload("res://assets/roads/road-segment-straight.glb")
const CROSS := preload("res://assets/roads/road-intersection-4way.glb")
const CITY_HALL := preload("res://assets/buildings/city-hall-light.glb")
const SHOP := preload("res://assets/buildings/corner-shop-light.glb")
const PLAZA := preload("res://assets/props/city-plaza-light.glb")
const PARK := preload("res://assets/props/city-park.glb")
const STREET_LIGHT := preload("res://assets/props/street-light.glb")
const TRAFFIC_LIGHT := preload("res://assets/props/traffic-light.glb")
const BUS := preload("res://assets/vehicles/city-bus.glb")
const HATCHBACK := preload("res://assets/vehicles/hatchback.glb")
const BUS_STOP := preload("res://assets/props/bus-stop-shelter.glb")
const BENCH := preload("res://assets/props/concrete-block-bench.glb")
const PLANTER := preload("res://assets/props/concrete-street-planter.glb")

func _ready() -> void:
	_setup_environment()
	_build_ground()
	_build_roads()
	_place_city_assets()
	_setup_camera()
	print("URBANYX: first city district loaded.")

func _setup_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#31536d")
	sky_material.sky_horizon_color = Color("#b9c9c4")
	sky_material.ground_bottom_color = Color("#52665a")
	sky_material.ground_horizon_color = Color("#b9c9c4")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	$WorldEnvironment.environment = environment

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(150.0, 150.0)
	ground.mesh = mesh
	ground.position.y = -0.12
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#66815f")
	material.roughness = 1.0
	ground.material_override = material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)

func _build_roads() -> void:
	var nodes := [-BLOCK_STEP, 0.0, BLOCK_STEP]
	for x in nodes:
		for z in nodes:
			_add_asset(CROSS, Vector3(x, 0.02, z))
	for z in nodes:
		for x in [-2.0 * GRID, -GRID, GRID, 2.0 * GRID]:
			_add_asset(ROAD, Vector3(x, 0.02, z), 0.0)
	for x in nodes:
		for z in [-2.0 * GRID, -GRID, GRID, 2.0 * GRID]:
			_add_asset(ROAD, Vector3(x, 0.02, z), PI * 0.5)

func _place_city_assets() -> void:
	_add_asset(CITY_HALL, Vector3(-BLOCK_STEP * 0.5, 0.0, -BLOCK_STEP * 0.5))
	_add_asset(PARK, Vector3(BLOCK_STEP * 0.5, 0.0, -BLOCK_STEP * 0.5))
	_add_asset(PLAZA, Vector3(-BLOCK_STEP * 0.5, 0.0, BLOCK_STEP * 0.5))
	_add_asset(SHOP, Vector3(BLOCK_STEP * 0.5, 0.0, BLOCK_STEP * 0.5))

	for x in [-BLOCK_STEP, 0.0, BLOCK_STEP]:
		_add_asset(STREET_LIGHT, Vector3(x + 5.0, 0.0, 5.0))
		_add_asset(STREET_LIGHT, Vector3(x - 5.0, 0.0, -5.0))
	_add_asset(TRAFFIC_LIGHT, Vector3(5.5, 0.0, 5.5))
	_add_asset(TRAFFIC_LIGHT, Vector3(-5.5, 0.0, -5.5))

	_add_asset(BUS, Vector3(-GRID, 0.05, 0.0), PI * 0.5)
	_add_asset(HATCHBACK, Vector3(GRID, 0.05, 0.0), -PI * 0.5)
	# New PBR street furniture from CC0 downloads.
	_add_asset(BUS_STOP, Vector3(-GRID, 0.0, 7.0), PI * 0.5)
	_add_asset(BENCH, Vector3(BLOCK_STEP * 0.5 + 5.0, 0.0, -BLOCK_STEP * 0.5 + 6.0), -PI * 0.25)
	_add_asset(PLANTER, Vector3(-BLOCK_STEP * 0.5 + 6.0, 0.0, BLOCK_STEP * 0.5 + 6.0))

func _add_asset(packed: PackedScene, world_position: Vector3, yaw: float = 0.0) -> void:
	var instance := packed.instantiate()
	instance.position = world_position
	instance.rotation.y = yaw
	add_child(instance)

func _setup_camera() -> void:
	$CameraRig.position = Vector3(0.0, 62.0, 76.0)
	$CameraRig.rotation_degrees = Vector3(-39.0, 0.0, 0.0)
	$CameraRig/Camera3D.fov = 48.0
