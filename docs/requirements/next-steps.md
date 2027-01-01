# What to do next

**Status:** written on 1 January at the developer's request ("write only documentation of what should be done next"). Building is paused ("dont do any more implementations"). Start a round only when the developer asks for it.

Each line says whether it has a yes. "Suggested" is the manager's idea and needs one. The rules of each round stay in its own file; this page gives the order and what is newer.

| Order | Round | What the player gets | Yes? |
| --- | --- | --- | --- |
| 1 | [S4](#1-s4-tools-and-manual) | Take the tools and the manual from the tool wall | Agreed, not started |
| 2 | [Test repairs](#2-test-repairs) | Nothing to see: four checks tell the truth again | Suggested |
| 3 | [Playtest](#3-playtest-of-the-start) | The start played by someone new | Suggested |
| 4 | [S5](game-start.md#s5-the-landing) | The landing: dark, a ship's sound, the ship lifts off | Main choice picked |
| 5 | [S6](game-start.md#s6-the-task-lines) | Task lines | Open: lines or none, after playing S4 |
| 6 | [J1](#4-j1-the-garage-as-a-job) | The truck garage as the second job | Agreed, needs a fresh look first |
| 7 | [PF1](what-is-left.md#pf1-skip-whats-behind-walls) | A faster game indoors | Requested, how is open |
| 8 | [L4](what-is-left.md#l4-a-dark-screen-that-moves) | Something moves during the drive | Probably answered by the loading screen with the truck. Ask, then close it |

The order is suggested. S4, S5, S6, J1 and L4 all change `scripts/main.gd`: one of them at a time. Claim the ID first with `tools/requirement.ps1`.

Also asked for, and to be thought through with the developer before any round: flat roofs and roof colours, and the kinds of jobs. Their words are in [TASTE](../TASTE.md). The economy is drafted and its first prices are **done** (ingots at 20, scrap rates, truck bill, tools, the 30-ingot house job); [what is built and what is not](../economy.md#built-or-not-2-january).

## 1. S4, tools and manual

Rules and done points: [S4](game-start.md#s4-your-tools-and-the-manual). Agreed on 31 December ("Yes, build both"), as something the player does, not a cutscene.

**In the code today** (read on 1 January, not tried)

- The player can already hang a tool up and take it back: `toggle_storage` in `scripts/player/salvage_tool.gd`. What hangs there is `state.stored_tools`, for the session only.
- So the start can begin with the screwdriver and the wrench in `stored_tools`. `scripts/main.gd` already fills that list when the player arrives from a drive.
- After quitting in the unfinished start they hang on the wall again. That is the agreed rule, and nothing has to be saved.
- The ledge under the tools is part of `scripts/factory/tool_wall.gd`. Its tray of spare screws is on the right, the book needs a place beside it.
- M opens the manual through `manual.open(...)` in `main.gd`. E on the book can use the same.
- The tools are seen in the hands from the first moment. The first view and the checks `demo_job` and `moving_in` were made that way: look at both again.

**To watch**

- The player now starts in the cab. The tool wall is in the trailer behind them: do they find it?
- "Skip the start" must leave both tools in the hands or on the wall, each once.
- Moving in and taking the tools work in any order, also with the bag left for later.

## 2. Test repairs

Suggested. No change to the game. All four were there before S3.

| Check | What is wrong |
| --- | --- |
| `tool_shop` | 52 of 53. Key 5 is expected to say "sold at the depot" and the line writes "Depot". Decide which spelling is right; `scripts/ui/hud.gd` has the small one |
| `round_trip` | Does not start: it calls `_adopt()`, which is not in the file (`tests/round_trip.gd`, line 152). So the drive there and back is not covered by it |
| `bench` | 269 of 269, but reported as failed: it calls `contract_prompt()`, which the HUD no longer has (line 100) |
| Testing mode with `mechanic_manual,l2_repairs,toy_box` | 225 of 225, but `verify.ps1` calls it failed for leaked resources at exit |

**Done when** each passes and is reported as passed, and `round_trip` was seen to fail on a broken drive.

**Never run, from S2:** a failed save at signing, handing in or skipping, and those buttons pressed twice. The test needs the developer's OK, because its script deletes its own test save.

## 3. Playtest of the start

Open `tools/Game start.cmd`. It starts a new game each time and leaves the player's save alone. Best with someone who has never played.

- Did they see the bag, and understand the outlines? The picture's and the bear's are the faintest.
- Is starting inside the truck right? It was the manager's idea and was kept with the round.
- On turning round they see mostly wall, with the way out to one side. Did they find the bench and the fridge?
- Did the cab feel like theirs? Did they want to put something elsewhere?
- Where did they stop and not know what to do? That decides which [task lines](game-start.md#the-task-lines) are needed.

The task lines on that page still name the Burner, FINISH and selling at the wheel. Reword them for the Compactor and Sol's kiosk before S6.

## 4. J1, the garage as a job

Rules: [J1](truck-garage.md#j1-the-garage-on-the-travel-menu). Written before Sol's kiosk was there, so go through it with the developer first:

- Jobs are now given, handed in and sold at the kiosk, and the wheel only drives. Where does the dark garage with "Finish the first house" show: at the kiosk, at the wheel or both?
- `data/contracts.tres` lists only the Depot and the house as places. The garage is a [preview](<../../tools/Truck garage.cmd>).
- The developer wants to rethink the kinds of jobs. Ask whether J1 waits for that.

## Questions for the developer

Ask each when its round comes up.

1. Repair the four checks before S4, or later?
2. Task lines on screen, or none? After playing S4.
3. Does J1 wait for the new thinking about jobs?
4. Is L4 closed by the loading screen?
5. The two paused folders on the laptop, the cul-de-sac and the radio news: [L3](what-is-left.md#l3-paused-work-decide-dont-build).
