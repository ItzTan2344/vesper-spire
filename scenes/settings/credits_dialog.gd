class_name CreditsDialog
extends AcceptDialog
## Everyone whose work is in the game, with the licence notices those works ask for.
## Keep in step with CREDITS.md.

const OGA := "https://opengameart.org/content/"
const CC_BY := "https://creativecommons.org/licenses/by/3.0/"
## Title, source page on OpenGameArt.
const MUSIC := [
	[
		"Memories of a Lost Autumn",
		"memories-of-a-lost-autumn-rpg-orchestral-essentials-conversation-music",
	],
	["The Tread of War", "the-tread-of-war-rpg-orchestral-essentials-military-music"],
	["A Slave To No One", "a-slave-to-no-one-rpg-orchestral-essentials-boss-music"],
]
## Artist, then their packs as title and source page on OpenGameArt.
const SOUNDS := {
	"Kenney":
	[
		["Interface Sounds", "interface-sounds"],
		["50 RPG sound effects", "50-rpg-sound-effects"],
		["54 Casino sound effects", "54-casino-sound-effects-cards-dice-chips"],
	],
	"rubberduck":
	[
		["80 CC0 RPG SFX", "80-cc0-rpg-sfx"],
		["40 CC0 water / splash / slime SFX", "40-cc0-water-splash-slime-sfx"],
	],
	"qubodup":
	[
		["Swish", "swish-bamboo-stick-weapon-swhoshes"],
		["Punch", "punch"],
		["20 Rustles of dry leaves", "20-rustles-dry-leaves"],
		["Dull explosion", "dull-explosion"],
	],
	"artisticdude":
	[["Swishes Sound Pack", "swishes-sound-pack"], ["RPG Sound Pack", "rpg-sound-pack"]],
	"Ogrebane": [["Teleport Spell", "teleport-spell"], ["Ghost", "ghost"]],
	"themightyglider": [["Catching fire", "catching-fire"]],
	"pauliuw": [["Explosion somewhere far", "explosion-somewhere-far"]],
	"cinameng": [["rumble fx", "rumble-fx"]],
	"IgnasD": [["Wind", "wind"]],
	"transitking": [["Water waves", "water-waves"]],
}


func _init() -> void:
	name = "Credits"
	title = "Credits"
	ok_button_text = "Close"
	min_size = Vector2i(760, 560)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.focus_mode = Control.FOCUS_ALL  # So the arrow keys scroll it.
	text.add_theme_font_size_override("normal_font_size", 17)
	text.text = _credits()
	text.meta_clicked.connect(func(url: Variant) -> void: OS.shell_open(str(url)))
	add_child(text)


static func _credits() -> String:
	var lines := PackedStringArray(
		[_heading("Music"), "Composed by Jonathan Shaw (www.jshaw.co.uk)"]
	)
	for piece: Array in MUSIC:
		lines.append('    "%s"' % _link(piece[0], OGA + piece[1]))
	lines.append("Licensed under %s. Trimmed to loop, volume lowered." % _link("CC BY 3.0", CC_BY))

	lines.append(_heading("Sound effects"))
	lines.append("Layered and edited from recordings released into the public domain (CC0) by:")
	for artist: String in SOUNDS:
		var packs: Array = SOUNDS[artist].map(
			func(pack: Array) -> String: return _link(pack[0], OGA + pack[1])
		)
		lines.append("    %s: %s" % [artist, ", ".join(packs)])

	var ofl := _link("SIL Open Font License 1.1", "https://openfontlicense.org")
	lines.append(_heading("Fonts"))
	lines.append(
		"%s by Ana Sanfelippo" % _link("Almendra", "https://fonts.google.com/specimen/Almendra")
	)
	lines.append(
		(
			"%s by The Barlow Project Authors"
			% _link("Barlow Semi Condensed", "https://github.com/jpt/barlow")
		)
	)
	lines.append("Both licensed under the %s." % ofl)

	lines.append(_heading("Visual effects"))
	lines.append(
		(
			"%s by haowg, MIT License, modified"
			% _link("Godot VFX Library", "https://github.com/haowg/GODOT-VFX-LIBRARY")
		)
	)

	lines.append(_heading("Card art"))
	lines.append("Original artwork drawn for this game with AI tools.")

	lines.append(_heading("Engine"))
	lines.append("Made with %s, MIT License" % _link("Godot Engine", "https://godotengine.org"))

	lines.append(_heading("MIT License"))
	lines.append("Godot VFX Library: Copyright (c) 2024 Godot VFX Library")
	lines.append("Godot Engine: " + Engine.get_license_text().strip_edges())
	return "\n".join(lines)


static func _heading(text: String) -> String:
	return "\n[font_size=22][color=#%s]%s[/color][/font_size]" % [Palette.GOLD.to_html(false), text]


static func _link(text: String, url: String) -> String:
	return "[url=%s]%s[/url]" % [url, text]
