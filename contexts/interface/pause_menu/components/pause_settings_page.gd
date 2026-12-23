class_name PauseSettingsPage
extends HBoxContainer

signal back_requested
signal window_mode_stepped(delta: int)
signal language_stepped(delta: int)
signal entity_kind_changed
signal entity_toggled
signal description_hovered(text: String)

enum Tab { VIDEO, WORLD, GENERAL }

const SIDE_COLUMN_WIDTH := 220.0

var _current_tab := Tab.VIDEO
var _general_tab_button: Button
var _video_tab_button: Button
var _world_tab_button: Button
var _general_table: VBoxContainer
var _video_table: VBoxContainer
var _world_table: VBoxContainer
var _language_row: PauseSettingsRow
var _window_mode_row: PauseSettingsRow
var _kind_row: PauseSettingsRow
var _entity_row: PauseSettingsRow


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 64)
	_build_side_column()
	_build_tables()
	select_tab(Tab.VIDEO)


func hide_entity_tab() -> void:
	_world_tab_button.hide()


func select_tab(tab: Tab) -> void:
	if tab == Tab.WORLD and not _world_tab_button.visible:
		return
	_current_tab = tab
	if _video_table == null:
		return
	_general_table.visible = tab == Tab.GENERAL
	_video_table.visible = tab == Tab.VIDEO
	_world_table.visible = tab == Tab.WORLD
	_update_tab_button_colors()


func current_tab() -> Tab:
	return _current_tab


func set_selected_window_mode(option_index: int) -> void:
	if _window_mode_row == null:
		return
	if option_index < 0 or option_index >= WindowModeSettings.OPTION_LABELS.size():
		return
	_window_mode_row.set_value_text(WindowModeSettings.OPTION_LABELS[option_index])


func set_selected_language(language: GameLanguage.Language) -> void:
	if _language_row == null:
		return
	_language_row.set_value_text(GameLanguage.OPTION_LABELS[int(language)])


func set_hunter(selected: bool) -> void:
	_kind_row.set_value_text("Hunter (Orion)" if selected else "Vulto")


func set_entity_state(available: bool, enabled: bool) -> void:
	if _entity_row == null:
		return
	_kind_row.set_row_disabled(not available)
	_entity_row.set_row_disabled(not available)
	if not available:
		_entity_row.set_value_text("Indisponível")
		return
	var state_text := "Ativada" if enabled else "Desativada"
	_entity_row.set_value_text(state_text)


func _build_side_column() -> void:
	var left_column := VBoxContainer.new()
	left_column.custom_minimum_size = Vector2(SIDE_COLUMN_WIDTH, 0.0)
	left_column.add_theme_constant_override("separation", 6)
	add_child(left_column)

	_general_tab_button = _make_tab_button("Geral", "Idioma e opções gerais do jogo.", Tab.GENERAL)
	left_column.add_child(_general_tab_button)

	_video_tab_button = _make_tab_button("Vídeo", "Configurações de tela e janela.", Tab.VIDEO)
	left_column.add_child(_video_tab_button)

	_world_tab_button = _make_tab_button("Mundo", "Configurações da entidade.", Tab.WORLD)
	left_column.add_child(_world_tab_button)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 18.0)
	left_column.add_child(spacer)

	var back_button := Button.new()
	back_button.text = "Voltar"
	PauseMenuStyle.apply_menu_button_style(back_button)
	back_button.pressed.connect(_on_back_pressed)
	back_button.mouse_entered.connect(_emit_description.bind("Voltar para o menu de pausa."))
	left_column.add_child(back_button)


func _build_tables() -> void:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(stack)

	_general_table = _make_table(stack)
	_language_row = PauseSettingsRow.new()
	_language_row.setup_selector(
		"Idioma", GameLanguage.OPTION_LABELS[0], "Troca o idioma do jogo entre Português e Inglês."
	)
	_language_row.stepped.connect(_on_language_stepped)
	_language_row.hovered.connect(_emit_description)
	_general_table.add_child(_language_row)
	_general_table.add_child(PauseMenuStyle.make_divider())

	_video_table = _make_table(stack)
	_window_mode_row = PauseSettingsRow.new()
	_window_mode_row.setup_selector(
		"Modo de tela",
		WindowModeSettings.OPTION_LABELS[0],
		"Alterna entre Tela cheia, Janela maximizada e Janela."
	)
	_window_mode_row.stepped.connect(_on_window_mode_stepped)
	_window_mode_row.hovered.connect(_emit_description)
	_video_table.add_child(_window_mode_row)
	_video_table.add_child(PauseMenuStyle.make_divider())

	_world_table = _make_table(stack)
	_entity_row = PauseSettingsRow.new()
	_entity_row.setup_selector("Entidade", "Ativada", "Habilita ou desabilita a entidade no mapa.")
	_entity_row.stepped.connect(_on_entity_stepped)
	_entity_row.hovered.connect(_emit_description)
	_world_table.add_child(_entity_row)
	_world_table.add_child(PauseMenuStyle.make_divider())

	_kind_row = PauseSettingsRow.new()
	_kind_row.setup_selector(
		"Tipo de entidade", "Vulto", "Escolha entre o Vulto e o Hunter do Orion."
	)
	_kind_row.stepped.connect(func(_step: int) -> void: entity_kind_changed.emit())
	_kind_row.hovered.connect(_emit_description)
	_world_table.add_child(_kind_row)
	_world_table.add_child(PauseMenuStyle.make_divider())


func _make_table(parent: VBoxContainer) -> VBoxContainer:
	var table := VBoxContainer.new()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.add_theme_constant_override("separation", 0)
	table.add_child(PauseMenuStyle.make_divider())
	parent.add_child(table)
	return table


func _make_tab_button(title: String, description: String, tab: Tab) -> Button:
	var button := Button.new()
	button.text = title
	PauseMenuStyle.apply_menu_button_style(button)
	button.pressed.connect(select_tab.bind(tab))
	button.mouse_entered.connect(_emit_description.bind(description))
	return button


func _update_tab_button_colors() -> void:
	_set_tab_active(_general_tab_button, _current_tab == Tab.GENERAL)
	_set_tab_active(_video_tab_button, _current_tab == Tab.VIDEO)
	_set_tab_active(_world_tab_button, _current_tab == Tab.WORLD)


func _set_tab_active(button: Button, active: bool) -> void:
	if button == null:
		return
	var color := PauseMenuStyle.TEXT_BRIGHT if active else PauseMenuStyle.TEXT_MUTED
	button.add_theme_color_override("font_color", color)


func _emit_description(text: String) -> void:
	description_hovered.emit(text)


func _on_back_pressed() -> void:
	back_requested.emit()


func _on_window_mode_stepped(delta: int) -> void:
	window_mode_stepped.emit(delta)


func _on_language_stepped(delta: int) -> void:
	language_stepped.emit(delta)


func _on_entity_stepped(_delta: int) -> void:
	entity_toggled.emit()
