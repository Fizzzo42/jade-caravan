class_name UiKit
## Small helpers + the game's UI theme (lacquer red / old gold / dark wood).
static var font_b: Font
static var font_t: Font
const GOLD := Color(0.95, 0.78, 0.4)
const INK := Color(0.12, 0.08, 0.06, 0.93)
const RED := Color(0.55, 0.12, 0.08)

static func init() -> void:
	font_b = load("res://fonts/AlegreyaSans-Bold.ttf"); font_t = load("res://fonts/AlegreyaSC-Bold.ttf")

static func sb(bg: Color, border: Color = GOLD, bw: int = 2, r: int = 6, pad: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = border; s.set_border_width_all(bw); s.set_corner_radius_all(r)
	s.content_margin_left = pad; s.content_margin_right = pad; s.content_margin_top = pad * 0.6; s.content_margin_bottom = pad * 0.6
	s.shadow_color = Color(0, 0, 0, 0.35); s.shadow_size = 4
	return s

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = load("res://fonts/AlegreyaSans-Regular.ttf"); t.default_font_size = 17
	t.set_stylebox("panel", "PanelContainer", sb(INK, Color(0.75, 0.55, 0.25), 2, 8, 10))
	t.set_stylebox("panel", "Panel", sb(INK, Color(0.75, 0.55, 0.25), 2, 8, 10))
	t.set_stylebox("normal", "Button", sb(Color(0.3, 0.12, 0.08), Color(0.8, 0.58, 0.28), 1, 5, 8))
	t.set_stylebox("hover", "Button", sb(Color(0.45, 0.18, 0.1), GOLD, 1, 5, 8))
	t.set_stylebox("pressed", "Button", sb(Color(0.22, 0.08, 0.05), GOLD, 2, 5, 8))
	t.set_stylebox("disabled", "Button", sb(Color(0.2, 0.17, 0.15), Color(0.4, 0.35, 0.3), 1, 5, 8))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(1.0, 0.92, 0.75)); t.set_color("font_hover_color", "Button", Color(1, 1, 0.85))
	t.set_color("font_color", "Label", Color(0.96, 0.9, 0.78))
	t.set_stylebox("normal", "LineEdit", sb(Color(0.08, 0.05, 0.04), Color(0.75, 0.55, 0.25), 1, 4, 8))
	t.set_stylebox("panel", "TooltipPanel", sb(Color(0.06, 0.04, 0.03, 0.97), GOLD, 1, 4, 8))
	t.set_color("font_color", "TooltipLabel", Color(0.96, 0.9, 0.78))
	t.set_stylebox("panel", "TabContainer", sb(Color(0, 0, 0, 0.25), Color(0.5, 0.36, 0.2), 1, 4, 8))
	t.set_stylebox("tab_selected", "TabContainer", sb(Color(0.45, 0.18, 0.1), GOLD, 1, 4, 6))
	t.set_stylebox("tab_unselected", "TabContainer", sb(Color(0.2, 0.1, 0.07), Color(0.5, 0.36, 0.2), 1, 4, 6))
	t.set_stylebox("tab_hovered", "TabContainer", sb(Color(0.35, 0.14, 0.09), GOLD, 1, 4, 6))
	t.set_stylebox("normal", "OptionButton", sb(Color(0.3, 0.12, 0.08), Color(0.8, 0.58, 0.28), 1, 5, 8))
	t.set_stylebox("hover", "OptionButton", sb(Color(0.45, 0.18, 0.1), GOLD, 1, 5, 8))
	t.set_stylebox("normal", "SpinBox", sb(Color(0.08, 0.05, 0.04), Color(0.75, 0.55, 0.25), 1, 4, 4))
	return t

static func label(t: String, size: int = 17, c: Color = Color(0.96, 0.9, 0.78), bold: bool = false) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c)
	if bold: l.add_theme_font_override("font", font_b)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); l.add_theme_constant_override("outline_size", 4)
	return l

static func title(t: String, size: int = 24) -> Label:
	var l := label(t, size, GOLD); l.add_theme_font_override("font", font_t); return l

static func button(t: String, cb: Callable, size: int = 16) -> Button:
	var b := Button.new(); b.text = t; b.add_theme_font_size_override("font_size", size); b.pressed.connect(cb); b.focus_mode = Control.FOCUS_NONE
	return b

static func bar(c: Color, w: float, h: float) -> ProgressBar:
	var p := ProgressBar.new(); p.custom_minimum_size = Vector2(w, h); p.show_percentage = false
	p.add_theme_stylebox_override("background", sb(Color(0, 0, 0, 0.65), Color(0.4, 0.3, 0.2), 1, 3, 0))
	p.add_theme_stylebox_override("fill", sb(c, c.lightened(0.3), 0, 3, 0))
	return p

static func hbox(sep: int = 6) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", sep); return h

static func vbox(sep: int = 4) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v

static func tree_color(tree: String) -> Color:
	return {"blade": Color(0.45, 0.55, 0.75), "glaive": Color(0.75, 0.35, 0.3), "bow": Color(0.4, 0.65, 0.4), "ember": Color(0.95, 0.5, 0.15), "jade": Color(0.3, 0.8, 0.6)}.get(tree, Color.GRAY)

static func icon_style(c: Color, border: Color) -> StyleBoxFlat:
	var s := sb(c.darkened(0.45), border, 2, 6, 2); s.shadow_size = 0
	return s
