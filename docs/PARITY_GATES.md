# Parity Gates

This repository uses a small set of hard gates to keep Bevy-alignment work from
drifting in ways that are easy to miss during feature work.

## Current gates

### `gate_no_mgstudio_shader.mbtx`

Checks that the legacy transitional shader trees are gone and remain gone:

- `mgstudio-engine/assets/shaders/mgstudio`
- `mgstudio-engine/assets/shaders/mgstudio_runtime`

It also scans the engine and CI config for forbidden references to
`shaders/mgstudio/` or `shaders/mgstudio_runtime/`.

### `gate_asset_provenance.mbtx`

Checks that example assets are loaded from the engine runtime asset tree rather
than external paths such as:

- `bevy/assets`
- `../third_party`
- `.mooncakes`

This preserves runtime asset provenance for example parity claims.

### `gate_bevy_asset_mirror.mbtx`

Checks the SHA-256 manifest for every tracked non-WGSL resource copied from the
pinned Bevy baseline. The gate runs without a local Bevy checkout; use
`moon run scripts/sync_bevy_assets.mbtx -- --check` when the pinned checkout is available to
verify both the mirrors and the checked-in manifest against their source files.

### `gate_visual_runtime.mbtx`

Runs a small visual screenshot gate over representative 3D examples. The gate
captures screenshots, performs basic image sanity checks, scans runtime logs for
fatal errors, and emits a manifest plus per-case artifacts.

By default it targets:

- `examples/3d/3d_shapes`
- `examples/3d/pbr`
- `examples/3d/3d_scene`

The exact selection can be narrowed or widened with:

- `MGSTUDIO_3D_EXAMPLES_FILTER`
- `MGSTUDIO_3D_EXAMPLES_MAX_CASES`

### `gate_stress_performance.mbtx`

Runs a representative stress performance gate using diagnostics metrics:

- collects `fps_avg` and `frame_time_avg_ms` from stress example logs
- compares results with a checked-in baseline threshold table
- emits a markdown report under `/tmp` (or a caller-provided output directory)

Related scripts:

- `scripts/stress_profile_collect.sh`
- `scripts/stress_perf_baseline.tsv`
- `scripts/gate_stress_performance.mbtx`

## Entry point

`mgstudio-engine/scripts/parity_hard_gates.mbtx` is the top-level entry point for
the parity gate set:

1. `gate_no_mgstudio_shader.mbtx`
2. `gate_bevy_asset_mirror.mbtx`
3. `gate_asset_provenance.mbtx`
4. `gate_renderer_legacy_surface.mbtx`
5. `gate_visual_runtime.mbtx`
6. `gate_stress_performance.mbtx` (optional; enabled by env flag)

`gate_renderer_legacy_surface.mbtx` freezes the current process-global renderer
surface as an exact migration baseline. Each Bevy source-owner cutover must
delete its old `GpuBackend` fields or global entry points and lower the matching
baseline in the same change. The baseline must never be raised to admit new
legacy state.

For environments that should only run the static subset, set:

```bash
MGSTUDIO_PARITY_SKIP_VISUAL=1 moon run mgstudio-engine/scripts/parity_hard_gates.mbtx
```

To include stress gate in the parity bundle:

```bash
MGSTUDIO_PARITY_INCLUDE_STRESS=1 moon run mgstudio-engine/scripts/parity_hard_gates.mbtx
```

## CI shape

CI intentionally splits parity gates into two jobs:

- `parity static gates`
  Runs `parity_hard_gates.mbtx` with `MGSTUDIO_PARITY_SKIP_VISUAL=1`
- `parity visual runtime gate`
  Runs `gate_visual_runtime.mbtx` on macOS and uploads screenshot/log artifacts

This split keeps the static provenance checks fast while preserving a real
native visual gate for representative runtime behavior.

## Interpretation

Passing an example gate is evidence, not proof of source-level Bevy parity. A
scene can look correct and accept input while still diverging in ECS structure,
component/resource ownership, schedule placement, dirty/change tracking, or
pipeline data flow. Treat visually plausible output as a starting point for
source-owner audit, not as a completion signal.

The `examples/3d/motion_blur` parity audit is the reference caution: the example
rendered and responded to keys, but its UI state had been modeled as one whole
`Text` value rewritten every frame instead of Bevy's `Text` root plus dynamic
`TextSpan` children updated through the text writer flow. That difference was
not obvious from the screenshot, but it mattered for text/UI pipeline semantics.

When a runtime symptom appears in one feature area, validate adjacent Bevy
boundaries before assigning cause. Render/PBR/mesh issues commonly cross window
event delivery, app scheduling, input resources, UI/text dirty tracking, and
renderer preparation. Completion scores should only move after source topology,
runtime semantics, representative example behavior, and visual/performance
evidence all support the claim.

## Scope note

Per the approved migration strategy, shader parity gates target:

- runtime shader asset provenance
- runtime shader contract and example behavior parity

They do **not** require re-implementing Bevy's internal `naga` /
`naga_oil` toolchain inside `mgstudio-engine`; that toolchain is now tracked as
the external module `Milky2018/moon_wgsl`.
