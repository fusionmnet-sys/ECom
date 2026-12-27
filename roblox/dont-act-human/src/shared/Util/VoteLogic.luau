--!strict
-- Who is voted out. The same rule as the browser game: one person needs the most votes,
-- with no tie, and more votes than there are skips. Not voting counts as a skip.
local VoteLogic = {}

VoteLogic.NOT_YET = -1
VoteLogic.SKIP = 0

-- votes[seat] is -1 (not yet), 0 (skip) or the seat voted for. Returns the seat voted out, or 0.
function VoteLogic.count(votes: { number }, alive: { boolean }): number
	local tally: { number } = {}
	local skips = 0
	for seat = 1, #votes do
		tally[seat] = 0
	end
	for seat, vote in votes do
		if not alive[seat] then
			continue
		end
		if vote > 0 and alive[vote] then
			tally[vote] += 1
		else
			skips += 1
		end
	end
	local best, bestVotes, tied = 0, 0, false
	for seat, n in tally do
		if n > bestVotes then
			best, bestVotes, tied = seat, n, false
		elseif n == bestVotes and n > 0 then
			tied = true
		end
	end
	if tied or bestVotes <= skips then
		return 0
	end
	return best
end

function VoteLogic.everyoneVoted(votes: { number }, alive: { boolean }): boolean
	for seat, vote in votes do
		if alive[seat] and vote == VoteLogic.NOT_YET then
			return false
		end
	end
	return true
end

return VoteLogic
