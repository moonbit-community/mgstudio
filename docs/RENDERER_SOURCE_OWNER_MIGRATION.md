# Renderer source-owner migration

## Baseline and final invariant

The migration baseline is Bevy commit
`1413bc4e3632233b8fa610a6cf14b90258556c51` (`0.19.0-dev`). Bevy source files,
not the previous mgstudio package layout, define the ownership boundaries.

The completed renderer follows one invariant:

> Native GPU objects are owned by the App or RenderWorld resource that owns
> the corresponding Bevy subsystem. Execution receives that owner and the
> active render context/pass explicitly.

There is no process-global renderer, compatibility runtime, or second source
of truth. `RenderContext` is the World-owned native execution adapter; it does
not own feature pipelines, assets, frame-global state, or an asset root.

`gate_renderer_legacy_surface.mbtx` is now an absence gate:

| Legacy surface | Required count |
| --- | ---: |
| `GpuBackend` fields | 0 |
| `GpuBackend` references | 0 |
| renderer `ensure_backend()` calls | 0 |
| public `host_gpu_*` functions | 0 |
| global runtime-state references | 0 |
| process-global runtime-state bindings | 0 |
| process-global mutable `Ref` bindings | 0 |
| global render-resource accessor calls | 0 |
| synthetic GPU handle aliases | 0 |

## Final source-owner map

| Stage | Bevy source owner | Mgstudio owner | Status |
| --- | --- | --- | --- |
| 0 | migration control surface | static absence gates and this owner map | complete (ISS-500) |
| 1 | `bevy_render/src/lib.rs`, `renderer/mod.rs` | RenderWorld `RenderInstance`, `RenderAdapter`, `RenderDevice`, `RenderQueue`, settings, and World-owned `RenderContext` | complete (ISS-501) |
| 2 | `render_asset.rs`, `texture/gpu_image.rs` | CPU `Image`, `RenderAssets<GpuImage>`, render-asset prepare/unload lifecycle | complete (ISS-502) |
| 3 | shader cache and `pipeline_cache.rs` | RenderWorld shader resources and common `PipelineCache` with owned native pipelines | complete (ISS-503) |
| 4 | renderer/window/pass/submission owners | per-surface frame state, explicit `TrackedRenderPass`, `PendingCommandBuffers`, screenshot/readback resources | complete (ISS-504) |
| 5 | `bevy_mesh`, `bevy_sprite_render`, `bevy_ui_render`, `bevy_gizmos_render` | RenderAssets/mesh allocator plus finalized Sprite, Mesh2d, UI, and gizmo resources | complete (ISS-505) |
| 6 | `bevy_core_pipeline` feature owners | source-owned 2D/3D targets, tonemapping, bloom, FXAA, TAA, CAS, motion blur, auto exposure, blit, and postprocess resources | complete (ISS-506) |
| 7 | `bevy_pbr` material, lighting, advanced-feature, preprocess, and meshlet owners | finalized PBR feature resources consuming RenderAssets, render phases, and common pipelines | complete (ISS-507) |
| 8 | local legacy model has no Bevy equivalent | all legacy backend/global/facade paths deleted | complete (ISS-508) |

## Runtime ownership flow

```mermaid
flowchart LR
  A["Main World assets and windows"] --> E["Extract into RenderWorld"]
  E --> P["Prepare source-owned GPU assets and pipelines"]
  P --> Q["Queue phase items with cached pipeline IDs"]
  Q --> R["Render through explicit RenderContext and TrackedRenderPass"]
  R --> S["PendingCommandBuffers submit in order"]
  S --> W["Per-surface present, screenshot, and readback cleanup"]
```

Feature code never resolves a process-current renderer. Asset draws resolve
`RenderAssets<GpuImage>`; internal render targets use the adapter's disjoint
internal ID namespace. Temporary buffers, views, and bind groups belong to the
surface frame until submission/presentation or abandoned-frame cleanup.

## Completion evidence

- The renderer legacy absence gate and shader-source gate pass without
  compiling the workspace.
- `render/renderer` passes 105/105 native release tests, including independent
  two-surface state, submission ordering, teardown, and asset/internal texture
  namespace regressions.
- `render/texture` passes 6/6 and PBR passes 483/483 native release tests.
- Focused feature suites pass for Render, RenderResource, Meshlet, Sprite,
  Material2d, UI, gizmos, blit, TAA, FXAA, and CAS.
- Fixed-frame Sprite and Mesh2d captures are pixel-identical to their checked-in
  references. UI's checked-in reference predates later example layout changes
  and is retained as stale evidence rather than silently replaced.
- Fixed-frame `auto_exposure` completes with an empty WGPU diagnostic log; the
  final source-owner and internal-ID versions are pixel-identical.
- `many_lights` records 24.88 average FPS and 40.20 ms average frame time over
  722 frames, exceeding the 12 FPS / 120 ms representative baseline.

## Maintenance contract

Future renderer changes must preserve these rules:

- Match the pinned/current Bevy source owner before choosing a local module or
  resource boundary.
- Store a native owner in exactly one finalized App/RenderWorld resource.
- Pass render context, tracked pass, and feature resources explicitly to
  execution.
- Queue and resolve specialized pipelines through the common `PipelineCache`.
- Keep render assets and internal GPU targets in distinct namespaces.
- Run exactly one MoonBit package per test invocation and add visual or
  performance evidence for frame-critical changes.
- Treat any nonzero legacy absence-gate metric as a regression.
