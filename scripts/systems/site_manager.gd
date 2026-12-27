class_name SiteManager
extends Node3D

const YARD := preload("res://scripts/sites/plot_yard.gd")
const TERRAIN := preload("res://scripts/sites/desert.gd")
const HORIZON := preload("res://scripts/sites/industrial_horizon.gd")

func prepare(map: MapPlan) -> void:
	var ground := TERRAIN.new()
	ground.ruins = map.scenery.is_empty()
	add_child(ground)
	var home_pose := ground.track_crawler(get_node("../Crawler"))
	YARD.build(Geo.group(self, Vector3.ZERO, "Yard"), home_pose, map)
	if not map.scenery.is_empty():
		var works := HORIZON.new()
		works.name = "Scenery"
		add_child(works)
		works.lay(map.scenery)
