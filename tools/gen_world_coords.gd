extends Node
## Генератор WORLD_COORDS.md из живых данных (карта v2, 26 зон — часть 2: +3 перевала).
## Запуск: godot --headless --path . res://tools/gen_world_coords.tscn
## Источники: MapLayout (размеры, дороги, объекты), GuildData.DEPOSITS,
## main.gd (PORTAL_LINKS, LAYOUT_KEYS, ZONE_TITLES, BIOME через MapLayout).

const MainScript := preload("res://scripts/main.gd")


func _ready() -> void:
	var lines: Array[String] = []
	lines.append("# WORLD_COORDS.md — координатный справочник мира Guild RPG (карта v2, 26 зон)")
	lines.append("")
	lines.append("**Система координат.** Тайловые клетки `(x, y)`, начало — левый верхний угол зоны, X вправо, Y вниз. Тайл 32×32 px; центр клетки = `(x*32+16, y*32+16)`. Координаты внутри каждой зоны свои.")
	lines.append("")
	lines.append("**Источники (факт кода):** `gemini/map_layout_biomes_gemini.gd` (MapLayout: ZONE_SIZES / ROAD_RECTS / OBJECTS / BIOME_MONSTERS), `scripts/data.gd` (GuildData.DEPOSITS — реальные узлы добычи), `scripts/main.gd` (PORTAL_LINKS, LAYOUT_KEYS, ZONE_TITLES). Файл сгенерирован `tools/gen_world_coords.gd` — руками не править.")
	lines.append("")
	lines.append("**Факты строителя.** Узлы добычи игра берёт только из DEPOSITS. Клетки `dig_stone` — копаемый камень: стена до разбития киркой нужного слоя (система Mining; слой считается по клетке). Здания занимают прямоугольник от якоря: guild_house 8×6, дома 5×5.")
	lines.append("")
	lines.append("**Цепочки зон.** Восток: village → forest → forest_2 → forest_3 → hound_forest → ash_approach → ash_wastes → gloam_approach → gloam_grove → abyss_approach → abyss_rift (перевалы — без монстров, вход по воротам ZoneGateSystem: ранг/квест/предмет). Север: village → north_forest_1 → north_forest_2 → mine → mine_depths → mine_depth_3 → mine_depth_4 → mine_depth_5. Буферные леса (forest, forest_2, forest_3, north_forest_1, north_forest_2) — без монстров.")
	lines.append("")
	var layout_keys: Dictionary = MainScript.LAYOUT_KEYS
	var links: Dictionary = MainScript.PORTAL_LINKS
	var titles: Dictionary = MainScript.ZONE_TITLES
	var game_zones: Array = layout_keys.keys()
	game_zones.sort()
	for zone_id in game_zones:
		var lkey := String(layout_keys[zone_id])
		var size: Vector2i = MapLayout.ZONE_SIZES.get(lkey, Vector2i.ZERO)
		lines.append("## %s — зона `%s` (ключ карты `%s`), размер %d×%d" % [
			String(titles.get(zone_id, zone_id)), zone_id, lkey, size.x, size.y])
		var biome := String(MapLayout.BIOME_MONSTERS.get(lkey, ""))
		lines.append("")
		lines.append("- Биом: %s" % (biome if biome != "" else "монстров нет"))
		# Порталы и двери зоны + куда ведут.
		var portals: Array[String] = []
		for rec in MapLayout.get_zone_objects(lkey):
			var t := String(rec.get("type", ""))
			if t.begins_with("portal_") or t.begins_with("door"):
				var cell := Vector2i(int(rec["x"]), int(rec["y"]))
				var link_key := "%s:%s" % [zone_id, t]
				var dest := "?"
				if links.has(link_key):
					var l: Array = links[link_key]
					var lc: Vector2i = l[1]
					dest = "%s (%d,%d)" % [String(l[0]), lc.x, lc.y]
				portals.append("`%s` (%d,%d) → %s" % [t, cell.x, cell.y, dest])
		lines.append("- Порталы и двери: %s" % ("; ".join(portals) if not portals.is_empty() else "нет"))
		# Спавны монстров по видам.
		var spawns := {}
		var dig := 0
		var posts: Array[String] = []
		for rec in MapLayout.get_zone_objects(lkey):
			var t := String(rec.get("type", ""))
			if t.begins_with("spawn_") and t != "spawn_hero_home":
				var mid := t.trim_prefix("spawn_")
				spawns[mid] = int(spawns.get(mid, 0)) + 1
			elif t == "dig_stone":
				dig += 1
			elif t.begins_with("npc_post_"):
				posts.append("%s (%s,%s)" % [t.trim_prefix("npc_post_"), str(rec["x"]), str(rec["y"])])
		if not spawns.is_empty():
			var parts: Array[String] = []
			for mid in spawns.keys():
				parts.append("%s ×%d" % [mid, int(spawns[mid])])
			lines.append("- Спавны монстров: %s" % ", ".join(parts))
		if dig > 0:
			lines.append("- Копаемый камень dig_stone: %d клеток" % dig)
		if not posts.is_empty():
			lines.append("- Посты NPC: %s" % ", ".join(posts))
		# Месторождения (факт DEPOSITS, ключ — id игровой зоны).
		var deps := {}
		for rec in GuildData.DEPOSITS.get(zone_id, []):
			var nt := String(rec.get("type", ""))
			deps[nt] = int(deps.get(nt, 0)) + 1
		if not deps.is_empty():
			var parts2: Array[String] = []
			for nt in deps.keys():
				parts2.append("%s ×%d" % [nt, int(deps[nt])])
			lines.append("- Месторождения (DEPOSITS): %s" % ", ".join(parts2))
		lines.append("- Дорог/полов (ROAD_RECTS): %d прямоугольников" % MapLayout.ROAD_RECTS.get(lkey, []).size())
		lines.append("")
	var f := FileAccess.open("res://WORLD_COORDS.md", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("WORLD_COORDS.md written: ", lines.size(), " lines")
	get_tree().quit()
