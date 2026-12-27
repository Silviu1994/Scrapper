# Taste

What the developer likes, dislikes and decides, so the manager asks good questions and never the same one twice. **Said** has their words. **Guesses** are
conclusions nobody confirmed yet: use them to suggest an answer, never as the answer. Newer lines win. Mood and story decisions are in [DIRECTION](DIRECTION.md), planned work
in [ROUNDS](ROUNDS.md).

## Said: the game

- **Seating trial.** Stylized realism with custom models for dismantlable objects and existing assets for decoration.
  The sofa and armchair trial got "this looks actually good". After the outdoor set, "integrate everything on master". (26 and 27 Dec)
- **Beds.** Keep both sizes in the furniture sandbox. "Keep only the mattress" on each frame. (26 Dec)
- **Bedroom furniture.** Kept the matching bedside tables with fluted walnut fronts, brass pulls and dark steel frames.
  Kept the wardrobe, chest, dressing cabinet, desk and chair in the sandbox too. (26 Dec)
- **Living room.** Kept the walnut coffee table with brass inlay, fluted TV cabinet and steel-framed bookshelves. (26 Dec)
- **Kitchen.** Kept warm cream panels, walnut worktops, brass pulls and dark steel on the fitted units, with a matching dining table. (26 Dec)
- **Bathroom.** Kept curved porcelain, a brass mixer, dark steel, clear shower glass, a rounded walnut mirror and a textured towel on a brass rail. (27 Dec)
- **Porch and backyard.** Kept walnut slats, brass trim, cream, teal and terracotta sling chairs, a dark enamel grill and laundry with soft folds and wooden pegs. (27 Dec)
- **Everything is modular.** "The end town will be built with modules, not from scratch." Parts make furniture and
  appliances, those make rooms, rooms make houses, houses make the town. Each piece is made once, goes in its library
  and is placed as it is. (25 and 26 Dec)
- **It must not look like a construction kit.** "Soulless and gray", "too rough", "looks just like a construction kit".
  After small furniture, decor and color: "good job, it looks better now". (25 and 26 Dec)
- **Homes, not industry.** The yard edge "looks like a factory wall". Smaller furniture so it is "more like a house and less
  like a container". (25 and 26 Dec)
- **Screws must make sense.** Screws on a table top "make no sense", and at the side they "will screw nothing". They belong
  underneath, so the player got a way to turn the table over. (25 Dec)
- **Screws must not stand out.** The wall screws looked "too out of place". (26 Dec)
- **Screws line up.** "Some of them are not aligned." On appliances they "should be aligned in the corner", also the
  door bolts at the bottom of the ovens and the dishwasher. (26 Dec)
- **No bolts on the road.** Make it look like asphalt. (25 Dec)
- **Real room sizes.** A house was "too small", then "still too small". "Do some math first, how much space you would need
  based on the appliances." Separate rooms. (25 Dec)
- **Rooms come fully equipped.** A kitchen has a hob, cupboards and all its equipment. (25 Dec)
- **Few machines.** Four waste stations became two. (25 Dec)
- **Ingots by hand.** "I want to have a button to create the ingot", it "should hold only one ingot" and "that ingot has to
  be bigger". One is worth five old ones, is carried one at a time and is stacked on the rack with its short end to the
  aisle. Upgrade prices drop to match. (26 Dec)
- **Storage is free.** "Just allow the player to place them in any slot." No fixed places, no groups, no names on the
  shelves. There was "to much space between the wall and the compoents". (27 Dec)
- **A mechanic view** that lights up the screws or bolts for the tool in hand. Auto mode goes at the end. (26 Dec)
- **No story for now.** "Lets not focus on the story for now." (26 Dec)
- **A cul-de-sac.** "The layout of the 4 houses, i want a culdusac", with the workshop "at the other end" from the turning
  circle, and "we can add extra room if needed". (26 Dec)
- **A demo with two maps.** "This game is a demo, we will have two maps, one with one house and one with the sac". (26 Dec)
- **Contracts.** "The upgrades can be bought between rounds", a round ends "when a minimum amount of iron was colected",
  "its the contract", and for the one-house map "Yes, 20" big ingots. (26 Dec)
- **Few tools at the start.** "We will start only with the screwdriver and the wrench and ladder", and for the steel
  frame, "Yes, buy the cutter". (26 Dec)
- **Drones.** Should upgrades cost salvaged parts? "No, we will use the parts for drones". "We can buy the drone frame and
  we need to add parts in it, motherboard car battery and a tool", "screwdriver, wrench or hook". It takes work "closest
  to the workshop". The old design is from "a long time ago". Drones are "in the demo at the end, to give a taste of what
  the game can do", the demo has "One drone", and "more drone will require workshop upgrade". (27 Dec)
- **Selling.** On the ingot rack filling up: "you sell between runs". On pay: "for all, the contract will tell you the
  minimum payment". On prices: "i have no idea, i dont know how much the rest will cost, lets not worry about that". Set
  them once contracts and upgrades can be played, and don't ask before then. (27 Dec)
- **Ending a contract.** At the minimum the player "may leave or stay". It is ended "at the workshop", with a button or
  lever like the CAST button that lights up once the 20 are reached. The cul-de-sac can be chosen only "after the first
  contract". (27 Dec)
- **Old saves don't matter.** "I don't care about save compatibility." (25 Dec)

## Said: working together

- Codex and Claude should "use the same project files and testing rules". (26 Dec)
- Building is done by agents on Sonnet. (26 Dec)
- One instance of the game at a time for tests. Three was tried, and the computer shut down again. (26 Dec)
- Test "only if there is a change in the code", and "only in the particular library that they are changing". While working,
  agents use only the testing mode; the library's tests run once, before a commit. Shared code, such as the screwdriver,
  runs only its own tests, never everything. (26 Dec)
- "You dont need to test everything" and "things are already tested", said while the testing mode itself was being tried on
  many pieces. Stop once it has been seen working. (26 Dec)
- **Furniture batches.** Test the upgraded pieces together in one session at the end. (26 Dec)
- **A testing mode** with "only the parts that were developed or changed" in the last round. "This is only for agents":
  they take pictures and take the pieces apart. The reason is the load on the computer. A change that is not a piece is
  shown in the smallest place that has it. "This mode should be used when a new thing is added." (26 Dec)
- "Inform me when everything is done." (26 Dec)
- The manager should know what they want "even if I don't know yet". It asks "until everything is clear", with "no
  assumptions". (26 Dec)

## Guesses

- Says what is wrong more easily than what would be right. Showing something works better than asking for a description.
- Picks quickly from a few options, and often takes the suggested one.
- When unsure about size, go bigger.
- Prefers seeing a whole set at once (five outdoor pieces, eight small ones) over one piece per round.
- Expects new things to be placed in the house already. "I can't find the TV."
- Cares about looks and dismantling more than numbers. Iron amounts and prices rarely come up.
