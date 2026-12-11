extends Node

const CATALOG_PATH := "res://data/social/clan_projects.json"
var _catalog: Array = []

func _ready() -> void:
	add_to_group("clan_project_system")
	_catalog = GameData.read(CATALOG_PATH).get("projects", [])

func get_board() -> Array:
	var points: Dictionary = GameState.world_state.get("clan_projects", {})
	var clan: Dictionary = _clan()
	var claimed: Array = clan.get("claimed_projects", []) if not clan.is_empty() else []
	var result: Array = []
	for raw in _catalog:
		var project: Dictionary = raw.duplicate(true)
		var id := str(project.get("id", ""))
		project["progress"] = mini(int(project.get("target", 0)), int(points.get(id, 0)))
		project["claimed"] = claimed.has(id)
		result.append(project)
	return result

func claim(project_id: String) -> Dictionary:
	var clan: Dictionary = _clan()
	if clan.is_empty():
		return {"ok": false, "message": "Сначала создайте или выберите клан."}
	var selected: Dictionary = {}
	for project in get_board():
		if str(project.get("id", "")) == project_id:
			selected = project
			break
	if selected.is_empty() or int(selected.progress) < int(selected.target):
		return {"ok": false, "message": "Проект ещё не завершён."}
	if bool(selected.claimed):
		return {"ok": false, "message": "Награда уже получена."}
	var claimed: Array = clan.get("claimed_projects", []).duplicate()
	claimed.append(project_id)
	clan["claimed_projects"] = claimed
	var bonuses: Dictionary = clan.get("bonuses", {}).duplicate()
	var reward_key := str(selected.get("reward_key", ""))
	if not reward_key.is_empty():
		bonuses[reward_key] = int(bonuses.get(reward_key, 0)) + int(selected.get("reward_value", 1))
		clan["bonuses"] = bonuses
	if not SaveSystem.save_game():
		if claimed.size() == 1:
			clan.erase("claimed_projects")
		else:
			clan["claimed_projects"] = claimed.slice(0, claimed.size() - 1)
		if reward_key and int(bonuses.get(reward_key, 0)) <= int(selected.get("reward_value", 1)):
			clan.erase("bonuses")
		elif reward_key:
			bonuses[reward_key] = int(bonuses.get(reward_key, 0)) - int(selected.get("reward_value", 1))
		return {"ok": false, "message": "Не удалось сохранить награду."}
	return {"ok": true, "message": "Проект завершён: %s" % str(selected.get("name", ""))}

func _clan() -> Dictionary:
	var social: Dictionary = GameState.company_state.get("social", {})
	var profile_id := str(GameState.player_state.get("social_id", ""))
	var profile: Dictionary = social.get("profiles", {}).get(profile_id, {})
	return social.get("clans", {}).get(str(profile.get("clan_id", "")), {})
