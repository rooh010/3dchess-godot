extends Node2D

const BOARD_SIZE = 8
const SQUARE_SIZE = 80
const LIGHT_SQUARE = Color(0.93, 0.93, 0.82)
const DARK_SQUARE = Color(0.46, 0.59, 0.34)
const HIGHLIGHT_COLOR = Color(1.0, 1.0, 0.0, 0.5)

var board_state = []  # 8x8 array to track pieces
var selected_piece = null
var selected_pos = null
var valid_moves = []
var current_turn = "white"  # "white" or "black"
var last_pawn_double_move = null  # Track last pawn that moved two squares (for en passant)
var promotion_dialog = null  # For pawn promotion UI

# Demo game variables
var demo_mode = false
var demo_timer = null
var demo_moves = []
var demo_move_index = 0
var demo_button = null

# Game over UI
var game_over_panel = null
var reset_button = null

func _ready():
	initialize_board()
	draw_board()
	setup_pieces()
	setup_ui()

func initialize_board():
	# Create empty 8x8 board
	for row in range(BOARD_SIZE):
		var board_row = []
		for col in range(BOARD_SIZE):
			board_row.append(null)
		board_state.append(board_row)

func draw_board():
	# Board will be drawn in _draw() function instead of using ColorRect children
	# This ensures highlights appear on top of the board
	queue_redraw()

func setup_ui():
	# Create demo button - positioned below the board
	demo_button = Button.new()
	demo_button.text = "Run Demo Game"
	demo_button.position = Vector2(10, 650)
	demo_button.size = Vector2(140, 40)
	demo_button.pressed.connect(_on_demo_button_pressed)
	add_child(demo_button)

	# Create reset button - next to demo button
	reset_button = Button.new()
	reset_button.text = "New Game"
	reset_button.position = Vector2(160, 650)
	reset_button.size = Vector2(100, 40)
	reset_button.pressed.connect(_on_reset_button_pressed)
	add_child(reset_button)

	# Create label for game status - next to buttons
	var label = Label.new()
	label.name = "StatusLabel"
	label.position = Vector2(270, 655)
	label.size = Vector2(200, 40)
	label.text = "White's turn"
	label.add_theme_color_override("font_color", Color.BLACK)
	add_child(label)

	# Create timer for demo moves
	demo_timer = Timer.new()
	demo_timer.wait_time = 1.0
	demo_timer.timeout.connect(_execute_next_demo_move)
	add_child(demo_timer)

	# Create game over panel (initially hidden)
	game_over_panel = Panel.new()
	game_over_panel.position = Vector2(100, 280)  # Centered on the board
	game_over_panel.size = Vector2(440, 180)
	game_over_panel.visible = false
	game_over_panel.z_index = 10  # Make sure it appears on top

	# Style the panel
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.2, 0.2, 0.95)
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_color = Color(1, 1, 1)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	game_over_panel.add_theme_stylebox_override("panel", style)

	# Add checkmate text
	var checkmate_label = Label.new()
	checkmate_label.name = "CheckmateLabel"
	checkmate_label.position = Vector2(0, 20)
	checkmate_label.size = Vector2(400, 60)
	checkmate_label.text = "CHECKMATE!"
	checkmate_label.add_theme_font_size_override("font_size", 48)
	checkmate_label.add_theme_color_override("font_color", Color.WHITE)
	checkmate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_panel.add_child(checkmate_label)

	# Add winner text
	var winner_label = Label.new()
	winner_label.name = "WinnerLabel"
	winner_label.position = Vector2(0, 80)
	winner_label.size = Vector2(400, 40)
	winner_label.text = "White wins!"
	winner_label.add_theme_font_size_override("font_size", 24)
	winner_label.add_theme_color_override("font_color", Color.WHITE)
	winner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_panel.add_child(winner_label)

	add_child(game_over_panel)

func setup_pieces():
	# Setup pawns
	for col in range(BOARD_SIZE):
		create_piece("pawn", "black", 1, col)
		create_piece("pawn", "white", 6, col)

	# Setup other pieces
	var piece_order = ["rook", "knight", "bishop", "queen", "king", "bishop", "knight", "rook"]
	for col in range(BOARD_SIZE):
		create_piece(piece_order[col], "black", 0, col)
		create_piece(piece_order[col], "white", 7, col)

func create_piece(type: String, color: String, row: int, col: int):
	var piece = preload("res://scripts/piece.gd").new()
	piece.setup(type, color, row, col)
	piece.position = Vector2(col * SQUARE_SIZE + SQUARE_SIZE/2, row * SQUARE_SIZE + SQUARE_SIZE/2)
	add_child(piece)
	board_state[row][col] = piece

