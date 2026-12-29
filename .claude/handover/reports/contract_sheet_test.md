**Tester report: round S1, the contract sheet and ID badge.** Stopped early because the developer is moving PC. I changed nothing in the project. My run, waits and monitors are stopped, and no process of mine is left.

**Save before moving:** all the S1 work is uncommitted in `C:\OLD_D\Alone\.claude\worktrees\agent-a6946c24151921092`, including new untracked files (`scripts\factory\id_badge.gd`, `scripts\systems\player_name.gd`, `scripts\ui\agreement_sheet.gd`, their `.uid` files, `tests\game_start.gd`, `tools\Game start.cmd`, `tools\game_start_preview.tscn`). The requirements, `C:\OLD_D\Alone\docs\requirements\game-start.md`, are uncommitted too. My pictures and script are in the temp folder. The `.import` files marked modified look like line-ending noise (the two I diffed had no content change), so leave them out of any commit.

**Verdict: not ready to play.** The name is lost when the game closes, and the E prompt covers the badge.

**Done points**
1. Sign with ș ț ă â î, restart, same name on badge and bill: **partly works; restart broken (not built yet)**. The accented name shows on the sheet and badge in my pictures, and `game_start` checks badge and bill. The name is held in memory only, so it is gone after closing the game. I got no picture of the bill.
2. Screen font and badge font have every letter: **works**, going by the builder's `game_start` check, which reads the font files. My pictures show Ș, ș, ţ, î, ă on the sheet and badge.
3. Nothing typed, 20 and 21 letters, digits, only spaces: **works** by the check. A real mouse click on Sign with only spaces signed "Contractor" and the badge shows it. The task asked for "refused with no name", but nothing is refused: requirements choice 9 says an empty name is "Contractor". The longest realistic name fits the line and badge. WWWW fits the line (picture); on the badge and bill it is checked only by the suite.
4. No key does anything with the sheet open; closing unsigned brings it back: **works within one program run**. Typing, Tab and arrows, clicks on the paper and dark background (typing continued), Esc to the menu, Enter and Space in the menu (did not sign) and Esc back (text kept) all behaved. Closing and reopening the program was not tried.
5. Save with a finished job and no name is asked once, keeps credits, tools, parts: **partly checked**. The suite checks credits and amount paid only, not tools or parts. "Once" cannot hold until the name is saved.
6. Pictures of the sheet and the badge from seat and aisle looked at: **done**.

**Contract text:** the words in `agreement_sheet.gd` match the agreed text, and the picture shows the five prices and 750. The first two source lines run together as one paragraph. It is readable at 1600x900 and 1920x1080.

**Suite results:** I ran none. As handed to me: `-Changed`, 636 checks passed, `game_start` 40/40. No project file was newer than 23:18 on 29 December.

**Problems, worst first**
1. **The name is not saved** (`scripts\systems\player_name.gd:8`). The real game would open on the sheet at every launch, existing players included, and "Signing is saved at once" is not met. It has to be wired to the new save at the joining, then done points 1, 4 and 5 rechecked.
2. **The E prompt covers the badge** (`scripts\ui\hud.gd`, `_badge_card`). Aim at the badge at the depot from close or from the side: the "ID badge / Change your name" card hides the clip and much of the Sol logo. From the driver's view it covers the top edge. The code comment says it sits above so the badge stays in sight. See `badge_normal_close.png` and `badge_normal_side.png`.
3. **From further back in the cab the seat's headrest hides most of the badge** (`badge_normal_aisle_wide.png`; position in `scripts\factory\cabin.gd`, `IdBadge.hang`). Nearer the aisle it is visible but small. From the seat looking down at the wheel it reads well at the left of the view.
4. **Pasting can lose letters** (`agreement_sheet.gd:148`, `player_name.gd` `clean`). The field cuts at 20 characters before spaces and digits are removed: "   Maria Magdalena Popescu   " became "   Maria Magdalena P", and "No. 1234567890123456 Ana" became "No ". This used the field's insert function, not the real clipboard.
5. **The badge was never added to the testing mode**, which `CLAUDE.md` and the requirements ask for new pieces (by reading: nothing in `tests\testing_*.gd` mentions it).
6. Small: the comma under ț almost touches "Trainee" on the badge.
7. Small, by reading and paste only: any alphabet is accepted (Chinese and Cyrillic too). How those look in the handwriting or on the badge was not pictured.
8. By reading: an existing player who has paid part of the debt still sees "You owe 750 credits", since the sheet uses the bill's total.
9. Weak checks: `tests\game_start.gd` presses Sign by signal, not by mouse (my real click worked), and "badge clear of the wheel" is only a sideways distance.

**Worth telling the developer:** during a job the badge does not answer E (choice 10), so a typo made at the start of a new game can only be fixed at the depot. When renaming, the button still says "Sign" and only Esc cancels; Esc did keep the old name. E on the badge did not open the sheet from my injected key, because my script does not capture the mouse, so I used the direct call. The suite's E press covers it.

**Pictures**, all in `OLDPC-TEMP\new\sheettest\` (23 files):
- Sheet: `sheet_empty_900.png`, `sheet_empty_1080.png`, `sheet_normal_900.png`, `sheet_normal_1080.png`, `sheet_longest_900.png`, `sheet_longest_1080.png`, `sheet_widest_900.png`, `sheet_spaces_900.png`, `sheet_rename_900.png`, `sheet_esc_menu_900.png`, `after_sign_no_name_900.png`
- Badge: `badge_noname_{seat_ahead,seat_look,close}.png`, `badge_normal_{seat_ahead,seat_look,close,standing_aisle,aisle_wide,side,card}.png`, `badge_longest_{seat_ahead,seat_look}.png`

I opened most of them, though not all the near-duplicates.

**Missing pictures:** `badge_longest_close`, `badge_widest_{seat_ahead,seat_look,close}` and `bill_longest_900`.

**Still to check**
1. Take the five missing pictures; the end of `shots.gd` already does it.
2. After joining: sign, close the program, reopen, and check the name on badge and bill.
3. After joining: a save with a finished job and no name keeps credits, tools and parts, and is asked only once.
4. Fix the prompt position and look at the badge again, close and from the side.
5. Show the badge in the testing mode.
6. Try `tools\Game start.cmd` by hand. I only read it: it uses `user://new_game_*.json`, and reloads keep the same scene, so the player's saves look safe.

**Only a person can judge:** whether the player knows who they are and what they owe, whether the badge feels like theirs, and how the handwriting looks.

**Script worth keeping:** `OLDPC-TEMP\new\sheettest\shots.gd`. It takes every view and prints typing, mouse and Esc states. The worktree path and output folder are written into the command and `DIR`, so change them on the new PC. Its prints go to Godot's own log, not to the queue's output, until the run ends.

