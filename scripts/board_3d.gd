extends Node3D

const BOARD_SIZE = 8
const TILE_SIZE = 1.0
const PIECE_SCALE = 0.8

# Colors for tiles - adjusted for better contrast
const LIGHT_TILE = Color(0.72, 0.62, 0.48)  # Light tan/beige - much less white
const DARK_TILE = Color(0.45, 0.32, 0.22)   # Deep brown
const HIGHLIGHT_COLOR = Color(0.3, 0.5, 0.9, 0.8)  # Blue for valid moves
const SELECTED_COLOR = Color(0.3, 0.8, 1.0, 0.8)  # Light blue for selected piece

var board_state = []  # 8x8 array to track pieces
var tiles = []  # 8x8 array of tile meshes
var selected_piece = null
var selected_pos = null
var valid_moves = []
var current_turn = "white"
var last_pawn_double_move = null

# Camera and controls
var camera: Camera3D
var camera_base: Node3D
var rotation_speed = 2.0
var is_rotating = false

# Materials
var light_material: StandardMaterial3D
var dark_material: StandardMaterial3D
var highlight_material: StandardMaterial3D
var selected_material: StandardMaterial3D

# UI elements
var demo_button = null
var reset_button = null
var game_over_panel = null
var demo_mode = false
var demo_timer = null
var demo_moves = []
var demo_move_index = 0
var game_over = false

func _ready():
	print("3D Chess Board initializing...")
	setup_materials()
	setup_camera()
	setup_lighting()
	initialize_board()
	create_board_tiles()
	setup_pieces()
	setup_ui()

	# Input is enabled by default in Godot 4

	print("3D Chess Board ready!")
	print("Input processing enabled")

func setup_materials():
	# Light tile material - adjusted for less reflection
	light_material = StandardMaterial3D.new()
	light_material.albedo_color = LIGHT_TILE
	light_material.roughness = 0.95  # More matte finish to reduce glare
	light_material.metallic = 0.0  # No metallic reflection

	# Dark tile material - adjusted for less reflection
	dark_material = StandardMaterial3D.new()
	dark_material.albedo_color = DARK_TILE
	dark_material.roughness = 0.95  # More matte finish
	dark_material.metallic = 0.0  # No metallic reflection

	# Highlight material for valid moves
	highlight_material = StandardMaterial3D.new()
	highlight_material.albedo_color = HIGHLIGHT_COLOR
	highlight_material.emission_enabled = true
	highlight_material.emission = HIGHLIGHT_COLOR
	highlight_material.emission_intensity = 0.4  # Slightly reduced for blue
	highlight_material.roughness = 0.9  # Matte finish

	# Selected piece tile material
	selected_material = StandardMaterial3D.new()
	selected_material.albedo_color = SELECTED_COLOR
	selected_material.emission_enabled = true
	selected_material.emission = SELECTED_COLOR
	selected_material.emission_intensity = 0.3  # Softer glow
	selected_material.roughness = 0.9  # Matte finish

func setup_camera():
	# Create camera base for rotation
	camera_base = Node3D.new()
	camera_base.position = Vector3(BOARD_SIZE * TILE_SIZE / 2, 0, BOARD_SIZE * TILE_SIZE / 2)
	add_child(camera_base)

	# Create camera
	camera = Camera3D.new()
	camera.position = Vector3(0, 10, 10)
	camera.rotation_degrees = Vector3(-35, 0, 0)  # Look down at the board
	camera.fov = 60
	camera_base.add_child(camera)

	print("Camera setup complete at position: ", camera.global_position)

func setup_lighting():
	# Add directional light - reduced intensity and better angle
	var light = DirectionalLight3D.new()
	light.position = Vector3(0, 10, 5)
	light.rotation_degrees = Vector3(-60, -30, 0)  # Steeper angle to reduce direct glare
	light.light_energy = 0.6  # Reduced from 1.0 to soften shadows
	light.shadow_enabled = true
	light.shadow_blur = 1.0  # Softer shadows
	add_child(light)

	# Add a secondary fill light from opposite side (no shadows)
	var fill_light = DirectionalLight3D.new()
	fill_light.position = Vector3(0, 8, -5)
	fill_light.rotation_degrees = Vector3(-30, 150, 0)
	fill_light.light_energy = 0.3  # Gentle fill light
	fill_light.shadow_enabled = false
	add_child(fill_light)

	# Adjust ambient light - use solid color instead of sky
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.15, 0.15, 0.2)  # Dark blue-grey background
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.85, 0.8)  # Warm ambient light
	env.ambient_light_energy = 0.15  # Reduced from 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	var world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	print("Lighting setup complete")

