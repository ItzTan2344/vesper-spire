class_name LazyCards
extends Node
## Fills the cards of a long list only once they come near the visible part, a few per frame.
## Each card's holder keeps its full size from the start, so the list never moves.

## Time one frame may spend on cards. At least one is built, so a slow machine still gets there.
const FRAME_USEC := 5000
## How far outside the visible part cards are built, so slow scrolling never shows a gap.
const AHEAD := 220.0

var _scroll: ScrollContainer
## Empty holder -> the call that fills it.
var _waiting: Dictionary[Control, Callable] = {}


func _init(scroll: ScrollContainer) -> void:
	_scroll = scroll
	scroll.add_child(self, false, INTERNAL_MODE_BACK)


func add(holder: Control, build: Callable) -> void:
	_waiting[holder] = build


func _process(_delta: float) -> void:
	if not _scroll.is_visible_in_tree():
		return
	var start := Time.get_ticks_usec()
	var view := _scroll.get_global_rect().grow_individual(0, AHEAD, 0, AHEAD)
	for holder: Control in _waiting.keys():
		if holder.is_visible_in_tree() and view.intersects(holder.get_global_rect()):
			_waiting[holder].call()
			_waiting.erase(holder)
			if Time.get_ticks_usec() - start > FRAME_USEC:
				return
