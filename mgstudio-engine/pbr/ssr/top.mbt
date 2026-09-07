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
// Bevy source: `bevy/crates/bevy_pbr/src/ssr/mod.rs`.

///|
const SCREEN_SPACE_REFLECTIONS_PLUGIN_NAME : String = "mgstudio.pbr.ssr.ScreenSpaceReflectionsPlugin"

///|
pub type ScreenSpaceReflections = @post_process.ScreenSpaceReflections

///|
pub struct ScreenSpaceReflectionsPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn ScreenSpaceReflectionsPlugin::ScreenSpaceReflectionsPlugin() -> ScreenSpaceReflectionsPlugin {
  ScreenSpaceReflectionsPlugin::{ }
}

///|
pub impl @app.Plugin for ScreenSpaceReflectionsPlugin with fn name(_self) {
  SCREEN_SPACE_REFLECTIONS_PLUGIN_NAME
}

///|
pub impl @app.Plugin for ScreenSpaceReflectionsPlugin with fn build(self, app) {
  register_embedded_wgsl_sources()
  ssr_plugin_install_with(app, self)
}

///|
pub struct ScreenSpaceReflectionsPipelineId {
  id : Int
}

///|
pub fn ScreenSpaceReflectionsPipelineId::ScreenSpaceReflectionsPipelineId() -> ScreenSpaceReflectionsPipelineId {
  { id: -1, }
}

///|
pub struct ScreenSpaceReflectionsPipelineKey {
  is_hdr : Bool
  has_environment_maps : Bool
  has_atmosphere : Bool
}

///|
pub fn ScreenSpaceReflectionsPipelineKey::ScreenSpaceReflectionsPipelineKey() -> ScreenSpaceReflectionsPipelineKey {
  { is_hdr: false, has_environment_maps: false, has_atmosphere: false, }
}

///|
pub struct ScreenSpaceReflectionsPluginState {
  enabled : Bool
  pipeline_id : ScreenSpaceReflectionsPipelineId
}

///|
pub fn ScreenSpaceReflectionsPluginState::ScreenSpaceReflectionsPluginState() -> ScreenSpaceReflectionsPluginState {
  { enabled: true, pipeline_id: ScreenSpaceReflectionsPipelineId(), }
}

///|
let ecs_key_ssr_plugin_state : @ecs.ResourceKey[
  ScreenSpaceReflectionsPluginState,
] = @ecs.register_resource(
  debug_name="mgstudio_pbr::ScreenSpaceReflectionsPluginState",
)

///|
priv struct ScreenSpaceReflectionsGpuResources {
  resources : @render.GpuScreenSpaceReflectionsResources
}

///|
fn ScreenSpaceReflectionsGpuResources::release(
  self : ScreenSpaceReflectionsGpuResources,
) -> Unit {
  self.resources.release()
}

///|
let screen_space_reflections_gpu_resources_key : @ecs.ResourceKey[
  ScreenSpaceReflectionsGpuResources,
] = @ecs.register_resource(
  debug_name="mgstudio_pbr::ssr::ScreenSpaceReflectionsGpuResources",
  finalizer=fn(resources : ScreenSpaceReflectionsGpuResources) {
    resources.release()
  },
)

///|
fn screen_space_reflections_gpu_resources_or_init(
  world : @ecs.World,
) -> ScreenSpaceReflectionsGpuResources? {
  if world.get_resource(screen_space_reflections_gpu_resources_key) is None {
    world.insert_resource(screen_space_reflections_gpu_resources_key, {
      resources: @render.new_gpu_screen_space_reflections_resources(),
    })
  }
  world.get_resource(screen_space_reflections_gpu_resources_key)
}