func initialize_board():
	board_state.clear()
	tiles.clear()
	for row in range(BOARD_SIZE):
		var board_row = []
		var tile_row = []
		for col in range(BOARD_SIZE):
			board_row.append(null)
			tile_row.append(null)
		board_state.append(board_row)
		tiles.append(tile_row)

func create_board_tiles():
	print("Creating board tiles...")

	# Create a base/floor first
	var base = MeshInstance3D.new()
	var base_mesh = BoxMesh.new()
	base_mesh.size = Vector3(BOARD_SIZE * TILE_SIZE + 1, 0.05, BOARD_SIZE * TILE_SIZE + 1)
	base.mesh = base_mesh
	base.position = Vector3(BOARD_SIZE * TILE_SIZE / 2, -0.05, BOARD_SIZE * TILE_SIZE / 2)
	var base_material = StandardMaterial3D.new()
	base_material.albedo_color = Color(0.25, 0.2, 0.15)  # Dark wood-like color for board frame
	base.material_override = base_material
	add_child(base)

	for row in range(BOARD_SIZE):
		for col in range(BOARD_SIZE):
			var tile = MeshInstance3D.new()
			var box = BoxMesh.new()
			box.size = Vector3(TILE_SIZE * 0.95, 0.2, TILE_SIZE * 0.95)  # Slightly smaller for gaps
			tile.mesh = box

			# Set material based on position
			if (row + col) % 2 == 0:
				tile.material_override = light_material
			else:
				tile.material_override = dark_material

			# Position the tile
			tile.position = Vector3(col * TILE_SIZE + TILE_SIZE/2, 0.1, row * TILE_SIZE + TILE_SIZE/2)

			# Add collision for mouse picking
			var static_body = StaticBody3D.new()
			var collision = CollisionShape3D.new()
			var shape = BoxShape3D.new()
			shape.size = Vector3(TILE_SIZE, 0.2, TILE_SIZE)
			collision.shape = shape
			static_body.add_child(collision)
			tile.add_child(static_body)

			# Store row and col in metadata for picking
			static_body.set_meta("row", row)
			static_body.set_meta("col", col)

			add_child(tile)
			tiles[row][col] = tile

	print("Created ", BOARD_SIZE * BOARD_SIZE, " tiles")

func setup_pieces():
	print("Setting up pieces...")
	# Setup pawns
	for col in range(BOARD_SIZE):
		create_piece("pawn", "black", 1, col)
		create_piece("pawn", "white", 6, col)

	# Setup other pieces
	var piece_order = ["rook", "knight", "bishop", "queen", "king", "bishop", "knight", "rook"]
	for col in range(BOARD_SIZE):
		create_piece(piece_order[col], "black", 0, col)
		create_piece(piece_order[col], "white", 7, col)

	print("Pieces setup complete")

func create_piece(type: String, color: String, row: int, col: int):
	var piece = Node3D.new()
	piece.name = color + "_" + type

	# Create complex 3D chess piece model
	create_complex_piece_model(piece, type, color)

	# Position the piece (raised above the board)
	piece.position = Vector3(col * TILE_SIZE + TILE_SIZE/2, 0.5, row * TILE_SIZE + TILE_SIZE/2)

	# Add metadata
	piece.set_meta("type", type)
	piece.set_meta("color", color)
	piece.set_meta("row", row)
	piece.set_meta("col", col)
	piece.set_meta("has_moved", false)

	add_child(piece)
	board_state[row][col] = piece

