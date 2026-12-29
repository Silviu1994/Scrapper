# Scrap Town implemented requirements

This snapshot covers **103 checklist items in 13 areas** for the seven-feature integration based on published master at `eb32b7c`. The numbers identify entries in this document.

Each check marks an implemented behavior or asset. Links below each section point to relevant checks. See [House Rules](STORY.md) for the short story.

## Jobs and completion

- [x] **001** Start the One house contract on the furnished street or a saved plot layout.
- [x] **002** Show the offered job and its requirements on the Sol board.
- [x] **003** Use the iron target defined in the [contract data](../data/contracts.tres). The published One house contract starts at 20 ingots.
- [x] **004** Count ingots as they finish melting. Track the remaining target before the player leaves.
- [x] **005** List motors, motherboards and car batteries on the board when the job contains them.
- [x] **006** Ask the player to put down carried equipment such as the ladder before ending a job.
- [x] **007** Explain how many ingots are still missing when the player tries to finish early.
- [x] **008** Light FINISH at the target, announce success once and allow further salvage.
- [x] **009** Show the result and scrap left behind. Allow cancellation before returning to the Sol yard.
- [x] **010** Offer another job from the board once the previous iron has been sold.

Checks in [contract](../tests/contract.gd), [sol yard](../tests/sol_yard.gd).

## Sol yard, money and saves

- [x] **011** Provide a fenced Sol yard with a contract board, the workshop truck and a sales booth.
- [x] **012** Sell the completed job’s iron once at the contract rate, currently 10 credits per ingot on the starting job.
- [x] **013** Show a 750-credit starting bill and track payments, balance and take-home credits.
- [x] **014** Apply Sol’s quarter share of sales toward outstanding debt, limited by the balance. Accept additional payments.
- [x] **015** Sell the electric screwdriver, electric wrench and cutter. Check funds and prevent duplicate purchases.
- [x] **016** Retain credits, purchases, debt and unsold contract results across restarts. Reopen at the yard after a completed job.
- [x] **017** Handle unreadable saves and failed writes without silently awarding purchases or paying twice.

Checks in [sol booth](../tests/sol_booth.gd), [tool shop](../tests/tool_shop.gd), [contract](../tests/contract.gd).

## Movement, tools and feedback

- [x] **018** Walk, sprint, jump, aim and crouch in first person. Stay crouched under obstacles until there is headroom.
- [x] **019** Select tools manually or use Auto. Show owned tools, current selection and actions available for the carried load.
- [x] **020** Use a screwdriver for screws, a wrench for bolts and a cutter on marked cuts. Lift tool-free parts by hand.
- [x] **021** Take 1.5 seconds per manual screw or bolt and 0.5 seconds with its powered tool in normal play.
- [x] **022** Highlight the targeted fastener with the matching tool. Show why a blocked part cannot come off.
- [x] **023** Toggle Mechanic View with V. Highlight matching hardware within six metres, distinguish ready and blocked fasteners and show unreachable targets with blue arrows.
- [x] **024** Retain the last tool’s highlights in Auto and hide the gameplay key bar in menus, the editor and Sol yard.
- [x] **025** Check reach and line of sight. Use a portable ladder to reach upper fasteners and roof work.

Checks in [plot smoke](../tests/plot_smoke.gd), [tool shop](../tests/tool_shop.gd), [mechanic view](../tests/mechanic_view.gd), [key bar](../tests/key_bar.gd), [ladder](../tests/ladder.gd).

## Dismantling and carrying

- [x] **026** Track individual fasteners and part dependencies. Release parts when their connections and prerequisites are clear.
- [x] **027** Expose internal parts as their covers come off. Allow independent access routes where the assembly supports them.
- [x] **028** Carry portable assemblies or individual loads, set them down and pick them up again.
- [x] **029** Turn suitable carried objects over to expose underside screws.
- [x] **030** Support objects and loose parts on flat surfaces. Block dismantling of loaded supports until cleared.
- [x] **031** Use a folding worktable for teardown. Check room, support and load fit before placement or folding.
- [x] **032** Throw loose parts with left click. Give small parts more range than sheets and let loads slide down pitched roofs.
- [x] **033** Accept correctly aimed throws into compatible open processing equipment.
- [x] **034** After removing intact components and waste, recycle all remaining metal on a portable appliance in one load, including metal drums, liners, tanks and baskets.
- [x] **035** Reject shells with obstructing loads, an active feed or insufficient capacity. Credit remaining metal only once.

Checks in [appliance smoke](../tests/appliance_smoke.gd), [stacking](../tests/stacking.gd), [throwing](../tests/throwing.gd), [bench](../tests/bench.gd), [shredder feed](../tests/shredder_feed.gd).

