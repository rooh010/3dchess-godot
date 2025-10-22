# Chess Game - Godot GDScript (2D & 3D Versions)

A fully-featured chess game built with Godot Engine and GDScript, available in both 2D and 3D versions.

## Screenshot

![3D Chess Game Screenshot](screenshot.png)
*3D version featuring detailed chess pieces, wood-themed board, and blue move highlighting*

## Features

### Both Versions
- ✅ Complete chess board with alternating light/dark squares
- ✅ All standard chess pieces with proper movement rules
- ✅ Visual move highlighting for valid moves
- ✅ Turn-based gameplay (White moves first)
- ✅ Piece capture mechanics
- ✅ New Game button to reset the board

### 2D Version (Classic)
- ✅ Unicode chess piece symbols
- ✅ Clean 2D top-down view
- ✅ Yellow highlighting for valid moves
- ✅ Special moves (castling, en passant, pawn promotion)
- ✅ Check and checkmate detection
- ✅ Legal move validation
- ✅ Demo mode with Scholar's Mate
- ✅ Game over overlay screen

### 3D Version (New!)
- ✅ Full 3D board with elevated tiles
- ✅ Detailed 3D chess piece models (realistic multi-part construction)
- ✅ Enhanced color contrast for better piece visibility
- ✅ Wood-themed board with tan and brown tiles
- ✅ Camera rotation with right-click drag
- ✅ Balanced two-point lighting system with reduced glare
- ✅ Matte board finish to minimize reflections
- ✅ Rim lighting on white pieces for better definition
- ✅ Blue highlighting for valid moves (better visibility)
- ✅ Click-to-select piece movement
- ✅ Demo mode with Scholar's Mate sequence
- ✅ Checkmate detection prevents moves after game ends

## Requirements

- Godot Engine 4.2 or later
- No additional dependencies required

## Installation

1. **Install Godot Engine**
   - Download from [godotengine.org](https://godotengine.org/download)
   - Godot 4.2+ is required (this project uses Godot 4 features)

2. **Open the Project**
   ```bash
   # Navigate to the project directory
   cd 3dchess-godot

   # Open with Godot (if godot is in your PATH)
   godot project.godot

   # Or open Godot and use "Import Project" to select this folder
   ```

## How to Play

### Switching Between 2D and 3D Versions

To switch between versions, edit `project.godot`:
- **For 3D version**: `run/main_scene="res://scenes/main_3d.tscn"` (current default)
- **For 2D version**: `run/main_scene="res://scenes/main.tscn"`

1. **Start the Game**
   - Open the project in Godot
   - Press F5 or click the "Run Project" button (play icon) in the top right

2. **Making Moves**
   - Click on any square containing a piece to select it (only pieces of the current player's color)
   - The selected piece's square will be highlighted in light blue
   - Valid move squares will be highlighted in yellow
   - Click on a highlighted square to move the piece there
   - Click the same piece again to deselect it
   - Click another piece of your color to switch selection

3. **Game Rules**
   - White moves first
   - Players alternate turns
   - When in check, the king is highlighted in red
   - You cannot make moves that leave your king in check
   - Game ends when checkmate is achieved (message printed to console)

## Project Structure

```
3dchess-godot/
├── project.godot          # Godot project configuration
├── icon.svg              # Project icon
├── README.md             # This file
├── scenes/
│   ├── main.tscn         # 2D game scene
│   └── main_3d.tscn      # 3D game scene
└── scripts/
    ├── board.gd          # 2D chess board logic and game rules
    ├── piece.gd          # 2D chess piece behavior
    └── board_3d.gd       # 3D chess board and game logic
```

## Game Architecture

### board.gd (2D Version)
Main game controller that handles:
- Board initialization and rendering
- Piece movement and capture
- Turn management
- Move validation
- Special move logic (castling, en passant, promotion)
- Check and checkmate detection

### piece.gd (2D Version)
Individual piece representation:
- Piece type and color
- Visual display using Unicode chess symbols
- Click detection for piece selection

### board_3d.gd (3D Version)
3D chess implementation featuring:
- Full 3D board with elevated tiles
- Detailed multi-part chess piece models
- Camera rotation controls
- Material-based highlighting system
- Raycasting for piece selection
- Complete chess rules and checkmate detection

## Controls

### 3D Version Controls
- **Left Mouse Click**: Select and move pieces
- **Right Mouse Button + Drag**: Rotate camera around the board
- **Run Demo Game Button**: Watch an automated Scholar's Mate sequence
- **New Game Button**: Reset the board

### 2D Version Controls
- **Left Mouse Click**: Select/move pieces (click on squares to select and move)
- **Run Demo Game Button**: Watch an automated 4-move Scholar's Mate checkmate sequence
- **New Game Button**: Reset the board and start a fresh game
- **Stop Demo Button**: Appears during demo to stop and return to manual play

## Known Limitations

- Pawn promotion automatically promotes to Queen (no choice dialog)
- No move history or undo functionality
- No timer or move clock
- No AI opponent (two-player only)
- Castling doesn't check if king passes through check

## Future Enhancements

Potential improvements:
- [ ] Pawn promotion dialog to choose piece type
- [ ] Move history log
- [ ] Captured pieces display
- [ ] Stalemate detection
- [ ] Draw by repetition/50-move rule
- [ ] AI opponent
- [ ] Save/load game state
- [ ] Sound effects
- [ ] Animated piece movement

## Development

To modify the game:

1. Open `project.godot` in Godot Engine
2. Edit scripts in the `scripts/` folder
3. Modify scenes in the `scenes/` folder
4. Test by pressing F5

## Chess Rules Implemented

- **Pawn**: Moves forward 1 square (2 on first move), captures diagonally
- **Rook**: Moves horizontally or vertically any distance
- **Knight**: Moves in L-shape (2+1 squares), can jump over pieces
- **Bishop**: Moves diagonally any distance
- **Queen**: Moves horizontally, vertically, or diagonally any distance
- **King**: Moves 1 square in any direction

## License

This is a personal test project. Feel free to use and modify as needed.

## Author

Andrew Fay (andrew.fay@hotmail.co.uk)

Created: October 2025
