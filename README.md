# SCRUPLE: The Ninth Ward

> **scruple** *(n.)* 1. An apothecary's weight: twenty grains. 2. A small sharp stone in the shoe of the soul.

A first-person horror shooter with rogue-lite runs and a hub that you rebuild. Alpine sanatorium, 1926. Eleven patients are missing,
and there are nine wards below the ground floor that nobody built.

**This is Stage 1:** arrival, tutorial, the infirmary (hub) and the whole First Ward. See [the plan](docs/GAME_PLAN.md) for the rest.

![Hydrotherapy](docs/img/hydrotherapy.jpg)
![Records](docs/img/records.jpg)

## Play it

The Windows build comes as two zips. Extract **both** into the same place, so that the `Scruple` folder holds `Scruple.exe`,
`Scruple.pck` and `Rooms.pck`, then run `Scruple.exe`. Nothing needs installing.
The program is unsigned, so Windows may show "Windows protected your PC": choose **More info**, then **Run anyway**.

Saves and settings are in `%APPDATA%\Scruple`. Delete `save.json` there to start again.

### Controls (all can be changed in Settings)

| Key | Action | Key | Action |
|---|---|---|---|
| W A S D | Move | Q | Laudanum phial (heal) |
| Mouse | Look, fire, aim / alternate fire | F | Lamp |
| Space | Jump | G | Grenade |
| Shift | Dash | V | Bone saw |
| Ctrl | Slide | J | Journal |
| R | Reload | 1 2 3 | Weapons |
| E | Use, and Last Rites on a kneeling enemy | F3 | Frame timing |

### What the game will not tell you twice

- **Delirium** rises as you descend. At first the sounds lie, then the room, then the display, then the enemies.
- **The lamp does not lie.** False things throw no shadow, and lamplight undoes them.
- Limbs come off. A monster without arms fights differently.
- **Grains** are spent inside a run. **Scruples** and materials come home and rebuild the infirmary.

### If it runs badly

Press **F3** for frame timing. In Settings, lower **Upscaling** first, then **Quality**.

## Open the project

1. Clone:

   ```bash
   git clone -b claude/beautiful-gauss-70z6qz https://github.com/kagalive85/9circles-slaude-private.git
   ```

2. Get [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) (standard version, one executable).
3. Import `game/project.godot`. The first import compresses about 1,700 files and takes several minutes. Press F5 to play.

To build the executable, install the export templates (*Editor > Manage Export Templates*), then in *Project > Export* export both presets into the
same folder: *Windows Desktop* (`Scruple.exe`, `Scruple.pck`) and *Rooms* (`Rooms.pck`, as a pack).

## Layout

| Path | Contents |
|---|---|
| `game/scripts` | All game code. `main.gd` is the entry point |
| `game/data/voice.txt` | Every spoken line |
| `game/shaders` | Surface, flesh and screen shaders |
| `tools` | Scripts that generated the creatures, weapons, voices and sounds |
| `docs` | Plan and [credits](docs/CREDITS.md) |

Automated play, for testing: `godot --path game -- bot_run <output folder>` (also `bot_tut` and `bot_die`).
