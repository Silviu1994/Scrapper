extends "res://tests/play_fixture.gd"

# The bar at the bottom of the screen: the tools owned and the one lit, the keys that work with each
# kind of load, nothing in the depot, and the words that sent a part to the wrong place.
const KeyBar := preload("res://scripts/ui/key_bar.gd")
const BOARD := "device_2/board"

func run() -> void:
	spare_tools = []
	check(appliances().save(slot).is_empty(), "Stage the appliances")
	await restore()
	_tools()
	_prompt_caps()
	_compact_layout()
	_device()
	_part()
	await _iron()
	_gear()
	line.contract = null
	check(KeyBar.entries(tool).is_empty(), "With no contract, as in the depot, the bar is empty")
	finish()

# Every entry as "keys text", with a tool's drawing and whether it is lit or dim.
func _says() -> Array:
	tool.scan(0)
	return _read()

func _read() -> Array:
	return KeyBar.entries(tool).map(func(entry: Dictionary) -> String:
		return " ".join(PackedStringArray(entry.caps + ([entry.icon] if entry.has("icon") else [])
				+ ([entry.text] if entry.text else []) + (["*"] if entry.get("lit", false) else [])
				+ (["dim"] if entry.get("dim", false) else []))))

# What the bar says while aiming at this.
func _at(target: Node3D) -> Array:
	tool.target = target
	return _read()

func _expect(said: Array, expected: Array, label: String) -> void:
	check(said == expected, "%s: %s" % [label, said])

# From open ground in front of the workshop, as the player would.
func _put_down() -> bool:
	player.global_position = Vector3(0, 0.02, -66)
	look(Vector3(0, 0, -63))
	return tool.drop()

func _tools() -> void:
	tool.clear_focus()
	_expect(_at(null), ["0 Auto *", "1 screwdriver", "2 wrench Manual wrench *", "V Mechanic view"],
		"The hand tools, and in Auto the one it picked is lit")
	select_key(KEY_1)
	_expect(_at(null), ["0 Auto", "1 screwdriver Screwdriver *", "2 wrench", "V Mechanic view"], "Key 1 lights it")
	select_key(KEY_V)
	check(_at(null)[-1] == "V Mechanic view *", "Mechanic view is lit while on")
	select_key(KEY_V)
	select_key(KEY_0)
	state.purchased.assign(GameState.sold_tools())
	tool.apply_upgrades(state)
	_expect(_at(null), ["0 Auto *", "1 electric_screwdriver", "2 electric_wrench", "5 plasma Powered cutter *",
		"V Mechanic view"], "Bought tools have their own drawings, the cutter joins and key 3 has no cell")
	select_key(KEY_5)
	check(_at(null)[3] == "5 plasma Plasma cutter *", "Key 5 names the plasma cutter")
	var bar := KeyBar.entries(tool)
	check(KeyBar.has_tools(bar) and bar.filter(KeyBar._is_tool_cell).size() == 4
		and not KeyBar._is_tool_cell(bar[-1]), "Bottom cells keep Auto and the three tools, leaving Mechanic view by the crosshair")
	select_key(KEY_3)
	check(tool.mode == "powered" and _at(null)[3] == "5 plasma Powered cutter *", "Key 3 still works, on the same cutter")
	select_key(KEY_0)

func _prompt_caps() -> void:
	var runs: Array[Dictionary] = game.hud._prompt_runs("[ E ]   Pick up     [ H / Shift+H ]   Height")
	check(runs == [{"text": ""}, {"key": "E"}, {"text": "   Pick up     "},
		{"key": "H / Shift+H"}, {"text": "   Height"}], "Center prompts keep both key groups and their actions")

func _compact_layout() -> void:
	var hud: SalvageHUD = game.hud
	var old_size := hud._gameplay_size
	hud._bar = KeyBar.entries(tool)
	hud.focus(parts[BOARD])
	hud.notify("A message above an active target")
	hud._gameplay_size = Vector2(1600, 900) / SalvageHUD.scale_for_height(720, 120)
	hud._stack_messages("A contextual hint")
	check(hud._messages_floor < hud._gameplay_size.y / 2.0 and hud._top - SalvageHUD.TALLEST_CARD >= hud._card_start(),
			"Large HUD at 720p gives the card and tool bar separate space from the hint and notification")
	hud._gameplay_size = Vector2(1600, 900)
	hud._stack_messages("A contextual hint")
	check(hud._messages_floor > hud._gameplay_size.y / 2.0 and hud._top - SalvageHUD.TALLEST_CARD >= hud._card_start(),
			"The reference HUD keeps the full stack below the crosshair when it fits")
	hud._gameplay_size = old_size
	hud.focus(null)
	hud.notify("")

func _device() -> void:
	check(game.town.pick_up_device(parts["device_2/door"]) and line.held_device == "device_2", "Carry a device")
	var keys := ["E G Set down", "R Rotate"]
	if game.town.device.can_turn_over():
		keys.append("T Turn over")
	_expect(_says(), keys, "A device")
	check(not KeyBar.has_tools(KeyBar.entries(tool)), "Carrying shows the action prompts without leaving an empty tool bar")
	check(game.hud.mechanic_key() == "[ V ]", "Carrying, the mechanic view panel names its key")
	check(not "[" in game.hud._line_hint(), "Its hint repeats no key: " + game.hud._line_hint())
	check(_put_down(), "Set it down")
	check(game.hud.mechanic_key().is_empty(), "With empty hands only the bar names it")

