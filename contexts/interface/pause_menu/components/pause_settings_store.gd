class_name PauseSettingsStore
extends RefCounted

const DEFAULT_PATH := "user://settings.cfg"
const VIDEO_SECTION := "video"
const WORLD_SECTION := "world"
const WINDOW_MODE_KEY := "window_mode"
const ENTITY_ENABLED_KEY := "entity_enabled"
const GENERAL_SECTION := "general"
const LANGUAGE_KEY := "language"

var window_mode := WindowModeSettings.Option.FULLSCREEN
var hunter_selected := false
var entity_enabled := true
var language := GameLanguage.Language.PORTUGUESE


static func load_from(path: String = DEFAULT_PATH) -> PauseSettingsStore:
	var store := PauseSettingsStore.new()
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return store
	var saved_mode: int = int(
		config.get_value(VIDEO_SECTION, WINDOW_MODE_KEY, int(WindowModeSettings.Option.FULLSCREEN))
	)
	var option_count := WindowModeSettings.OPTION_LABELS.size()
	if saved_mode >= 0 and saved_mode < option_count:
		store.window_mode = saved_mode as WindowModeSettings.Option
	store.hunter_selected = bool(config.get_value(WORLD_SECTION, "hunter_selected", false))
	store.entity_enabled = bool(config.get_value(WORLD_SECTION, ENTITY_ENABLED_KEY, true))
	store.language = _saved_language(config)
	return store


static func _saved_language(config: ConfigFile) -> GameLanguage.Language:
	var portuguese := int(GameLanguage.Language.PORTUGUESE)
	var saved_language := int(config.get_value(GENERAL_SECTION, LANGUAGE_KEY, portuguese))
	var language_count := GameLanguage.OPTION_LABELS.size()
	if saved_language < 0:
		return GameLanguage.Language.PORTUGUESE
	if saved_language >= language_count:
		return GameLanguage.Language.PORTUGUESE
	return saved_language as GameLanguage.Language


func save_to(path: String = DEFAULT_PATH) -> Error:
	var config := ConfigFile.new()
	config.set_value(VIDEO_SECTION, WINDOW_MODE_KEY, int(window_mode))
	config.set_value(WORLD_SECTION, "hunter_selected", hunter_selected)
	config.set_value(WORLD_SECTION, ENTITY_ENABLED_KEY, entity_enabled)
	config.set_value(GENERAL_SECTION, LANGUAGE_KEY, int(language))
	return config.save(path)
