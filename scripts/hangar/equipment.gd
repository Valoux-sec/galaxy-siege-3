extends RefCounted
## Les planches sont produites par tools/build_equipment.tscn. Le premier
## accès charge une seule famille. Les calques partagent les mêmes mipmaps.
const ROOT := "res://assets/sprites/equipment/"
const SIDE := 156
const TONES := {
	0: "39efff", 1: "29bdff", 2: "ff962f", 3: "cd81ff", 5: "ff9e26",
	10: "ff633b", 15: "ff4145", 20: "36e3ff", 25: "ffd358", 30: "ff7b32",
	35: "ff315f", 36: "62ff8b", 40: "80ff49", 50: "cd79ff", 55: "ff483b",
	56: "35ffb7", 57: "4bb6ff", 60: "49dfff", 61: "ffaf3d", 62: "bc79ff",
}
static var _sheets := {}
static var _cells := {}
static var _points: Dictionary = {}
static var _colors := {}


static func color(k:int,level:int) -> Color:
	var key := k*100+level
	if not _colors.has(key):
		var hue := Color("40dfff") if k==15 and level>=6 else Color(TONES.get(k,"ffffff"))
		_colors[key] = hue.lightened(minf(.21,((level-1)/5)*.045))
	return _colors[key]


static func planes(k:int) -> int:
	if k<4:
		return 1
	return 2 if k in [20,40,55,56,57] else 3


static func corner(k:int, level:int, plane:int) -> Vector2i:
	return Vector2i((level-1)%5, ((level-1)/5)*planes(k)+plane)*SIDE


static func metric(k:int, lv:int) -> Array:
	if _points.is_empty():
		var data := load(ROOT+"points.json") as JSON
		if data != null:
			_points = data.data
	return _points.get(str(k*100+lv),[])


static func texture(k:int,level:int,plane:int=0) -> Texture2D:
	var key := k*1000 + level*10 + plane
	if _cells.has(key):
		return _cells[key]
	if not _sheets.has(k):
		var path := ROOT+"unit_%02d.png"%k
		if not ResourceLoader.exists(path):
			return null
		var sheet := load(path) as Texture2D
		if sheet == null:
			return null
		if not sheet.has_meta("equipment_mips"):
			var pixels := sheet.get_image()
			if pixels != null and not pixels.has_mipmaps():
				if pixels.is_compressed():
					pixels.decompress()
				pixels.generate_mipmaps()
				sheet = ImageTexture.create_from_image(pixels)
			sheet.set_meta("equipment_mips",true)
		_sheets[k]=sheet
	var cell := AtlasTexture.new()
	cell.atlas = _sheets[k]
	cell.region = Rect2(corner(k,level,plane),Vector2(SIDE,SIDE))
	cell.filter_clip = true
	if k != 5 or plane != 1:
		cell.set_meta("logical_size", Vector2(52,52))
	_cells[key]=cell
	return cell


static var _sparks: Array[Texture2D] = []


static func spark(index:int) -> Texture2D:
	if _sparks.is_empty():
		var sheet := load(ROOT+"sparks.png") as Texture2D
		if sheet == null:
			return null
		for i in range(int(sheet.get_height())/SIDE*5):
			var cell := AtlasTexture.new()
			cell.atlas = sheet
			cell.region = Rect2((i%5)*SIDE,(i/5)*SIDE,SIDE,SIDE)
			cell.set_meta("logical_size",Vector2(52,52))
			cell.filter_clip = true
			_sparks.append(cell)
	return _sparks[index] if index>=0 and index<_sparks.size() else null
