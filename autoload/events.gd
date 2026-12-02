extends Node
## Global event bus. Systems emit and listen here instead of holding
## references to each other, so they can change independently.

@warning_ignore("unused_signal")
signal level_completed

@warning_ignore("unused_signal")
signal game_over

@warning_ignore("unused_signal")
signal level_reset

@warning_ignore("unused_signal")
signal stephen_screamed

@warning_ignore("unused_signal")
signal move_made(direction: Vector2i)