func _part() -> void:
	check(strip(BOARD), "Take a motherboard")
	_expect(_at(null), ["E G Set down", "R Rotate", "LMB Throw"], "A loose part of a device")
	var crawler: Node3D = game.town.crawler
	_expect(_at(game.town.component_rack), ["E Store", "G Drop", "R Rotate", "LMB Throw"], "At the component rack")
	_expect(_at(crawler.get_node("Smelter")), ["G Drop", "R Rotate", "LMB Throw"], "The Smelter takes no part")
	var keep := "Keep intact   /   For the rack"
	check(game.town.smelter_refusal() == keep and not game.town.use_machine("Smelter")
		and game.hud.message == keep, "The Smelter says to keep a motherboard intact: " + game.hud.message)
	check(not "[" in game.hud._line_hint(), "Its hint repeats no key: " + game.hud._line_hint())
	check(_put_down(), "Put the board down")
	check(strip("device_2/front"), "Take a front panel")
	_expect(_at(null), ["E G Set down", "LMB Throw"] if not ScrapLine.device_part(line.catalog[line.held]) else
		["E G Set down", "R Rotate", "LMB Throw"], "A panel")
	check(game.town.smelter_refusal() == "Take scrap to the Recycler outside", "Scrap still goes to the Recycler")
	game.town.scrapper.snap(true)
	check(_at(game.town.scrapper)[0] == "E Scrap", "The lowered rollers take it")
	game.town.scrapper.snap(false)
	check(_at(game.town.scrapper)[0] == "G Drop", "Folded up they do not")
	_buttons()
	check(_put_down(), "Put the panel down")

# E Press shows only where the press does something, not where it would be refused.
func _buttons() -> void:
	var scrapper: Scrapper = game.town.scrapper
	var rollers := scrapper.button
	var cast: Node3D = game.town.crawler.get_node("Smelter").slots[0].button
	check(_at(rollers)[0] == "E Press", "The rollers button, free")
	scrapper.snap(true)
	line.shredding = line.held
	check(_at(rollers)[0] == "G Drop", "Not while the Recycler is busy")
	line.shredding = ""
	scrapper.snap(false)
	scrapper.press()
	scrapper.progress = 0.5
	scrapper.waiting = "Something is in the way"
	check(_at(rollers)[0] == "E Press", "A waiting bed is sent back")
	scrapper.snap(false)
	check(_at(cast)[0] == "G Drop", "Nor at the furnace button without scrap")
	line.scrap = ScrapLine.SCRAP_PER_INGOT
	check(_at(cast)[0] == "E Press", "With enough scrap it casts")
	line.slots[0].melting = true
	check(_at(cast)[0] == "G Drop", "Not while its own slot melts")
	line.slots[0].melting = false
	line.scrap = line.workshop.storage
	scrapper.snap(true)
	check(_at(game.town.scrapper)[0] == "G Drop", "A full tank takes no load")
	scrapper.snap(false)
	line.scrap = 0

func _iron() -> void:
	state.refined.metal = 1
	line.held_iron = 1
	var smelter: Node3D = game.town.crawler.get_node("Smelter")
	_expect(_at(null), ["E At the iron rack or Smelter dim"], "An ingot, away from both")
	_expect(_at(game.town.iron_rack), ["E Stack"], "At the iron rack")
	_expect(_at(smelter), ["E Put back"], "At the Smelter")
	var tray: Node3D = smelter.slots[0].tray
	_expect(_at(tray), ["E Put back"], "At its tray")
	line.slots[0].melting = true
	_expect(_at(tray), ["E At the iron rack dim"], "At a tray whose slot melts")
	line.slots[0].melting = false
	var door: SideDoor = game.town.crawler.side_doors[0]
	_expect(_at(door), ["E Open"], "At a shut side door")
	door.snap(true)
	_expect(_at(door), ["E Close"], "At an open one")
	door.snap(false)
	# Someone standing where the steps come out: the door can't be opened.
	var here := player.global_position
	player.global_position = door.to_global(Vector3(door._side * 0.8, -door._drop + 0.02, -door._width * 0.5))
	await physics_frame
	await physics_frame
	_expect(_at(door), ["E At the iron rack or Smelter dim"], "At one that can't open: " + door.blocker())
	player.global_position = here
	await physics_frame
	check(game.hud._line_hint() == "Iron ingot", "Its hint repeats no key")
	line.held_iron = 0
	state.refined.metal = 0

func _gear() -> void:
	for gear: Gear in [game.town.ladder, game.town.worktable]:
		tool.clear_focus()
		check(gear.take(), "Take the " + gear.title)
		_expect(_at(null), ["E G Set down", "R Turn"], "Carrying the " + gear.title)
		_expect(_at(gear.hooks), ["E Hang up", "G Set down", "R Turn"], "At its hooks")
		gear.spot = {"form": Ladder.Form.LEAN}
		check(_at(null) == ["E G Set down"], "A ladder that would lean does not turn")
		gear.go_home()
