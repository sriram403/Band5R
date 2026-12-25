class_name KnotLevels
extends RefCounted

## The junctions of KnotPuzzle. MADE BY design/junctions/many.js, which proves for each one that it can be solved and that no
## mistake locks anybody out. The first of each kind is the one of the page (junctions.html).
## A car: from, to, overtook until column (or null), front at, length, mind, spaces he can back, kind, paint.

const M := TrafficCar.Mind
const ALL := {
	"easy": [
		{"narrow": false, "way": "2k 2- 3- 2+ 3+", "cars": [
			["W", "E", 7, 7, 3, M.AGGRESSIVE, 5, "truck", 4],
			["E", "W", null, 11, 2, M.CARELESS, 3, "hatch", 0],
			["S", "W", null, 10, 2, M.PASSIVE, 4, "estate", 3]]},
		{"narrow": true, "way": "2k 2- 2+ 4+ 3+", "cars": [
			["W", "E", 10, 11, 3, M.AGGRESSIVE, 3, "truck", 4],
			["E", "S", null, 9, 2, M.CARELESS, 2, "estate", 3],
			["W", "E", 6, 8, 2, M.PASSIVE, 5, "pickup", 1],
			["W", "S", null, 9, 2, M.PASSIVE, 2, "hatch", 2]]},
		{"narrow": true, "way": "1- 2k 2- 3+ 1+", "cars": [
			["W", "S", null, 11, 3, M.CAREFUL, 3, "truck", 4],
			["W", "S", 10, 4, 2, M.CARELESS, 5, "van", 2],
			["S", "E", null, 3, 2, M.PASSIVE, 3, "estate", 1]]},
		{"narrow": false, "way": "2k 2- 3+ 1+ 2+", "cars": [
			["W", "S", null, 10, 3, M.PASSIVE, 2, "truck", 4],
			["E", "S", null, 9, 2, M.CARELESS, 2, "pickup", 1],
			["W", "E", 10, 11, 2, M.ARROGANT, 2, "hatch", 2]]},
		{"narrow": false, "way": "3- 2- 2+ 3+ 4+", "cars": [
			["E", "S", null, 9, 3, M.AGGRESSIVE, 0, "truck", 4],
			["W", "E", 10, 11, 2, M.ARROGANT, 1, "estate", 1],
			["S", "E", null, 5, 2, M.PASSIVE, 4, "hatch", 0],
			["W", "S", null, 8, 2, M.PASSIVE, 2, "van", 2]]},
		{"narrow": true, "way": "2- 3- 3+ 2+", "cars": [
			["S", "E", null, 6, 3, M.AGGRESSIVE, 4, "truck", 4],
			["W", "S", null, 11, 2, M.PASSIVE, 5, "hatch", 2],
			["W", "S", null, 13, 2, M.PASSIVE, 5, "estate", 3]]},
		{"narrow": false, "way": "1- 2+ 3+ 1+", "cars": [
			["W", "E", 8, 11, 3, M.CAREFUL, 3, "truck", 4],
			["E", "S", null, 7, 2, M.PASSIVE, 5, "hatch", 0],
			["W", "S", null, 11, 2, M.PASSIVE, 3, "van", 2],
			["E", "S", null, 9, 2, M.AGGRESSIVE, 2, "estate", 1]]},
		{"narrow": true, "way": "2- 3- 2+ 3+", "cars": [
			["S", "W", null, 5, 3, M.AGGRESSIVE, 3, "truck", 4],
			["E", "S", 7, 9, 2, M.PASSIVE, 3, "estate", 3],
			["W", "S", null, 14, 2, M.ARROGANT, 5, "pickup", 1]]},
		{"narrow": true, "way": "3+ 3- 2+ 3+", "cars": [
			["W", "E", null, 10, 3, M.AGGRESSIVE, 4, "truck", 4],
			["S", "W", null, 4, 2, M.ARROGANT, 4, "van", 2],
			["W", "S", null, 12, 2, M.PASSIVE, 5, "estate", 1]]},
		{"narrow": false, "way": "2- 3+ 2+", "cars": [
			["S", "E", null, 8, 3, M.AGGRESSIVE, 3, "truck", 4],
			["W", "S", null, 10, 2, M.CAREFUL, 5, "pickup", 1],
			["E", "W", null, 10, 2, M.PASSIVE, 3, "hatch", 2]]},
		{"narrow": true, "way": "3- 2+ 3+", "cars": [
			["S", "W", null, 7, 3, M.AGGRESSIVE, 5, "truck", 4],
			["E", "W", 8, 7, 2, M.PASSIVE, 2, "estate", 1],
			["W", "S", null, 12, 2, M.CAREFUL, 2, "hatch", 0]]},
		{"narrow": true, "way": "1k 1- 1+ 3+ 4+", "cars": [
			["W", "E", 10, 11, 3, M.CARELESS, 3, "truck", 4],
			["E", "S", null, 9, 2, M.AGGRESSIVE, 2, "hatch", 2],
			["W", "E", 6, 7, 2, M.PASSIVE, 5, "estate", 3],
			["W", "S", null, 8, 2, M.PASSIVE, 2, "pickup", 1]]},
		{"narrow": true, "way": "1k 1- 3+ 1+ 2+", "cars": [
			["W", "S", null, 12, 3, M.CARELESS, 3, "truck", 4],
			["W", "S", 7, 7, 2, M.CAREFUL, 1, "hatch", 0],
			["S", "E", null, 5, 2, M.PASSIVE, 4, "van", 2]]},
		{"narrow": false, "way": "2k 2- 3+ 1+ 2+", "cars": [
			["W", "S", null, 11, 3, M.ARROGANT, 5, "truck", 4],
			["E", "S", null, 9, 2, M.CARELESS, 2, "estate", 3],
			["W", "E", 10, 11, 2, M.PASSIVE, 2, "pickup", 1]]},
		{"narrow": false, "way": "3- 3+ 4+ 2+", "cars": [
			["W", "E", 8, 11, 3, M.AGGRESSIVE, 3, "truck", 4],
			["E", "S", null, 7, 2, M.PASSIVE, 5, "van", 2],
			["W", "S", null, 11, 2, M.PASSIVE, 3, "estate", 1],
			["E", "S", null, 9, 2, M.CAREFUL, 2, "hatch", 0]]},
		{"narrow": false, "way": "2- 3+ 2+", "cars": [
			["S", "E", null, 8, 3, M.AGGRESSIVE, 3, "truck", 4],
			["W", "S", null, 10, 2, M.PASSIVE, 5, "pickup", 1],
			["E", "W", null, 10, 2, M.CAREFUL, 5, "hatch", 2]]},
		{"narrow": true, "way": "3- 2+ 3+", "cars": [
			["S", "W", null, 7, 3, M.AGGRESSIVE, 5, "truck", 4],
			["E", "W", 8, 9, 2, M.CAREFUL, 1, "estate", 1],
			["W", "S", null, 12, 2, M.PASSIVE, 3, "hatch", 0]]},
		{"narrow": true, "way": "1k 1- 3+ 1+ 2+", "cars": [
			["W", "S", null, 12, 3, M.CARELESS, 3, "truck", 4],
			["W", "S", 7, 7, 2, M.PASSIVE, 1, "hatch", 2],
			["S", "E", null, 5, 2, M.CAREFUL, 4, "estate", 3]]},
		{"narrow": false, "way": "1k 1- 3- 3+", "cars": [
			["W", "S", null, 4, 3, M.CARELESS, 5, "truck", 4],
			["W", "E", 10, 12, 2, M.AGGRESSIVE, 3, "hatch", 0],
			["E", "S", null, 8, 2, M.PASSIVE, 3, "van", 2]]},
		{"narrow": false, "way": "1- 3+ 1+ 4+", "cars": [
			["W", "E", 8, 11, 3, M.PASSIVE, 3, "truck", 4],
			["E", "S", null, 7, 2, M.AGGRESSIVE, 3, "estate", 3],
			["W", "S", null, 11, 2, M.PASSIVE, 3, "pickup", 1],
			["E", "S", null, 9, 2, M.CAREFUL, 2, "hatch", 2]]},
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
		{"narrow": true, "way": "1- 3- 5k 5- 2+ 3+ 1+ 5+", "cars": [
			["W", "S", null, 9, 3, M.PASSIVE, 5, "truck", 4],
			["S", "E", null, 6, 2, M.PASSIVE, 5, "pickup", 1],
			["W", "S", null, 11, 2, M.CAREFUL, 4, "hatch", 2],
			["S", "E", null, 4, 2, M.AGGRESSIVE, 4, "estate", 3],
			["W", "S", 8, 11, 2, M.CARELESS, 1, "pickup", 1]]},
	],
}
