# --- Хелперы подключения WorldExpansionPack в scripts/main.gd ---

func _zone_title(zone_id: String) -> String:
	if WorldExpansionPack.ZONE_TITLES.has(zone_id):
		return String(WorldExpansionPack.ZONE_TITLES[zone_id])
	return String(ZONE_TITLES.get(zone_id, zone_id))


func _zone_subtitle(zone_id: String) -> String:
	if WorldExpansionPack.ZONE_SUBTITLES.has(zone_id):
		return String(WorldExpansionPack.ZONE_SUBTITLES[zone_id])
	return String(ZONE_SUBTITLES.get(zone_id, ""))


func _zone_size(zone_id: String) -> Vector2i:
	if WorldExpansionPack.ZONE_SIZES.has(zone_id):
		return WorldExpansionPack.ZONE_SIZES[zone_id]
	return ZONE_SIZES.get(zone_id, Vector2i(96, 72))


func _zone_ambience(zone_id: String) -> Color:
	if WorldExpansionPack.ZONE_AMBIENCE.has(zone_id):
		return Color(WorldExpansionPack.ZONE_AMBIENCE[zone_id])
	return Color(ZONE_AMBIENCE.get(zone_id, Color.WHITE))


func _zone_has(zone_id: String) -> bool:
	return ZONE_SIZES.has(zone_id) or WorldExpansionPack.has_zone(zone_id)


func _zone_is_interior(zone_id: String) -> bool:
	return zone_id == "guild_interior" or zone_id == "house_interior" \
		or RESIDENT_HOUSES.values().has(zone_id) or WorldExpansionPack.is_interior(zone_id)


func _portal_link(key: String) -> Array:
	if WorldExpansionPack.PORTAL_LINKS.has(key):
		return WorldExpansionPack.PORTAL_LINKS[key]
	if PORTAL_LINKS.has(key):
		return PORTAL_LINKS[key]
	return []


func _portal_label(portal_type: String) -> String:
	if WorldExpansionPack.PORTAL_LABELS.has(portal_type):
		return String(WorldExpansionPack.PORTAL_LABELS[portal_type])
	return String(PORTAL_LABELS.get(portal_type, "Переход"))


func _zone_deposits(zone_id: String) -> Array:
	if WorldExpansionPack.has_zone(zone_id):
		return WorldExpansionPack.get_deposits(zone_id)
	return Data.DEPOSITS.get(zone_id, [])


func _zone_road_rects(zone_id: String) -> Array:
	if WorldExpansionPack.has_zone(zone_id):
		return WorldExpansionPack.get_road_rects(zone_id)
	var base: Array = MapLayout.ROAD_RECTS.get(String(LAYOUT_KEYS[zone_id]), [])
	var extra: Array = WorldExpansionPack.get_extra_road_rects(zone_id)
	if extra.is_empty():
		return base
	var merged: Array = base.duplicate()
	merged.append_array(extra)
	return merged


func _zone_objects(zone_id: String) -> Array:
	if WorldExpansionPack.has_zone(zone_id):
		return WorldExpansionPack.get_zone_objects(zone_id)
	var base: Array = MapLayout.get_zone_objects(String(LAYOUT_KEYS[zone_id]))
	var extra: Array = WorldExpansionPack.get_extra_objects_for_existing(
		zone_id, base, _zone_road_rects(zone_id), _zone_deposits(zone_id))
	if extra.is_empty():
		return base
	var merged: Array = base.duplicate()
	merged.append_array(extra)
	return merged