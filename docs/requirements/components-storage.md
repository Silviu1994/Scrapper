# Components storage

**Status:** agreed on 27 December. Nothing is built. Starts when the developer says go.

**Goal:** the two workshop racks stand flat against the walls, and a part goes where the player aims, without fiddling.

The developer's words: "to much space between the wall and the compoents" and "just allow the player to place them in any
slot". Asked how the slots work, they chose free placing. Fixed groups, sized slots and automatic sorting were considered and dropped.

## Agreed

- **Both racks flat against the wall.** Today they stand 32 cm off it. They move about 2 m toward the ramp, between the
  same two pillars, face to face. The aisle gets wider and the walk with an ingot shorter.
- **Shelves only as deep as the parts need.** Today a pump lies at the front edge of an 80 cm shelf with 60 cm empty
  behind it. Big car parts keep one deeper shelf at the bottom.
- **Free placing.** Aim anywhere on a shelf and press E. Any part goes on any shelf it fits. The mouse wheel no longer
  sets the depth.
- **Taking:** aim at the part and press E, as now.
- **No names on the shelves.** The sign on top still says Components. Aiming at a part shows what it is.
- **Room for one house and one car.**
- **No room:** the player keeps holding the part and can put it down anywhere. Nothing gets lost.
- **Ingots** stack as they do now, 54 in all.

## Not part of this

Prices, upgrades, new uses for parts, which parts come off whole, and what the Recycler takes.

## Done when

1. No gap is visible behind either rack. Nothing pokes through a pillar, wall lamp or grille, and the bed and radio stay
   free.
2. A small part stands against the back of its shelf. The preview shows where it goes, and E puts it exactly there.
3. The mouse wheel does nothing at the rack, and its hint is gone.
4. Every part that comes off whole fits somewhere, the 1 m battery pack included.
5. All whole parts of the Family house and the car fit together. The builder counts them from the game first.
6. Upgrades still find their parts on the rack.

## Notes for the builder

- The free wall between pillars runs from z 6.03 to 8.52 in `mobile_factory.gd`, 2.49 m wide. The racks are now at
  z 9.25, across a pillar, so they can't simply move back.
- `workshop_rack.gd`, `workshop_rack_art.gd` and `workshop_slots.gd` own the racks. Remove the depth code once unused.
- Where parts lie on a rack isn't saved, so no save version changes.
- Start after the car and the new house are committed. The deep shelf is made for the car's parts.
