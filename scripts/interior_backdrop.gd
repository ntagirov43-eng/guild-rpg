class_name InteriorBackdrop
extends CanvasLayer
## InteriorBackdrop — звёздное небо в интерьерах (Gemini, часть 1; часть 2).
## CanvasLayer layer=-100: рисуется позади мира, поэтому видно его там, где
## нет тайлов пола — вокруг интерьеров (дома 18×14, гильдия 24×18) на фоне
## вьюпорта 1152×648. В открытых зонах не показывается вообще.
## Дрейф + мерцание — шейдером, вход/выход — fade 0.22 с.
## Если PNG недоступен — небо генерируется на лету (градиент + звёзды).
##
## Часть 2: интерьер определяется ДИНАМИЧЕСКИ (is_interior): явный список
## + суффиксы "_house"/"_interior" + INTERIOR_OVERRIDES — новый интерьер
## с таким суффиксом подхватится без правки этого файла. INTERIOR_OBJECTS —
## манифест ключевых объектов каждого интерьера (для проб и сверки
## с MapLayout.OBJECTS; источник правды о расстановке — MapLayout).

const TEXTURE_PATH := "res://assets/sprites_new/ui/interior_star_sky.png"
const FADE_TIME := 0.22

## Живые id интерьеров (зоны игры) + ключи раскладки карты (на всякий случай).
const INTERIOR_ZONES: Array[String] = [
	"house_interior", "hero_house_interior",
	"guild_interior", "guild_hall",
	"marta_house", "tom_house", "anna_house", "oleg_house", "boris_house", "elder_house",
	"marta_house_interior", "tom_house_interior", "anna_house_interior",
	"oleg_house_interior", "boris_house_interior", "elder_house_interior",
]

## Интерьеры, не покрытые суффиксами ниже (явные overrides, часть 2).
const INTERIOR_OVERRIDES := {
	"guild_hall": true,
}

## Манифест ключевых объектов интерьеров (часть 2, размеры — часть 2):
## дом Антонио 18×14, гильдия 24×18, дома жителей 18×14. Камин и сундук
## в манифесте НЕ отдельные типы: живого типа "fireplace"/"chest" нет
## (ассеты не рисуются сами — правило проекта), сундук = "crate".
const INTERIOR_OBJECTS := {
	"house_interior": ["door_exit", "bed", "table", "chair", "bookshelf", "crate", "home_workbench", "home_alchemy", "spellbook_stand", "lamp"],
	"guild_interior": ["door_exit", "quest_board", "table", "chair", "counter", "bookshelf", "armor_shelf", "crate", "lamp"],
	"marta_house": ["door_exit", "bed_decor", "table", "chair", "shelf", "bookshelf", "crate"],
	"tom_house": ["door_exit", "bed_decor", "table", "chair", "shelf", "workbench", "crate"],
	"anna_house": ["door_exit", "bed_decor", "table", "chair", "shelf", "bookshelf", "cauldron", "crate"],
	"oleg_house": ["door_exit", "bed_decor", "table", "chair", "bookshelf", "forge", "anvil", "crate"],
	"boris_house": ["door_exit", "bed_decor", "table", "chair", "wall_swords", "armor_shelf", "crate"],
	"elder_house": ["door_exit", "bed_decor", "table", "chair", "bookshelf", "shelf", "counter", "crate"],
}

var _tex_rect: TextureRect
var _fade_tween: Tween
var _active := false


## Динамическое определение интерьера (часть 2): явный список, суффиксы
## "_house"/"_interior" (жилые дома и их ключи карты), overrides.
static func is_interior(zone_id: String) -> bool:
	if INTERIOR_ZONES.has(zone_id):
		return true
	if INTERIOR_OVERRIDES.has(zone_id):
		return true
	return zone_id.ends_with("_house") or zone_id.ends_with("_interior")


## Ключевые объекты интерьера по манифесту (пусто — интерьера нет в манифесте).
static func objects_for(zone_id: String) -> Array:
	return (INTERIOR_OBJECTS.get(zone_id, []) as Array).duplicate()


## Есть ли тип объекта в манифесте интерьера.
static func has_object(zone_id: String, object_type: String) -> bool:
	return String(object_type) in objects_for(zone_id)


func _ready() -> void:
	layer = -100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tex_rect = TextureRect.new()
	_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex_rect.texture = _load_sky_texture()
	_tex_rect.material = _make_sky_material()
	add_child(_tex_rect)
	# CanvasLayer не имеет modulate — прозрачность крутим у TextureRect.
	_tex_rect.modulate.a = 0.0
	visible = false


## Показать небо при входе в интерьер, скрыть при выходе (fade 0.22 с).
func set_zone(zone_id: String) -> void:
	var want := is_interior(zone_id)
	if want == _active and visible == want:
		return
	_active = want
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	if want:
		visible = true
		_fade_tween = create_tween()
		_fade_tween.tween_property(_tex_rect, "modulate:a", 1.0, FADE_TIME)
	else:
		_fade_tween = create_tween()
		_fade_tween.tween_property(_tex_rect, "modulate:a", 0.0, FADE_TIME)
		_fade_tween.tween_callback(func() -> void: visible = false)


func is_active() -> bool:
	return _active


func _load_sky_texture() -> Texture2D:
	if ResourceLoader.exists(TEXTURE_PATH):
		var tex := load(TEXTURE_PATH) as Texture2D
		if tex != null:
			return tex
	push_warning("InteriorBackdrop: %s недоступна — генерирую небо на лету." % TEXTURE_PATH)
	return _generate_sky_texture()


## Fallback-генератор неба: тёмно-синий градиент + случайные звёзды.
static func _generate_sky_texture() -> Texture2D:
	var size := Vector2i(512, 288)
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261207
	for y in size.y:
		var t := float(y) / float(size.y)
		var col := Color(0.02, 0.03, 0.10).lerp(Color(0.05, 0.08, 0.20), t)
		for x in size.x:
			img.set_pixel(x, y, col)
	for i in 220:
		var x := rng.randi_range(0, size.x - 1)
		var y := rng.randi_range(0, size.y - 1)
		var b := rng.randf_range(0.5, 1.0)
		img.set_pixel(x, y, Color(b, b, b, 1.0))
		if rng.randf() < 0.3 and x + 1 < size.x:
			img.set_pixel(x + 1, y, Color(b * 0.6, b * 0.6, b * 0.6, 1.0))
	return ImageTexture.create_from_image(img)


static func _make_sky_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float drift_speed = 0.006;
uniform float twinkle_speed = 1.6;
void fragment() {
	vec2 uv = UV + vec2(TIME * drift_speed, TIME * drift_speed * 0.4);
	vec4 tex = texture(TEXTURE, uv);
	float tw = 0.84 + 0.16 * sin(TIME * twinkle_speed + UV.x * 43.0 + UV.y * 29.0);
	COLOR = vec4(tex.rgb, tex.a * tw);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat
