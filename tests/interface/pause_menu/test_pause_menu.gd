extends TestCase

const GAME_SCENE := "res://tests/support/small_game.tscn"
const MENU_SCENE := "res://contexts/interface/pause_menu/pause_menu.tscn"


func _spawn_game() -> Node3D:
	var game := (load(GAME_SCENE) as PackedScene).instantiate() as Node3D
	spawn(game)
	await tree.process_frame
	await tree.process_frame
	return game


func test_esc_toggles_pause_menu_and_tree_pause() -> void:
	var game := await _spawn_game()
	var menu := game.get_node("PauseMenu") as PauseMenu
	assert_true(not menu.is_open(), "comeca fechado")
	assert_true(not tree.paused, "jogo comeca despausado")

	menu.toggle_menu()
	assert_true(menu.is_open(), "abre ao alternar")
	assert_true(tree.paused, "pausa o jogo quando abre")
	assert_true(not menu.is_settings_open(), "configuracoes comecam recolhidas")

	menu.toggle_settings()
	assert_true(menu.is_settings_open(), "abre painel de configuracoes")
	assert_eq(menu.current_settings_tab(), PauseSettingsPage.Tab.VIDEO, "abre na aba Video")

	menu.select_settings_tab(PauseSettingsPage.Tab.WORLD)
	assert_eq(menu.current_settings_tab(), PauseSettingsPage.Tab.WORLD, "troca para aba Mundo")

	menu.handle_escape()
	assert_true(menu.is_open(), "esc nas configuracoes volta para a pausa")
	assert_true(not menu.is_settings_open(), "configuracoes fecham ao apertar esc")

	menu.handle_escape()
	assert_true(not menu.is_open(), "esc na pausa fecha o menu")
	assert_true(not tree.paused, "despausa o jogo ao fechar")


func test_stepping_window_mode_cycles_through_options() -> void:
	var game := await _spawn_game()
	var menu := game.get_node("PauseMenu") as PauseMenu
	assert_eq(
		menu.current_window_option(), WindowModeSettings.Option.FULLSCREEN, "comeca em tela cheia"
	)
	menu.step_window_mode(1)
	assert_eq(
		menu.current_window_option(),
		WindowModeSettings.Option.MAXIMIZED,
		"avanca para janela maximizada"
	)
	menu.step_window_mode(1)
	assert_eq(
		menu.current_window_option(), WindowModeSettings.Option.WINDOWED, "avanca para janela"
	)
	menu.step_window_mode(1)
	assert_eq(
		menu.current_window_option(),
		WindowModeSettings.Option.FULLSCREEN,
		"volta para tela cheia no fim do ciclo"
	)


func test_disabling_entity_hides_and_stops_it() -> void:
	var game := await _spawn_game()
	var menu := game.get_node("PauseMenu") as PauseMenu
	var entity := game.get_node("Entity") as SpectralEntity
	assert_true(entity.is_entity_enabled(), "entidade comeca ativa")

	menu.open_menu()
	menu.set_entity_enabled(false)
	assert_true(not entity.is_entity_enabled(), "entidade fica desativada")
	assert_true(not entity.visible, "entidade fica invisivel")
	assert_true(not entity.is_physics_processing(), "entidade para de processar")

	menu.set_entity_enabled(true)
	assert_true(entity.is_entity_enabled(), "entidade volta ativa")
	assert_true(entity.visible, "entidade volta visivel")
	assert_true(entity.is_physics_processing(), "entidade volta a processar")
	menu.close_menu()


func test_pause_menu_works_without_entity() -> void:
	var game := await _spawn_game()
	game.get_node("Entity").free()
	await tree.process_frame

	var menu := game.get_node("PauseMenu") as PauseMenu
	menu.open_menu()
	menu.set_entity_enabled(false)
	menu.close_menu()
	assert_true(not menu.is_open(), "fecha menu mesmo sem entidade")
	assert_true(not tree.paused, "nao deixa o jogo travado pausado")


func test_entity_kind_switches_between_vulto_and_hunter() -> void:
	var game := await _spawn_game()
	var menu := game.get_node("PauseMenu") as PauseMenu
	var entity := game.get_node("Entity") as SpectralEntity
	var body := entity.get_node("Body") as EntityBody
	menu.toggle_menu()
	menu.toggle_settings()
	menu.select_settings_tab(PauseSettingsPage.Tab.WORLD)
	var page := menu.find_children("*", "PauseSettingsPage", true, false)[0] as PauseSettingsPage
	assert_true(body._vulto.visible, "Vulto é a opção inicial")
	page._kind_row.stepped.emit(1)
	assert_true(body._hunter.visible and not body._vulto.visible, "troca pelo Hunter")
	page._kind_row.stepped.emit(-1)
	assert_true(body._vulto.visible and not body._hunter.visible, "retorna ao Vulto")
	menu.close_menu()


func test_restart_button_asks_for_a_new_game_and_unpauses() -> void:
	var game := await _spawn_game()
	var menu := game.get_node("PauseMenu") as PauseMenu
	var requests: Array[bool] = []
	menu.restart_requested.connect(func() -> void: requests.append(true))
	menu.open_menu()
	assert_true(_is_button_visible(menu, "Reiniciar o jogo"), "opcao aparece na pausa")
	_press_button(menu, "Reiniciar o jogo")
	assert_eq(requests.size(), 1, "pede para recomecar")
	assert_true(not menu.is_open(), "fecha o menu")
	assert_true(not tree.paused, "nao recomeca pausado")


func test_menu_without_entity_options_hides_the_world_tab() -> void:
	var menu := (load(MENU_SCENE) as PackedScene).instantiate() as PauseMenu
	menu.has_entity_options = false
	spawn(menu)
	menu.open_menu()
	menu.toggle_settings()
	assert_true(not _is_button_visible(menu, "Mundo"), "sem aba Mundo")
	assert_true(_is_button_visible(menu, "Vídeo"), "aba Video continua")
	assert_true(_is_button_visible(menu, "Geral"), "aba Geral continua")
	menu.select_settings_tab(PauseSettingsPage.Tab.WORLD)
	assert_eq(menu.current_settings_tab(), PauseSettingsPage.Tab.VIDEO, "nao abre aba escondida")
	menu.close_menu()


func _is_button_visible(menu: PauseMenu, text: String) -> bool:
	for node: Node in menu.find_children("*", "Button", true, false):
		var button := node as Button
		if button.text == text:
			return button.is_visible_in_tree()
	return false


func _press_button(menu: PauseMenu, text: String) -> void:
	for node: Node in menu.find_children("*", "Button", true, false):
		var button := node as Button
		if button.text == text:
			button.pressed.emit()
