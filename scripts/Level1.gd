extends Node2D
# Nivel 1 — Plataformas 2D lateral (entorno rural)
# Recorrido de plataformas con paraguas, prolongado desde la versión estable.

@export var character1_scene: PackedScene
@export var secret_scene: PackedScene
@export var ghost_scene: PackedScene
## Tamaño del nivel en pixeles (límites de la cámara)
@export var level_size := Vector2i(4800, 640)
const INTRO_TEXT := "Entrega tu carta de confesión a la carpintera que vive en la colina."

var player: CharacterBody2D = null
var camera: Camera2D = null
@onready var hud: CanvasLayer = $HUD
@onready var hidden_cover: TileMapLayer = $HiddenCover

func _ready() -> void:
	_spawn_player()
	_spawn_ghosts()

	# El coleccionable solo aparece si no fue recogido antes
	var collectible := get_node_or_null("Collectible")
	if collectible:
		if collectible.collectible_id in GameData.found_collectibles:
			collectible.queue_free()
		else:
			collectible.collected.connect(_on_collectible_collected)

	AudioManager.play_music("level1")
	hud.show_message(INTRO_TEXT, 4.0)

func _spawn_player() -> void:
	var scene := secret_scene if SceneManager.current_character == "secret" else character1_scene
	player = scene.instantiate()
	player.position = $PlayerStart.position
	add_child(player)

	camera = Camera2D.new()
	var ground: TileMapLayer = $Ground
	if ground:
		var rect = ground.get_used_rect()
		var tile_size = ground.tile_set.tile_size

		# Calculamos los límites reales en píxeles
		camera.limit_left = int(rect.position.x * tile_size.x)
		camera.limit_right = int((rect.position.x + rect.size.x) * tile_size.x)
		camera.limit_top = int(rect.position.y * tile_size.y)
		camera.limit_bottom = int((rect.position.y + rect.size.y) * tile_size.y)
	else:
		# Si no encuentra el suelo, usa el valor por defecto
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = level_size.x
		camera.limit_bottom = level_size.y

	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.position.y = -32
	player.add_child(camera)

func _spawn_ghosts() -> void:
	# Los personajes que murieron antes aparecen como fantasmas en el nivel
	var spawns := $GhostSpawns.get_children()
	var i := 0
	for dead_id in GameData.dead_characters:
		if dead_id == player.character_id or ghost_scene == null or spawns.is_empty():
			continue
		var ghost: CharacterBody2D = ghost_scene.instantiate()
		ghost.character_id = dead_id
		ghost.position = spawns[i % spawns.size()].position
		add_child(ghost)
		i += 1

func _on_collectible_collected(_id: String) -> void:
	hud.show_message("Encontraste una fresa extraña... (%d/2)" % GameData.found_collectibles.size(), 3.0)

func _on_hidden_zone_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		create_tween().tween_property(hidden_cover, "modulate:a", 0.25, 0.3)

func _on_hidden_zone_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		create_tween().tween_property(hidden_cover, "modulate:a", 1.0, 0.3)
