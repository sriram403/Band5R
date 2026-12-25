# Driver reactions at 339bbe4

**Changes requested.** Independent static bug review by GPT-6.3 Astra. All ten findings are in scope. No game run. Mirror readability and 20-car frame cost remain unverified.

1. **Blocker, high confidence. TrafficCar.gd:1181–1191, HeadOn.gd:81–82.** Drive straight down the centre of a kind driver's lane with clear grass. While the van leads, the early return forces a 1.3 m dodge. That leaves the bodies overlapping laterally (1.12 + 0.9 m half-widths). The driver cannot reach the chosen grass target before contact. The arrogant driver's flinch is blocked too. Give active HeadOn steering priority here, with zero offset during a bluff and the chosen offset on yielding.

2. **Blocker, high confidence. HeadOn.gd:59–78, TrafficCar.gd:1040–1042, 955–960.** Make a kind driver commit to swerving, then return to your lane while a slower car is ahead of him. Once off is positive, he keeps the manoeuvre and overrides following brakes with at least 6 m/s. This also defeats the pause after a light bump. Preserve stops and braking for other obstacles, and end the manoeuvre when the van clears safely before the encounter.

3. **Blocker, high confidence. RoadTalk.gd:140–147, JunctionJam.gd:268, 916, 937.** Wait beside a fresh jam without helping for 16 seconds or longer. Nobody calls or mocks. Every driver starts with awake false and only knocking on the phone user's window sets it. Require awake only for the phone user and select stationary drivers.

4. **High confidence. RoadTalk.gd:205–235, 348–353.** Pull back into your lane before meeting a driver, pull alongside after tailgating, or speed up after crawling. The warning can last the full 3.2 seconds. The expiry checks ignore lane, speed and bluff changes. Recheck the original conditions, including whether the arrogant driver has flinched.

5. **High confidence. RoadTalk.gd:131–136, 155–169, 304–305.** Drive past the jam while your partner directs traffic, or stop just beyond a car to help. Drivers can still accuse both players of abandoning them. Crossing a single car queues two remarks and delivery checks only speed. Recheck that the van is leaving, the speaker is still stuck and nobody has intervened before speaking or keeping the line up.

6. **High confidence. RoadTalk.gd:327–358, Spite.gd:239–242.** Let a warning appear, then have the NPC hit the van and drive past. Its apology or panic can disappear as the old warning expires. RoadTalk checks only whether any bubble exists before hiding it. Save the displayed line or a bubble revision and clear only the same message.

7. **High confidence. JunctionJam.gd:1013–1022, 1081–1087, 1174–1180.** Step in front of a stationary driver who just asked if the way was clear, or step away after being told to move. The old statement stays until movement or timeout. Recheck clear, person and aside against the current blocker and pedestrian state while stopped.

8. **High confidence. RoadTalk.gd:247–266, 328, 347–355.** Jump beside a passing car and land, or stand up after crouching. The driver can keep asking about the action after passing. Store the action with the player and expire the line when the action changes, the player boards or the car passes.

9. **High confidence. RoadTalk.gd:306–313, 329.** With players far apart, let a passing driver greet one just before the other overtakes a car. The second player loses the one-time reaction because silence and the bubble count are shared across both locations. Apply both limits to players within hearing range of the proposed speaker.

10. **High confidence. RoadWords.gd:146–151, RoadTalk.gd:182–185.** Stay near a pushy driver for five moving seconds after a jam when an afterthought is selected. Both options are questions. The phone user and arrogant driver also have doubtful or questioning lines. Replace those options with statements in each driver's voice.