func create_complex_piece_model(piece_node: Node3D, type: String, color: String):
	# Create piece material with better contrast
	var material = StandardMaterial3D.new()
	if color == "white":
		material.albedo_color = Color(0.98, 0.98, 0.95)  # Bright white with slight warmth
		material.roughness = 0.2  # More polished look
		material.metallic = 0.3  # Slightly more reflective
		# Add rim light for better visibility
		material.rim_enabled = true
		material.rim = 1.0
		material.rim_tint = 0.5
	else:
		material.albedo_color = Color(0.15, 0.15, 0.18)  # Very dark grey-blue
		material.roughness = 0.4
		material.metallic = 0.15

	match type:
		"pawn":
			# Base - wide cylinder
			var base = MeshInstance3D.new()
			var base_mesh = CylinderMesh.new()
			base_mesh.bottom_radius = 0.25 * PIECE_SCALE
			base_mesh.top_radius = 0.2 * PIECE_SCALE
			base_mesh.height = 0.1 * PIECE_SCALE
			base.mesh = base_mesh
			base.position = Vector3(0, -0.2, 0)
			base.material_override = material
			piece_node.add_child(base)

			# Body - tapered cylinder
			var body = MeshInstance3D.new()
			var body_mesh = CylinderMesh.new()
			body_mesh.bottom_radius = 0.2 * PIECE_SCALE
			body_mesh.top_radius = 0.12 * PIECE_SCALE
			body_mesh.height = 0.25 * PIECE_SCALE
			body.mesh = body_mesh
			body.position = Vector3(0, -0.02, 0)
			body.material_override = material
			piece_node.add_child(body)

			# Head - sphere
			var head = MeshInstance3D.new()
			var head_mesh = SphereMesh.new()
			head_mesh.radius = 0.12 * PIECE_SCALE
			head_mesh.height = 0.24 * PIECE_SCALE
			head.mesh = head_mesh
			head.position = Vector3(0, 0.15, 0)
			head.material_override = material
			piece_node.add_child(head)

		"rook":
			# Base
			var base = MeshInstance3D.new()
			var base_mesh = CylinderMesh.new()
			base_mesh.bottom_radius = 0.28 * PIECE_SCALE
			base_mesh.top_radius = 0.22 * PIECE_SCALE
			base_mesh.height = 0.12 * PIECE_SCALE
			base.mesh = base_mesh
			base.position = Vector3(0, -0.2, 0)
			base.material_override = material
			piece_node.add_child(base)

			# Tower body
			var tower = MeshInstance3D.new()
			var tower_mesh = CylinderMesh.new()
			tower_mesh.bottom_radius = 0.22 * PIECE_SCALE
			tower_mesh.top_radius = 0.2 * PIECE_SCALE
			tower_mesh.height = 0.35 * PIECE_SCALE
			tower.mesh = tower_mesh
			tower.position = Vector3(0, 0, 0)
			tower.material_override = material
			piece_node.add_child(tower)

			# Battlements (top crenellations)
			for i in range(4):
				var battlement = MeshInstance3D.new()
				var batt_mesh = BoxMesh.new()
				batt_mesh.size = Vector3(0.08, 0.12, 0.08) * PIECE_SCALE
				battlement.mesh = batt_mesh
				var angle = i * PI / 2
				var radius = 0.15 * PIECE_SCALE
				battlement.position = Vector3(cos(angle) * radius, 0.23, sin(angle) * radius)
				battlement.material_override = material
				piece_node.add_child(battlement)

		"knight":
			# Base
			var base = MeshInstance3D.new()
			var base_mesh = CylinderMesh.new()
			base_mesh.bottom_radius = 0.25 * PIECE_SCALE
			base_mesh.top_radius = 0.2 * PIECE_SCALE
			base_mesh.height = 0.1 * PIECE_SCALE
			base.mesh = base_mesh
			base.position = Vector3(0, -0.2, 0)
			base.material_override = material
			piece_node.add_child(base)

			# Horse neck (angled cylinder)
			var neck = MeshInstance3D.new()
			var neck_mesh = CylinderMesh.new()
			neck_mesh.bottom_radius = 0.18 * PIECE_SCALE
			neck_mesh.top_radius = 0.1 * PIECE_SCALE
			neck_mesh.height = 0.4 * PIECE_SCALE
			neck.mesh = neck_mesh
			neck.position = Vector3(0.05, 0.05, 0)
			neck.rotation_degrees = Vector3(0, 0, -15)  # Lean forward
			neck.material_override = material
			piece_node.add_child(neck)

			# Horse head (elongated box)
			var head = MeshInstance3D.new()
			var head_mesh = BoxMesh.new()
			head_mesh.size = Vector3(0.12, 0.15, 0.25) * PIECE_SCALE
			head.mesh = head_mesh
			head.position = Vector3(0.08, 0.25, 0)
			head.rotation_degrees = Vector3(0, 0, -20)
			head.material_override = material
			piece_node.add_child(head)

			# Ears (small pyramids)
			for z_offset in [-0.08, 0.08]:
				var ear = MeshInstance3D.new()
				var ear_mesh = PrismMesh.new()
				ear_mesh.size = Vector3(0.05, 0.08, 0.03) * PIECE_SCALE
				ear.mesh = ear_mesh
				ear.position = Vector3(0.08, 0.32, z_offset * PIECE_SCALE)
				ear.material_override = material
				piece_node.add_child(ear)

		"bishop":
			# Base
			var base = MeshInstance3D.new()
			var base_mesh = CylinderMesh.new()
			base_mesh.bottom_radius = 0.26 * PIECE_SCALE
			base_mesh.top_radius = 0.2 * PIECE_SCALE
			base_mesh.height = 0.1 * PIECE_SCALE
			base.mesh = base_mesh
			base.position = Vector3(0, -0.2, 0)
			base.material_override = material
			piece_node.add_child(base)

			# Body - tapered cylinder
			var body = MeshInstance3D.new()
			var body_mesh = CylinderMesh.new()
			body_mesh.bottom_radius = 0.2 * PIECE_SCALE
			body_mesh.top_radius = 0.08 * PIECE_SCALE
			body_mesh.height = 0.4 * PIECE_SCALE
			body.mesh = body_mesh
			body.position = Vector3(0, 0, 0)
			body.material_override = material
			piece_node.add_child(body)

			# Mitre (pointed top)
			var mitre = MeshInstance3D.new()
			var mitre_mesh = CylinderMesh.new()
			mitre_mesh.bottom_radius = 0.08 * PIECE_SCALE
			mitre_mesh.top_radius = 0.0
			mitre_mesh.height = 0.15 * PIECE_SCALE
			mitre.mesh = mitre_mesh
			mitre.position = Vector3(0, 0.27, 0)
			mitre.material_override = material
			piece_node.add_child(mitre)

			# Bishop's notch (small sphere cut indicator)
			var notch = MeshInstance3D.new()
			var notch_mesh = SphereMesh.new()
			notch_mesh.radius = 0.02 * PIECE_SCALE
			notch_mesh.height = 0.04 * PIECE_SCALE
			notch.mesh = notch_mesh
			notch.position = Vector3(0, 0.25, 0)
			notch.material_override = material
			piece_node.add_child(notch)

		"queen":
			# Base
			var base = MeshInstance3D.new()
			var base_mesh = CylinderMesh.new()
			base_mesh.bottom_radius = 0.28 * PIECE_SCALE
			base_mesh.top_radius = 0.22 * PIECE_SCALE
			base_mesh.height = 0.1 * PIECE_SCALE
			base.mesh = base_mesh
			base.position = Vector3(0, -0.25, 0)
			base.material_override = material
			piece_node.add_child(base)

			# Body
			var body = MeshInstance3D.new()
			var body_mesh = CylinderMesh.new()
			body_mesh.bottom_radius = 0.22 * PIECE_SCALE
			body_mesh.top_radius = 0.15 * PIECE_SCALE
			body_mesh.height = 0.35 * PIECE_SCALE
			body.mesh = body_mesh
			body.position = Vector3(0, -0.02, 0)
			body.material_override = material
			piece_node.add_child(body)

			# Collar
			var collar = MeshInstance3D.new()
			var collar_mesh = CylinderMesh.new()
			collar_mesh.bottom_radius = 0.18 * PIECE_SCALE
			collar_mesh.top_radius = 0.18 * PIECE_SCALE
			collar_mesh.height = 0.05 * PIECE_SCALE
			collar.mesh = collar_mesh
			collar.position = Vector3(0, 0.17, 0)
			collar.material_override = material
			piece_node.add_child(collar)

			# Crown base
			var crown_base = MeshInstance3D.new()
			var crown_mesh = CylinderMesh.new()
			crown_mesh.bottom_radius = 0.15 * PIECE_SCALE
			crown_mesh.top_radius = 0.12 * PIECE_SCALE
			crown_mesh.height = 0.08 * PIECE_SCALE
			crown_base.mesh = crown_mesh
			crown_base.position = Vector3(0, 0.23, 0)
			crown_base.material_override = material
			piece_node.add_child(crown_base)

			# Crown points (8 small spheres in a circle)
			for i in range(8):
				var point = MeshInstance3D.new()
				var point_mesh = SphereMesh.new()
				point_mesh.radius = 0.03 * PIECE_SCALE
				point_mesh.height = 0.06 * PIECE_SCALE
				point.mesh = point_mesh
				var angle = i * PI / 4
				var radius = 0.1 * PIECE_SCALE
				point.position = Vector3(cos(angle) * radius, 0.3, sin(angle) * radius)
				point.material_override = material
				piece_node.add_child(point)

			# Crown top ball
			var crown_ball = MeshInstance3D.new()
			var ball_mesh = SphereMesh.new()
			ball_mesh.radius = 0.04 * PIECE_SCALE
			ball_mesh.height = 0.08 * PIECE_SCALE
			crown_ball.mesh = ball_mesh
			crown_ball.position = Vector3(0, 0.35, 0)
			crown_ball.material_override = material
			piece_node.add_child(crown_ball)

		"king":
			# Base
			var base = MeshInstance3D.new()
			var base_mesh = CylinderMesh.new()
			base_mesh.bottom_radius = 0.28 * PIECE_SCALE
			base_mesh.top_radius = 0.22 * PIECE_SCALE
			base_mesh.height = 0.1 * PIECE_SCALE
			base.mesh = base_mesh
			base.position = Vector3(0, -0.25, 0)
			base.material_override = material
			piece_node.add_child(base)

			# Body
			var body = MeshInstance3D.new()
			var body_mesh = CylinderMesh.new()
			body_mesh.bottom_radius = 0.22 * PIECE_SCALE
			body_mesh.top_radius = 0.15 * PIECE_SCALE
			body_mesh.height = 0.35 * PIECE_SCALE
			body.mesh = body_mesh
			body.position = Vector3(0, -0.02, 0)
			body.material_override = material
			piece_node.add_child(body)

			# Collar
			var collar = MeshInstance3D.new()
			var collar_mesh = CylinderMesh.new()
			collar_mesh.bottom_radius = 0.18 * PIECE_SCALE
			collar_mesh.top_radius = 0.18 * PIECE_SCALE
			collar_mesh.height = 0.06 * PIECE_SCALE
			collar.mesh = collar_mesh
			collar.position = Vector3(0, 0.17, 0)
			collar.material_override = material
			piece_node.add_child(collar)

			# Crown
			var crown = MeshInstance3D.new()
			var crown_mesh = CylinderMesh.new()
			crown_mesh.bottom_radius = 0.16 * PIECE_SCALE
			crown_mesh.top_radius = 0.14 * PIECE_SCALE
			crown_mesh.height = 0.12 * PIECE_SCALE
			crown.mesh = crown_mesh
			crown.position = Vector3(0, 0.25, 0)
			crown.material_override = material
			piece_node.add_child(crown)

			# Cross vertical part
			var cross_v = MeshInstance3D.new()
			var cross_v_mesh = BoxMesh.new()
			cross_v_mesh.size = Vector3(0.02, 0.15, 0.04) * PIECE_SCALE
			cross_v.mesh = cross_v_mesh
			cross_v.position = Vector3(0, 0.38, 0)
			cross_v.material_override = material
			piece_node.add_child(cross_v)

			# Cross horizontal part
			var cross_h = MeshInstance3D.new()
			var cross_h_mesh = BoxMesh.new()
			cross_h_mesh.size = Vector3(0.08, 0.02, 0.04) * PIECE_SCALE
			cross_h.mesh = cross_h_mesh
			cross_h.position = Vector3(0, 0.4, 0)
			cross_h.material_override = material
			piece_node.add_child(cross_h)

