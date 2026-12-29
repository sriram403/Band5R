class_name KnotLevels
extends RefCounted

## The junctions of KnotPuzzle. "easy" is MADE BY design/junctions/easy.js, "medium" and "hardest" by many.js; both prove for
## each one that it can be solved and that no mistake locks anybody out.
## A car: from, to, wrong lane, front at, length, mind, spaces he can back, kind, paint. Wrong lane: null; a column: overtook until
## there; [a, b]: pulled out at a, meant to be back in at b, and told to back up he goes back into his own lane behind a.
## "alone": no queue behind them, and pulled out round something that stays: back in his lane he still has to go round it.
## "parked": nobody in it; it leaves when the others have gone.

const M := TrafficCar.Mind
const ALL := {
	# by hand: P1's gate (KnotGate). The truck stands parked in the far lane, the hatch pulled round it, the estate faces him
	"first": [
		{"narrow": false, "alone": true, "way": "1- 2+ 1+", "cars": [
			["W", "E", [4, 8], 9, 2, M.PASSIVE, 2, "hatch", 0],
			["E", "W", null, 12, 2, M.PASSIVE, 6, "estate", 3],
			["W", "E", null, 10, 3, M.PASSIVE, 0, "truck", 4, "parked"]]},
	],
	# by hand: after the station, the same the other way round, but two pulled out: the last one in the row has to go first
	"second": [
		{"narrow": false, "alone": true, "way": "2- 1- 3+ 1+ 2+", "cars": [
			["E", "W", [9, 4], 14, 2, M.PASSIVE, 5, "hatch", 0],
			["E", "W", [9, 4], 12, 2, M.CAREFUL, 5, "estate", 1],
			["W", "E", null, 7, 2, M.PASSIVE, 0, "van", 2],
			["E", "W", null, 13, 3, M.PASSIVE, 0, "truck", 4, "parked"]]},
	],
	"easy": [
		{"narrow": true, "way": "1- 1+ 3+", "cars": [
			["E", "W", [13,6], 8, 3, M.PASSIVE, 4, "truck", 4],
			["W", "S", null, 8, 2, M.AGGRESSIVE, 0, "van", 2],
			["W", "E", null, 10, 2, M.CAREFUL, 4, "estate", 1]]},
		{"narrow": true, "way": "1- 2+ 1+", "cars": [
			["E", "W", [12,8], 9, 3, M.CAREFUL, 4, "truck", 4],
			["S", "E", null, 8, 2, M.CAREFUL, 4, "pickup", 1],
			["E", "W", null, 9, 2, M.AGGRESSIVE, 0, "hatch", 2]]},
		{"narrow": false, "way": "1- 1+ 2+", "cars": [
			["W", "E", [4,9], 10, 3, M.PASSIVE, 4, "truck", 4],
			["E", "S", null, 7, 2, M.CAREFUL, 3, "estate", 1],
			["E", "W", null, 11, 2, M.AGGRESSIVE, 0, "hatch", 0]]},
		{"narrow": true, "way": "2- 1+ 2+", "cars": [
			["S", "W", null, 6, 3, M.PASSIVE, 1, "truck", 4],
			["W", "E", [6,13], 10, 2, M.PASSIVE, 2, "hatch", 2],
			["E", "W", null, 11, 2, M.AGGRESSIVE, 0, "estate", 3]]},
		{"narrow": false, "way": "3- 2+ 3+", "cars": [
			["W", "E", null, 14, 3, M.AGGRESSIVE, 0, "truck", 4],
			["S", "E", null, 6, 2, M.PASSIVE, 2, "hatch", 0],
			["E", "W", [13,7], 7, 2, M.PASSIVE, 3, "van", 2]]},
		{"narrow": false, "way": "1- 1+ 2+", "cars": [
			["W", "E", [4,9], 10, 3, M.CAREFUL, 4, "truck", 4],
			["S", "W", null, 8, 2, M.ARROGANT, 4, "estate", 3],
			["S", "E", null, 6, 2, M.AGGRESSIVE, 0, "pickup", 1]]},
		{"narrow": false, "way": "1- 1+ 3+", "cars": [
			["E", "W", [8,4], 12, 3, M.PASSIVE, 3, "truck", 4],
			["W", "S", null, 9, 2, M.AGGRESSIVE, 0, "van", 2],
			["W", "S", null, 7, 2, M.ARROGANT, 2, "estate", 1]]},
		{"narrow": true, "way": "3- 2+ 3+", "cars": [
			["S", "W", null, 6, 3, M.AGGRESSIVE, 0, "truck", 4],
			["S", "W", null, 8, 2, M.ARROGANT, 0, "pickup", 1],
			["W", "E", [5,11], 10, 2, M.PASSIVE, 3, "hatch", 2]]},
		{"narrow": false, "way": "2- 2+ 3k 3+", "cars": [
			["W", "S", null, 11, 3, M.AGGRESSIVE, 0, "truck", 4],
			["W", "E", [6,13], 12, 2, M.PASSIVE, 4, "estate", 1],
			["E", "W", null, 6, 2, M.CARELESS, 0, "hatch", 0]]},
		{"narrow": true, "way": "1- 1+ 2k 2+", "cars": [
			["W", "E", [7,13], 13, 3, M.PASSIVE, 4, "truck", 4],
			["E", "S", null, 5, 2, M.CARELESS, 2, "hatch", 2],
			["E", "S", null, 8, 2, M.AGGRESSIVE, 0, "estate", 3]]},
		{"narrow": false, "way": "2k 2- 2+ 3+", "cars": [
			["W", "E", null, 8, 3, M.AGGRESSIVE, 0, "truck", 4],
			["E", "W", [9,2], 11, 2, M.CARELESS, 3, "hatch", 0],
			["W", "E", null, 10, 2, M.CAREFUL, 4, "van", 2]]},
		{"narrow": true, "way": "2- 3+", "cars": [
			["W", "S", null, 11, 3, M.AGGRESSIVE, 0, "truck", 4],
			["S", "E", null, 3, 2, M.CAREFUL, 4, "estate", 3],
			["E", "S", null, 10, 2, M.PASSIVE, 2, "pickup", 1]]},
		{"narrow": true, "way": "2- 1+", "cars": [
			["W", "S", null, 14, 3, M.PASSIVE, 4, "truck", 4],
			["S", "E", null, 3, 2, M.PASSIVE, 4, "van", 2],
			["W", "S", null, 11, 2, M.AGGRESSIVE, 0, "estate", 1]]},
		{"narrow": true, "way": "1- 3+", "cars": [
			["S", "W", null, 3, 3, M.PASSIVE, 4, "truck", 4],
			["W", "S", null, 12, 2, M.AGGRESSIVE, 0, "pickup", 1],
			["E", "S", null, 12, 2, M.PASSIVE, 3, "hatch", 2]]},
	],
	"medium": [
		{"narrow": true, "way": "2k 2- 4+ 3+ 3- 4- 2+ 3+ 4+", "cars": [
			["E", "W", null, 9, 3, M.AGGRESSIVE, 3, "truck", 4],
			["S", "W", null, 4, 2, M.CARELESS, 3, "hatch", 0],
			["E", "S", null, 11, 2, M.PASSIVE, 3, "estate", 3],
			["W", "S", null, 15, 2, M.ARROGANT, 5, "van", 2]]},
		{"narrow": true, "way": "4k 4+ 3+ 1+ 3- 4- 2+ 3+ 4+", "cars": [
			["E", "W", null, 9, 3, M.PASSIVE, 3, "truck", 4],
			["S", "W", null, 3, 2, M.ARROGANT, 3, "estate", 3],
			["E", "S", null, 11, 2, M.PASSIVE, 3, "pickup", 1],
			["W", "S", null, 15, 2, M.CARELESS, 5, "hatch", 2],
			["E", "W", 8, 10, 2, M.AGGRESSIVE, 2, "estate", 3]]},
		{"narrow": false, "way": "2k 2- 1+ 4- 2+ 4+", "cars": [
			["S", "E", null, 8, 3, M.PASSIVE, 0, "truck", 4],
			["W", "S", null, 10, 2, M.CARELESS, 1, "van", 2],
			["E", "S", null, 8, 2, M.AGGRESSIVE, 0, "estate", 1],
			["W", "E", 10, 12, 2, M.ARROGANT, 3, "hatch", 0]]},
		{"narrow": true, "way": "3- 4k 4- 2+ 4+ 3+", "cars": [
			["E", "W", 8, 10, 3, M.AGGRESSIVE, 5, "truck", 4],
			["S", "W", null, 5, 2, M.PASSIVE, 4, "pickup", 1],
			["E", "S", null, 8, 2, M.CAREFUL, 5, "hatch", 2],
			["E", "S", null, 11, 2, M.CARELESS, 4, "estate", 3]]},
		{"narrow": true, "way": "3k 3- 1+ 2+ 3+ 4+", "cars": [
			["S", "W", null, 5, 3, M.PASSIVE, 4, "truck", 4],
			["W", "S", null, 11, 2, M.ARROGANT, 2, "estate", 1],
			["E", "S", null, 10, 2, M.CARELESS, 4, "hatch", 0],
			["E", "S", null, 7, 2, M.CAREFUL, 5, "van", 2]]},
		{"narrow": false, "way": "3- 2- 1- 1+ 2+ 3+", "cars": [
			["W", "E", 10, 12, 3, M.PASSIVE, 4, "truck", 4],
			["W", "E", 7, 9, 2, M.ARROGANT, 4, "hatch", 2],
			["W", "S", null, 10, 2, M.PASSIVE, 5, "estate", 3],
			["E", "S", null, 8, 2, M.AGGRESSIVE, 0, "pickup", 1]]},
		{"narrow": false, "way": "3- 2- 1- 1+ 2+ 3+", "cars": [
			["W", "E", 10, 12, 3, M.PASSIVE, 4, "truck", 4],
			["W", "E", 7, 9, 2, M.ARROGANT, 4, "hatch", 0],
			["S", "E", null, 7, 2, M.PASSIVE, 3, "van", 2],
			["E", "S", null, 8, 2, M.AGGRESSIVE, 0, "estate", 1]]},
		{"narrow": false, "way": "1k 2- 1+ 4- 2+ 4+", "cars": [
			["S", "E", null, 8, 3, M.CARELESS, 0, "truck", 4],
			["W", "S", null, 10, 2, M.PASSIVE, 1, "estate", 3],
			["E", "S", null, 8, 2, M.AGGRESSIVE, 0, "pickup", 1],
			["W", "E", 10, 12, 2, M.ARROGANT, 3, "hatch", 2]]},
		{"narrow": true, "way": "3- 4k 4- 2+ 4+ 3+", "cars": [
			["E", "W", 8, 10, 3, M.AGGRESSIVE, 5, "truck", 4],
			["S", "W", null, 5, 2, M.CAREFUL, 4, "van", 2],
			["E", "S", null, 8, 2, M.PASSIVE, 5, "estate", 1],
			["E", "S", null, 11, 2, M.CARELESS, 4, "hatch", 0]]},
		{"narrow": false, "way": "1- 4k 4- 2+ 1+ 4+", "cars": [
			["S", "E", null, 8, 3, M.PASSIVE, 1, "truck", 4],
			["W", "S", null, 10, 2, M.ARROGANT, 2, "pickup", 1],
			["E", "S", null, 8, 2, M.AGGRESSIVE, 2, "hatch", 2],
			["W", "E", 10, 12, 2, M.CARELESS, 4, "estate", 3]]},
	],
	"hardest": [
		{"narrow": true, "way": "1- 2- 3- 5k 5- 6- 2+ 1+ 5+ 6+ 3+", "cars": [
			["W", "S", null, 9, 3, M.CAREFUL, 5, "truck", 4],
			["W", "S", null, 11, 2, M.PASSIVE, 4, "hatch", 0],
			["E", "S", null, 8, 2, M.PASSIVE, 4, "estate", 3],
			["S", "E", null, 5, 2, M.AGGRESSIVE, 4, "van", 2],
			["W", "S", 8, 11, 2, M.CARELESS, 1, "pickup", 1],
			["E", "S", null, 12, 2, M.ARROGANT, 5, "estate", 1]]},
		{"narrow": true, "way": "1- 2- 3- 5- 6k 6- 2+ 1+ 5+ 6+ 3+", "cars": [
			["W", "S", null, 9, 3, M.CAREFUL, 3, "truck", 4],
			["W", "S", null, 11, 2, M.ARROGANT, 4, "estate", 3],
			["E", "S", null, 9, 2, M.PASSIVE, 5, "pickup", 1],
			["S", "E", null, 5, 2, M.AGGRESSIVE, 4, "hatch", 2],
			["W", "S", 8, 11, 2, M.PASSIVE, 4, "estate", 3],
			["E", "S", null, 12, 2, M.CARELESS, 5, "pickup", 1]]},
		{"narrow": true, "way": "1- 2- 3k 5- 3- 2+ 1+ 3+ 5+", "cars": [
			["W", "S", null, 9, 3, M.CAREFUL, 5, "truck", 4],
			["W", "S", null, 11, 2, M.PASSIVE, 4, "van", 2],
			["E", "S", null, 12, 2, M.CARELESS, 4, "estate", 1],
			["S", "E", null, 5, 2, M.AGGRESSIVE, 4, "hatch", 0],
			["W", "S", 8, 11, 2, M.PASSIVE, 1, "van", 2]]},
	],
}
