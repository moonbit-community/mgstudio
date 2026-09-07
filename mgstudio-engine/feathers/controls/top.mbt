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
// Bevy source: `bevy/crates/bevy_feathers/src/controls/mod.rs`.

///|
const CONTROLS_PLUGIN_NAME : String = "mgstudio.feathers.controls.ControlsPlugin"

///|
pub struct ControlsPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn ControlsPlugin::ControlsPlugin() -> ControlsPlugin {
  ControlsPlugin::{ }
}

///|
fn ensure_controls_runtime(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  app
}

///|
pub impl @app.Plugin for ControlsPlugin with fn name(_self) {
  CONTROLS_PLUGIN_NAME
}

///|
pub impl @app.Plugin for ControlsPlugin with fn build(_self, app) {
  controls_plugin(app)
}

///|
pub fn controls_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  let app = button_plugin(app)
  let app = checkbox_plugin(app)
  let app = color_plane_plugin(app)
  let app = color_slider_plugin(app)
  let app = color_swatch_plugin(app)
  let app = radio_plugin(app)
  let app = slider_plugin(app)
  toggle_switch_plugin(app)
}

///|
pub extend ControlsPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}
