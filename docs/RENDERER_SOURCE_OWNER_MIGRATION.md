# Renderer source-owner migration

## Baseline and invariant

The migration baseline is Bevy commit
`1413bc4e3632233b8fa610a6cf14b90258556c51` (`0.19.0-dev`). Bevy source files,
not the current mgstudio package layout, define the ownership boundaries.

Every implementation slice follows one rule:

> Install the Bevy-shaped owner, switch all callers in that slice, and delete
> the replaced `GpuBackend` fields, `ensure_backend()` calls, and `host_gpu_*`
> entry points in the same change.

There is no dual runtime, compatibility fallback, or second source of truth.
Unmigrated legacy fields may remain until their owner slice starts, but the
legacy surface may only shrink. `gate_renderer_legacy_surface.sh` records the
exact current baseline:

| Legacy surface | Baseline |
| --- | ---: |
| `GpuBackend` fields | 523 |
| renderer `ensure_backend()` calls | 187 |
| public render `host_gpu_*` functions | 152 |
| `render_context_runtime_state` references | 8 |
| global render-resource accessor calls | 0 |
| synthetic GPU device/queue aliases | 0 |

## Source-owner inventory

Statuses describe runtime ownership, not file presence.

| Stage | Bevy source owner | Current mgstudio fragments | Current status | Execution issue |
| --- | --- | --- | --- | --- |
| 0 | migration control surface | `render/renderer/backend_state.mbt`, `render/renderer/render_context.mbt`, render public facades | legacy baseline recorded | ISS-500 |
| 1 | `bevy_render/src/lib.rs`, `bevy_render/src/renderer/mod.rs` | `render/extract_plugin.mbt`, `render/settings.mbt`, `render/renderer/render_context.mbt` | complete; core resources are World-owned and global primary-resource accessors are deleted; unmigrated feature state remains tracked by ISS-502 through ISS-508 | ISS-501 |
| 2 | `bevy_render/src/render_asset.rs`, `bevy_render/src/texture/gpu_image.rs`, `bevy_render/src/texture/mod.rs` | `asset/assets.mbt`, `asset/image_assets.mbt`, `asset/texture_backend.mbt`, `render/render_asset.mbt`, `render/gpu_image_render_asset.mbt`, `render/texture/gpu_image.mbt`, renderer texture registry | in progress; main-world image insertion eagerly allocates global-registry textures and couples asset IDs to renderer texture IDs | ISS-502 |
| 3 | `bevy_render/src/render_resource/pipeline_cache.rs`, shader-cache owners | `render/render_resource/pipeline_cache.mbt`, shader runtime registration, renderer pipeline caches | partial; descriptor ownership is split from GPU materialization | ISS-503 |
| 4 | `bevy_render/src/renderer/mod.rs`, window/surface owners, render-pass command owners | render graph resources plus renderer frame/pass/surface state | partial; scheduling is Bevy-shaped but native frame/pass state remains global | ISS-504 |
| 5 | `bevy_mesh`, `bevy_sprite_render`, `bevy_ui_render`, `bevy_gizmos_render` owners | mesh, sprite_render, ui_render, gizmos plus renderer caches | partial; source-shaped front ends still terminate in shared backend fields and host APIs | ISS-505 |
| 6 | `bevy_core_pipeline` feature owners | `core_pipeline`, anti_alias, camera, renderer postprocess caches | partial; plugins/resources exist but execution state remains in the backend monolith | ISS-506 |
| 7 | `bevy_pbr` owner files, split by material/mesh, lighting, feature, and meshlet owners | `pbr`, light, renderer mesh3d and advanced-feature caches | partial; render-world data and retained phases still materialize through global host APIs | ISS-507 |
| 8 | no Bevy equivalent; local legacy implementation must disappear | `GpuBackend`, global runtime state, `host_gpu_*`, asset-base backend coupling | legacy-only | ISS-508 |

## Cutover order

```mermaid
flowchart TD
  S0["Stage 0: inventory and shrink gate"] --> S1["Stage 1: core RenderWorld GPU resources"]
  S1 --> S2["Stage 2: RenderAsset and GpuImage"]
  S1 --> S3["Stage 3: shader and PipelineCache"]
  S1 --> S4["Stage 4: frame, surface, pass, submission"]
  S2 --> S5["Stage 5: mesh, sprite, UI, gizmos"]
  S3 --> S5
  S4 --> S5
  S3 --> S6["Stage 6: core pipeline and postprocess"]
  S4 --> S6
  S2 --> S7["Stage 7: PBR owners"]
  S3 --> S7
  S4 --> S7
  S5 --> S8["Stage 8: delete global backend"]
  S6 --> S8
  S7 --> S8
```

Stage 7 is implemented as four independently reviewable source-owner groups:

1. classic material and mesh preparation/queueing;
2. lights, shadows, clusters, probes, and lightmaps;
3. prepass/deferred and advanced feature owners;
4. GPU preprocessing and meshlet owners.

## Slice acceptance contract

A slice is complete only when all of the following are true:

- The matching Bevy source path and symbols are named in the issue and code.
- App/RenderWorld resource ownership, schedule placement, dirty/change
  tracking, and shutdown behavior match the source owner.
- All callers in scope use the new owner; the replaced global path is deleted.
- The legacy-surface baseline is lowered in the same change.
- A focused package check and exactly one package test invocation pass before
  another package is tested.
- Visual or performance evidence is added when the owner changes rendered
  output or a frame-critical path.

Adding a facade over `GpuBackend`, storing the same native owner in both a
resource and global state, or retaining a fallback path does not satisfy a
slice.

Stage 1 closes the core resource ownership boundary; it does not claim that
unmigrated feature state has disappeared. Requiring the final backend deletion
before Stages 2 through 7 would create a dependency cycle. ISS-508 owns that
absence gate after every feature owner has cut over.
