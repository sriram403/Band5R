#!/usr/bin/sed -Ef
# What a person sees of a walk (tools/play_walk.sh, tools/record_walk.sh pass the client's lines through this; the whole
# text is kept beside the run: client.log). Only what is listed here goes; a line nobody listed stays. RUN, RESULT,
# REFUSED, GATE and WALK END lines are read by other tools (tools/method/*): never dropped, never cut.
/^(RUN|RESULT:|REFUSED|GATE|STALLED|WALK END:)/b
/^  speed: /d
/^gate: .* SAME /d
/^gate: (restored observation written|held paused)/d
/^inputs held at the failure picture: /d
/^stuck picture: /d
/^run [^ ]+; inputs sent /d
/^step times: /d
/^shot: /d
/^(naresh|p1|p2|creatures|story): [[{"]/d
s/^(step .*) \(([0-9]+) s, frame [0-9]+\)$/\1 (\2 s)/
s/^(.{300}).{20,}$/\1 ... (whole line in the log)/
