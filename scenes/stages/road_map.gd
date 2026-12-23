class_name RoadMap
extends Control
## A chapter as a road through its landscape, with one medallion per stage. Every chapter theme
## has its own road and foreground; the skyline is the chapter's battle scenery.

signal stage_picked(stage: StageData)

## The area the roads below are drawn for. They stretch with the control.
const BASE := Vector2(815, 720)
const SCENERY_SIZE := Vector2(2304, 320)
const MOON_GATE := preload("res://assets/moon_gate.svg")
## By `ChapterData.arena_floor_style`: where the road starts, then its ten stops.
const ROADS: Array[Array] = [
	[
		Vector2(-30, 602),
		Vector2(93, 560),
		Vector2(205, 520),
		Vector2(307, 585),
		Vector2(423, 540),
		Vector2(474, 425),
		Vector2(344, 365),
		Vector2(205, 315),
		Vector2(335, 235),
		Vector2(511, 225),
		Vector2(679, 200),
	],
	[
		Vector2(-30, 240),
		Vector2(95, 285),
		Vector2(222, 355),
		Vector2(95, 465),
		Vector2(228, 560),
		Vector2(375, 490),
		Vector2(505, 565),
		Vector2(655, 500),
		Vector2(570, 370),
		Vector2(400, 300),
		Vector2(610, 205),
	],
	[
		Vector2(-30, 600),
		Vector2(95, 570),
		Vector2(228, 495),
		Vector2(98, 385),
		Vector2(235, 310),
		Vector2(378, 400),
		Vector2(425, 530),
		Vector2(575, 565),
		Vector2(705, 450),
		Vector2(545, 345),
		Vector2(665, 205),
	],
	[
		Vector2(-30, 185),
		Vector2(95, 215),
		Vector2(225, 285),
		Vector2(345, 195),
		Vector2(490, 255),
		Vector2(395, 390),
		Vector2(245, 415),
		Vector2(110, 500),
		Vector2(255, 565),
		Vector2(435, 545),
		Vector2(640, 420),
	],
]
## By theme: which part of the scenery (0-1) stands behind the last stop.
const LANDMARKS: Array[float] = [0.46, 0.68, 0.7, 0.5]
## Where foreground props stand, clear of every road above.
const PROPS: Array[Vector2] = [
	Vector2(40, 655),
	Vector2(75, 668),
	Vector2(330, 480),
	Vector2(600, 640),
	Vector2(640, 662),
	Vector2(765, 590),
	Vector2(740, 612),
	Vector2(790, 640),
	Vector2(20, 440),
]

var chapter: ChapterData


func _init() -> void:
	name = "RoadMap"
	self_modulate = Color(Color.WHITE * Screen.BACKDROP_LIGHT, 1.0)
	clip_contents = true
	resized.connect(_place_medals)


## `matches` is the stages to keep bright, or empty for all of them.
func show_chapter(p_chapter: ChapterData, matches: Array[StageData], filtered: bool) -> void:
	chapter = p_chapter
	while get_child_count() > chapter.stages.size():
		var extra := get_child(-1)
		remove_child(extra)
		extra.queue_free()
	for i in chapter.stages.size():
		var stage := chapter.stages[i]
		if i >= get_child_count():
			var medal := StageMedal.new()
			medal.pressed.connect(func() -> void: stage_picked.emit(medal.stage))
			add_child(medal)
		(get_child(i) as StageMedal).setup(stage, i, filtered and not matches.has(stage))
	_place_medals()
	queue_redraw()


func pick(stage: StageData) -> void:
	for medal: StageMedal in get_children():
		medal.picked = medal.stage == stage


## Where stop `i` of `count` is. Chapters with another length share the same road.
func _stop(i: int, count: int) -> Vector2:
	var road: Array = ROADS[_theme()]
	var along := i * (road.size() - 2.0) / maxi(1, count - 1)
	var spot: Vector2 = road[floori(along) + 1].lerp(road[ceili(along) + 1], fposmod(along, 1.0))
	return spot * size / BASE


func _theme() -> int:
	return clampi(chapter.arena_floor_style, 0, ROADS.size() - 1)


func _place_medals() -> void:
	for i in get_child_count():
		var medal := get_child(i) as StageMedal
		medal.position = _stop(i, get_child_count()) - medal.size / 2.0


func _draw() -> void:
	if not chapter:
		return
	_draw_sky()
	var theme_index := _theme()
	var tint := chapter.arena_glow
	_draw_hill(0.47, 0.035, 0.6, 1.1, Color("5a3672").lerp(tint, 0.2))
	_draw_hill(0.62, 0.04, 2.4, 0.9, Color("40296a").lerp(tint, 0.14))
	_draw_hill(0.8, 0.035, 0.2, 1.2, Color("281c50").lerp(tint, 0.07))
	for i in PROPS.size():
		_draw_prop(theme_index, PROPS[i] * size / BASE, 0.8 + 0.4 * fposmod(i * 0.37, 1.0), i)
	_draw_road()


