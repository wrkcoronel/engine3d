extends TestCase

const GUN_SCENE := "res://contexts/equipment/weapons/gun.tscn"
const TAKES_PER_WEAPON := 3


func test_every_weapon_alternates_between_recorded_shots() -> void:
	var gun := (load(GUN_SCENE) as PackedScene).instantiate()
	for stats: WeaponStats in WeaponCatalog.all():
		var player := gun.get_node(stats.model_name + "/ShotSound") as AudioStreamPlayer
		var takes := player.stream as AudioStreamRandomizer
		assert_eq(takes.streams_count, TAKES_PER_WEAPON, "tomadas de " + stats.model_name)
		for take: int in takes.streams_count:
			assert_true(takes.get_stream(take) != null, "tomada carregada")
	gun.free()


func test_reload_sound_covers_the_whole_reload() -> void:
	for stats: WeaponStats in WeaponCatalog.all():
		if stats.loads_shell_by_shell():
			continue
		var sound := GunSounds.RELOAD_SOUNDS[stats.action] as AudioStream
		var extra_time := sound.get_length() - stats.reload_time
		assert_true(extra_time >= 0.0, "som nao acaba antes: " + stats.model_name)
		assert_true(extra_time < 0.5, "som nao sobra demais: " + stats.model_name)
