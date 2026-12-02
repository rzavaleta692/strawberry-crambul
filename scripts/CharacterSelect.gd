extends Control
# Selección de personaje (como en la propuesta: tarjetas con "Jugar" y "Hoja")
# Los personajes muertos ya no se pueden elegir: solo se ve su cuerpo y su hoja.

const HEART_FULL := preload("res://assets/sprites/ui/heart_full.png")
const HEART_EMPTY := preload("res://assets/sprites/ui/heart_empty.png")

# Los textos de la Hoja están en scripts/CharacterSheet.gd (escena aparte)
const Sheet := preload("res://scripts/CharacterSheet.gd")
const CHARACTERS := Sheet.CHARACTERS

# Qué tarjeta corresponde a qué personaje; Card3 y Card4 están "Por definir"
const CARD_IDS := {"Card1": "character1", "Card2": "character2", "Card5": "secret"}

@onready var cards: HBoxContainer = $Cards
@onready var status_label: Label = $StatusLabel

func _ready() -> void:
	if GameData.all_dead():
		SceneManager.go_to_bad_ending()
		return
	AudioManager.play_music("menu")
	_refresh_ui()

func _refresh_ui() -> void:
	# El personaje secreto solo aparece cuando se desbloquea
	cards.get_node("Card5").visible = GameData.secret_unlocked
	var first_focus: Button = null
	for card_name in CARD_IDS:
		var id: String = CARD_IDS[card_name]
		var card: Control = cards.get_node(card_name)
		var dead := GameData.is_dead(id)
		card.get_node("Portrait").texture = _portrait(id, dead)
		card.get_node("NameLabel").text = CHARACTERS[id]["name"]
		_show_hearts(card, id, dead)
		var play: Button = card.get_node("PlayButton")
		# Muerto: ya no se puede jugar, solo ver su hoja
		play.visible = not dead
		if not play.pressed.is_connected(_on_play_pressed):
			play.pressed.connect(_on_play_pressed.bind(id))
			card.get_node("SheetButton").pressed.connect(_on_sheet_pressed.bind(id))
		if first_focus == null and not dead and card.visible:
			first_focus = play

	# Mostrar coleccionables encontrados
	var col := GameData.found_collectibles.size()
	status_label.text = "Fresas encontradas: %d/2" % col
	if first_focus:
		first_focus.grab_focus()

func _show_hearts(card: Control, id: String, dead: bool) -> void:
	# Corazones que le quedan en su intento, en la esquina del retrato
	var box: HBoxContainer = card.get_node_or_null("Hearts")
	if box == null:
		box = HBoxContainer.new()
		box.name = "Hearts"
		box.position = Vector2(74, 14)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 1)
		card.add_child(box)
		for i in GameData.MAX_LIVES:
			var heart := TextureRect.new()
			heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			heart.custom_minimum_size = Vector2(10, 9)
			heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(heart)
	box.visible = not dead
	var lives := GameData.get_lives(id)
	for i in box.get_child_count():
		box.get_child(i).texture = HEART_FULL if i < lives else HEART_EMPTY

func _portrait(id: String, dead: bool) -> AtlasTexture:
	return Sheet.portrait(id, dead)

func _on_play_pressed(id: String) -> void:
	SceneManager.current_character = id
	if id == "character2":
		SceneManager.go_to_level2()
	else:
		SceneManager.go_to_level1()

func _on_sheet_pressed(id: String) -> void:
	SceneManager.go_to_character_sheet(id)

func _on_back_button_pressed() -> void:
	SceneManager.go_to_main_menu()
