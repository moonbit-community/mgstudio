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
pub struct PickingPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn PickingPlugin::PickingPlugin() -> PickingPlugin {
  PickingPlugin::{ }
}

///|
pub struct PointerInputPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn PointerInputPlugin::PointerInputPlugin() -> PointerInputPlugin {
  PointerInputPlugin::{ }
}

///|
pub struct InteractionPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn InteractionPlugin::InteractionPlugin() -> InteractionPlugin {
  InteractionPlugin::{ }
}

///|
pub struct DefaultPickingPlugins {}

///|
#warnings("-unnecessary_annotation")
pub fn DefaultPickingPlugins::DefaultPickingPlugins() -> DefaultPickingPlugins {
  DefaultPickingPlugins::{ }
}

///|
pub impl @app.Plugin for PickingPlugin with fn name(_self) {
  "mgstudio.picking.PickingPlugin"
}

///|
pub impl @app.Plugin for PickingPlugin with fn build(_self, app) {
  picking_plugin(app)
}

///|
pub impl @app.Plugin for PointerInputPlugin with fn name(_self) {
  "mgstudio.picking.PointerInputPlugin"
}

///|
pub impl @app.Plugin for PointerInputPlugin with fn build(_self, app) {
  picking_input_plugin(app)
}

///|
pub impl @app.Plugin for InteractionPlugin with fn name(_self) {
  "mgstudio.picking.InteractionPlugin"
}

///|
pub impl @app.Plugin for InteractionPlugin with fn build(_self, app) {
  picking_interaction_plugin(app)
}

///|
pub impl @app.PluginGroup for DefaultPickingPlugins with fn name(_self) {
  "mgstudio.picking.DefaultPickingPlugins"
}

///|
pub impl @app.PluginGroup for DefaultPickingPlugins with fn build(_self) {
  @app.PluginGroupBuilder::start_named("mgstudio.picking.DefaultPickingPlugins")
  .add(PointerInputPlugin::PointerInputPlugin())
  .add(PickingPlugin::PickingPlugin())
  .add(InteractionPlugin::InteractionPlugin())
}

///|
pub extend DefaultPickingPlugins with @Milky2018/mgstudio/app.PluginGroup::{
  name,
  build,
}

///|
pub extend InteractionPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend PickingPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend PointerInputPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}
