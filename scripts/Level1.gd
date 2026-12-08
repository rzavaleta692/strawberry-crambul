extends Node2D
# Nivel 1 — Plataformas 2D lateral (entorno rural)
# Recorrido de plataformas con paraguas, prolongado desde la versión estable.

@export var character1_scene: PackedScene
@export var secret_scene: PackedScene
@export var ghost_scene: PackedScene
## Tamaño del nivel en pixeles (límites de la cámara)
@export var level_size := Vector2i(26240, 2048)
@export var level_top := -512
@export var bridge_view_offset := 600.0
const INTRO_TEXT := "Entrega tu carta de confesión a la carpintera que vive en la colina."
const BRIDGE_TEXTS := [
	"A lo lejos se ve la casa de la carpintera...",
	"Pero el puente colgante... ha desaparecido.",
	"No hay forma de cruzar.",
]

var player: CharacterBody2D = null
var camera: Camera2D = null
var _bridge_seen := false
@onready var hud: CanvasLayer = $HUD
@onready var hidden_cover: TileMapLayer = $HiddenCover

func _ready() -> void:
	_complete_video_cliff_section()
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

func _complete_video_cliff_section() -> void:
	# El terreno de esta parte llega hasta el fondo y continúa con las cuatro
	# plataformas escalonadas que se ven en el recorrido del video.
	var ground: TileMapLayer = $Ground
	_extend_soil_to_level_bottom(ground, 0, 50)
	_extend_soil_to_level_bottom(ground, 150, 171)
	# Tablones que faltan en el tramo señalado en el editor, siguiendo las dos
	# marcas rojas de la captura.
	_add_video_platform(ground, 220, 13, 6)
	_add_video_platform(ground, 237, 15, 4)
	# En la salida final, las plataformas originales quedan separadas por casi
	# media pantalla. Intercalamos apoyos siguiendo la misma subida para que el
	# siguiente salto siempre quede visible y al alcance.
	_add_video_platform(ground, 723, 19, 4)
	_add_video_platform(ground, 737, 16, 4)
	_add_video_platform(ground, 751, 12, 4)
	_add_video_platform(ground, 765, 8, 4)
	_add_video_platform(ground, 779, 9, 4)

	# El tablón donde llega el jugador está en (5408, 160). Ponemos la salida
	# inmediatamente a su derecha y 64 px arriba; el siguiente tablón se enlaza
	# con solape para que la ruta ascendente sea visible y alcanzable.
	_add_video_platform(ground, 171, 10, 3)
	# Escalones ascendentes pegados a la columna: los intentos anteriores quedaron
	# debajo de la ruta. Cada salto sube 64 px y el último llega a la repisa.
	_add_video_platform(ground, 172, 8, 3)
	_add_video_platform(ground, 172, 6, 3)
	_add_video_platform(ground, 172, 4, 3)
	_add_video_platform(ground, 173, 3, 4)
	_add_video_platform(ground, 175, 2, 4)

	# Completa el escalón de tierra bajo la bajada, sin cubrir el hueco del salto.
	for x in [150, 151]:
		ground.set_cell(Vector2i(x, 12), 0, Vector2i(0, 0))
		for y in range(13, 20):
			ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 0))

func _extend_soil_to_level_bottom(ground: TileMapLayer, start_x: int, end_x: int) -> void:
	for x in range(start_x, end_x):
		var bottom_cell := Vector2i(x, 19)
		if ground.get_cell_source_id(bottom_cell) == -1:
			continue
		for y in range(20, 36):
			ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 0))

func _add_video_platform(ground: TileMapLayer, start_cell_x: int, cell_y: int, width_cells: int) -> void:
	for x in range(start_cell_x, start_cell_x + width_cells):
		ground.set_cell(Vector2i(x, cell_y), 0, Vector2i(2, 0))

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
		camera.limit_top = level_top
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

func _on_bridge_trigger_body_entered(body: Node) -> void:
	if _bridge_seen or not body.is_in_group("player"):
		return
	_bridge_seen = true
	player.controls_enabled = false
	AudioManager.stop_music(1.5)
	AudioManager.play_sfx("bridge")
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(camera, "offset:x", bridge_view_offset, 2.0)
	await tween.finished
	for text in BRIDGE_TEXTS:
		await hud.show_message(text, 2.5)
	tween = create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(camera, "offset:x", 0.0, 1.5)
	await tween.finished
	player.controls_enabled = true
	AudioManager.play_music("level1", 2.0)
