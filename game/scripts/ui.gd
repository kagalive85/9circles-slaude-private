class_name UI
## Paper, ink and enamel: shared widgets.
const BONE := Color(.91, .87, .78); const INK := Color(.09, .10, .15); const MERC := Color(.78, .17, .08); const BRASS := Color(.80, .62, .32); const PALE := Color(.86, .84, .78); const ENAMEL := Color(.05, .10, .17)
static func label(t: String, f: Font, s: int, c := INK, al := HORIZONTAL_ALIGNMENT_LEFT, wrap := false) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", s); l.add_theme_color_override("font_color", c); l.horizontal_alignment = al; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
static func flat(c: Color, pad := 14, line := Color(0, 0, 0, 0), lw := 0, rad := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_content_margin_all(pad); s.set_corner_radius_all(rad); s.border_color = line; s.set_border_width_all(lw); return s
static func paper(min_ := Vector2.ZERO, pad := 30, tint := Color.WHITE) -> PanelContainer:
	var p := PanelContainer.new(); var s := StyleBoxTexture.new(); s.texture = load("res://assets/fx/paper.png"); s.modulate_color = tint; s.set_content_margin_all(pad); s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE; s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE; p.add_theme_stylebox_override("panel", s); p.custom_minimum_size = min_; return p
static func v(sep := 10) -> VBoxContainer: var b := VBoxContainer.new(); b.add_theme_constant_override("separation", sep); return b
static func h(sep := 14) -> HBoxContainer: var b := HBoxContainer.new(); b.add_theme_constant_override("separation", sep); return b
static func rule(c := Color(.09, .10, .15, .55), t := 2) -> ColorRect: var r := ColorRect.new(); r.color = c; r.custom_minimum_size = Vector2(0, t); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
static func gap(n: int) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(n, n); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func btn(t: String, cb: Callable, o := {}) -> Button:
	var b := Button.new(); b.text = t; b.add_theme_font_override("font", o.get("font", Data.f_sign)); b.add_theme_font_size_override("font_size", o.get("size", 30)); b.focus_mode = Control.FOCUS_NONE; b.alignment = o.get("align", HORIZONTAL_ALIGNMENT_CENTER); b.disabled = o.get("off", false)
	var dark: bool = o.get("dark", false); var bare: bool = o.get("bare", false); var fg := PALE if dark or not o.get("ink", false) else INK
	var bg := Color(0, 0, 0, 0) if bare else (Color(.05, .055, .07, .85) if dark else ENAMEL)
	b.add_theme_stylebox_override("normal", flat(bg, 12, Color(fg, .35) if not bare else Color(0, 0, 0, 0), 0 if bare else 2)); b.add_theme_stylebox_override("hover", flat(MERC if not bare else Color(MERC, .14), 12, Color(BONE, .9) if not bare else Color(0, 0, 0, 0), 0 if bare else 2)); b.add_theme_stylebox_override("pressed", flat(MERC.darkened(.3), 12)); b.add_theme_stylebox_override("disabled", flat(Color(bg, bg.a * .4), 12, Color(fg, .12), 0 if bare else 2))
	b.add_theme_color_override("font_color", fg); b.add_theme_color_override("font_hover_color", BONE if not bare else MERC); b.add_theme_color_override("font_disabled_color", Color(fg, .35)); b.add_theme_color_override("font_pressed_color", BONE)
	if o.has("w"): b.custom_minimum_size.x = o.w
	b.mouse_entered.connect(func(): if not b.disabled: Sfx.ui("tick", -16.)); b.pressed.connect(func(): Sfx.ui("stamp" if o.get("stamp") else "paper_1", -6.); cb.call()); return b
static func scroll(child: Control, min_: Vector2) -> ScrollContainer: var s := ScrollContainer.new(); s.custom_minimum_size = min_; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; child.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(child); return s
static func full(c: Control) -> Control: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); return c
static func centre(c: Control) -> CenterContainer: var x := CenterContainer.new(); full(x); x.add_child(c); return x
static func dim(a := .72) -> ColorRect: var r := ColorRect.new(); r.color = Color(.006, .007, .012, a); full(r); return r
static func bar(value: float, w := 180., c := MERC) -> Control:
	var r := ColorRect.new(); r.color = Color(INK, .18); r.custom_minimum_size = Vector2(w, 6); var f := ColorRect.new(); f.color = c; f.size = Vector2(w * clampf(value, 0, 1), 6); r.add_child(f); return r
