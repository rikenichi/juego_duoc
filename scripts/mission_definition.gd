class_name MissionDefinition
extends Resource
@export var id: StringName
@export var title: String
@export var giver_id: StringName
@export var giver_name: String
@export var item_id: StringName
@export var item_name: String
@export var search_objective: String
@export var return_objective: String
@export var introduction: Array[String] = []
@export var reminder: Array[String] = []
@export var pickup: Array[String] = []
@export var delivery: Array[String] = []
@export var after_completion: Array[String] = []
