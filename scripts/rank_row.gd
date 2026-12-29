class_name RankRow
extends PanelContainer
## 순위표 한 줄: 등수, 얼굴, 이름, 오른쪽 글(도착/점수). 내 줄은 금빛으로.

const INK := Color("1a1230")


static func create(rank: int, racer: RacerData, is_me: bool, note: String, extra := "") -> RankRow:
	var row := RankRow.new()
	var style := StyleBoxFlat.new()
	style.bg_color = HudStyle.GOLD if is_me else Color(1, 1, 1, 0.09)
	style.set_corner_radius_all(6)
	style.skew = Vector2(0.14, 0)
	style.content_margin_left = 24
	style.content_margin_right = 28
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	row.add_theme_stylebox_override(&"panel", style)
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 20)
	row.add_child(line)
	var ink := INK if is_me else Color.WHITE
	line.add_child(_label("%d" % rank, ink, 40))
	var face := FaceBadge.new()
	face.racer = racer
	face.custom_minimum_size = Vector2(64, 64)
	line.add_child(face)
	var name_label := _label(racer.display_name + (" (나)" if is_me else ""), ink, 0)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	if extra != "":
		line.add_child(_label(extra, Color("0d6b4c") if is_me else Color("7ff0c8"), 0))
	var right := _label(note, ink, 90 if extra != "" else 0)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(right)
	return row


static func _label(text: String, color: Color, min_width: float) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size.x = min_width
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", 40)
	l.add_theme_color_override(&"font_color", color)
	return l
