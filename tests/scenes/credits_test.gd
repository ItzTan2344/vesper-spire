extends GdUnitTestSuite

const H := preload("res://tests/scenes/scene_helpers.gd")


func test_settings_credits_name_the_composer_and_every_track() -> void:
	var runner := scene_runner("res://scenes/settings/settings.tscn")
	H.button_starting(runner.scene(), "Music, sound").pressed.emit()
	var dialog: CreditsDialog = runner.scene().get("_credits")
	assert_bool(dialog.visible).is_true()
	var text: RichTextLabel = dialog.find_children("*", "RichTextLabel", true, false)[0]
	var shown := text.get_parsed_text()
	for credit: String in ["Jonathan Shaw", "CC BY 3.0", "Kenney", "Ana Sanfelippo", "haowg"]:
		assert_str(shown).contains(credit)
	for piece: Array in CreditsDialog.MUSIC:
		assert_str(shown).contains(piece[0])