func _input(event):
	handle_input(event)

func handle_input(event):
	# Handle camera rotation
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		is_rotating = event.pressed
		return

	if event is InputEventMouseMotion and is_rotating:
		camera_base.rotate_y(-event.relative.x * 0.01)
		return

	# Handle piece selection and movement
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if demo_mode or game_over:
			return

		# Raycast from camera to find what was clicked
		var mouse_pos = event.position
		var ray_origin = camera.project_ray_origin(mouse_pos)
		var ray_end = ray_origin + camera.project_ray_normal(mouse_pos) * 100.0

		var space_state = get_world_3d().direct_space_state
		var query = PhysicsRayQueryParameters3D.new()
		query.from = ray_origin
		query.to = ray_end
		query.collision_mask = 0xFFFFFFFF  # Check all layers

		var result = space_state.intersect_ray(query)

		if result:
			var collider = result.collider
			if collider.has_meta("row") and collider.has_meta("col"):
				var row = collider.get_meta("row")
				var col = collider.get_meta("col")
				handle_tile_click(row, col)

func handle_tile_click(row: int, col: int):
	var clicked_piece = board_state[row][col]

	if selected_piece == null:
		# Try to select a piece
		if clicked_piece != null and clicked_piece.get_meta("color") == current_turn:
			select_piece(clicked_piece, row, col)
	else:
		# A piece is already selected
		if clicked_piece == selected_piece:
			# Deselect
			deselect_piece()
		elif clicked_piece != null and clicked_piece.get_meta("color") == current_turn:
			# Select a different piece
			deselect_piece()
			select_piece(clicked_piece, row, col)
		else:
			# Try to move
			var target_pos = Vector2(row, col)
			if target_pos in valid_moves:
				move_piece(selected_piece, row, col)
				deselect_piece()

