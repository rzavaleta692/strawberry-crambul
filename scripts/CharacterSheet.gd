extends Control
# Hoja del personaje — escena propia (scenes/ui/CharacterSheet.tscn).
# Se abre desde la selección con el botón "Hoja" y "Volver" regresa a la selección.
# Aquí están los textos de cada personaje; la selección los usa para el nombre y el retrato.

const FRAME_IDLE := 0
const FRAME_WIDTH := 48

# Nombre, habilidad y breve historia de cada personaje.
# El diseño y la personalidad definitivos están pendientes por el equipo.
const CHARACTERS := {
	"character1": {
		"name": "Personaje 1",
		"ability": "Vuelo temporal con su paraguas.",
		"story": "Lleva su carta de confesión bien guardada. Quiere ser el primero en llegar a la colina de la carpintera.",
		"sheet": "res://assets/sprites/characters/character1.png",
	},
	"character2": {
		"name": "Personaje 2",
		"ability": "Ataques a distancia.",
		"story": "No deja que nada ni nadie se interponga entre su carta y la carpintera.",
		"sheet": "res://assets/sprites/characters/character2.png",
	},
	"secret": {
		"name": "Carpintera",
		"ability": "???",
		"story": "Conoce los secretos del puente mejor que nadie.",
		"sheet": "res://assets/sprites/characters/character_secret.png",
	},
}

## Retrato del personaje: primer cuadro, o el último (muerto) si ya murió.
static func portrait(id: String, dead: bool) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = load(CHARACTERS[id]["sheet"])
	# El cuadro de muerto es siempre el último de la hoja, así no se rompe
	# si cambia el número de cuadros
	var last_frame: int = tex.atlas.get_width() / FRAME_WIDTH - 1
	tex.region = Rect2((last_frame if dead else FRAME_IDLE) * FRAME_WIDTH, 0, FRAME_WIDTH, 64)
	return tex

func _ready() -> void:
	AudioManager.play_music("menu")
	var id := SceneManager.sheet_character
	if not CHARACTERS.has(id):
		id = "character1"
	var data: Dictionary = CHARACTERS[id]
	var dead := GameData.is_dead(id)
	$Sheet/Portrait.texture = portrait(id, dead)
	$Sheet/Info/VBox/NameLabel.text = "Nombre: " + data["name"]
	$Sheet/Info/VBox/AbilityLabel.text = "Habilidad: " + data["ability"] \
		+ ("" if dead else "\nVidas: %d/%d" % [GameData.get_lives(id), GameData.MAX_LIVES])
	$Sheet/Info/VBox/StoryLabel.text = \
		"Tuvo su oportunidad." if dead else "Breve historia: " + data["story"]
	$Sheet/CloseButton.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_close_pressed()

func _on_close_pressed() -> void:
	SceneManager.go_to_character_select()
