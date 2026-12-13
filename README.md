# GMod Godot

A work-in-progress Garry's Mod-inspired sandbox built with Godot 4.

Build structures, manipulate props, attach constraints, use a collection of tools and weapons, and explore three playable maps in a Source-inspired environment.

## Features

- Physics props, ragdolls, and destructible world objects
- Physics Gun and Gravity Gun
- Tool Gun modes: Weld, Rope, Thruster, Balloon, Axis/Wheel, Color, Duplicator, Igniter, and Remover
- Prop, furniture, container, vehicle, and ragdoll spawn menus
- First-person and third-person views
- Noclip, god mode, gravity controls, flashlight, and console commands
- Undo and cleanup actions
- Multiple weapons, including SMG, shotgun, pulse rifle, crossbow, grenade, pistol, revolver, and more
- Three maps:
  - `gm_construct`
  - `gm_flatgrass`
  - `gm_bigcity`

## Requirements

- **Desktop:** Windows 10/11 (64-bit) or Linux 64-bit
- **Mobile:** Android 10 or newer with ARM64/64-bit support
- **Godot:** 4.7 or a compatible Godot 4.x release
- **CPU:** 64-bit dual-core processor, 2.0 GHz or faster
- **GPU:** OpenGL 3.3-compatible graphics is the baseline; Vulkan 1.1 or Direct3D 12 is recommended
- **Memory:** 4 GB RAM minimum; 8 GB RAM recommended
- **Storage:** 2 GB available for the source project and exports

The checked-in exports are desktop builds. macOS and mobile exports are not currently provided.

## Run from Source

1. Open Godot.
2. Import `gmod-godot/project.godot`.
3. Press **F6** or use the editor Play button to run the project.

You can also run the project from the command line:

```sh
godot --path gmod-godot
```

## Prebuilt Executable

A Linux export is included at `gmod-godot/GMod Godot.sh`. The export directory also contains the PCK and executable:

```sh
./gmod-godot/GMod\ Godot.sh
```

## Controls

| Action | Key |
| --- | --- |
| Move | `W` `A` `S` `D` |
| Jump | `Space` |
| Crouch | `Ctrl` |
| Sprint | `Shift` |
| Spawn menu | `Q` |
| Context menu | `C` |
| Use / interact | `E` |
| Undo | `Z` |
| Reload | `R` |
| Fire thruster | `T` |
| Noclip | `V` |
| Flashlight | `F` |
| Toggle hints | `H` |
| Toggle third person | `P` |
| Pause | `Esc` |
| Primary / secondary fire | Left / Right mouse |
| Console | `` ` `` |

Weapons can be selected with number keys `1` through `0`, or with `F1` through `F8` for the additional weapon slots.

## Game Console

Press `` ` `` to open the console. Available commands include:

| Command | Description |
| --- | --- |
| `help` | Show the command list |
| `clear` | Clear the console |
| `god 0\|1` | Disable or enable god mode |
| `noclip 0\|1` | Disable or enable noclip |
| `thirdperson 0\|1` | Disable or enable third-person view |
| `gravity <0-4>` | Set the gravity scale |
| `sv_gravity <0-4>` | Set server-style gravity scale |
| `fov <65-110>` | Set camera field of view |
| `sensitivity <0.5-6>` | Set mouse sensitivity |
| `heal [amount]` | Restore health |
| `hp <0-100>` | Set health |
| `armor <0-100>` | Set armor |
| `cleanup` | Remove spawned props and constraints |
| `unfreeze` | Unfreeze all props |
| `undo` | Undo the latest action |
| `map <gm_construct\|gm_flatgrass\|gm_bigcity>` | Switch maps |
| `quit` | Exit the game |

## Project Structure

- `gmod-godot/project.godot` - Godot project configuration
- `gmod-godot/scenes/` - Main menu and game scenes
- `gmod-godot/scripts/autoload/` - Sandbox, texture, and sound managers
- `gmod-godot/scripts/player/` - Player and weapon viewmodel code
- `gmod-godot/scripts/props/` - Physics props and attachment behavior
- `gmod-godot/scripts/ui/` - Spawn menu, HUD, pause menu, context menu, and console
- `gmod-godot/scripts/world/` - Procedural maps and map objects
- `gmod-godot/scripts/weapons/` - Weapon effects and behavior
- `gmod-godot/shaders/` - Procedural and post-processing shaders

## License

This project is licensed under the [GNU General Public License v2.0](LICENSE).


## Note

I can't really maintain this well without overhauling everything