func _input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Don't allow manual moves during demo or when game is over
		if demo_mode or (game_over_panel and game_over_panel.visible):
			return

		var click_pos = get_local_mouse_position()  # Use local position for correct coordinates
		var col = int(click_pos.x / SQUARE_SIZE)
		var row = int(click_pos.y / SQUARE_SIZE)

		if row >= 0 and row < BOARD_SIZE and col >= 0 and col < BOARD_SIZE:
			var clicked_piece = board_state[row][col]

			# If no piece is selected yet
			if selected_piece == null:
				# Try to select a piece of the current player's color
				if clicked_piece != null and clicked_piece.color == current_turn:
					selected_piece = clicked_piece
					selected_pos = Vector2(row, col)
					valid_moves = calculate_valid_moves(clicked_piece)
					queue_redraw()
			else:
				# A piece is already selected
				# If clicking the same piece, deselect it
				if clicked_piece == selected_piece:
					selected_piece = null
					selected_pos = null
					valid_moves = []
					queue_redraw()
				# If clicking another piece of the same color, switch selection
				elif clicked_piece != null and clicked_piece.color == current_turn:
					selected_piece = clicked_piece
					selected_pos = Vector2(row, col)
					valid_moves = calculate_valid_moves(clicked_piece)
					queue_redraw()
				# Otherwise, try to move to this square
				else:
					var target_pos = Vector2(row, col)
					if target_pos in valid_moves:
						move_piece(selected_piece, row, col)
						selected_piece = null
						selected_pos = null
						valid_moves = []
						queue_redraw()

func move_piece(piece, new_row: int, new_col: int):
	var old_row = piece.board_row
	var old_col = piece.board_col

	# Handle castling
	if piece.piece_type == "king" and abs(new_col - old_col) == 2:
		# This is a castling move
		var rook_col = 7 if new_col > old_col else 0
		var rook_new_col = (old_col + new_col) / 2  # Position between king's old and new position
		var rook = board_state[old_row][rook_col]

		# Move the rook
		board_state[old_row][rook_col] = null
		board_state[old_row][rook_new_col] = rook
		rook.board_col = rook_new_col
		rook.position = Vector2(rook_new_col * SQUARE_SIZE + SQUARE_SIZE/2, old_row * SQUARE_SIZE + SQUARE_SIZE/2)
		rook.has_moved = true

	# Handle en passant capture
	if piece.piece_type == "pawn" and new_col != old_col and board_state[new_row][new_col] == null:
		# This is an en passant capture
		var captured_pawn = board_state[old_row][new_col]
		if captured_pawn != null:
			captured_pawn.queue_free()
			board_state[old_row][new_col] = null

	# Remove piece at target position if exists (normal capture)
	if board_state[new_row][new_col] != null:
		var captured = board_state[new_row][new_col]
		captured.queue_free()

	# Update board state
	board_state[old_row][old_col] = null
	board_state[new_row][new_col] = piece

	# Update piece position
	piece.board_row = new_row
	piece.board_col = new_col
	piece.position = Vector2(new_col * SQUARE_SIZE + SQUARE_SIZE/2, new_row * SQUARE_SIZE + SQUARE_SIZE/2)

	# Track pawn double move for en passant
	if piece.piece_type == "pawn" and abs(new_row - old_row) == 2:
		last_pawn_double_move = piece
	else:
		last_pawn_double_move = null

	piece.has_moved = true

	# Check for pawn promotion
	if piece.piece_type == "pawn":
		if (piece.color == "white" and new_row == 0) or (piece.color == "black" and new_row == 7):
			promote_pawn(piece)
			current_turn = "black" if current_turn == "white" else "white"
			return

	# Switch turns
	current_turn = "black" if current_turn == "white" else "white"

	# Update status label
	update_status_label()

	# Check for checkmate
	if is_checkmate(current_turn):
		var winner = "Black" if current_turn == "white" else "White"
		print(winner + " wins! Checkmate!")

		# Show game over panel
		if game_over_panel:
			game_over_panel.visible = true
			var winner_label = game_over_panel.get_node("WinnerLabel")
			if winner_label:
				winner_label.text = winner + " wins!"

		var label = get_node("StatusLabel")
		if label:
			label.text = winner + " wins by checkmate!"

		if demo_mode:
			stop_demo()
	elif is_in_check(current_turn):
		print(current_turn.capitalize() + " is in check!")
		var label = get_node("StatusLabel")
		if label:
			label.text = current_turn.capitalize() + " is in check!"

