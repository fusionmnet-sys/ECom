--!strict
-- What the server tells each player. Nobody is ever told who voted for whom, and who is fake
-- stays secret until the round is over (the fake one knows only about itself).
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
export type RoundView = {
	phase: string, -- "seat", "hunt", "meet", "end" or "board"
	round: number,
	endsAt: number,
	you: number,
	role: string, -- "human", "fake" or "watch"
	alive: boolean,
	placed: number, -- fuses in the generator
	carrying: boolean,
	order: string, -- what the loudspeaker says. The fake one only learns that it spoke
	orderEndsAt: number,
	darkEndsAt: number,
	killReadyAt: number, -- these two are 0 unless you are the fake one
	darkReadyAt: number,
	winner: string, -- "", "humans" or "fake"
	why: string,
	fakeSeat: number, -- 0 until the round is over
	names: { string },
	alives: { boolean },
	scores: { number },
}
return {}
