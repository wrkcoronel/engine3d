extends TestCase

const MENU_SCENE := "res://contexts/interface/pause_menu/pause_menu.tscn"
const TEST_SETTINGS_PATH := "user://test_language_settings.cfg"


func test_english_translation_covers_menu_texts() -> void:
	var translation := GameLanguage.english_translation()
	assert_eq(translation.locale, "en", "traducao em ingles")
	assert_eq(String(translation.get_message("Jogar")), "Play", "Jogar vira Play")
	assert_eq(String(translation.get_message("Idioma")), "Language", "Idioma vira Language")
	assert_eq(String(translation.get_message("Tela cheia")), "Fullscreen", "modo de tela traduzido")


func test_texts_outside_the_menu_have_english() -> void:
	var english_texts := GameLanguageTexts.ENGLISH
	assert_true(english_texts.has(MotelBoundary.WARNING_TEXT), "aviso da borda do motel")
	assert_true(english_texts.has("RECEPCAO"), "placa da recepcao")
	assert_true(english_texts.has("ultimos eventos:"), "tela da telemetria")


func test_apply_switches_the_game_text() -> void:
	GameLanguage.apply(GameLanguage.Language.ENGLISH)
	assert_eq(String(TranslationServer.translate("Sair")), "Quit", "em ingles mostra Quit")
	GameLanguage.apply(GameLanguage.Language.PORTUGUESE)
	assert_eq(String(TranslationServer.translate("Sair")), "Sair", "em portugues mostra Sair")


func test_wrapped_cycles_between_the_two_languages() -> void:
	assert_eq(GameLanguage.wrapped(1), GameLanguage.Language.ENGLISH, "segundo e ingles")
	assert_eq(GameLanguage.wrapped(2), GameLanguage.Language.PORTUGUESE, "depois volta")
	assert_eq(GameLanguage.wrapped(-1), GameLanguage.Language.ENGLISH, "para tras tambem")


func test_store_saves_and_loads_the_language() -> void:
	var store := PauseSettingsStore.new()
	store.language = GameLanguage.Language.ENGLISH
	store.save_to(TEST_SETTINGS_PATH)
	var loaded := PauseSettingsStore.load_from(TEST_SETTINGS_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	assert_eq(loaded.language, GameLanguage.Language.ENGLISH, "guarda o ingles")
	var fresh := PauseSettingsStore.new()
	assert_eq(fresh.language, GameLanguage.Language.PORTUGUESE, "comeca em portugues")


func test_menu_steps_the_language() -> void:
	var menu := (load(MENU_SCENE) as PackedScene).instantiate() as PauseMenu
	spawn(menu)
	assert_eq(TranslationServer.get_locale(), "pt_BR", "abre em portugues")
	menu.step_language(1)
	assert_eq(TranslationServer.get_locale(), "en", "o jogo fica em ingles")
	menu.step_language(1)
	assert_eq(TranslationServer.get_locale(), "pt_BR", "o jogo volta para portugues")
