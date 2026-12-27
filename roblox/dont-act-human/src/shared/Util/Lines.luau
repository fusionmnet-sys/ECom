--!strict
-- The things you can say with one tap. The words are the same as in the browser game.
local Lines = {}

Lines.ORDER = { "breath", "cmd", "near", "kill", "sus", "ok" }
Lines.BUTTON = {
	breath = "No breath",
	cmd = "Did not obey",
	near = "Near the body",
	kill = "I saw it kill",
	sus = "Acting strange",
	ok = "Is human",
} :: { [string]: string }

local SPOKEN: { [string]: string } = {
	breath = "%s was not breathing.",
	cmd = "The loudspeaker spoke. %s did not do it.",
	near = "%s was close to the body.",
	kill = "I saw %s change. It had claws.",
	sus = "Something is wrong with %s.",
	ok = "%s is human. I am sure.",
	none = "I did not see anything.",
}

function Lines.valid(key: string): boolean
	return SPOKEN[key] ~= nil
end

function Lines.spoken(key: string, name: string): string
	-- a name may hold a % sign, so it is joined in, not used as a pattern
	local words = SPOKEN[key] or ""
	local before, after = string.match(words, "^(.-)%%s(.*)$")
	return if before and after then before .. name .. after else words
end

return Lines
