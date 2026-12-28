# Calm fasteners and mechanic view

**Status:** agreed. The developer said yes to choices A–H on 26 December 2026.

**Goal:** the house looks like a home until the player chooses to look at it as a mechanic.

Today the bolts and glowing marks can be seen from across the street, so the house looks like a construction kit.

## Agreed

- The house should stop looking like a construction kit.
- Mechanic view is a toggle. While it is on, the fasteners that the tool in hand can undo light up.
- Auto mode goes away, as the last round.

## Choices

| # | Choice | Suggested |
| --- | --- | --- |
| A | Bolt you aim at, view off | Lights up if the tool in hand can undo it now. No other fastener lights up |
| B | Right tool, but the part is still blocked | Dim in mechanic view, so the player looks for what is in the way |
| C | Fastener that needs another tool | No light |
| D | Reach of mechanic view | 6 m, about one room. Never through walls or panels |
| E | Key for mechanic view | V, which is free. No cost, no timer. Starts off each session |
| F | Wrench and ratchet, once Auto is gone | One wrench slot. The ratchet upgrade replaces the manual wrench, as Auto does now |
| G | Powered cutter, once Auto is gone | One cutter slot, the plasma cutter. No object has a weld, so the powered cutter has nothing to cut |
| H | Changing tools, once Auto is gone | 1 screwdriver, 2 wrench, 3 plasma cutter. The wheel steps through owned tools, Q returns to the last one |

F and G change only the tool slots. Upgrades, their prices and what they unlock stay the same.

## Rounds

### 1. Calm fasteners

From the street the player sees walls and a door, not rows of orange bolts. Up close the fasteners are still there,
and the one under the crosshair lights up.

- Covers everything the player takes apart: house, stairs, shelves, appliances and furniture.
- Bolts are smaller and dark steel. Nothing on a fastener glows until it is aimed at.
- Shape tells the tool: a hex head for the wrench, a cross for the screwdriver, a scored line for the plasma cutter.
- The lining's wood screws already look right. They only gain the light when aimed at.
- The area that can be aimed at stays exactly as it is. Only what is drawn changes.
- The steel hints say "cyan mark". Reword them to match the new mark.
- Auto still works. The light follows the tool that Auto picks.

**Done when:** a check covers that the light goes to the aimed fastener only, that it stays off with the wrong tool or
a blocked part, and that the aiming areas have not changed. Screenshots of the street, a room and an open
appliance have been looked at.

**Playtest:** does it look like a house now, and can you still find the bolts?

### 2. Mechanic view

Press V: the fasteners that fit the tool in hand light up. Press V again and the home is back.

- Bright means it can be undone now. Dim follows choice B.
- Change tools and the lights follow at once. So do they when a part comes off and frees the one behind it.
- With full hands there is no tool, so nothing lights up. The view stays on and returns with the tool.
- Undone fasteners don't light up. Scenery never does.
- The screen shows that the view is on.
- While Auto exists, the lights follow the tool it picks for the fastener aimed at. With none aimed at, they stay
  with the last such tool, the screwdriver before the first one.

**Code note:** the living room already has about 1700 draw calls. Don't give every fastener its own material or light.
"Blocked" here means other parts, or a load on top, hold it. Full hands are a separate case.

**Done when:** a check covers each tool, a blocked part that becomes free, the reach, a fastener behind a panel and full
hands. The frame rate in the living room has been measured with the view on and off.

**Playtest:** do you switch it on when you need it, or leave it on all the time?

### 3. Remove Auto

The player picks the tool. Looking at the fastener, or using mechanic view, tells which one.

- Auto is gone from the keys, the screen and the code. Key 0 does nothing. The game starts with the wrench.
- The tool in hand never changes by itself. The one exception is choice F, when the ratchet is installed.
- The wrong tool does nothing and says which one is needed. The card at the bottom already does this
  ("Bolt / Requires manual wrench"). Keep it, with the tool names from choices F and G.
- The wheel keeps its present use when aiming at the workshop rack or the radio, and in the fitting modes.
- A tool that isn't owned is skipped by the wheel. Its number key says where to get it, as now.

**Code note:** Auto is the default in many calls, and most suites rely on it to pick the tool. They have to select the
right tool, not go around the check. Remove the unused powered cutter with choice G only if it gets a yes.

**Done when:** no Auto is left, a check covers every tool with the right and the wrong fastener, the wheel and Q,
and all suites pass.

**Playtest:** take apart one appliance that mixes screws and bolts. Is changing tools part of the work, or a chore?

## Needs first

Round 2 needs round 1: lights only stand out once the fasteners are calm. Round 3 needs round 2, because the view
replaces the help that Auto gave. No round needs a save change, a library or a change to the economy.

## Not in these rounds

- Trim over the steel frame, lamps, curtains and the outside of the house
- Seeing through walls, showing hidden pipes, or a list of steps
- A color for each tool: only the tool in hand lights anything, so one color is enough
- New tools, new fastener types, or a new job for "Wreck salvage I"
