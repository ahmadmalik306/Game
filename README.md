# Frontier Beylik (working title)

A 3D action-strategy game about the rise of the Ottoman beylik, from Ertuğrul's
frontier camp (c. 1230s) to Osman's victory at Bapheus (1302). Built with
[Godot 4](https://godotengine.org) for release on Steam.

This is a first playable prototype. All 3D models are low-poly placeholders built from primitive shapes in code.
See [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) for the full concept, scope and
the plan for Steam.

## Run it

1. Download Godot 4.3 or newer (standard version, not .NET) from
   https://godotengine.org/download.
2. Open Godot, click **Import**, and pick this folder's `project.godot`.
3. Press **F5** (or the ▶ button) to play.

## Controls

| Action | Input |
|---|---|
| Ride | WASD or arrow keys |
| Aim | Mouse |
| Shoot bow | Left click (hold to keep shooting) |
| Sword sweep | Space or right click |
| Zoom camera | Mouse wheel |
| Fullscreen | F11 |

## How to play

Defend the camp in the middle of the map through six chapters. Enemies try to
reach the tents; if the camp's health bar (top left) runs out, you lose. If the hero is
wounded he returns to the tents after a few seconds. Between chapters, spend
silver to recruit Alps (warriors who guard the tents) and improve your bow,
horse and palisade. In chapter 4 Ertuğrul dies and you continue as Osman.

## Project layout

```
project.godot        Godot project settings
scenes/main.tscn     The only scene; everything else is built in code
scripts/main.gd      Game flow, spawning, UI, camera, terrain and camp
scripts/models.gd    Builds the placeholder 3D models (horse, riders, yurts, trees)
scripts/player.gd    The mounted hero
scripts/enemy.gd     Raiders, garrison soldiers, archers, the champion
scripts/ally.gd      Alp warriors who guard the camp
scripts/arrow.gd     Arrows for both sides
scripts/waves.gd     Chapter data and story text
scripts/config.gd    Shared constants and enemy stats
```

## History and IP

The game is based on historical people and events, which anyone may use. It is
not based on or affiliated with the TV series *Diriliş: Ertuğrul* or
*Kuruluş: Osman*, and uses none of their characters, music, dialogue or
designs. Only add assets that are original or licensed for commercial use.
