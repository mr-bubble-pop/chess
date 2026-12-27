# Contributing

Contributions are welcome!

## Getting Started

1. Fork the repository and create a feature branch.
2. Open `game/project.godot` in **Godot 4.7.2-stable** (or use the included `.devcontainer/`).
3. Before opening a pull request, run the headless smoke test:

```bash
godot --headless --path game --import
godot --headless --path game --script ../scripts/ci_smoke_test.gd
```

## Licensing Requirement

This project is licensed under the **GNU General Public License v3.0 (GPLv3)** (including bundled Stockfish 19). Contributions must be licensed under GPLv3 or a GPLv3-compatible permissive license (such as MIT, BSD, or Apache-2.0).