## Workshop truck and transport

- [x] **036** Provide a walkable mobile workshop with a trailer, cab passage, driver’s seat, steering wheel, bed, radio and owned-tool display.
- [x] **037** Open and close both cab side doors. Allow passage and interaction through open doorways.
- [x] **038** Operate the rear ramp from inside or outside and stop movement when obstructed.
- [x] **039** Keep the workshop finish clean while salvage can be weathered.
- [x] **040** Take the ladder and folding worktable off the truck, place them on suitable ground and return them to their hooks.
- [x] **041** Unhook, push, load, unload and return an empty cart. Respect obstructions and reduce speed under load.
- [x] **042** Carry four sheets plus four small parts on the cart, or substitute one bulky frame or appliance for the sheets. Extend supports for long loads.

Checks in [truck](../tests/truck.gd), [ramp](../tests/ramp.gd), [ladder](../tests/ladder.gd), [bench](../tests/bench.gd), [cart](../tests/cart.gd).

## Materials and storage

- [x] **043** Fold out the Recycler intake and feed it compatible metal loads.
- [x] **044** Route wood, fabric, glass and ceramic waste to the Burner without awarding scrap.
- [x] **045** Recover intact devices and mechanical parts separately from scrap. Place them on the component rack and retrieve them.
- [x] **046** Store up to 500 scrap and reject input that would overflow the tank.
- [x] **047** Start smelting manually. Consume 100 scrap per ingot over 60 seconds while the player can work elsewhere.
- [x] **048** Collect iron by hand and store ingots on a 54-place rack. Respect full storage and pause processing when the game is paused.

Checks in [shredder feed](../tests/shredder_feed.gd), [smelter](../tests/smelter.gd), [appliance smoke](../tests/appliance_smoke.gd), [stacking](../tests/stacking.gd).

## Family house and street

- [x] **049** Build the starting street with a road, driveway, fenced yard, dry vegetation and a furnished 18 × 12 m family house.
- [x] **050** Arrange a living room, fitted kitchen, bathroom and two bedrooms from reusable rooms.
- [x] **051** Provide a porch, steps, railings, roof, entrance light, mat, mailbox, bench and back entrance.
- [x] **052** Open both slate-blue front door leaves independently, use the rear door and swing the ivory interior doors. Check clearance for the player and carried furniture.
- [x] **053** Clear wall fixtures and loaded surfaces first. Remove both front leaves before their frame. Remove interior doors before the jambs and release supporting partitions last.
- [x] **054** Dismantle roof sheets, siding, insulation, lining, partitions, windows, ceiling and underlying structure in dependency order.
- [x] **055** Keep steel supports blocked until their attached loads are removed. Expose cut points as finishes come away.
- [x] **056** Reveal water and drain runs behind the lining. Share routes between nearby fixtures and remove the visible runs with their wall sheets.
- [x] **057** Fit radiators under suitable windows and attach wall cupboards and indoor AC to the lining.
- [x] **058** Clear the porch before lifting its deck sections. Keep occupied sections supported.
- [x] **059** Use room-specific floors, trim, curtains, lights, pictures and signs of former occupants.

Checks in [family house](../tests/family_house.gd), [street](../tests/street.gd), [pipes](../tests/pipes.gd), [ladder](../tests/ladder.gd).

## Appliances and electricity

- [x] **060** Use shared panels, fasteners, steel frames and recoverable parts. Fit removable covers over equipment and show internal hardware during teardown.
- [x] **061** Provide a refrigerator with full-depth shelves, stepped liner, shallow crisper, compressor bay and power and control wiring.
- [x] **062** Provide a chest freezer with removable lid, basket, liner, thermostat, rear compressor and steel frame.
- [x] **063** Mount the washing machine drum, pump, heater and motor. Seat the dryer heater, drum, lint filter and diffuser on connected ductwork.
- [x] **064** Provide a dishwasher with baskets, tub, spray plumbing, heating and drainage parts.
- [x] **065** Provide an electric oven with hotplates and racks, a countertop oven with fan and heating loops, and a microwave with a supported electronics tray and turntable motor.
- [x] **066** Provide a television with a removable rear cover and intact motherboard.
- [x] **067** Provide indoor and outdoor air-conditioning units with fitted coils, air movers, controls and outdoor compressor.
- [x] **068** Provide a jacketed water heater with service cover and a boiler with separate control, burner and pump access.
- [x] **069** Offer floor-standing battery cabinets with one, two or three removable packs. Share the pack design with the car.
- [x] **070** Display supported components while carrying them and render appliance covers from below as well as above.

- [x] **101** Dismantle an industrial air compressor and recover its piston compressor head intact.
- [x] **102** Open the distribution cabinet and recover its breaker bank intact.
- [x] **103** Dismantle the skid-mounted water pump and recover its centrifugal pump intact.

