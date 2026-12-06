class_name GameLanguage
extends RefCounted

enum Language { PORTUGUESE, ENGLISH }

const OPTION_LABELS: Array[String] = ["Português (Brasil)", "English"]
const LOCALES: Array[String] = ["pt_BR", "en"]
const PORTUGUESE_LOCALE := "pt_BR"
const ENGLISH_LOCALE := "en"

static var _translations_registered := false


static func apply(language: Language) -> void:
	_register_translations_once()
	var locale := LOCALES[int(language)]
	TranslationServer.set_locale(locale)


static func wrapped(option_index: int) -> Language:
	var wrapped_index := posmod(option_index, OPTION_LABELS.size())
	return wrapped_index as Language


static func english_translation() -> Translation:
	var translation := Translation.new()
	translation.locale = ENGLISH_LOCALE
	var english_texts := GameLanguageTexts.ENGLISH
	for portuguese_text: String in english_texts:
		var english_text := english_texts[portuguese_text] as String
		translation.add_message(portuguese_text, english_text)
	return translation


static func portuguese_translation() -> Translation:
	var translation := Translation.new()
	translation.locale = PORTUGUESE_LOCALE
	for portuguese_text: String in GameLanguageTexts.ENGLISH:
		translation.add_message(portuguese_text, portuguese_text)
	return translation


static func _register_translations_once() -> void:
	if _translations_registered:
		return
	TranslationServer.add_translation(portuguese_translation())
	TranslationServer.add_translation(english_translation())
	_translations_registered = true
