## moon-game-studio (mgstudio)

A Bevy-aligned game engine in MoonBit, now running in a native-only architecture.

### Repository layout

- `mgstudio-engine/`: engine core + native runtime bridge (`runtime_native/*`)
- `mgstudio-page/`: docs-only static site for example catalog and run instructions
- `bevy/`: local gitignored Bevy baseline checkout for parity reference
- `scripts/`: project scripts (native smoke, parity tooling)

### Quick start (native)

1. Install MoonBit and update registry.
2. Run an example from the repository root:

```bash
moon run scripts/run_example.mbtx -- examples/3d/3d_scene
```

The runner uses the root Moon workspace and sets `MGSTUDIO_ASSET_ROOT` to the
engine module directory. Pass application arguments after `--`.

Representative examples:

- `examples/2d/sprite`
- `examples/2d/2d_shapes`
- `examples/3d/pbr`
- `examples/3d/3d_shapes`
- `examples/3d/3d_scene`
- `examples/ui/widgets/button`

### Common commands

- `moon check mgstudio-engine/<package> --target native`
- `MGSTUDIO_ASSET_ROOT="$PWD/mgstudio-engine" moon test mgstudio-engine/<package> --target native`
- `moon build mgstudio-engine/<package> --target native`
- `./scripts/smoke_bevy_examples.sh`
- `moon run mgstudio-engine/scripts/parity_hard_gates.mbtx`

### Parity gates

- Static parity gates are run through `moon run mgstudio-engine/scripts/parity_hard_gates.mbtx` and cover:
  - forbidden legacy `shaders/mgstudio` / `shaders/mgstudio_runtime` references
  - forbidden example asset provenance outside the engine runtime tree
- Visual runtime parity is checked separately through `moon run mgstudio-engine/scripts/gate_visual_runtime.mbtx`.
- In CI, the static subset runs with `MGSTUDIO_PARITY_SKIP_VISUAL=1`, while the visual gate runs as its own macOS job and uploads screenshot/log artifacts.

See [docs/PARITY_GATES.md](docs/PARITY_GATES.md) for the current gate contract.

### Runtime options

- `MGSTUDIO_ASSET_ROOT` (default: native executable directory)
- `MGSTUDIO_DATA_DIR` (default: `./tmp/data`)

`AssetPlugin.file_path` defaults to `assets` and is resolved relative to
`MGSTUDIO_ASSET_ROOT`. Packaged applications therefore use an `assets`
directory beside the native executable unless they set an explicit root.

### Notes

- WASM/Web runtime and `mgstudio` CLI were removed in this native-only cutover.
- Planning artifacts under `.private/` are git-ignored and should not be committed.
