--!strict
-- Every number you may want to change, in one place. Times are in seconds, distances in studs.
return table.freeze({
	SEATS = 7,
	MEETING_SECONDS = 48,
	EARLY_END_AFTER = 13, -- once everyone has voted, the meeting may end after this long
	RESULT_SECONDS = 7,
	ALARM_WAIT = 12, -- the red button does nothing this early in a round
	ALARM_REACH = 14,
	MAX_LINES = 7, -- how many spoken lines stay on screen
	SAY_GAP = 1.2, -- the shortest time between two lines from one player
	BOT_NAMES = { "Rosa", "Eli", "Marcus", "June", "Walter", "Ivy", "Theo" },
	SEAT_COLORS = { "#a35a38", "#b0914a", "#4d7183", "#75567b", "#5a7752", "#a19a8c", "#823d3a" },
})
