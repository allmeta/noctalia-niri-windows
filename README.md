# Niri Windows

![preview](preview.png)

A Noctalia bar widget that adds a **graphical workspace layout** minimap mode to the standard workspaces widget. Port of [`waybar-niri-windows`](https://github.com/calico32/waybar-niri-windows) to Noctalia.

When **Show workspace layout** is enabled, each workspace on the current screen is rendered as a tiny minimap of its windows — tiled columns scaled to their actual proportions, plus a floating overlay. Click a tile to focus, middle-click to close, right-click for a menu.

## Features

- Workspace-layout minimap mode (Niri only).
- Falls back to standard pills or the apps grouped mode when the layout toggle is off.
- Click / middle-click / right-click on individual window tiles.
- Configurable tile spacing, minimum tile size, floating window position and visibility.

## Requirements

- Niri ≥ v25.08 (for `tile_size` / `pos_in_scrolling_layout` in `niri msg --json windows`).
- Noctalia ≥ 4.6.6.

## Why a separate widget?

The built-in Workspace widget doesn't expose tile geometry. This plugin shells out to `niri msg --json windows` on every window-list change to get the layout data Quickshell.Niri doesn't surface.

## Status

Early. Apps mode is stubbed — use the built-in Workspace widget alongside this one if you want both apps view and layout view.
