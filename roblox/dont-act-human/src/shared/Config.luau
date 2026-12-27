--!strict
-- Every number you may want to change, in one place. Times are in seconds, distances in metres
-- unless it says studs. The rounds were tuned with these numbers, so change one at a time.
return table.freeze({
	SCALE = 3.2, -- studs in one metre
	SEATS = 7,
	ROUNDS = 3, -- rounds in one game

	-- the round
	SEAT_SECONDS = 9, -- everyone sits at the table and reads their role
	HUNT_SECONDS = 330, -- how long the humans have, meetings not counted
	END_SECONDS = 13,
	BOARD_SECONDS = 14,
	FUSES_NEEDED = 5,
	FUSES_ON_MAP = 8,
	REACH = 2.6, -- how far you can take, report or place things

	-- the one that is not human
	SAFE_SECONDS = 45, -- nobody can be killed before this
	KILL_WAIT = 28,
	KILL_WAIT_AFTER_MEETING = 16,
	KILL_REACH = 2.6,
	SHOW_SECONDS = 2.6, -- how long its real shape shows after a kill
	DARK_SECONDS = 12,
	DARK_WAIT = 45,
	DARK_FIRST = 25,
	BREATH_GAP = 1.2, -- it cannot breathe faster than this

	-- people
	BREATH_EVERY = 3.1,
	WALK = 2.75,
	RUN = 4.3,
	CROUCH = .5, -- crouching is this much slower
	GHOST = 5.4,
	STAMINA_SECONDS = 6,
	STAMINA_BACK = 9,

	-- the loudspeaker
	ORDER_FIRST = 28,
	ORDER_EVERY = 32,
	ORDER_SECONDS = 8,
	ORDERS = { "STAND STILL", "CROUCH DOWN", "LIGHTS OFF" },

	-- meetings
	MEETING_SECONDS = 48,
	EARLY_END_AFTER = 13, -- once everyone has voted, the meeting may end after this long
	RESULT_SECONDS = 7,
	ALARM_WAIT = 12, -- the red button does nothing this early in the hunt
	ALARM_REACH = 3,
	MAX_LINES = 7, -- how many spoken lines stay on screen
	SAY_GAP = 1.2, -- the shortest time between two lines from one player

	-- how it looks. These are the ones to try in Studio
	LAMP_POWER = 1, -- 1.5 is half as bright again
	SIT_HEIGHT = 2.9, -- studs. Raise it if people sink into the chairs
	EYE_CROUCH = 1.9, -- studs the view drops when you crouch

	BOT_NAMES = { "Rosa", "Eli", "Marcus", "June", "Walter", "Ivy", "Theo" },
	SEAT_COLORS = { "#a35a38", "#b0914a", "#4d7183", "#75567b", "#5a7752", "#a19a8c", "#823d3a" },
	SKIN_COLORS = { "#c69274", "#8d5a3c", "#5f3d2b", "#d8ab8d", "#a9744f", "#e0b799", "#74492f" },
})
