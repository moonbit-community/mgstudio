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
// Bevy source: `bevy/crates/bevy_gizmos_render/src/lib.rs`.
// Package-level render-queue boundary for gizmos.

const GIZMO_RENDER_PLUGIN_NAME : String = "mgstudio.gizmos_render.GizmoRenderPlugin"

///|
priv struct GizmoRenderPluginMarker {}

///|
let ecs_res_key_gizmo_render_plugin_marker : @ecs.ResourceKey[
  GizmoRenderPluginMarker,
] = @ecs.register_resource(
  debug_name="mgstudio_gizmos_render::GizmoRenderPluginMarker",
)

///|
pub struct GizmoRenderPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn GizmoRenderPlugin::GizmoRenderPlugin() -> GizmoRenderPlugin {
  GizmoRenderPlugin::{ }
}

///|
pub(all) enum GizmoRenderSystems {
  QueueLineGizmos2d
  QueueLineGizmos3d
} derive(Eq, Debug)

///|
pub fn gizmo_render_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  gizmo_render_plugin_with(app, GizmoRenderPlugin())
}

///|
pub impl @app.Plugin for GizmoRenderPlugin with fn name(_self) {
  GIZMO_RENDER_PLUGIN_NAME
}

///|
pub impl @app.Plugin for GizmoRenderPlugin with fn build(self, app) {
  gizmo_render_plugin_with(app, self)
}

///|
#warnings("-unnecessary_annotation")
pub fn gizmo_render_plugin_with(
  app : @app.App[@ecs.World],
  plugin : GizmoRenderPlugin,
) -> @app.App[@ecs.World] {
  ignore(plugin)
  if app.contains_resource(ecs_res_key_gizmo_render_plugin_marker) {
    return app
  }
  register_embedded_wgsl_sources()
  // Bevy source: `bevy_gizmos_render/src/lib.rs` adds `TransformGizmoRenderPlugin`
  // alongside the 3d line gizmo pipeline.
  let next = transform_gizmo_render_plugin(
    app.insert_world_resource(ecs_res_key_gizmo_render_plugin_marker, GizmoRenderPluginMarker::{
    }),
  )
  @render.try_with_render_app(next, fn(sub_app) {
    sub_app
    .add_systems(
      @render.render_startup_schedule_stage(),
      @app.system(init_line_gizmo_render_resources).named(
        "mgstudio_gizmos_render::init_line_gizmo_render_resources",
      ),
    )
    .add_systems(
      @render.render_schedule_stage(),
      @app.system(extract_line_gizmos).in_set(
        @render.render_system_set_extract_commands,
      ),
    )
    .add_systems(
      @render.render_schedule_stage(),
      @app.system(prepare_line_gizmo_render_assets).in_set(
        @render.render_system_set_prepare_resources,
      ),
    )
    .add_systems(
      @render.render_schedule_stage(),
      @app.system(fn(world) { ignore(queue_line_gizmo_phase_draws_2d(world)) }).in_set(
        gizmo_render_system_set(QueueLineGizmos2d),
      ),
    )
    .add_systems(
      @render.render_schedule_stage(),
      @app.system(fn(world) { ignore(queue_line_gizmo_phase_draws_3d(world)) }).in_set(
        gizmo_render_system_set(QueueLineGizmos3d),
      ),
    )
  })
}

///|
pub fn gizmo_render_system_set(system : GizmoRenderSystems) -> @app.SystemSet {
  match system {
    QueueLineGizmos2d => @sprite_render.render2d_set_queue
    QueueLineGizmos3d => @pbr.render3d_set_queue
  }
}

///|
pub extend GizmoRenderPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend GizmoRenderSystems with Debug::{to_repr}

///|
pub extend GizmoRenderSystems with Eq::{not_equal, equal}
