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
//
// Adapted from Bevy's `bevy_diagnostic` crate.
// Copyright (c) Bevy Contributors.
// Licensed under Apache-2.0 or MIT.

///|
pub struct DiagnosticsPlugin {}

///|
const DIAGNOSTICS_PLUGIN_NAME : String = "mgstudio.diagnostic.DiagnosticsPlugin"

///|
#warnings("-unnecessary_annotation")
pub fn DiagnosticsPlugin::DiagnosticsPlugin() -> DiagnosticsPlugin {
  DiagnosticsPlugin::{ }
}

///|
pub impl @app.Plugin for DiagnosticsPlugin with fn name(_self) {
  DIAGNOSTICS_PLUGIN_NAME
}

///|
pub impl @app.Plugin for DiagnosticsPlugin with fn build(self, app) {
  diagnostics_plugin_with(app, self)
}

///|
pub fn diagnostics_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  diagnostics_plugin_with(app, DiagnosticsPlugin())
}

///|
pub fn diagnostics_plugin_with(
  app : @app.App[@ecs.World],
  _plugin : DiagnosticsPlugin,
) -> @app.App[@ecs.World] {
  app
  .init_resource(fn() { DiagnosticsStore::DiagnosticsStore() })
  .init_resource(fn() { SystemInfo::SystemInfo() })
}

///|
const DEFAULT_MAX_HISTORY_LENGTH : Int = 120

///|
pub extend DiagnosticsPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}
