extends SceneTree

const PALETTE: Dictionary[String, Color] = {
	"g": Color("5f9e46"), "b": Color("8b5a2b"), "D": Color("2e7d32"), "c": Color("43a047"),
	"R": Color("9e9e9e"), "r": Color("cfcfcf"), "S": Color("616161"), "y": Color("7cb342"),
	"Y": Color("aed581"), "W": Color("4e4e4e"), "M": Color("2b2b2b"), "l": Color("8d6e63"),
	"d": Color("5d4037"), "q": Color("d4b24c"), "Q": Color("e8cf6e"), "o": Color("ff9800"),
	"O": Color("e65100"), "z": Color("8bc34a"), "Z": Color("558b2f"), "a": Color("ffb300"),
	"A": Color("8d5a00"), "v": Color("e53935"), "V": Color("7f1d1d"), "i": Color("b0bec5"),
	"I": Color("455a64"), "j": Color("9575cd"), "J": Color("311b92"),
	"p": Color("4fc3f7"), "P": Color("01579b"),
}


# Everything is a plain square with a darker border until the design team's art arrives (0006, 0064).
func _init() -> void:
	_save_sheet("res://assets/sprites/ground.png", [_rect(16, 16, "g", "g"), _rect(16, 16, "b", "b")])
	_save_sheet("res://assets/sprites/blocks.png", [
		_rect(16, 16, "c", "D"), _rect(16, 16, "R", "S"), _rect(16, 16, "Y", "y"), _rect(16, 16, "W", "M"),
		_rect(16, 16, "a", "A"), _rect(16, 16, "v", "V"), _rect(16, 16, "i", "I"),
	])
	_save_sheet("res://assets/sprites/items.png", [
		_rect(8, 8, "l", "d"), _rect(8, 8, "Q", "q"), _rect(8, 8, "r", "S"),
		_rect(8, 8, "a", "A"), _rect(8, 8, "v", "V"), _rect(8, 8, "i", "I"), _rect(8, 8, "j", "J"),
	])
	_save_sheet("res://assets/sprites/player.png", [_rect(12, 16, "p", "P")])
	_save_sheet("res://assets/sprites/zombie.png", [_rect(12, 16, "z", "Z")])
	_save_sheet("res://assets/sprites/campfire.png", [_rect(32, 32, "o", "O")])
	quit()


func _save_sheet(path: String, patterns: Array[PackedStringArray]) -> void:
	var height := patterns[0].size()
	var width := patterns[0][0].length()
	var image := Image.create_empty(width * patterns.size(), height, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for index in patterns.size():
		var pattern := patterns[index]
		for y in height:
			for x in width:
				var key := pattern[y][x]
				if key != ".":
					image.set_pixel(index * width + x, y, PALETTE[key])
	image.save_png(path)
	print("saved ", path)


func _rect(width: int, height: int, fill: String, border: String) -> PackedStringArray:
	var rows: PackedStringArray = []
	for y in height:
		var row := ""
		for x in width:
			row += border if x == 0 or y == 0 or x == width - 1 or y == height - 1 else fill
		rows.append(row)
	return rows