func calculate_valid_moves(piece) -> Array:
	var moves = []
	var row = piece.board_row
	var col = piece.board_col

	match piece.piece_type:
		"pawn":
			moves = get_pawn_moves(piece, row, col)
		"rook":
			moves = get_rook_moves(piece, row, col)
		"knight":
			moves = get_knight_moves(piece, row, col)
		"bishop":
			moves = get_bishop_moves(piece, row, col)
		"queen":
			moves = get_queen_moves(piece, row, col)
		"king":
			moves = get_king_moves(piece, row, col)

	# Filter out moves that would leave the king in check
	var valid_moves = []
	for move in moves:
		if is_move_legal(piece, int(move.x), int(move.y)):
			valid_moves.append(move)

	return valid_moves

func is_move_legal(piece, new_row: int, new_col: int) -> bool:
	# Simulate the move and check if it leaves the king in check
	var old_row = piece.board_row
	var old_col = piece.board_col
	var captured_piece = board_state[new_row][new_col]

	# Temporarily make the move
	board_state[old_row][old_col] = null
	board_state[new_row][new_col] = piece
	var temp_row = piece.board_row
	var temp_col = piece.board_col
	piece.board_row = new_row
	piece.board_col = new_col

	# Check if this leaves the king in check
	var in_check = is_in_check(piece.color)

	# Undo the move
	board_state[old_row][old_col] = piece
	board_state[new_row][new_col] = captured_piece
	piece.board_row = temp_row
	piece.board_col = temp_col

	return not in_check

func get_pawn_moves(piece, row: int, col: int) -> Array:
	var moves = []
	var direction = -1 if piece.color == "white" else 1

	# Move forward one square
	if is_valid_pos(row + direction, col) and board_state[row + direction][col] == null:
		moves.append(Vector2(row + direction, col))

		# Move forward two squares from starting position
		if not piece.has_moved:
			if board_state[row + 2 * direction][col] == null:
				moves.append(Vector2(row + 2 * direction, col))

	# Capture diagonally
	for dc in [-1, 1]:
		if is_valid_pos(row + direction, col + dc):
			var target = board_state[row + direction][col + dc]
			if target != null and target.color != piece.color:
				moves.append(Vector2(row + direction, col + dc))

	# En passant
	if last_pawn_double_move != null:
		var target_row = last_pawn_double_move.board_row
		var target_col = last_pawn_double_move.board_col
		# Check if the last double-moved pawn is adjacent to this pawn
		if target_row == row and abs(target_col - col) == 1:
			# En passant is possible
			moves.append(Vector2(row + direction, target_col))

	return moves

func get_rook_moves(piece, row: int, col: int) -> Array:
	var moves = []
	var directions = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]

	for dir in directions:
		for i in range(1, BOARD_SIZE):
			var new_row = row + dir.x * i
			var new_col = col + dir.y * i

			if not is_valid_pos(new_row, new_col):
				break

			var target = board_state[new_row][new_col]
			if target == null:
				moves.append(Vector2(new_row, new_col))
			elif target.color != piece.color:
				moves.append(Vector2(new_row, new_col))
				break
			else:
				break

	return moves

func get_knight_moves(piece, row: int, col: int) -> Array:
	var moves = []
	var knight_moves = [
		Vector2(-2, -1), Vector2(-2, 1), Vector2(-1, -2), Vector2(-1, 2),
		Vector2(1, -2), Vector2(1, 2), Vector2(2, -1), Vector2(2, 1)
	]

	for move in knight_moves:
		var new_row = row + move.x
		var new_col = col + move.y

		if is_valid_pos(new_row, new_col):
			var target = board_state[new_row][new_col]
			if target == null or target.color != piece.color:
				moves.append(Vector2(new_row, new_col))

	return moves

func get_bishop_moves(piece, row: int, col: int) -> Array:
	var moves = []
	var directions = [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]

	for dir in directions:
		for i in range(1, BOARD_SIZE):
			var new_row = row + dir.x * i
			var new_col = col + dir.y * i

			if not is_valid_pos(new_row, new_col):
				break

			var target = board_state[new_row][new_col]
			if target == null:
				moves.append(Vector2(new_row, new_col))
			elif target.color != piece.color:
				moves.append(Vector2(new_row, new_col))
				break
			else:
				break

	return moves

func get_queen_moves(piece, row: int, col: int) -> Array:
	var moves = []
	moves.append_array(get_rook_moves(piece, row, col))
	moves.append_array(get_bishop_moves(piece, row, col))
	return moves

