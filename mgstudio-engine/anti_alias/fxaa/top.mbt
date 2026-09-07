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
// Bevy source: `bevy/crates/bevy_anti_alias/src/fxaa/mod.rs`.

///|
pub type Fxaa = @post_process.Fxaa

///|
pub type FxaaSensitivity = @post_process.FxaaSensitivity

///|
pub let ecs_key_fxaa : @ecs.ComponentKey[Fxaa] = @post_process.ecs_key_fxaa

///|
const FXAA_PLUGIN_NAME : String = "mgstudio.anti_alias.fxaa.FxaaPlugin"

///|
const FXAA_SHADER_PATH : String = "anti_alias/fxaa/fxaa.wgsl"

///|
priv struct FxaaPipelineEntry {
  format_raw : UInt
  edge_threshold : FxaaSensitivity
  edge_threshold_min : FxaaSensitivity
  pipeline_id : @render_resource.CachedRenderPipelineId
}

///|
priv struct FxaaGpuResources {
  mut sampler : @wgpu.Sampler?
  pipelines : Array[FxaaPipelineEntry]
}

///|
fn FxaaGpuResources::FxaaGpuResources() -> FxaaGpuResources {
  { sampler: None, pipelines: [], }
}

///|
fn FxaaGpuResources::release(self : FxaaGpuResources) -> Unit {
  if self.sampler is Some(sampler) {
    sampler.release()
    self.sampler = None
  }
  self.pipelines.clear()
}

///|
let fxaa_gpu_resources_resource_key : @ecs.ResourceKey[FxaaGpuResources] = @ecs.register_resource(
  debug_name="mgstudio_anti_alias::FxaaGpuResources",
  finalizer=fn(resources : FxaaGpuResources) { resources.release() },
)

///|
pub struct FxaaPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn FxaaPlugin::FxaaPlugin() -> FxaaPlugin {
  FxaaPlugin::{ }
}

///|
pub struct FxaaRuntimeState {
  enabled_camera_count : Int
} derive(Eq, Debug)

///|
pub fn FxaaRuntimeState::FxaaRuntimeState() -> FxaaRuntimeState {
  { enabled_camera_count: 0, }
}

///|
pub let ecs_key_fxaa_runtime_state : @ecs.ResourceKey[FxaaRuntimeState] = @ecs.register_resource(
  debug_name="anti_alias.fxaa.runtime_state",
)

///|
pub impl @app.Resource for FxaaRuntimeState with fn resource() {
  ecs_key_fxaa_runtime_state
}

///|
pub impl @app.Plugin for FxaaPlugin with fn name(_self) {
  FXAA_PLUGIN_NAME
}

///|
pub impl @app.Plugin for FxaaPlugin with fn build(self, app) {
  register_embedded_wgsl_sources()
  fxaa_plugin_install_with(app, self)
}

///|
pub fn fxaa_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  app.add_plugins(FxaaPlugin::FxaaPlugin())
}

///|
pub fn fxaa_plugin_with(
  app : @app.App[@ecs.World],
  plugin : FxaaPlugin,
) -> @app.App[@ecs.World] {
  app.add_plugins(plugin)
}

///|
fn fxaa_plugin_install_with(
  app : @app.App[@ecs.World],
  _plugin : FxaaPlugin,
) -> @app.App[@ecs.World] {
  let next = app
    .init_resource(fn() { FxaaRuntimeState::FxaaRuntimeState() })
    .add_system(fxaa_update_runtime_state)
  @render.try_with_render_app(next, fn(sub_app) {
    if sub_app.world().get_resource(fxaa_gpu_resources_resource_key) is None {
      sub_app
      .world()
      .insert_resource(fxaa_gpu_resources_resource_key, FxaaGpuResources())
    }
    sub_app
  })
}

///|
fn fxaa_bind_group_layout_descriptor() -> @render_resource.BindGroupLayoutDescriptor {
  let fragment = @wgpu.SHADER_STAGE_FRAGMENT.to_uint()
  @render_resource.BindGroupLayoutDescriptor::new("fxaa_bind_group_layout", [
    @render_resource.BindGroupLayoutEntry::new(
      0,
      fragment,
      TextureBinding(Float(true), D2, false),
    ),
    @render_resource.BindGroupLayoutEntry::new(
      1,
      fragment,
      SamplerBinding(Filtering),
    ),
  ])
}

