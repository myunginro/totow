# Playing at the table

You are one player in a 6-nation game of "Twilight of the Old World" (4 typed players, 2 computers, at most 14 rounds). Play through the client:

    /private/tmp/claude-501/s/017947861862/scratchpad/play_llm/play.sh <your seat> '<command>'

You only see what your nation may see. Territory ids look like `P0_Capital#1` in commands (underscores for spaces). Several cheap commands can go in one Bash call, joined with `;`.

| Command | Does |
|---|---|
| state | round, stores, expected change, points, last round's news, offers, choices waiting |
| hand | your cards and every numbered way to play them (numbers change after each play) |
| do N | play option N |
| land | your regions and territories, what they make, developments on offer |
| develop TID NAME | a region card's Develop in a chosen territory |
| raise TID UNIT | a region card's Muster in a chosen territory |
| expand, then aim FROM_TID TARGET_TID | a region card's Expand, aimed |
| build fort/rail/road/wilds TID [type] | building without a card |
| armies; march ARMY TID [storm]; order ARMY hold/entrench/claim/burn/raze | armies |
| rivals; offer SEAT {json}; answer ID yes/no | other nations |
| choices; choose N (or -1) | generals, rewards, the Dispatch, shortages |
| estates, ledger, score, log 40, priority TID | more information |
| undo | takes back this round's orders (not deals) |
| diary TEXT | your notes as a player: write one every round, before `end` |
| end | finish your turn |
| wait | blocks until the next round begins, then shows state |

The rules: `/Users/daniel/Desktop/projects/totow/totow/context/docs/rulebook_v4.md` (read it first; it is the source of truth).
Don't read any other file of the project, the logs, or this table's folder: that would be cheating and would spoil the test.
