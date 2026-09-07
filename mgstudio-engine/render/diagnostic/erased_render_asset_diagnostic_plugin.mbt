// Copyright 2026 International Digital Economy Academy
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

///|
// Bevy source: `bevy/crates/bevy_render/src/diagnostic/erased_render_asset_diagnostic_plugin.rs`.

///|
const ERASED_RENDER_ASSET_DIAGNOSTIC_PLUGIN_NAME : String = "mgstudio.render.diagnostic.ErasedRenderAssetDiagnosticPlugin"

///|
pub struct ErasedRenderAssetDiagnosticPlugin {
  suffix : String
}

///|
pub fn ErasedRenderAssetDiagnosticPlugin::ErasedRenderAssetDiagnosticPlugin() -> ErasedRenderAssetDiagnosticPlugin {
  { suffix: " assets", }
}

///|
pub fn ErasedRenderAssetDiagnosticPlugin::new(
  suffix : String,
) -> ErasedRenderAssetDiagnosticPlugin {
  { suffix, }
}

///|
pub impl @app.Plugin for ErasedRenderAssetDiagnosticPlugin with fn name(_self) {
  ERASED_RENDER_ASSET_DIAGNOSTIC_PLUGIN_NAME
}

///|
pub impl @app.Plugin for ErasedRenderAssetDiagnosticPlugin with fn build(
  self,
  app,
) {
  erased_render_asset_diagnostic_plugin_with(app, self)
}

///|
pub struct ErasedRenderAssetDiagnosticState {
  suffix : String
  mut snapshot : @renderer.RenderDiagnosticsSnapshot
  mut sample_count : Int
  mut last_sample_us : Float
}

///|
fn erased_render_asset_diagnostic_state_debug_name() -> String {
  "mgstudio.render.diagnostic.ErasedRenderAssetDiagnosticState"
}

///|
let erased_render_asset_diagnostic_state_key : @ecs.ResourceKey[
  ErasedRenderAssetDiagnosticState,
] = @ecs.register_resource(
  debug_name=erased_render_asset_diagnostic_state_debug_name(),
)

///|
pub impl @app.Resource for ErasedRenderAssetDiagnosticState with fn resource() {
  erased_render_asset_diagnostic_state_key
}

///|
pub fn ErasedRenderAssetDiagnosticState::new(
  suffix : String,
) -> ErasedRenderAssetDiagnosticState {
  {
    suffix,
    snapshot: RenderDiagnosticsSnapshot(),
    sample_count: 0,
    last_sample_us: 0.0F,
  }
}

///|
fn erased_render_asset_diagnostic_sample_system(world : @ecs.World) -> Unit {
  match world.get_resource_mut(erased_render_asset_diagnostic_state_key) {
    Some(state_ref) =>
      ignore(
        state_ref.modify(fn(value) {
          value.sample_count = value.sample_count + 1
          value.snapshot = @renderer.render_diagnostics_snapshot(world)
          value.last_sample_us = @time.host_time_now()
        }),
      )
    None => ()
  }
}

///|
pub fn erased_render_asset_diagnostic_plugin(
  app : @app.App[@ecs.World],
) -> @app.App[@ecs.World] {
  erased_render_asset_diagnostic_plugin_with(
    app,
    ErasedRenderAssetDiagnosticPlugin(),
  )
}

///|
pub fn erased_render_asset_diagnostic_plugin_with(
  app : @app.App[@ecs.World],
  plugin : ErasedRenderAssetDiagnosticPlugin,
) -> @app.App[@ecs.World] {
  let mut next = app
  if !next.contains_resource(erased_render_asset_diagnostic_state_key) {
    next = next.insert_world_resource(
      erased_render_asset_diagnostic_state_key,
      ErasedRenderAssetDiagnosticState::new(plugin.suffix),
    )
  }
  next.add_post_update_system(erased_render_asset_diagnostic_sample_system)
}

///|
pub extend ErasedRenderAssetDiagnosticPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend ErasedRenderAssetDiagnosticState with @Milky2018/mgstudio/app.Resource::{
  resource,
}
