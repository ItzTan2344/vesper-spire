class_name Clockwork
extends Control
## The tower's clockwork behind the Settings: two trains of meshed cogs that turn slowly. They
## stand still with Reduce effects.

const WALL: Array[Color] = [Color("241f1c"), Color("28221f"), Color("201c19")]
const SEAM := Color("16110f")
const LINE := Color("1b0f0b")
const HUB := Color("d8b06a")
const PLANK := 150.0
## Pitch radius per tooth. Cogs that share it mesh.
const PITCH := 6.0
const TEETH_PER_SECOND := 1.0
## The height the cogs were placed for. In a taller window they stay in the middle.
const HEIGHT := 720.0
## Each train: [side, place of the first cog from that side, its turning direction, cogs]. A cog
## is [teeth, color, angle in degrees from the cog before it].
const TRAINS := [
	[0, Vector2(175, 235), 1, [[24, "6f5128", 0], [12, "9a6b22", 50], [18, "5e4524", 130]]],
	[1, Vector2(-120, 205), -1, [[18, "82602e", 0], [24, "6b4e28", 80], [12, "9a6b22", 145]]],
]

## The two trains, each a Node2D that holds its cogs.
var trains: Array[Node2D] = []


func _init() -> void:
	name = "Clockwork"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for entry: Array in TRAINS:
		var train := Node2D.new()
		trains.append(train)
		add_child(train)
		var last: Cog = null
		for part: Array in entry[3]:
			var cog := Cog.new(part[0], Color(part[1]))
			if last:
				cog.mesh_with(last, deg_to_rad(part[2]))
			else:
				cog.position = entry[1]
				cog.direction = entry[2]
			train.add_child(cog)
			last = cog
	resized.connect(_arrange)


func _process(delta: float) -> void:
	if GameState.animated():
		turn(delta * TEETH_PER_SECOND)


## Moves every cog on by `teeth`, so they stay meshed.
func turn(teeth: float) -> void:
	for train in trains:
		for cog: Cog in train.get_children():
			cog.rotation += cog.direction * teeth * TAU / cog.teeth


func _arrange() -> void:
	for i in trains.size():
		trains[i].position = Vector2(size.x * TRAINS[i][0], (size.y - HEIGHT) / 2)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SEAM)
	for i in ceili(size.x / PLANK):
		draw_rect(Rect2(i * PLANK, 0, PLANK - 2, size.y), WALL[i % WALL.size()])


## A toothed wheel. Drawn once, then only rotated. At rotation 0 a tooth points right.
class Cog:
	extends Node2D

	const TOOTH := 7.5

	var teeth: int
	var color: Color
	var direction := 1

	func _init(p_teeth: int, p_color: Color) -> void:
		teeth = p_teeth
		color = p_color

	func radius() -> float:
		return PITCH * teeth

	## Puts this cog beside `other`, in the direction `way`, with a tooth in the gap facing it.
	func mesh_with(other: Cog, way: float) -> void:
		position = other.position + Vector2.from_angle(way) * (other.radius() + radius())
		direction = -other.direction
		rotation = way + PI - (PI - other.teeth * (way - other.rotation)) / teeth

	func _draw() -> void:
		var outline := PackedVector2Array()
		var step := TAU / teeth
		for i in teeth:
			for corner: Array in [[-1, -0.3], [1, -0.15], [1, 0.15], [-1, 0.3]]:
				var reach: float = radius() + corner[0] * TOOTH
				outline.append(Vector2.from_angle((i + corner[1]) * step) * reach)
		draw_colored_polygon(outline, color)
		outline.append(outline[0])
		draw_polyline(outline, LINE, 2.0, true)
		Engraving.ring(self, Vector2.ZERO, radius() * 0.76, 2.0, LINE)
		for i in 6:
			var hole := Vector2.from_angle(i * TAU / 6) * radius() * 0.47
			draw_circle(hole, radius() * 0.15, LINE, true, -1.0, true)
		draw_circle(Vector2.ZERO, radius() * 0.17 + 3, LINE, true, -1.0, true)
		draw_circle(Vector2.ZERO, radius() * 0.17, HUB, true, -1.0, true)
