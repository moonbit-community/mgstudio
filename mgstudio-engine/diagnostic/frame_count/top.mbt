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
// Bevy source: `bevy/crates/bevy_diagnostic/src/frame_count_diagnostics_plugin.rs`.

///|
pub struct FrameCount {
  value : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn FrameCount::FrameCount() -> FrameCount {
  { value: 0, }
}

///|
pub fn FrameCount::value(self : FrameCount) -> Int {
  self.value
}

///|
let frame_count_resource_key : @ecs.ResourceKey[FrameCount] = @ecs.register_resource(
  debug_name="mgstudio_diagnostic::FrameCount",
)

///|
pub impl @app.Resource for FrameCount with fn resource() {
  frame_count_resource_key
}

///|
priv struct FrameCountPluginMarker {}

///|
let frame_count_plugin_marker_key : @ecs.ResourceKey[FrameCountPluginMarker] = @ecs.register_resource(
  debug_name="mgstudio_diagnostic::FrameCountPluginMarker",
)

///|
pub struct FrameCountPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn FrameCountPlugin::FrameCountPlugin() -> FrameCountPlugin {
  FrameCountPlugin::{ }
}

///|
pub impl @app.Plugin for FrameCountPlugin with fn name(_self) {
  "mgstudio.diagnostic.FrameCountPlugin"
}

///|
pub impl @app.Plugin for FrameCountPlugin with fn build(self, app) {
  frame_count_plugin_with(app, self)
}

///|
pub fn frame_count_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  frame_count_plugin_with(app, FrameCountPlugin())
}

///|
#warnings("-unnecessary_annotation")
pub fn frame_count_plugin_with(
  app : @app.App[@ecs.World],
  _plugin : FrameCountPlugin,
) -> @app.App[@ecs.World] {
  if app.contains_resource(frame_count_plugin_marker_key) {
    return app
  }
  app
  .insert_world_resource(frame_count_plugin_marker_key, FrameCountPluginMarker::{
  })
  .init_resource(fn() { FrameCount() })
  .add_last_system_param(update_frame_count)
}

///|
pub fn update_frame_count(frame_count : @app.ResMut[FrameCount]) -> Unit {
  frame_count.update(fn(value) {
    if value.value == @int.MAX_VALUE {
      { value: 0, }
    } else {
      { value: value.value + 1, }
    }
  })
}

///|
pub extend FrameCount with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend FrameCount with @json.FromJson::{from_json}

///|
pub extend FrameCount with Debug::{to_repr}

///|
pub extend FrameCount with Eq::{not_equal, equal}

///|
pub extend FrameCount with ToJson::{to_json}

///|
pub extend FrameCountPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}