func select_piece(piece, row: int, col: int):
	selected_piece = piece
	selected_pos = Vector2(row, col)
	valid_moves = calculate_valid_moves(piece)
	update_tile_highlights()

func deselect_piece():
	selected_piece = null
	selected_pos = null
	valid_moves = []
	update_tile_highlights()

func update_tile_highlights():
	# Reset all tiles to original materials
	for row in range(BOARD_SIZE):
		for col in range(BOARD_SIZE):
			var tile = tiles[row][col]
			if (row + col) % 2 == 0:
				tile.material_override = light_material
			else:
				tile.material_override = dark_material

	# Highlight selected piece tile
	if selected_piece != null:
		var row = selected_piece.get_meta("row")
		var col = selected_piece.get_meta("col")
		tiles[row][col].material_override = selected_material

	# Highlight valid moves
	for move in valid_moves:
		tiles[int(move.x)][int(move.y)].material_override = highlight_material

func move_piece(piece, new_row: int, new_col: int):
	var old_row = piece.get_meta("row")
	var old_col = piece.get_meta("col")

	# Remove captured piece if exists
	if board_state[new_row][new_col] != null:
		board_state[new_row][new_col].queue_free()

	# Update board state
	board_state[old_row][old_col] = null
	board_state[new_row][new_col] = piece

	# Update piece position and metadata
	piece.position = Vector3(new_col * TILE_SIZE + TILE_SIZE/2, 0.5, new_row * TILE_SIZE + TILE_SIZE/2)
	piece.set_meta("row", new_row)
	piece.set_meta("col", new_col)
	piece.set_meta("has_moved", true)

	# Switch turns
	current_turn = "black" if current_turn == "white" else "white"
	update_status_label()

	# Check for checkmate
	if is_checkmate(current_turn):
		handle_checkmate()