///|
pub fn prepare_screen_space_reflections_settings(
  world : @ecs.World,
  min_perceptual_roughness_start~ : Float,
  min_perceptual_roughness_end~ : Float,
  max_perceptual_roughness_start~ : Float,
  max_perceptual_roughness_end~ : Float,
  edge_fadeout_start~ : Float,
  edge_fadeout_end~ : Float,
  thickness~ : Float,
  linear_steps~ : Int,
  linear_march_exponent~ : Float,
  bisection_steps~ : Int,
  use_secant~ : Bool,
) -> @render.GpuScreenSpaceReflectionsResources? {
  guard screen_space_reflections_gpu_resources_or_init(world) is Some(resources) else {
    return None
  }
  @render.prepare_mesh3d_screen_space_reflections_settings(
    world,
    resources.resources,
    min_perceptual_roughness_start~,
    min_perceptual_roughness_end~,
    max_perceptual_roughness_start~,
    max_perceptual_roughness_end~,
    edge_fadeout_start~,
    edge_fadeout_end~,
    thickness~,
    linear_steps~,
    linear_march_exponent~,
    bisection_steps~,
    use_secant~,
  )
  Some(resources.resources)
}

///|
pub fn draw_screen_space_reflections(
  world : @ecs.World,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
  source_texture_id~ : Int,
  ping_target_id~ : Int,
  atmosphere~ : Bool,
) -> Unit {
  guard screen_space_reflections_gpu_resources_or_init(world) is Some(resources) else {
    return
  }
  @render.draw_mesh3d_screen_space_reflections(
    world,
    resources.resources,
    camera_key_hi~,
    camera_key_lo~,
    source_texture_id~,
    ping_target_id~,
    atmosphere~,
  )
}

///|
pub impl @app.Resource for ScreenSpaceReflectionsPluginState with fn resource() {
  ecs_key_ssr_plugin_state
}

///|
pub struct ScreenSpaceReflectionsUniform {
  min_perceptual_roughness_start : Float
  min_perceptual_roughness_end : Float
  max_perceptual_roughness_start : Float
  max_perceptual_roughness_end : Float
  edge_fadeout_start : Float
  edge_fadeout_end : Float
  thickness : Float
  linear_steps : Int
  linear_march_exponent : Float
  bisection_steps : Int
  use_secant : Bool
}

///|
pub fn ScreenSpaceReflectionsUniform::ScreenSpaceReflectionsUniform() -> ScreenSpaceReflectionsUniform {
  {
    min_perceptual_roughness_start: 0.08F,
    min_perceptual_roughness_end: 0.12F,
    max_perceptual_roughness_start: 0.55F,
    max_perceptual_roughness_end: 0.6F,
    edge_fadeout_start: 0.0F,
    edge_fadeout_end: 0.0F,
    thickness: 0.25F,
    linear_steps: 10,
    linear_march_exponent: 1.0F,
    bisection_steps: 5,
    use_secant: true,
  }
}

///|
pub fn pbr_ssr_uniform_with_linear_steps(
  uniform : ScreenSpaceReflectionsUniform,
  linear_steps : Int,
) -> ScreenSpaceReflectionsUniform {
  { ..uniform, linear_steps: if linear_steps <= 0 { 1 } else { linear_steps }, }
}

///|
pub fn pbr_ssr_uniform_with_bisection_steps(
  uniform : ScreenSpaceReflectionsUniform,
  bisection_steps : Int,
) -> ScreenSpaceReflectionsUniform {
  {
    ..uniform,
    bisection_steps: if bisection_steps < 0 {
      0
    } else {
      bisection_steps
    },
  }
}

///|
pub fn pbr_ssr_default() -> ScreenSpaceReflections {
  ScreenSpaceReflections()
}

///|
pub fn ssr_plugin_install(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  ssr_plugin_install_with(app, ScreenSpaceReflectionsPlugin())
}

///|
pub fn ssr_plugin_install_with(
  app : @app.App[@ecs.World],
  plugin : ScreenSpaceReflectionsPlugin,
) -> @app.App[@ecs.World] {
  ignore(plugin)
  if app.contains_resource(ecs_key_ssr_plugin_state) {
    app
  } else {
    app.insert_world_resource(
      ecs_key_ssr_plugin_state,
      ScreenSpaceReflectionsPluginState(),
    )
  }
}

///|
pub extend ScreenSpaceReflectionsPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend ScreenSpaceReflectionsPluginState with @Milky2018/mgstudio/app.Resource::{
  resource,
}