func get_king_moves(piece, row: int, col: int) -> Array:
	var moves = []
	var directions = [
		Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1),
		Vector2(0, -1), Vector2(0, 1),
		Vector2(1, -1), Vector2(1, 0), Vector2(1, 1)
	]

	for dir in directions:
		var new_row = row + dir.x
		var new_col = col + dir.y

		if is_valid_pos(new_row, new_col):
			var target = board_state[new_row][new_col]
			if target == null or target.color != piece.color:
				moves.append(Vector2(new_row, new_col))

	# Castling
	if not piece.has_moved:
		# King-side castling
		var kingside_rook = board_state[row][7]
		if kingside_rook != null and kingside_rook.piece_type == "rook" and not kingside_rook.has_moved:
			if board_state[row][5] == null and board_state[row][6] == null:
				moves.append(Vector2(row, 6))

		# Queen-side castling
		var queenside_rook = board_state[row][0]
		if queenside_rook != null and queenside_rook.piece_type == "rook" and not queenside_rook.has_moved:
			if board_state[row][1] == null and board_state[row][2] == null and board_state[row][3] == null:
				moves.append(Vector2(row, 2))

	return moves

func is_valid_pos(row: int, col: int) -> bool:
	return row >= 0 and row < BOARD_SIZE and col >= 0 and col < BOARD_SIZE

func promote_pawn(pawn):
	# Auto-promote to queen (in a full implementation, this would show a dialog)
	pawn.piece_type = "queen"
	pawn.update_display()

func find_king(color: String):
	# Find the king of the given color
	for row in range(BOARD_SIZE):
		for col in range(BOARD_SIZE):
			var piece = board_state[row][col]
			if piece != null and piece.piece_type == "king" and piece.color == color:
				return piece
	return null

func is_square_attacked(row: int, col: int, by_color: String) -> bool:
	# Check if a square is attacked by any piece of the given color
	for r in range(BOARD_SIZE):
		for c in range(BOARD_SIZE):
			var piece = board_state[r][c]
			if piece != null and piece.color == by_color:
				var moves = calculate_valid_moves_no_check(piece)
				if Vector2(row, col) in moves:
					return true
	return false

func calculate_valid_moves_no_check(piece) -> Array:
	# Calculate moves without checking if they leave the king in check
	# (Used to avoid infinite recursion when checking for attacks)
	var moves = []
	var row = piece.board_row
	var col = piece.board_col

	match piece.piece_type:
		"pawn":
			moves = get_pawn_moves(piece, row, col)
		"rook":
			moves = get_rook_moves(piece, row, col)
		"knight":
			moves = get_knight_moves(piece, row, col)
		"bishop":
			moves = get_bishop_moves(piece, row, col)
		"queen":
			moves = get_queen_moves(piece, row, col)
		"king":
			# For king, only return basic moves (not castling) when checking attacks
			var basic_moves = []
			var directions = [
				Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1),
				Vector2(0, -1), Vector2(0, 1),
				Vector2(1, -1), Vector2(1, 0), Vector2(1, 1)
			]
			for dir in directions:
				var new_row = row + dir.x
				var new_col = col + dir.y
				if is_valid_pos(new_row, new_col):
					var target = board_state[new_row][new_col]
					if target == null or target.color != piece.color:
						basic_moves.append(Vector2(new_row, new_col))
			moves = basic_moves

	return moves

func update_status_label():
	var label = get_node("StatusLabel")
	if label and not demo_mode:
		label.text = current_turn.capitalize() + "'s turn"

func _on_demo_button_pressed():
	if demo_mode:
		stop_demo()
	else:
		start_demo()

func _on_reset_button_pressed():
	reset_game()
	if game_over_panel:
		game_over_panel.visible = false
	update_status_label()

func start_demo():
	# Reset the board
	reset_game()

	demo_mode = true
	demo_move_index = 0

	# Simple Scholar's Mate - 4 moves to checkmate
	# This is a classic beginner's checkmate
	demo_moves = [
		# Move 1
		{"from": Vector2(6, 4), "to": Vector2(4, 4)},  # White: e2-e4
		{"from": Vector2(1, 4), "to": Vector2(3, 4)},  # Black: e7-e5

		# Move 2
		{"from": Vector2(7, 5), "to": Vector2(4, 2)},  # White: Bf1-c4
		{"from": Vector2(0, 1), "to": Vector2(2, 2)},  # Black: Nb8-c6

		# Move 3 - Queen comes out
		{"from": Vector2(7, 3), "to": Vector2(3, 7)},  # White: Qd1-h5
		{"from": Vector2(0, 6), "to": Vector2(2, 5)},  # Black: Ng8-f6 (trying to defend)

		# Move 4 - Checkmate!
		{"from": Vector2(3, 7), "to": Vector2(1, 5)},  # White: Qh5xf7# - CHECKMATE!
	]

	var label = get_node("StatusLabel")
	if label:
		label.text = "Demo: Starting..."

	if demo_button:
		demo_button.text = "Stop Demo"

	# Start the timer to execute moves
	demo_timer.start()