func calculate_valid_moves(piece) -> Array:
	var moves = []
	var row = piece.get_meta("row")
	var col = piece.get_meta("col")
	var type = piece.get_meta("type")
	var color = piece.get_meta("color")

	match type:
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

	return moves

func get_pawn_moves(piece, row: int, col: int) -> Array:
	var moves = []
	var color = piece.get_meta("color")
	var direction = -1 if color == "white" else 1

	# Move forward one square
	if is_valid_pos(row + direction, col) and board_state[row + direction][col] == null:
		moves.append(Vector2(row + direction, col))

		# Move forward two squares from starting position
		if not piece.get_meta("has_moved"):
			if is_valid_pos(row + 2 * direction, col) and board_state[row + 2 * direction][col] == null:
				moves.append(Vector2(row + 2 * direction, col))

	# Capture diagonally
	for dc in [-1, 1]:
		if is_valid_pos(row + direction, col + dc):
			var target = board_state[row + direction][col + dc]
			if target != null and target.get_meta("color") != color:
				moves.append(Vector2(row + direction, col + dc))

	return moves

func get_rook_moves(piece, row: int, col: int) -> Array:
	var moves = []
	var color = piece.get_meta("color")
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
			elif target.get_meta("color") != color:
				moves.append(Vector2(new_row, new_col))
				break
			else:
				break

	return moves

func get_knight_moves(piece, row: int, col: int) -> Array:
	var moves = []
	var color = piece.get_meta("color")
	var knight_moves = [
		Vector2(-2, -1), Vector2(-2, 1), Vector2(-1, -2), Vector2(-1, 2),
		Vector2(1, -2), Vector2(1, 2), Vector2(2, -1), Vector2(2, 1)
	]

	for move in knight_moves:
		var new_row = row + move.x
		var new_col = col + move.y

		if is_valid_pos(new_row, new_col):
			var target = board_state[new_row][new_col]
			if target == null or target.get_meta("color") != color:
				moves.append(Vector2(new_row, new_col))

	return moves

