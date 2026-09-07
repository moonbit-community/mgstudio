// Copyright 2025 International Digital Economy Academy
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
// Bevy source: `bevy/crates/bevy_core_pipeline/src/deferred/mod.rs`.
const DEFERRED_PLUGIN_NAME : String = "mgstudio.core_pipeline.deferred.DeferredPlugin"

///|
pub struct DeferredPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn DeferredPlugin::DeferredPlugin() -> DeferredPlugin {
  DeferredPlugin::{ }
}

///|
pub fn deferred_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  app.add_plugins(DeferredPlugin::DeferredPlugin())
}

///|
pub impl @app.Plugin for DeferredPlugin with fn name(_self) {
  DEFERRED_PLUGIN_NAME
}

///|
pub impl @app.Plugin for DeferredPlugin with fn build(self, app) {
  register_embedded_wgsl_sources()
  deferred_plugin_install_with(app, self)
}

///|
pub fn deferred_plugin_with(
  app : @app.App[@ecs.World],
  plugin : DeferredPlugin,
) -> @app.App[@ecs.World] {
  app.add_plugins(plugin)
}

///|
fn deferred_plugin_install_with(
  app : @app.App[@ecs.World],
  _plugin : DeferredPlugin,
) -> @app.App[@ecs.World] {
  app.add_plugins(CopyDeferredLightingIdPlugin::CopyDeferredLightingIdPlugin())
}

///|
pub const DEFERRED_PREPASS_EARLY_LABEL : String = "early deferred prepass"

///|
pub const DEFERRED_PREPASS_LATE_LABEL : String = "late deferred prepass"

///|
pub const DEFERRED_PREPASS_FORMAT : String = "Rgba32Uint"

///|
pub const DEFERRED_LIGHTING_PASS_ID_FORMAT : String = "R8Uint"

///|
pub const DEFERRED_LIGHTING_PASS_ID_DEPTH_FORMAT : String = "Depth16Unorm"

///|
// Bevy source: `bevy/crates/bevy_core_pipeline/src/deferred/mod.rs`.
pub struct DeferredPrepass {} derive(ToJson, FromJson)

///|
#warnings("-unnecessary_annotation")
pub fn DeferredPrepass::DeferredPrepass() -> DeferredPrepass {
  DeferredPrepass::{ }
}

///|
pub let ecs_key_deferred_prepass : @ecs.ComponentKey[DeferredPrepass] = @ecs.register_component(
  debug_name="render3d.deferred_prepass",
)

///|
pub impl @ecs.Component for DeferredPrepass with fn component() {
  ecs_key_deferred_prepass
}

///|
pub extend DeferredPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend DeferredPrepass with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend DeferredPrepass with @json.FromJson::{from_json}

///|
pub extend DeferredPrepass with ToJson::{to_json}
