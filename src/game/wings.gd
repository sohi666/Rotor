class_name Wings
extends RefCounted
## The wings of the museum of vaults, in order: pictures, room look, dial colours, music, treasure,
## and what opens each one. Levels live in data/levels.json (tools/gen_levels.ts).

const ORDER := ["montreal", "cairo", "kyoto", "prague", "venice", "cusco"]

const DATA := {
	"montreal": {
		"entrance": "res://assets/art/montreal_entrance.jpg",
		"hall": "res://assets/art/montreal_hall.jpg",
		"music": "res://assets/music/montreal.ogg",
		"hdri": "res://assets/hdri/ballroom.hdr",
		"wall": ["rosewood_veneer1", Vector2(1, 1), Color(0.5, 0.38, 0.32)],
		"floor": ["marble_01", Vector2(3, 2), Color(0.92, 0.9, 0.86)],
		"trim": Color(0.85, 0.67, 0.38),
		"slab": Color(0.36, 0.37, 0.4),
		"rings": [Color(0.88, 0.69, 0.38), Color(0.47, 0.36, 0.25), Color(0.86, 0.66, 0.36), Color(0.42, 0.34, 0.27)],
		"hub": Color(0.09, 0.24, 0.19),
		"treasure": "egg",
		"opens": [],
	},
	"cairo": {
		"entrance": "res://assets/art/cairo_entrance.jpg",
		"hall": "res://assets/art/cairo_chamber.jpg",
		"music": "res://assets/music/cairo.ogg",
		"hdri": "res://assets/hdri/small_cave.hdr",
		"wall": ["sandstone_blocks_08", Vector2(2, 3), Color(0.8, 0.64, 0.48)],
		"floor": ["large_sandstone_blocks_01", Vector2(3, 2), Color(0.85, 0.72, 0.56)],
		"trim": Color(0.98, 0.78, 0.32),
		"slab": Color(0.44, 0.34, 0.22),
		"rings": [Color(0.96, 0.77, 0.36), Color(0.5, 0.4, 0.26), Color(0.93, 0.73, 0.33), Color(0.44, 0.36, 0.25)],
		"hub": Color(0.1, 0.2, 0.52),
		"treasure": "scarab",
		"opens": ["montreal", 50],   # after Montréal level 50 is cleared
	},
	"kyoto": {
		"entrance": "res://assets/art/kyoto_entrance.jpg",
		"hall": "res://assets/art/kyoto_hall.jpg",
		"music": "res://assets/music/kyoto.ogg",
		"hdri": "res://assets/hdri/wooden_lounge.hdr",
		"wall": ["japanese_cedar_planks", Vector2(2, 3), Color(0.62, 0.48, 0.38)],
		"floor": ["tatami_mat", Vector2(3, 2), Color(0.9, 0.86, 0.7)],
		"trim": Color(0.92, 0.74, 0.36),
		"slab": Color(0.08, 0.07, 0.07),
		"rings": [Color(0.9, 0.72, 0.38), Color(0.16, 0.12, 0.11), Color(0.88, 0.7, 0.36), Color(0.2, 0.14, 0.12)],
		"hub": Color(0.13, 0.42, 0.3),
		"treasure": "fan",
		"opens": ["cairo", 50],
	},
	"prague": {
		"entrance": "res://assets/art/prague_entrance.jpg",
		"hall": "res://assets/art/prague_hall.jpg",
		"music": "res://assets/music/prague.ogg",
		"hdri": "res://assets/hdri/church_meeting_room.hdr",
		"wall": ["stone_brick_wall_001", Vector2(2, 3), Color(0.62, 0.58, 0.56)],
		"floor": ["monastery_stone_floor", Vector2(3, 2), Color(0.8, 0.76, 0.72)],
		"trim": Color(0.95, 0.76, 0.36),
		"slab": Color(0.3, 0.24, 0.17),
		"rings": [Color(0.78, 0.55, 0.32), Color(0.2, 0.24, 0.36), Color(0.75, 0.52, 0.3), Color(0.22, 0.26, 0.38)],
		"hub": Color(0.07, 0.13, 0.38),
		"treasure": "astrolabe",
		"opens": ["kyoto", 50],
	},
	"venice": {
		"entrance": "res://assets/art/venice_entrance.jpg",
		"hall": "res://assets/art/venice_hall.jpg",
		"music": "res://assets/music/venice.ogg",
		"hdri": "res://assets/hdri/mirrored_hall.hdr",
		"wall": ["red_plaster_weathered", Vector2(2, 3), Color(0.86, 0.62, 0.56)],
		"floor": ["marble_mosaic_tiles", Vector2(3, 2), Color(0.95, 0.9, 0.88)],
		"trim": Color(0.96, 0.8, 0.44),
		"slab": Color(0.32, 0.2, 0.2),
		"rings": [Color(0.86, 0.82, 0.78), Color(0.45, 0.14, 0.18), Color(0.84, 0.8, 0.76), Color(0.4, 0.13, 0.17)],
		"hub": Color(0.05, 0.3, 0.32),
		"treasure": "chandelier",
		"opens": ["prague", 50],
	},
	"cusco": {
		"entrance": "res://assets/art/cusco_entrance.jpg",
		"hall": "res://assets/art/cusco_hall.jpg",
		"music": "res://assets/music/cusco.ogg",
		"hdri": "res://assets/hdri/sepulchral_chapel_rotunda.hdr",
		"wall": ["japanese_stone_wall", Vector2(2, 3), Color(0.66, 0.6, 0.54)],
		"floor": ["stone_pavers", Vector2(3, 2), Color(0.8, 0.74, 0.66)],
		"trim": Color(1.0, 0.8, 0.3),
		"slab": Color(0.1, 0.09, 0.09),
		"rings": [Color(0.98, 0.76, 0.3), Color(0.1, 0.09, 0.1), Color(0.95, 0.72, 0.28), Color(0.14, 0.12, 0.13)],
		"hub": Color(0.05, 0.45, 0.45),
		"treasure": "sundisc",
		"opens": ["venice", 50],
	},
}


static func get_data(id: String) -> Dictionary:
	return DATA.get(id, DATA["montreal"])


## Open once the wing it depends on has reached the given level (or for the first wing).
static func is_open(id: String) -> bool:
	var o: Array = get_data(id)["opens"]
	if o.is_empty():
		return true
	return SaveData.unlocked(o[0]) > int(o[1]) or o[0] in SaveData.d["finales"]


static func index(id: String) -> int:
	return maxi(0, ORDER.find(id))