func stop_demo():
	demo_mode = false
	demo_timer.stop()

	if demo_button:
		demo_button.text = "Run Demo Game"

	update_status_label()

func _execute_next_demo_move():
	if not demo_mode or demo_move_index >= demo_moves.size():
		stop_demo()
		return

	var move = demo_moves[demo_move_index]
	var from_pos = move["from"]
	var to_pos = move["to"]

	var piece = board_state[int(from_pos.x)][int(from_pos.y)]
	if piece and piece.color == current_turn:
		print("Demo: Moving ", piece.piece_type, " from ", from_pos, " to ", to_pos)

		# Visually select the piece
		selected_piece = piece
		selected_pos = from_pos
		valid_moves = calculate_valid_moves(piece)
		queue_redraw()

		# Wait a moment then move
		await get_tree().create_timer(0.5).timeout

		# Move the piece
		if Vector2(to_pos.x, to_pos.y) in valid_moves:
			move_piece(piece, int(to_pos.x), int(to_pos.y))
			print("Demo: Move successful")
		else:
			print("Demo: Move failed - not in valid moves!")
			print("Valid moves were: ", valid_moves)

		selected_piece = null
		selected_pos = null
		valid_moves = []
		queue_redraw()
	else:
		print("Demo: No piece found at ", from_pos, " or wrong color")

	demo_move_index += 1

	var label = get_node("StatusLabel")
	if label:
		label.text = "Demo: Move " + str(demo_move_index) + "/" + str(demo_moves.size())

func reset_game():
	# Clear the board
	for row in range(BOARD_SIZE):
		for col in range(BOARD_SIZE):
			if board_state[row][col] != null:
				board_state[row][col].queue_free()
				board_state[row][col] = null

	# Reset game state
	current_turn = "white"
	selected_piece = null
	selected_pos = null
	valid_moves = []
	last_pawn_double_move = null

	# Hide game over panel
	if game_over_panel:
		game_over_panel.visible = false

	# Setup pieces again
	setup_pieces()
	queue_redraw()

func is_in_check(color: String) -> bool:
	var king = find_king(color)
	if king == null:
		return false
	var enemy_color = "black" if color == "white" else "white"
	return is_square_attacked(king.board_row, king.board_col, enemy_color)

func is_checkmate(color: String) -> bool:
	# Check if the given color is in checkmate
	if not is_in_check(color):
		return false

	# Try all possible moves for all pieces of this color
	for row in range(BOARD_SIZE):
		for col in range(BOARD_SIZE):
			var piece = board_state[row][col]
			if piece != null and piece.color == color:
				var moves = calculate_valid_moves(piece)
				if moves.size() > 0:
					return false  # Found at least one valid move

	return true  # No valid moves found, it's checkmate

func _draw():
	# Draw the chess board squares FIRST
	for row in range(BOARD_SIZE):
		for col in range(BOARD_SIZE):
			var pos = Vector2(col * SQUARE_SIZE, row * SQUARE_SIZE)
			var color = LIGHT_SQUARE if (row + col) % 2 == 0 else DARK_SQUARE
			draw_rect(Rect2(pos, Vector2(SQUARE_SIZE, SQUARE_SIZE)), color)

	# Highlight selected piece
	if selected_piece != null:
		var pos = Vector2(selected_piece.board_col * SQUARE_SIZE, selected_piece.board_row * SQUARE_SIZE)
		draw_rect(Rect2(pos, Vector2(SQUARE_SIZE, SQUARE_SIZE)), Color(0.3, 0.8, 1.0, 0.6))  # Light blue

	# Draw highlights for valid moves
	for move in valid_moves:
		var pos = Vector2(move.y * SQUARE_SIZE, move.x * SQUARE_SIZE)
		draw_rect(Rect2(pos, Vector2(SQUARE_SIZE, SQUARE_SIZE)), HIGHLIGHT_COLOR)

	# Highlight king if in check
	if is_in_check(current_turn):
		var king = find_king(current_turn)
		if king:
			var pos = Vector2(king.board_col * SQUARE_SIZE, king.board_row * SQUARE_SIZE)
			draw_rect(Rect2(pos, Vector2(SQUARE_SIZE, SQUARE_SIZE)), Color(1.0, 0.0, 0.0, 0.5))
