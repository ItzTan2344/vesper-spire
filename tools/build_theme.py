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


T, G, DARK = c("ece6d6"), c("e9c46a"), c("1a1206")
# In the order Godot saves them (first use in the sorted properties), so the file round-trips.
SUBS = [
    sb("focus", c("000000", 0), c("e9c46a", 0.8), (2, 2, 2, 2), 9, center=False, expand=2),
    sb("accent_hover", c("f0c75e"), c("fff1c2"), (1, 1, 1, 3), 8, shadow=(c("ffd75e", 0.45), 12, 0)),
    sb("accent_pressed", c("b88a30"), c("fff1c2"), (1, 2, 1, 1), 8, m=(16, 9, 16, 7)),
    sb("accent", c("d9a944"), c("6e4a14"), (1, 1, 1, 3), 8, shadow=(c("e9c46a", 0.25), 8, 0)),
    sb("panel", c("151a2c", 0.92), c("2f3858"), (1, 1, 1, 1), 12, m=(14, 12, 14, 12), shadow=(c("000000", 0.35), 8, 4)),
    sb("btn_disabled", c("141930"), c("2e3758"), (1, 1, 1, 1), 8),
    sb("btn_hover", c("28325e"), c("e9c46a"), (1, 1, 1, 3), 8, shadow=(c("e9c46a", 0.18), 6, 0)),
    sb("btn_pressed", c("3d3016"), c("e9c46a"), (1, 2, 1, 1), 8, m=(16, 9, 16, 7)),
    sb("btn", c("1c2240"), c("3a4470"), (1, 1, 1, 3), 8, shadow=(c("000000", 0.3), 3, 2)),
    """[sub_resource type="StyleBoxEmpty" id="empty"]
content_margin_left = 2.0
content_margin_top = 4.0
content_margin_right = 2.0
content_margin_bottom = 4.0
""",
    sb("chip", c("0b0d18", 0.65), c("2f3858"), (1, 1, 1, 1), 16, m=(10, 4, 12, 4)),
    sb("grabber", c("3a4470"), None, r=4, m=(4, 4, 4, 4)),
    sb("grabber_hi", c("e9c46a", 0.8), None, r=4, m=(4, 4, 4, 4)),
    sb("scroll", c("0b0d18", 0.5), None, r=4, m=(4, 4, 4, 4)),
    sb("slider_fill", c("e9c46a"), None, r=4, m=(0, 4, 0, 4)),
    sb("slider", c("0b0d18"), c("2f3858"), (1, 1, 1, 1), 4, m=(0, 4, 0, 4)),
    sb("popup_hover", c("2a3360"), None, r=4, m=(8, 4, 8, 4)),
    sb("popup", c("151a2c"), c("e9c46a", 0.6), (1, 1, 1, 1), 8, m=(6, 6, 6, 6), shadow=(c("000000", 0.5), 10, 4)),
    sb("progress_bg", c("0b0d18"), c("2f3858"), (1, 1, 1, 1), 5, m=(0, 0, 0, 0)),
    sb("progress_fill", c("e9c46a"), None, r=5, m=(0, 0, 0, 0)),
    sb("tile_hover", c("222b52", 0.95), c("e9c46a"), (2, 2, 2, 2), 12, m=(18, 14, 18, 14), shadow=(c("e9c46a", 0.2), 14, 0)),
    sb("tile_pressed", c("3d3016"), c("e9c46a"), (2, 2, 2, 2), 12, m=(18, 14, 18, 14)),
    sb("tile", c("171d36", 0.9), c("3a4470"), (1, 1, 1, 1), 12, m=(18, 14, 18, 14), shadow=(c("000000", 0.35), 8, 4)),
    sb("tooltip", c("0b0d18", 0.95), c("e9c46a", 0.6), (1, 1, 1, 1), 6, m=(10, 6, 10, 6)),
    sb("check_btn", c("1c2240"), c("3a4470"), (1, 1, 1, 1), 8, m=(12, 6, 12, 6)),
    sb("check_btn_hover", c("28325e"), c("e9c46a"), (1, 1, 1, 1), 8, m=(12, 6, 12, 6)),
    sb("window", c("141a2e"), c("e9c46a", 0.75), (2, 2, 2, 2), 10, m=(16, 16, 16, 16), shadow=(c("000000", 0.7), 22, 6), expand=(2, 34, 2, 2)),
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
    "Button/colors/font_disabled_color = Color(0.68, 0.71, 0.82, 0.82)",
    "Button/constants/h_separation = 8",
    *buttons("Button"),
    'AccentButton/base_type = &"Button"',
    *font_colors("AccentButton", DARK, DARK),
    "AccentButton/font_sizes/font_size = 20",
    *[p for p in buttons("AccentButton", "accent") if "disabled" not in p],
    'TileButton/base_type = &"Button"',
    'TileButton/fonts/font = ExtResource("3_display")',
    "TileButton/font_sizes/font_size = 26",
    "TileButton/constants/h_separation = 16",
    "TileButton/constants/icon_max_width = 30",
    *[p for p in buttons("TileButton", "tile") if "disabled" not in p],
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