Checks in [appliance smoke](../tests/appliance_smoke.gd), [lids](../tests/lids.gd), [panel library](../tests/panel_library.gd), [countertop clearance](../tests/countertop_clearance.gd), [testing mode](../tests/testing_mode.gd).

## Furniture, fixtures and personal effects

- [x] **071** Lift cushions from the sofa and armchair to reveal supporting steel ledges and back rails. Fit the bookshelf with rear battens and aligned fasteners. Supply a coffee table, TV cabinet and removable books.
- [x] **072** Provide single and double beds with bare removable mattresses, bedside tables, wardrobes, chests of drawers and a dressing cabinet.
- [x] **073** Provide a desk, chairs, shoe rack and toy box with removable toys.
- [x] **074** Provide dining tables, standalone counters, sink counters, fitted base units, drawers, tall cupboards, wall cupboards and sink units.
- [x] **075** Remove kettles, cooking pots, saucepans and plate stacks before dismantling their supports.
- [x] **076** Provide a toilet, sink, shower, mirror and towel rail with separate metal, ceramic, glass and fabric loads where applicable.
- [x] **077** Remove coats, racks, curtains, pictures, clocks, calendars, rugs, lamps and a potted plant. Respect wall attachments.
- [x] **078** Provide an outdoor bench, garden table, chairs, charcoal grill and washing line with laundry.
- [x] **079** Use coordinated walnut, steel, brass, painted surfaces and upholstery. Retain material-specific recovery.

Checks in [furniture](../tests/furniture.gd), [family house](../tests/family_house.gd), [street](../tests/street.gd).

## Electric car

- [x] **080** Place a stationary electric hatchback in the driveway and dismantle it in place.
- [x] **081** Start from the hood, cabin or wheels. Remove panels, doors, bumpers, roof, glazing, interior trim and seating.
- [x] **082** Recover three battery packs, drive unit, charger, cooling fan and driving computer intact.
- [x] **083** Route metal, glass and upholstery separately and release the frame last.

Checks in [car](../tests/car.gd), [street](../tests/street.gd).

## Plot editor and construction

- [x] **084** Edit a plot using a ground grid, placement previews, rotation and overlap checks.
- [x] **085** Place modular steel frames, ready-made family houses, kitchens and bathrooms.
- [x] **086** Fit wall and roof panels, openings, doors, windows, vents, stairs, landings and storage shelves.
- [x] **087** Draw roads and place driveways. Place furniture, floor appliances and the car from the catalog.
- [x] **088** Save the layout and rebuild it for play. Support a cleared plot and reject obsolete entries.
- [x] **089** Keep plot layouts separate from Sol progress.

Checks in [plot smoke](../tests/plot_smoke.gd), [empty plot](../tests/empty_plot.gd), [grid render](../tests/grid_render.gd).

## Sound and atmosphere

- [x] **090** Play tool, processing and interaction sounds. Stop machinery loops when idle and support mute from the pause menu.
- [x] **091** Provide Frontier FM and Orbit AM, each with three tracks that play in sequence.
- [x] **092** Carry the playing radio with G and set it on suitable surfaces.
- [x] **093** Carry and reposition the family photograph from the cab.
- [x] **094** Use a dusty colony setting, fenced yards, furnished rooms and weathered salvage alongside the clean workshop.

Checks in [audio](../tests/audio.gd), [radio](../tests/radio.gd), [truck](../tests/truck.gd).

## Manual testing and developer previews

- [x] **095** Launch Test Yard with clean or weathered finishes using the game’s actual salvage catalog.
- [x] **096** Provide appliances, furniture, battery cabinets, loose and mounted objects and a small dismantlable house.
- [x] **097** Supply the workshop, ladder, worktable and all tools. Remove targeted fasteners quickly while retaining the correct tool requirement.
- [x] **098** Start fresh on each launch with both save paths disconnected and no editor, trading or travel.
- [x] **099** Select individual pieces in the developer preview, check teardown steps and capture intermediate screenshots.
- [x] **100** Limit the game to 60 frames per second.

Checks in [empty plot](../tests/empty_plot.gd), [testing mode](../tests/testing_mode.gd), [testing pieces](../tests/testing_pieces.gd).

## Scope boundaries

- The [catalog](../scripts/salvage/device_catalog.gd) and [object recipes](../data/objects/) describe reusable assets. Some fixtures appear through house layouts rather than standalone editor entries.
- The [development rounds](ROUNDS.md) include old designs and future plans. Component sales and retention between jobs, the expanded depot and garage, drones, player home construction, the story introduction and the ending are outside this master snapshot.
