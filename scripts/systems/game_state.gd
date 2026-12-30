class_name GameState
extends Node

signal inventory_changed

const UPGRADES: Dictionary[String, UpgradeDefinition] = {
	"electric_screwdriver": preload("res://data/upgrades/electric_screwdriver.tres"),
	"electric_wrench": preload("res://data/upgrades/electric_wrench.tres"),
	"powered": preload("res://data/upgrades/powered.tres"),
}
# The sound choice outlives the scene, so starting a map again keeps it. The settings file keeps it longer.
static var sound_choice := true
var sound_enabled := sound_choice:
	set(value):
		sound_enabled = value
		sound_choice = value
var purchased: Array[String] = []
var stored_tools: Array[String] = [] # Rack contents for this session, by tool slot.
var refined: Dictionary[String, int] = {"metal": 0}
var line := ScrapLine.new()

# What the Sol booth sells, in the order it shows them.
static func booth_tools() -> Array[String]:
	return UPGRADES.keys()

func _ready() -> void:
	line.setup(self)

func _physics_process(delta: float) -> void:
	line.advance(delta)
