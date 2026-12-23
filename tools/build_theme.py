"""Writes scenes/ui/theme.tres. Edit the values here, then run: python tools/build_theme.py

The output matches Godot's own save format (sorted properties, defaults left out, UIDs kept), so
an unchanged script reproduces the committed file exactly and re-saving in the editor is a no-op.
"""

import sys

if len(sys.argv) > 1:  # any argument, e.g. --help, prints this instead of overwriting the theme
    sys.exit(__doc__)


def c(h, a=1.0):
    h = h.lstrip("#")
    rgb = (int(h[i : i + 2], 16) / 255 for i in (0, 2, 4))
    return ", ".join(f"{round(v, 3):g}" for v in (*rgb, a))  # Godot style: 1, 0.914, 0


SHADOW_DEFAULT = c("000000", 0.6)  # StyleBoxFlat's default shadow_color; Godot doesn't save it


def sb(id_, bg, border=None, bw=(1, 1, 1, 1), r=8, m=(16, 8, 16, 8), center=True, shadow=None, expand=None):
    s = [f'[sub_resource type="StyleBoxFlat" id="{id_}"]']
    for side, v in zip(("left", "top", "right", "bottom"), m):
        s.append(f"content_margin_{side} = {v}.0")
    s.append(f"bg_color = Color({bg})")
    if not center:
        s.append("draw_center = false")
    if border:
        for side, w in zip(("left", "top", "right", "bottom"), bw):
            s.append(f"border_width_{side} = {w}")
        s.append(f"border_color = Color({border})")
    for corner in ("top_left", "top_right", "bottom_right", "bottom_left"):
        s.append(f"corner_radius_{corner} = {r}")
    if expand is not None:
        vals = expand if isinstance(expand, tuple) else (expand, expand, expand, expand)
        for side, v in zip(("left", "top", "right", "bottom"), vals):
            s.append(f"expand_margin_{side} = {v}.0")
    if shadow:
        if shadow[0] != SHADOW_DEFAULT:
            s.append(f"shadow_color = Color({shadow[0]})")
        s.append(f"shadow_size = {shadow[1]}")
        if shadow[2]:
            s.append(f"shadow_offset = Vector2(0, {shadow[2]})")
    return "\n".join(s) + "\n"


