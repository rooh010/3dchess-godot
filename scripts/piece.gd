extends Node2D

signal clicked(piece)

var piece_type: String  # "pawn", "rook", "knight", "bishop", "queen", "king"
var color: String  # "white" or "black"
var board_row: int
var board_col: int
var has_moved: bool = false
var label: Label  # Reference to the label for updating

# Unicode chess pieces
const PIECE_SYMBOLS = {
	"white": {
		"king": "♔",
		"queen": "♕",
		"rook": "♖",
		"bishop": "♗",
		"knight": "♘",
		"pawn": "♙"
	},
	"black": {
		"king": "♚",
		"queen": "♛",
		"rook": "♜",
		"bishop": "♝",
		"knight": "♞",
		"pawn": "♟"
	}
}

func setup(type: String, piece_color: String, row: int, col: int):
	piece_type = type
	color = piece_color
	board_row = row
	board_col = col

func _ready():
	# Create a Label to display the chess piece symbol
	label = Label.new()
	label.text = PIECE_SYMBOLS[color][piece_type]
	label.add_theme_font_size_override("font_size", 50)

	# Center the label
	label.position = Vector2(-25, -35)

	# Set color
	if color == "white":
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 2)
	else:
		label.add_theme_color_override("font_color", Color.BLACK)

	add_child(label)

	# Create an Area2D for click detection
	var area = Area2D.new()
	area.input_pickable = true  # Enable input detection

	var collision = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 35
	collision.shape = shape
	area.add_child(collision)
	add_child(area)

	area.input_event.connect(_on_input_event)

func _on_input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)

func update_display():
	# Update the label text when the piece type changes (e.g., pawn promotion)
	if label:
		label.text = PIECE_SYMBOLS[color][piece_type]
