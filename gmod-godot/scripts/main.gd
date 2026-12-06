extends Node3D

## Main entry script: instantiates gm_construct, player, HUD, SpawnMenu, and PauseMenu.

var world: Node3D
var player: GModPlayer
var hud: GModHUD
var spawn_menu: SpawnMenu
var pause_menu: PauseMenu
var context_menu: ContextMenu
var game_console: GameConsole


func _ready() -> void:
	match SandboxManager.current_map:
		"gm_flatgrass":
			world = GmFlatgrass.new()
			world.name = "GmFlatgrass"
		"gm_bigcity":
			world = GmBigCity.new()
			world.name = "GmBigCity"
		_:
			world = GmConstruct.new()
			world.name = "GmConstruct"
	add_child(world)

	player = GModPlayer.new()
	player.name = "Player"
	player.position = Vector3(0, 0.5, 6.0)
	add_child(player)

	hud = GModHUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.bind_player(player)

	spawn_menu = SpawnMenu.new()
	spawn_menu.name = "SpawnMenu"
	add_child(spawn_menu)
	spawn_menu.bind_player(player)

	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	pause_menu.bind(player, spawn_menu)

	context_menu = ContextMenu.new()
	context_menu.name = "ContextMenu"
	add_child(context_menu)
	context_menu.bind_player(player)

	game_console = GameConsole.new()
	game_console.name = "GameConsole"
	add_child(game_console)
	game_console.bind_player(player)

	SandboxManager.notify("Welcome to %s! Press Q for Spawnmenu." % SandboxManager.current_map, "info")