///|
fn fxaa_pipeline_descriptor(
  format_raw : UInt,
  edge_threshold : FxaaSensitivity,
  edge_threshold_min : FxaaSensitivity,
) -> @render_resource.RenderPipelineDescriptor {
  let shader_defs : Array[@render_resource.ShaderDefVal] = [
    Flag("EDGE_THRESH_\{edge_threshold.get_str()}"),
    Flag("EDGE_THRESH_MIN_\{edge_threshold_min.get_str()}"),
  ]
  @render_resource.RenderPipelineDescriptor::RenderPipelineDescriptor()
  .with_label(Some("fxaa"))
  .with_layout([fxaa_bind_group_layout_descriptor()])
  .with_vertex(
    @render_resource.VertexState::new(
      Some(FXAA_SHADER_PATH),
      shader_defs,
      Some("fullscreen_vertex_shader"),
      [],
    ),
  )
  .with_primitive(
    @render_resource.PrimitiveState::PrimitiveState().with_cull_mode(None),
  )
  .with_multisample(@render_resource.MultisampleState::new(1U))
  .with_fragment(
    Some(
      @render_resource.FragmentState::new(
        Some(FXAA_SHADER_PATH),
        shader_defs,
        Some("fragment"),
        [
          Some(
            @render_resource.ColorTargetState::new(
              format_raw,
              @wgpu.COLOR_WRITE_MASK_ALL,
            ),
          ),
        ],
      ),
    ),
  )
}

///|
fn fxaa_pipeline_id(
  resources : FxaaGpuResources,
  pipeline_cache : @render_resource.PipelineCache,
  format_raw : UInt,
  edge_threshold : FxaaSensitivity,
  edge_threshold_min : FxaaSensitivity,
) -> @render_resource.CachedRenderPipelineId {
  for entry in resources.pipelines {
    if entry.format_raw == format_raw &&
      entry.edge_threshold == edge_threshold &&
      entry.edge_threshold_min == edge_threshold_min {
      return entry.pipeline_id
    }
  }
  let pipeline_id = pipeline_cache.queue_render_pipeline(
    fxaa_pipeline_descriptor(format_raw, edge_threshold, edge_threshold_min),
  )
  resources.pipelines.push({
    format_raw,
    edge_threshold,
    edge_threshold_min,
    pipeline_id,
  })
  pipeline_id
}

///|
pub fn draw_fxaa(
  world : @ecs.World,
  scene_texture_id : Int,
  fxaa : Fxaa,
) -> Bool {
  guard fxaa.enabled && scene_texture_id >= 0 else { return false }
  guard @render.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return false
  }
  guard tracked_pass.color_format_raw() is Some(format_raw) else {
    return false
  }
  guard world.get_resource(@render.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return false
  }
  guard world.get_resource(fxaa_gpu_resources_resource_key) is Some(resources) else {
    return false
  }
  let pipeline_id = fxaa_pipeline_id(
    resources,
    pipeline_cache,
    format_raw,
    fxaa.edge_threshold,
    fxaa.edge_threshold_min,
  )
  guard pipeline_cache.get_render_pipeline(pipeline_id) is Some(pipeline) else {
    return false
  }
  if resources.sampler is None {
    guard world.get_resource(@render.render_device_resource_key)
      is Some(render_device) else {
      return false
    }
    resources.sampler = Some(
      render_device.wgpu_device().create_sampler_linear_clamp(),
    )
  }
  guard resources.sampler is Some(sampler) else { return false }
  @render.execute_fxaa_pass(tracked_pass, scene_texture_id, pipeline, sampler) catch {
    _ => false
  }
}

///|
fn fxaa_camera_component_present(
  world : @ecs.World,
  entity : @core.Entity,
) -> Bool {
  try! world.contains_by_key(entity, @camera_camera.ecs_key_camera)
}

///|
pub fn fxaa_update_runtime_state(world : @ecs.World) -> Unit {
  let mut enabled_camera_count = 0
  world.for_each_component(ecs_key_fxaa, fn(entity, fxaa : Fxaa) {
    if fxaa_camera_component_present(world, entity) && fxaa.enabled {
      enabled_camera_count = enabled_camera_count + 1
    }
  })
  let current_state : FxaaRuntimeState? = world.get_resource(
    ecs_key_fxaa_runtime_state,
  )
  match current_state {
    Some(state) =>
      if state.enabled_camera_count != enabled_camera_count {
        world.insert_resource(ecs_key_fxaa_runtime_state, {
          enabled_camera_count,
        })
      }
    None =>
      world.insert_resource(ecs_key_fxaa_runtime_state, {
        enabled_camera_count,
      })
  }
}

///|
pub extend FxaaPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend FxaaRuntimeState with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend FxaaRuntimeState with Debug::{to_repr}

///|
pub extend FxaaRuntimeState with Eq::{not_equal, equal}
