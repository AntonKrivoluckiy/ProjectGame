class_name CellData
extends Resource

#возможность и скорость ходьбы, плодородность, возможность строительства
var base_walk: bool = false
var base_walk_speed: float = 0.0

var name: String = "no name"

var walk: bool = false
var walk_speed: float = 0.0

var fertility: float = 0.0
var have_plant: bool = false
var plant_type: String = "no plant"

var have_ore: bool = false
var ore_type: String = "no ore"      # "", "stone", "iron", "gold"
var ore_amount: int = 0        # богатство залежи

var swim: bool = false
var swim_speed: float = 0.0

var can_have_builds: bool = false
var have_builds: bool = false
var build_type: String = "no build"
var build_tile_type: String = "no build"

var tile_type: int = 1
