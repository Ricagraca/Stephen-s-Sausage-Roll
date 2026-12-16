class_name Palette
extends RefCounted
## Colours shared by the 2D and 3D views, so both draw the same world.
## Constants only: no nodes, nothing to instance.

const TILE_COLORS: Dictionary = {
	Grid.Tile.WATER: Color(0.2, 0.4, 0.8),
	Grid.Tile.GRASS: Color(0.3, 0.7, 0.3),
	Grid.Tile.GRILL: Color(0.5, 0.12, 0.1),
	Grid.Tile.WALL: Color(0.45, 0.45, 0.5),
}

const RAW_COLOR: Color = Color(0.95, 0.6, 0.6)
const COOKED_COLOR: Color = Color(0.55, 0.3, 0.15)
const BURNED_COLOR: Color = Color(0.1, 0.07, 0.05)
## Indexed by cook level: 0 raw, 1 cooked, 2 burned.
const COOK_COLORS: Array[Color] = [RAW_COLOR, COOKED_COLOR, BURNED_COLOR]
## Body of the second Stephen (no fork), so the two players can be told apart.
const PARTNER_COLOR: Color = Color(0.3, 0.6, 0.95)
