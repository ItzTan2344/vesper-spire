shader_type canvas_item;
render_mode unshaded;
// Two rows of cards that turn one after another, over the old room and then off the new one.

uniform sampler2D card_back : source_color, repeat_disable, filter_linear;
uniform float columns = 6.0;
uniform vec2 area = vec2(1280.0, 720.0);
// Seconds since the wall started, and how long one card takes.
uniform float clock = 0.0;
uniform float card_time = 0.19;
uniform float gap = 0.03;
uniform bool leaving = false;
uniform bool leftward = false;

const float EYE = 900.0;

void fragment() {
	vec2 grid = UV * vec2(columns, 2.0);
	vec2 cell = min(floor(grid), vec2(columns - 1.0, 1.0));
	vec2 card = area / vec2(columns, 2.0);
	vec2 p = (grid - cell - 0.5) * card;
	float order = (leftward ? columns - 1.0 - cell.x : cell.x) + cell.y * 0.7;
	float part = clamp((clock - order * gap) / card_time, 0.0, 1.0);
	// Swings in with a soft landing, swings out slowly at first.
	float turn = leaving ? part * part : pow(1.0 - part, 3.0);
	turn *= PI / 2.0 * ((leaving != leftward) ? -1.0 : 1.0);
	float away = EYE * cos(turn) - p.x * sin(turn);
	vec2 on_card = vec2(1e6);
	if (away > 1.0) {
		on_card.x = p.x * EYE / away;
		on_card.y = p.y * (EYE + on_card.x * sin(turn)) / EYE;
	}
	vec2 spot = on_card / card + 0.5;
	if (any(greaterThan(abs(spot - 0.5), vec2(0.5005)))) {
		COLOR = vec4(0.0);
	} else {
		COLOR = vec4(texture(card_back, spot).rgb * mix(0.45, 1.0, cos(turn)), 1.0);
	}
}
