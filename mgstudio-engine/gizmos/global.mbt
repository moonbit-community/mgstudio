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
// Bevy source: `bevy/crates/bevy_gizmos/src/global.rs`.

///|
pub struct GlobalGizmosPlugin {}

///|
const GLOBAL_GIZMOS_PLUGIN_NAME : String = "mgstudio.gizmos.GlobalGizmosPlugin"

///|
#warnings("-unnecessary_annotation")
pub fn GlobalGizmosPlugin::GlobalGizmosPlugin() -> GlobalGizmosPlugin {
  GlobalGizmosPlugin::{ }
}

///|
pub fn global_gizmos_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  global_gizmos_plugin_with(app, GlobalGizmosPlugin())
}

///|
pub fn global_gizmos_plugin_with(
  app : @app.App[@ecs.World],
  plugin : GlobalGizmosPlugin,
) -> @app.App[@ecs.World] {
  ignore(plugin)
  init_gizmo_group(
    app.add_last_system_config(
      @app.system_config_param(flush_global_gizmos).in_set(gizmo_set_flush),
    ),
    DefaultGizmoConfigGroup::DefaultGizmoConfigGroup(),
  )
}

///|
pub fn gizmo_global_init(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  global_gizmos_plugin(app)
}

///|
pub impl @app.Plugin for GlobalGizmosPlugin with fn name(_self) {
  GLOBAL_GIZMOS_PLUGIN_NAME
}

///|
pub impl @app.Plugin for GlobalGizmosPlugin with fn build(self, app) {
  global_gizmos_plugin_with(app, self)
}

///|
pub extend GlobalGizmosPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}
