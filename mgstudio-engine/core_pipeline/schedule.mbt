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
// Bevy source: `bevy/crates/bevy_core_pipeline/src/schedule.rs`.
// Core pipeline schedule labels and system-set stages.

///|
pub const CORE_3D_SCHEDULE_LABEL : String = "mgstudio.core_pipeline.core_3d"

///|
pub const CORE_2D_SCHEDULE_LABEL : String = "mgstudio.core_pipeline.core_2d"

///|
pub struct Core3d {}

///|
pub struct Core2d {}

///|
#warnings("-unnecessary_annotation")
pub fn Core3d::Core3d() -> Core3d {
  Core3d::{ }
}

///|
pub fn Core3d::schedule() -> @app.ScheduleStage {
  @app.schedule_label(CORE_3D_SCHEDULE_LABEL)
}

///|
#warnings("-unnecessary_annotation")
pub fn Core2d::Core2d() -> Core2d {
  Core2d::{ }
}

///|
pub fn Core2d::schedule() -> @app.ScheduleStage {
  @app.schedule_label(CORE_2D_SCHEDULE_LABEL)
}

///|
pub(all) enum Core3dSystems {
  Prepass
  MainPass
  EarlyPostProcess
  PostProcess
} derive(Eq, Debug)

///|
pub(all) enum Core2dSystems {
  Prepass
  MainPass
  EarlyPostProcess
  PostProcess
} derive(Eq, Debug)

///|
pub fn core3d_system_set_prepass() -> @app.SystemSet {
  @app.system_set("mgstudio.core_pipeline.core3d.prepass")
}

///|
pub fn core3d_system_set_main_pass() -> @app.SystemSet {
  @app.system_set("mgstudio.core_pipeline.core3d.main_pass")
}

///|
pub fn core3d_system_set_early_post_process() -> @app.SystemSet {
  @app.system_set("mgstudio.core_pipeline.core3d.early_post_process")
}

///|
pub fn core3d_system_set_post_process() -> @app.SystemSet {
  @app.system_set("mgstudio.core_pipeline.core3d.post_process")
}

///|
pub fn core2d_system_set_main_pass() -> @app.SystemSet {
  @app.system_set("mgstudio.core_pipeline.core2d.main_pass")
}

///|
pub fn core2d_system_set_prepass() -> @app.SystemSet {
  @app.system_set("mgstudio.core_pipeline.core2d.prepass")
}

///|
pub fn core2d_system_set_early_post_process() -> @app.SystemSet {
  @app.system_set("mgstudio.core_pipeline.core2d.early_post_process")
}

///|
pub fn core2d_system_set_post_process() -> @app.SystemSet {
  @app.system_set("mgstudio.core_pipeline.core2d.post_process")
}

///|
pub fn core3d_base_schedule() -> @app.Schedule {
  @app.Schedule::new(Core3d::schedule())
}

///|
pub fn core2d_base_schedule() -> @app.Schedule {
  @app.Schedule::new(Core2d::schedule())
}

///|
// Bevy source: `bevy/crates/bevy_core_pipeline/src/schedule.rs::camera_driver`.
pub fn camera_driver(world : @ecs.World) -> Unit {
  let sorted_cameras = @render.sorted_cameras_or_default(world)
  for sorted_camera in sorted_cameras.cameras() {
    let view_entity = sorted_camera.entity()
    guard (try! world.get_by_key(
        view_entity, @render.ecs_key_camera_render_graph,
      ))
      is Some(camera_render_graph) else {
      continue
    }
    world.insert_resource(
      @render.current_view_resource_key,
      @render.CurrentView::new(view_entity),
    )
    @app.run_current_schedule_stage(world, camera_render_graph.schedule())
  }
  ignore(world.drop_resource(@render.current_view_resource_key))
}

///|
// Bevy source: `bevy/crates/bevy_core_pipeline/src/schedule.rs::camera_driver`.
pub fn run_core3d_view_schedule(
  world : @ecs.World,
  view_entity : @core.Entity,
) -> Unit {
  world.insert_resource(
    @render.current_view_resource_key,
    @render.CurrentView::new(view_entity),
  )
  @app.run_current_schedule_stage(world, Core3d::schedule())
  ignore(world.drop_resource(@render.current_view_resource_key))
}

///|
pub extend Core2dSystems with Debug::{to_repr}

///|
pub extend Core2dSystems with Eq::{not_equal, equal}

///|
pub extend Core3dSystems with Debug::{to_repr}

///|
pub extend Core3dSystems with Eq::{not_equal, equal}