func get_bishop_moves(piece, row: int, col: int) -> Array:
	var moves = []
	var color = piece.get_meta("color")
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
			elif target.get_meta("color") != color:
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
	var color = piece.get_meta("color")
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
			if target == null or target.get_meta("color") != color:
				moves.append(Vector2(new_row, new_col))

	return moves

func is_valid_pos(row: int, col: int) -> bool:
	return row >= 0 and row < BOARD_SIZE and col >= 0 and col < BOARD_SIZE

func setup_ui():
	# Create UI container as a CanvasLayer so it doesn't interfere with 3D input
	var canvas_layer = CanvasLayer.new()
	canvas_layer.name = "UILayer"
	add_child(canvas_layer)

	# Create demo button
	demo_button = Button.new()
	demo_button.text = "Run Demo Game"
	demo_button.position = Vector2(10, 10)
	demo_button.size = Vector2(140, 40)
	demo_button.pressed.connect(_on_demo_button_pressed)
	canvas_layer.add_child(demo_button)

	# Create reset button
	reset_button = Button.new()
	reset_button.text = "New Game"
	reset_button.position = Vector2(160, 10)
	reset_button.size = Vector2(100, 40)
	reset_button.pressed.connect(reset_game)
	canvas_layer.add_child(reset_button)

	# Create status label
	var label = Label.new()
	label.name = "StatusLabel"
	label.position = Vector2(270, 15)
	label.size = Vector2(200, 40)
	label.text = "White's turn"
	label.add_theme_color_override("font_color", Color.WHITE)
	canvas_layer.add_child(label)

	# Create game over panel (initially hidden)
	game_over_panel = Panel.new()
	game_over_panel.position = Vector2(200, 250)
	game_over_panel.size = Vector2(400, 150)
	game_over_panel.visible = false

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

	canvas_layer.add_child(game_over_panel)

func update_status_label():
	var label = get_node("UILayer/StatusLabel")
	if label:
		label.text = current_turn.capitalize() + "'s turn"

func _on_demo_button_pressed():
	if demo_mode:
		stop_demo()
	else:
		start_demo()

func start_demo():
	# Reset the board first
	reset_game()

	demo_mode = true
	demo_move_index = 0

	# Simple Scholar's Mate sequence
	demo_moves = [
		# Move 1
		{"from": Vector2(6, 4), "to": Vector2(4, 4)},  # White: e2-e4
		{"from": Vector2(1, 4), "to": Vector2(3, 4)},  # Black: e7-e5

		# Move 2
		{"from": Vector2(7, 5), "to": Vector2(4, 2)},  # White: Bf1-c4
		{"from": Vector2(0, 1), "to": Vector2(2, 2)},  # Black: Nb8-c6

		# Move 3
		{"from": Vector2(7, 3), "to": Vector2(3, 7)},  # White: Qd1-h5
		{"from": Vector2(0, 6), "to": Vector2(2, 5)},  # Black: Ng8-f6

		# Move 4 - Checkmate
		{"from": Vector2(3, 7), "to": Vector2(1, 5)},  # White: Qh5xf7# - CHECKMATE!
	]

	# Update UI
	demo_button.text = "Stop Demo"
	var label = get_node("UILayer/StatusLabel")
	if label:
		label.text = "Demo: Starting..."

	# Create timer if it doesn't exist
	if demo_timer == null:
		demo_timer = Timer.new()
		demo_timer.wait_time = 1.5
		demo_timer.timeout.connect(_execute_next_demo_move)
		add_child(demo_timer)

	# Start the demo
	demo_timer.start()
	print("Demo started - showing Scholar's Mate")

func stop_demo():
	demo_mode = false
	if demo_timer:
		demo_timer.stop()

	demo_button.text = "Run Demo Game"
	update_status_label()
	print("Demo stopped")