T, G, DARK = c("fdf3dc"), c("ffcf6a"), c("2c1650")
PILL = 24  # Godot shrinks a radius that is larger than half the button, so any height is round.
# In the order Godot saves them (first use in the sorted properties), so the file round-trips.
SUBS = [
    sb("focus", c("000000", 0), c("ffcf6a", 0.8), (2, 2, 2, 2), PILL, center=False, expand=2),
    sb("accent_hover", c("ffc75a"), c("fff1c2"), (1, 1, 1, 3), PILL, shadow=(c("ffd75e", 0.45), 12, 0)),
    sb("accent_pressed", c("dc9620"), c("fff1c2"), (2, 2, 2, 2), PILL, m=(16, 9, 16, 7)),
    sb("accent", c("ffb52e"), c("c47a14"), (1, 1, 1, 3), PILL, shadow=(c("ffcf6a", 0.25), 8, 0)),
    sb("panel", c("2b1d5a", 0.92), c("57439a"), (1, 1, 1, 1), 12, m=(14, 12, 14, 12), shadow=(c("000000", 0.35), 8, 4)),
    sb("btn_disabled", c("2a1d55"), c("43347c"), (1, 1, 1, 1), PILL),
    sb("btn_hover", c("513d9c"), c("ffcf6a"), (1, 1, 1, 3), PILL, shadow=(c("ffcf6a", 0.18), 6, 0)),
    sb("btn_pressed", c("5b459f"), c("ffcf6a"), (2, 2, 2, 2), PILL, m=(16, 9, 16, 7)),
    sb("btn", c("3f2d7f"), c("644fae"), (1, 1, 1, 3), PILL, shadow=(c("000000", 0.3), 3, 2)),
    """[sub_resource type="StyleBoxEmpty" id="empty"]
content_margin_left = 2.0
content_margin_top = 4.0
content_margin_right = 2.0
content_margin_bottom = 4.0
""",
    sb("chip", c("1d1342", 0.65), c("57439a"), (1, 1, 1, 1), 16, m=(10, 4, 12, 4)),
    sb("grabber", c("644fae"), None, r=4, m=(4, 4, 4, 4)),
    sb("grabber_hi", c("ffcf6a", 0.8), None, r=4, m=(4, 4, 4, 4)),
    sb("scroll", c("1d1342", 0.5), None, r=4, m=(4, 4, 4, 4)),
    f"""[sub_resource type="StyleBoxLine" id="separator"]
color = Color({c("57439a")})
""",
    sb("slider_fill", c("ffcf6a"), None, r=4, m=(0, 4, 0, 4)),
    sb("slider", c("1d1342"), c("57439a"), (1, 1, 1, 1), 4, m=(0, 4, 0, 4)),
    sb("field", c("1d1342", 0.8), c("57439a"), (1, 1, 1, 1), PILL, m=(16, 7, 14, 7)),
    sb("popup_hover", c("513d9c"), None, r=4, m=(8, 4, 8, 4)),
    sb("popup", c("2b1d5a"), c("ffcf6a", 0.6), (1, 1, 1, 1), 8, m=(6, 6, 6, 6), shadow=(c("000000", 0.5), 10, 4)),
    sb("progress_bg", c("1d1342"), c("57439a"), (1, 1, 1, 1), 5, m=(0, 0, 0, 0)),
    sb("progress_fill", c("ffcf6a"), None, r=5, m=(0, 0, 0, 0)),
    sb("tooltip", c("1d1342", 0.95), c("ffcf6a", 0.6), (1, 1, 1, 1), 6, m=(10, 6, 10, 6)),
    sb("check_btn", c("3f2d7f"), c("644fae"), (1, 1, 1, 1), PILL, m=(12, 6, 12, 6)),
    sb("check_btn_hover", c("513d9c"), c("ffcf6a"), (1, 1, 1, 1), PILL, m=(12, 6, 12, 6)),
    sb("rail", c("35246b"), c("57439a"), (0, 0, 1, 0), 0, m=(0, 0, 0, 0)),
    sb("rail_btn", c("35246b", 0), None, r=0, m=(2, 38, 2, 8)),
    sb("rail_hover", c("513d9c", 0.7), None, r=0, m=(2, 38, 2, 8)),
    sb("rail_on", c("1d1342", 0.45), c("ffcf6a"), (4, 0, 0, 0), 0, m=(2, 38, 2, 8)),
    sb("window", c("2b1d5a"), c("ffcf6a", 0.75), (2, 2, 2, 2), 10, m=(16, 16, 16, 16), shadow=(c("000000", 0.7), 22, 6), expand=(2, 34, 2, 2)),
]


def buttons(t, pre="btn"):
    return [
        f'{t}/styles/normal = SubResource("{pre}")',
        f'{t}/styles/hover = SubResource("{pre}_hover")',
        f'{t}/styles/pressed = SubResource("{pre}_pressed")',
        f'{t}/styles/hover_pressed = SubResource("{pre}_pressed")',
        f'{t}/styles/disabled = SubResource("btn_disabled")',
        f'{t}/styles/focus = SubResource("focus")',
    ]


def font_colors(t, normal, pressed):
    return [
        f"{t}/colors/font_color = Color({normal})",
        f"{t}/colors/font_hover_color = Color({normal})",
        f"{t}/colors/font_focus_color = Color({normal})",
        f"{t}/colors/font_pressed_color = Color({pressed})",
        f"{t}/colors/font_hover_pressed_color = Color({pressed})",
    ]


