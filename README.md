# Apogee

[![CI](https://github.com/birthdates/apogee/actions/workflows/ci.yml/badge.svg)](https://github.com/birthdates/apogee/actions/workflows/ci.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)

**Apogee** is a real-time orbital artillery and gravity-slingshot tactical game powered by a **Zig** physics engine compiled to both a native CLI solver and a **25 KB WebAssembly** browser core.

![Apogee Gameplay Preview](assets/preview-gameplay.png)

## Features

- **Zig 4th-Order Runge-Kutta (RK4) Orbital Engine** (`src/physics.zig`): Smooth, energy-stable curved trajectories around planets, stars, black holes, and slingshot relays with softening and sub-stepped collision detection.
- **Dual-Target Architecture**:
  - **WebAssembly Core** (`wasm32-freestanding`, ~25 KB): Powers the zero-dependency HTML5 Canvas & Web Audio UI.
  - **Native CLI Solver** (`zig build run`): Headless campaign verification and ballistic lock report.
- **6 Hand-Crafted Campaign Sectors + Procedural Generator**: Deterministic PCG32 sector generation (`PROC`) so you can play endless orbital puzzles.
- **Predictive Ballistic Auto-Aim Solver** (`src/ai.zig`): Searches angle/velocity space using the exact RK4 integrator to lock onto targets (`AUTO-AIM` / `H`).
- **Interactive Sandbox Mode**: Place custom planets, stars, black holes, relays, and targets directly on the canvas to experiment with multi-body slingshots.
- **Synthesized Web Audio**: Procedural launch, slingshot boost, impact, and victory chimes with one-click mute.

## Quick Start

Requirements: **Zig 0.17+** and **Python 3** (for the zero-dependency static server).

```bash
git clone https://github.com/birthdates/apogee.git
cd apogee
make run
```

Then open **http://127.0.0.1:8080** in your browser.

### Controls

- **Drag on canvas** (or use **Angle / Power** sliders): Aim and set launch velocity.
- **`Space` / `LAUNCH`**: Fire projectile.
- **`H` / `AUTO-AIM`**: Run the Zig RK4 solver to lock a firing solution.
- **`R` / `RESET`**: Reset the current sector.
- **`SANDBOX`**: Click anywhere on the canvas to place planets, stars, black holes, relays, or targets.
- **`PROC`**: Generate a deterministic procedural sector.

## Build & Test Commands

```bash
make test    # Run all Zig unit tests
make sim     # Run the native CLI campaign solver
make wasm    # Compile src/wasm.zig -> web/apogee.wasm
make build   # Build the native binary
make clean   # Remove build caches and compiled artifacts
```

## License

This project is licensed under the **GNU General Public License v3.0 (GPL-3.0)**. See [LICENSE](LICENSE) for details.
