extends GdUnitTestSuite
## Which transition plays between two screens (Update 079). The motion itself never runs headless.

const HUB := SideMenu.HUB
const MISSIONS := "res://scenes/missions/missions.tscn"
const SUMMON := "res://scenes/summon/summon.tscn"


func test_each_kind_of_move_has_its_own_transition() -> void:
	assert_int(RoomChange.kind_for(HUB, MISSIONS)).is_equal(RoomChange.Kind.DEAL)
	assert_int(RoomChange.kind_for(MISSIONS, HUB)).is_equal(RoomChange.Kind.RETURN)
	assert_int(RoomChange.kind_for(MISSIONS, SUMMON)).is_equal(RoomChange.Kind.WALL)
	assert_int(RoomChange.kind_for(HUB, RoomChange.BATTLE)).is_equal(RoomChange.Kind.DOORS)
	assert_int(RoomChange.kind_for(RoomChange.BATTLE, HUB)).is_equal(RoomChange.Kind.DOORS)


func test_every_menu_room_has_a_color_and_icon() -> void:
	for link: Array in SideMenu.LINKS:
		var room := RoomChange.room_of(link[1])
		assert_str(String(room)).is_equal(String(link[0]))
		assert_bool(Palette.ROOMS.has(room)).is_true()


func test_screens_change_at_once_without_a_display_or_effects() -> void:
	assert_bool(GameState.animated()).is_false()