PROPS = [
    'default_font = ExtResource("1_semi")',
    "default_font_size = 18",
    f"Label/colors/font_color = Color({T})",
    'Button/fonts/font = ExtResource("2_bold")',
    *font_colors("Button", T, G),
    "Button/colors/font_disabled_color = Color(0.74, 0.68, 0.88, 0.75)",
    "Button/constants/h_separation = 8",
    *buttons("Button"),
    'AccentButton/base_type = &"Button"',
    *font_colors("AccentButton", DARK, DARK),
    "AccentButton/font_sizes/font_size = 20",
    *[p for p in buttons("AccentButton", "accent") if "disabled" not in p],
    'RailPanel/base_type = &"PanelContainer"',
    'RailPanel/styles/panel = SubResource("rail")',
    'RailButton/base_type = &"Button"',
    f"RailButton/colors/font_disabled_color = Color({G})",
    "RailButton/font_sizes/font_size = 15",
    'RailButton/styles/normal = SubResource("rail_btn")',
    'RailButton/styles/hover = SubResource("rail_hover")',
    'RailButton/styles/pressed = SubResource("rail_hover")',
    'RailButton/styles/disabled = SubResource("rail_on")',
    'OptionButton/fonts/font = ExtResource("1_semi")',
    *font_colors("OptionButton", T, T),
    *buttons("OptionButton"),
    'PopupMenu/styles/panel = SubResource("popup")',
    'PopupMenu/styles/hover = SubResource("popup_hover")',
    f"PopupMenu/colors/font_color = Color({T})",
    f"PopupMenu/colors/font_hover_color = Color({G})",
    "PopupMenu/constants/v_separation = 8",
    "PopupMenu/font_sizes/font_size = 17",
    'PanelContainer/styles/panel = SubResource("panel")',
    'Panel/styles/panel = SubResource("panel")',
    'ChipPanel/base_type = &"PanelContainer"',
    'ChipPanel/styles/panel = SubResource("chip")',
    *[f'{bar}/styles/{k} = SubResource("{v}")' for bar in ("VScrollBar", "HScrollBar") for k, v in (("scroll", "scroll"), ("grabber", "grabber"), ("grabber_highlight", "grabber_hi"), ("grabber_pressed", "grabber_hi"))],
    'HSeparator/styles/separator = SubResource("separator")',
    'LineEdit/styles/normal = SubResource("field")',
    'LineEdit/styles/read_only = SubResource("field")',
    'LineEdit/styles/focus = SubResource("focus")',
    'HSlider/styles/slider = SubResource("slider")',
    'HSlider/styles/grabber_area = SubResource("slider_fill")',
    'HSlider/styles/grabber_area_highlight = SubResource("slider_fill")',
    'ProgressBar/styles/background = SubResource("progress_bg")',
    'ProgressBar/styles/fill = SubResource("progress_fill")',
    f"CheckButton/colors/font_color = Color({T})",
    f"CheckButton/colors/font_hover_color = Color({G})",
    f"CheckButton/colors/font_pressed_color = Color({T})",
    f"CheckButton/colors/font_hover_pressed_color = Color({G})",
    'CheckButton/styles/focus = SubResource("focus")',
    'CheckButton/styles/normal = SubResource("check_btn")',
    'CheckButton/styles/pressed = SubResource("check_btn")',
    'CheckButton/styles/hover = SubResource("check_btn_hover")',
    'CheckButton/styles/hover_pressed = SubResource("check_btn_hover")',
    'CheckButton/styles/disabled = SubResource("btn_disabled")',
    'TooltipPanel/styles/panel = SubResource("tooltip")',
    f"TooltipLabel/colors/font_color = Color({T})",
    'AcceptDialog/styles/panel = SubResource("panel")',
    'Window/styles/embedded_border = SubResource("window")',
    'Window/styles/embedded_unfocused_border = SubResource("window")',
    "Window/constants/title_height = 34",
    "Window/constants/close_h_offset = 22",
    "Window/constants/close_v_offset = 24",
    f"Window/colors/title_color = Color({G})",
    'Window/fonts/title_font = ExtResource("3_display")',
    "Window/font_sizes/title_font_size = 20",
]

# UIDs from the font .import files and the theme's own; keep them so references stay stable.
HEAD = """[gd_resource type="Theme" format=3 uid="uid://cqnlyvn3nd4w3"]

[ext_resource type="FontFile" uid="uid://cvvrs4uqpau2e" path="res://assets/fonts/BarlowSemiCondensed-SemiBold.ttf" id="1_semi"]
[ext_resource type="FontFile" uid="uid://dsvrxaaaqf7ah" path="res://assets/fonts/BarlowSemiCondensed-Bold.ttf" id="2_bold"]
[ext_resource type="FontVariation" path="res://assets/fonts/display.tres" id="3_display"]
"""

# Godot writes default_font and default_font_size first, then the theme items sorted.
LINES = PROPS[:2] + sorted(PROPS[2:])
with open("scenes/ui/theme.tres", "w", newline="\n") as f:
    f.write(HEAD + "\n" + "\n".join(SUBS) + "\n[resource]\n" + "\n".join(LINES) + "\n")
