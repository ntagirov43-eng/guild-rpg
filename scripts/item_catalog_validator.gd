class_name ItemCatalogValidator
extends RefCounted

## Автотест целостности расширенного каталога предметов и совместимости с Inventory/Saves.
## Запускать в отладке после подключения каждой новой части (2..10).

static func run_all_checks(inventory: Node) -> Dictionary:
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var checked: int = 0

	if inventory == null:
		errors.append("Inventory не передан (null).")
		return {"ok": false, "checked": 0, "errors": errors, "warnings": warnings}

	# 1. Проверка всех зарегистрированных расширенных предметов
	for cat: String in ItemCatalogCore.get_all_categories():
		for id_var: Variant in ItemCatalogCore.get_ids_by_category(cat):
			var id: String = String(id_var)
			checked += 1
			var info: Dictionary = inventory.get_item_info(id)
			if info.is_empty():
				errors.append("Предмет '%s' есть в ItemCatalogCore, но отсутствует в Inventory." % id)
				continue

			var price: int = int(info.get("price", 0))
			if price <= 0:
				errors.append("У '%s' некорректная цена %d." % [id, price])
			elif price > 1 and BalanceSystem.sell_price(price) >= price:
				errors.append("Эксплойт экономики у '%s': sell_price(%d) >= buy(%d)." % [
					id, BalanceSystem.sell_price(price), price])

			var meta: Dictionary = ItemCatalogCore.get_item_meta(id)
			var p_ch: float = float(meta.get("poison_chance", 0.0))
			if p_ch < 0.0 or p_ch > 1.0:
				errors.append("У '%s' poison_chance=%.2f вне диапазона 0..1." % [id, p_ch])
			var p_res: float = float(meta.get("poison_resist", 0.0))
			if p_res < 0.0 or p_res > 0.85:
				errors.append("У '%s' poison_resist=%.2f вне диапазона 0..0.85." % [id, p_res])

			var kind: String = String(info.get("type", ""))
			if kind == "tool":
				var stats: Dictionary = info.get("stats", {})
				if int(stats.get("tool_tier", 0)) <= 0 and int(stats.get("yield_bonus", 0)) <= 0:
					warnings.append("У инструмента '%s' нет tool_tier или yield_bonus." % id)

	# 2. Изолированный тест сохранения и загрузки JSON (не трогает реальный сейв)
	var save_err: String = _test_save_roundtrip()
	if save_err != "":
		errors.append(save_err)

	return {
		"ok": errors.is_empty(),
		"checked": checked,
		"errors": errors,
		"warnings": warnings,
	}


static func _test_save_roundtrip() -> String:
	var temp_inv := InventorySystem.new()
	var sample_ids: Array[String] = []

	for cat: String in ItemCatalogCore.get_all_categories():
		var ids: Array = ItemCatalogCore.get_ids_by_category(cat)
		if ids.is_empty():
			continue
		var sample_id: String = String(ids[0])
		var meta: Dictionary = ItemCatalogCore.get_item_meta(sample_id)
		var kind: String = String(meta.get("kind", "resource"))
		var slot: String = "" if kind == "resource" else String(meta.get("slot", ""))
		temp_inv.call("_def", sample_id, String(meta["name"]), kind,
			Dictionary(meta.get("stats", {})), int(meta["price"]), String(meta["desc"]), slot)
		if not temp_inv.add_item(sample_id, 2):
			temp_inv.free()
			return "Round-trip: add_item('%s') вернул false." % sample_id
		sample_ids.append(sample_id)

	var raw_dict: Dictionary = temp_inv.save_data()
	var json_str: String = JSON.stringify(raw_dict)
	var parsed: Variant = JSON.parse_string(json_str)
	if not (parsed is Dictionary):
		temp_inv.free()
		return "Round-trip: JSON.parse_string не вернул Dictionary."

	var loaded_inv := InventorySystem.new()
	for sid: String in sample_ids:
		var m: Dictionary = ItemCatalogCore.get_item_meta(sid)
		var k: String = String(m.get("kind", "resource"))
		var sl: String = "" if k == "resource" else String(m.get("slot", ""))
		loaded_inv.call("_def", sid, String(m["name"]), k,
			Dictionary(m.get("stats", {})), int(m["price"]), String(m["desc"]), sl)

	loaded_inv.load_data(parsed as Dictionary)
	for sid: String in sample_ids:
		if loaded_inv.get_count(sid) != 2:
			var got: int = loaded_inv.get_count(sid)
			temp_inv.free()
			loaded_inv.free()
			return "Round-trip: предмет '%s' потерял количество (ожидалось 2, получено %d)." % [sid, got]

	temp_inv.free()
	loaded_inv.free()
	return ""
