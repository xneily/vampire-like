# Level Up UI System

## Overview
Single, consolidated level up UI system with smooth animations and tile-based graphics.

## Files
- `LevelUpUI.gd` - Main script handling all level up functionality
- `LevelUpUI.tscn` - Your custom tile-based UI scene

## Features
- **Smooth slide-up animation** from bottom of screen
- **Bounce effect** with scale animation
- **Automatic sizing** to fit any screen
- **Tile-based graphics** using your custom assets
- **Consolidated system** - no separate panel needed

## How to Use
1. Edit `LevelUpUI.tscn` in Godot to customize the appearance
2. Add UI elements with these names:
   - `UpgradeButtons` (VBoxContainer) - for upgrade buttons
   - `LevelLabel` (Label) - shows "LEVEL UP!" text
   - `DescriptionLabel` (Label) - shows level information
   - `StarIcon` and `StarIcon2` (TextureRect) - decorative stars
3. The script automatically finds and uses these elements

## Animation
- Slides up from bottom with bounce effect
- Scales from 80% to 100% size
- Slides down when hiding
- All animations are smooth and game-like

## Integration
The UI automatically connects to:
- Player experience system
- Upgrade database
- Game pause/resume
- Input handling

No additional setup required!

