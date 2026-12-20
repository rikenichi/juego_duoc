extends Node

signal mission_changed
enum Stage { NOT_STARTED, SEARCHING, RETURNING, COMPLETED }
var stage: Stage = Stage.NOT_STARTED

func start_mission() -> void:
	if stage == Stage.NOT_STARTED:
		stage = Stage.SEARCHING
		mission_changed.emit()

func collect_notebook() -> void:
	if stage == Stage.SEARCHING:
		stage = Stage.RETURNING
		mission_changed.emit()

func deliver_notebook() -> void:
	if stage == Stage.RETURNING:
		stage = Stage.COMPLETED
		mission_changed.emit()

func reset() -> void:
	stage = Stage.NOT_STARTED
	mission_changed.emit()

func objective() -> String:
	match stage:
		Stage.NOT_STARTED: return "Habla con Sofía en el patio."
		Stage.SEARCHING: return "Encuentra el cuaderno en la sala de estudio."
		Stage.RETURNING: return "Vuelve con Sofía."
		Stage.COMPLETED: return "Misión completada."
	return ""