func _execute_next_demo_move():
	if not demo_mode or demo_move_index >= demo_moves.size():
		print("Demo complete!")
		stop_demo()
		return

	var move = demo_moves[demo_move_index]
	var from_pos = move["from"]
	var to_pos = move["to"]

	# Get the piece at the from position
	var piece = board_state[int(from_pos.x)][int(from_pos.y)]

	if piece and piece.get_meta("color") == current_turn:
		print("Demo: Moving ", piece.get_meta("type"), " from ", from_pos, " to ", to_pos)

		# Select the piece visually
		select_piece(piece, int(from_pos.x), int(from_pos.y))

		# Wait a bit then move (using a one-shot timer)
		var move_timer = Timer.new()
		move_timer.wait_time = 0.5
		move_timer.one_shot = true
		move_timer.timeout.connect(func():
			# Move the piece
			if Vector2(to_pos.x, to_pos.y) in valid_moves:
				move_piece(selected_piece, int(to_pos.x), int(to_pos.y))
				deselect_piece()
				print("Demo move successful")
			else:
				print("Demo move failed - not in valid moves")
				deselect_piece()
			move_timer.queue_free()
		)
		add_child(move_timer)
		move_timer.start()
	else:
		print("Demo: No piece found at ", from_pos, " or wrong turn")

	demo_move_index += 1

	# Update status
	var label = get_node("UILayer/StatusLabel")
	if label:
		label.text = "Demo: Move " + str(demo_move_index) + "/" + str(demo_moves.size())

func reset_game():
	# Clear pieces
	for row in range(BOARD_SIZE):
		for col in range(BOARD_SIZE):
			if board_state[row][col] != null:
				board_state[row][col].queue_free()
				board_state[row][col] = null

	# Reset state
	current_turn = "white"
	selected_piece = null
	selected_pos = null
	valid_moves = []
	game_over = false

	# Hide game over panel
	if game_over_panel:
		game_over_panel.visible = false

	# Setup pieces again
	setup_pieces()
	update_tile_highlights()
	update_status_label()

func is_checkmate(color: String) -> bool:
	# Check if the given color is in checkmate
	if not is_in_check(color):
		return false

	# Try all possible moves for all pieces of this color
	for row in range(BOARD_SIZE):
		for col in range(BOARD_SIZE):
			var piece = board_state[row][col]
			if piece != null and piece.get_meta("color") == color:
				var moves = calculate_valid_moves_with_check(piece)
				if moves.size() > 0:
					return false  # Found at least one valid move

	return true  # No valid moves found, it's checkmate

func is_in_check(color: String) -> bool:
	# Find the king of the given color
	var king_pos = find_king(color)
	if king_pos == null:
		return false

	var enemy_color = "black" if color == "white" else "white"
	return is_square_attacked(king_pos.x, king_pos.y, enemy_color)

func find_king(color: String):
	# Find and return the position of the king of the given color
	for row in range(BOARD_SIZE):
		for col in range(BOARD_SIZE):
			var piece = board_state[row][col]
			if piece != null and piece.get_meta("type") == "king" and piece.get_meta("color") == color:
				return Vector2(row, col)
	return null

func is_square_attacked(row: int, col: int, by_color: String) -> bool:
	# Check if a square is attacked by any piece of the given color
	for r in range(BOARD_SIZE):
		for c in range(BOARD_SIZE):
			var piece = board_state[r][c]
			if piece != null and piece.get_meta("color") == by_color:
				var moves = calculate_valid_moves(piece)
				if Vector2(row, col) in moves:
					return true
	return false

func calculate_valid_moves_with_check(piece) -> Array:
	# Calculate moves that don't leave the king in check
	var all_moves = calculate_valid_moves(piece)
	var valid_moves_filtered = []

	var old_row = piece.get_meta("row")
	var old_col = piece.get_meta("col")
	var color = piece.get_meta("color")

	for move in all_moves:
		# Simulate the move
		var target = board_state[int(move.x)][int(move.y)]
		board_state[old_row][old_col] = null
		board_state[int(move.x)][int(move.y)] = piece
		piece.set_meta("row", int(move.x))
		piece.set_meta("col", int(move.y))

		# Check if this leaves the king in check
		if not is_in_check(color):
			valid_moves_filtered.append(move)

		# Undo the move
		board_state[old_row][old_col] = piece
		board_state[int(move.x)][int(move.y)] = target
		piece.set_meta("row", old_row)
		piece.set_meta("col", old_col)

	return valid_moves_filtered

func handle_checkmate():
	game_over = true
	var winner = "Black" if current_turn == "white" else "White"
	print(winner + " wins! Checkmate!")

	# Show game over panel
	if game_over_panel:
		game_over_panel.visible = true
		var winner_label = game_over_panel.get_node("WinnerLabel")
		if winner_label:
			winner_label.text = winner + " wins!"

	# Update status label
	var label = get_node("UILayer/StatusLabel")
	if label:
		label.text = winner + " wins by checkmate!"

	# Stop demo if running
	if demo_mode:
		stop_demo()