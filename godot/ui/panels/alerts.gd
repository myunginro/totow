## Every alert of the turn, grouped; opened from "n more" under the slips.
extends RefCounted

const Slips := preload("res://ui/alert_slips.gd")

const HEADS := {"urgent": "Urgent", "notice": "Worth a look", "news": "News"}


static func fill(g, box: Control, _p: PlayerState) -> void:
	var list: Array = g.alerts.all
	if list.is_empty():
		g._line(box, "Nothing needs you.", 16, FM.INK_SOFT, "italic")
		return
	for level in HEADS:
		var of: Array = list.filter(func(a): return a["level"] == level)
		if of.is_empty():
			continue
		g._h(box, HEADS[level], 20)
		for a in of:
			var alert: Dictionary = a
			var title := FM.label(a["text"], 17, FM.RED if level == "urgent" else FM.INK, "strong")
			title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title.clip_text = true
			var row := FM.row([FM.icon_rect(a["icon"], 24), title], 10)
			if not a["go"].is_empty():
				row.add_child(FM.button("Show", func():
					g._close_menu()
					g.alerts.go(alert), "btn", 14))
			box.add_child(row)
			g._line(box, a["tip"], 14, FM.INK_SOFT)
			box.add_child(FM.rule())
