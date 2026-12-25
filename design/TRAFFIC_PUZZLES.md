# Traffic knots: four small puzzles (proposal, 2026-12-25, nothing built)

The user: "their indicator should show which way they want to move so i would clear the traffic according to that, and
this could be a mini game". Solved on paper by `design/traffic_search.py` (17 s), not yet tried by a person.

**What a player can see**
- **The indicator is where he wants to go.** None = straight on. His bubble says what stops him.
- **Calm** nods and does as told. **On his phone** hears nothing until you knock on his window. **Pushy** (red, fist)
  rolls into every gap; he stays back only while somebody stands in front of him. **Arrogant** (dark glasses) says
  "After you." and moves only once another driver has made room.
- Whoever has a clear way drives off by himself. Nobody backs into the car behind him.

Sketches from above: you come from the left, `>` `<` is the way a nose points, the side road goes down.

## Knot 4, the boldest: the wedding
```
  small>      BAND TRUCK>   <white      small: straight on     truck: right, into the side road
                            <red        white: straight on     red: straight on
                 ^black                 black: right, out of the side road
```
A wedding has met itself. The band plays on the open truck (calm), the groom is in the black car (arrogant: "It's MY
day"), his uncle in the red one (pushy), the best man in the white one is on his phone, a guest in the small car is calm.
Guests' cars stand close behind red, white and small, so those three can't back.
- **Shortest (5):** truck back / groom back, red slips out / truck half into the side road / knock on the white car,
  he and the small one leave / truck back once more, the groom leaves, the truck goes in.
- **New:** one car has to move twice, first into a place where it can't stay. The right step looks wrong.
- **Wrong order:** call the small car on and it shuts the room behind the truck: the band stops playing, everybody
  honks, and you must send it back first. **Free again:** the band strikes up and they all wave.
- **Two players:** one with the truck, the other knocks and faces the groom. **Alone:** the same five steps, more walking.

## Knot 3: you are the cork
```
  red>  OUR VAN>            <truck      truck: left, back into his own lane     red: straight on
                         [broken down]  white: left, out of the side road
             ^white
```
A car has broken down, bonnet up. The truck came round it and now faces your van. Red sits on your back doors.
- **Shortest (4):** wave red back and stay in front of him / van back / the truck swings in and is gone, van on / knock
  on the white car (this can come first).
- **New:** your own van is a piece, and the car behind you is the one to move first.
- **Wrong order:** drive on and you stand nose to nose with the truck while red closes up behind. Leave red and he is at
  your back doors before the van has moved.
- **Two players:** one holds red, one drives; it needs both. **Alone:** only works if red waits some seconds after you
  walk off, so you run for the van. That waiting is a rule we must build.

## Knot 2: after you
```
              white>      <truck        white: right, into the side road     truck: straight on
                ^black                  black: right, out of the side road
                ^small (behind black)   small: left, out of the side road
```
- **Shortest (4):** white back / knock on the small car / small back / black back; the rest leave by themselves.
- **New:** the one in the way refuses, and there is a sleeper behind him. You work from the back of the queue.
- **Wrong order:** ask the black one first: he looks away, "After you.", and all the others honk at you.
- **Two players:** one at the back of the side road, one in front, calling to each other. **Alone:** walk round.

## Knot 1: the man on his phone (built, in the demo)
```
        truck>            <red          truck: right, into the side road     red: straight on
                ^white                  white: right, out of the side road
```
- **Shortest (3):** knock on the white car / wave red back and stay in front of him / once white is out, step aside.
- **Teaches:** read the driver, then hold the pushy one. **Wrong order:** walk off early and red shuts the gap again.
- **Two players:** one holds red, one knocks. **Alone:** knock first, then hold.

## Proof on paper
| Knot | Steps (signals among them) | Positions, 2 players / 1 | Dead ends | One signal enough? |
|---|---|---|---|---|
| 1 | 3 (1) | 157 / 90 | 0 | no |
| 2 | 4 (3) | 6158 / 1091 | 0 | no |
| 3 | 4 (1) | 176 / 105 (alone only with the waiting) | 0 | no |
| 4 | 5 (4) | 46224 / 7150 | 0 | no |

No dead ends: every mistake can be undone. A step is a wave, a knock, standing in front, stepping aside or driving the van.
The paper has flat cars on fixed lines and whole moves only: timing, walking and how hard it feels are not proven.

## Where they stand
| Knot | Side road | Met how |
|---|---|---|
| 1 | in town, just after the petrol station | you leave the station and the road is shut |
| 2 | the end of town, 530 m on | round the bend, you hear the horns first |
| 3 | at the second player's house, 370 m on | the first drive together |
| 4 | the last one before the windmill, 420 m on | you hear the band before you see it |

**A catch:** in the opening plan the first player drives alone until the second one's house. So 1 and 2 are met by one
player, and only 3 and 4 have a job for both. Between 2 and 3 there are also the nails and the flat tyre: it may be a lot.
**Ignored:** after four minutes they sort it out one at a time. Driving round over the grass is allowed where the van fits;
not checked at the four places.

## Building it
- **Stays:** drivers, signals, knocking, bubbles, room checks (they already count our van), driving off afterwards.
- **New:** a knot as a table (who, where, which way) instead of code for one place; indicators from that table; pushy
  waits after you walk off; each knot's own way of sorting itself out; the guests' cars; the band, its sound, the bonnet.
- **Order:** 1. the table, with knot 1 unchanged on it. 2. Knot 3 in the demo yard, the biggest unknown (a real van among
  them). 3. Knot 2. 4. Knot 4 with plain cars, then the band. 5. Onto the road, one at a time, each after you played it.

## Questions
1. **How many before the windmill?** A: two, knot 1 in town and knot 3 at the second player's house, the wedding later in
   the trip. B: all four. *My pick: A, four in 1.3 km is a traffic game.*
2. **The wedding?** A: with band, groom and guests. B: the same knot with ordinary cars. *My pick: A.*
3. **Alone at knot 3:** A: red waits about 14 seconds after you walk off. B: he waits until you are back in the van.
   *My pick: A, it makes you run; B if it turns out too tight.*
