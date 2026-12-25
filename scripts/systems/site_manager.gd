class_name SiteManager
extends Node3D

const YARD := preload("res://scripts/sites/plot_yard.gd")
const TERRAIN := preload("res://scripts/sites/desert.gd")

func prepare() -> void:
	var ground := TERRAIN.new()
	add_child(ground)
	var home_pose := ground.track_crawler(get_node("../Crawler"))
	YARD.build(Geo.group(self, Vector3.ZERO, "Yard"), home_pose)
