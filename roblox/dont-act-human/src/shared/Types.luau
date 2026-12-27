--!strict
-- What the server tells each player. Nobody is ever told who is fake, or who voted for whom.
export type SeatView = { id: number, name: string, userId: number, alive: boolean, voted: boolean }
export type Line = { id: number, by: number, key: string, target: number }
export type Result = {
	outId: number, -- 0 when nobody was voted out
	outName: string,
	wasFake: boolean,
	winner: string, -- "humans", "fake", or "" when the round goes on
}
export type MeetingView = {
	phase: string, -- "free", "vote" or "result"
	endsAt: number, -- on the shared server clock
	title: string,
	subtitle: string,
	you: number, -- your seat, or 0 when you are only watching
	myVote: number, -- -1 not yet, 0 skipped, or a seat
	seats: { SeatView },
	lines: { Line },
	result: Result?,
}
return {}