func _draw_sky() -> void:
	var horizon := size.y * 0.5
	var top := chapter.arena_top.lerp(Palette.PANEL_HI, 0.45)
	var middle := Color("5b3a86").lerp(chapter.arena_glow, 0.25)
	var low := Color("c9746f").lerp(chapter.arena_glow, 0.3)
	for band: Array in [[0.0, 0.55, top, middle], [0.55, 1.0, middle, low]]:
		var from: float = band[0] * horizon
		var to: float = band[1] * horizon
		draw_polygon(
			[Vector2(0, from), Vector2(size.x, from), Vector2(size.x, to), Vector2(0, to)],
			[band[2], band[2], band[3], band[3]]
		)
	var rng := RandomNumberGenerator.new()
	rng.seed = 74
	for i in 60:
		var at := Vector2(rng.randf() * size.x, rng.randf() * horizon * 0.8)
		draw_circle(at, rng.randf_range(0.6, 1.8), Color(Palette.TEXT, rng.randf_range(0.2, 0.8)))
	var scenery := chapter.arena_scenery if chapter.arena_scenery else MOON_GATE
	var area := SCENERY_SIZE * 1.02 * maxf(size.x / BASE.x, size.y / BASE.y)
	var landmark: Vector2 = ROADS[_theme()].back() * size / BASE
	var at := Vector2(landmark.x - LANDMARKS[_theme()] * area.x, size.y * 0.505 - area.y)
	# Slightly see-through, so the near-black silhouettes take on the dusk.
	draw_texture_rect(scenery, Rect2(at, area), false, Color(1, 1, 1, 0.78))


func _draw_hill(top: float, height: float, phase: float, waves: float, fill: Color) -> void:
	var points := PackedVector2Array()
	for i in 41:
		var x := i / 40.0
		points.append(Vector2(x, top + height * sin(phase + x * waves * TAU)) * size)
	points.append(size)
	points.append(Vector2(0, size.y))
	draw_colored_polygon(points, fill)


func _draw_road() -> void:
	var stops: Array[Vector2] = [ROADS[_theme()][0] * size / BASE]
	for i in chapter.stages.size():
		stops.append(_stop(i, chapter.stages.size()))
	var line := PackedVector2Array()
	for i in stops.size() - 1:
		var before := stops[maxi(0, i - 1)]
		var after := stops[mini(stops.size() - 1, i + 2)]
		for step in 16:
			line.append(stops[i].cubic_interpolate(stops[i + 1], before, after, step / 16.0))
	line.append(stops[-1])
	draw_polyline(line, Palette.INK, 26.0, true)
	draw_polyline(line, Color("d99a86"), 14.0, true)


## A pine, a glass shard, a standing stone or a star crystal. `at` is its foot.
func _draw_prop(theme_index: int, at: Vector2, grow: float, i: int) -> void:
	var dark := Color("1a1440")
	match theme_index:
		0:
			for tier in 3:
				var half := (18.0 - tier * 4.0) * grow
				var foot := at - Vector2(0, tier * 15.0 * grow)
				draw_colored_polygon(
					[
						foot - Vector2(half, 0),
						foot - Vector2(0, 28.0 * grow),
						foot + Vector2(half, 0)
					],
					dark
				)
		2:
			var stone := PackedVector2Array(
				[
					Vector2(-13, 0),
					Vector2(-11, -38),
					Vector2(-3, -46),
					Vector2(9, -40),
					Vector2(12, 0)
				]
			)
			draw_colored_polygon(Transform2D(0.08 * (i % 3 - 1), at) * stone, dark)
			draw_colored_polygon(
				[
					at + Vector2(-3, -30),
					at + Vector2(0, -35),
					at + Vector2(3, -30),
					at + Vector2(0, -20)
				],
				Color(Palette.GOLD, 0.8)
			)
		_:
			var glass := Color("8fc7d8") if theme_index == 1 else Color("b59cff")
			for shard in [-1, 0, 1]:
				var tip := (34.0 if shard == 0 else 22.0) * grow
				var frame := Transform2D(shard * 0.35, at + Vector2(shard * 9.0, 0))
				var left := PackedVector2Array(
					[Vector2(-6, 0), Vector2(-6, -tip * 0.8), Vector2(0, -tip), Vector2.ZERO]
				)
				var right := PackedVector2Array(
					[Vector2.ZERO, Vector2(0, -tip), Vector2(6, -tip * 0.7), Vector2(6, 0)]
				)
				draw_colored_polygon(frame * left, glass.darkened(0.25))
				draw_colored_polygon(frame * right, glass.darkened(0.5))
