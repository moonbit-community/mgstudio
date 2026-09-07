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
// Bevy source: `bevy/crates/bevy_anti_alias/src/contrast_adaptive_sharpening/mod.rs`.

///|
pub const CAS_RUNTIME_SUPPORTED : Bool = true

///|
const CAS_PLUGIN_NAME : String = "mgstudio.anti_alias.contrast_adaptive_sharpening.CasPlugin"

///|
const CAS_SHADER_PATH : String = "anti_alias/contrast_adaptive_sharpening/robust_contrast_adaptive_sharpening.wgsl"

///|
const CAS_UNIFORM_BUFFER_SIZE : UInt64 = 16UL

///|
priv struct CasPipelineEntry {
  format_raw : UInt
  denoise : Bool
  pipeline_id : @render_resource.CachedRenderPipelineId
}

///|
priv struct CasGpuResources {
  mut sampler : @wgpu.Sampler?
  mut uniform_buffer : @wgpu.Buffer?
  pipelines : Array[CasPipelineEntry]
}

///|
fn CasGpuResources::CasGpuResources() -> CasGpuResources {
  { sampler: None, uniform_buffer: None, pipelines: [], }
}

///|
fn CasGpuResources::release(self : CasGpuResources) -> Unit {
  if self.sampler is Some(sampler) {
    sampler.release()
    self.sampler = None
  }
  if self.uniform_buffer is Some(buffer) {
    buffer.release()
    self.uniform_buffer = None
  }
  self.pipelines.clear()
}

///|
let cas_gpu_resources_resource_key : @ecs.ResourceKey[CasGpuResources] = @ecs.register_resource(
  debug_name="mgstudio_anti_alias::CasGpuResources",
  finalizer=fn(resources : CasGpuResources) { resources.release() },
)

///|
pub struct CasPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn CasPlugin::CasPlugin() -> CasPlugin {
  CasPlugin::{ }
}

///|
pub struct ContrastAdaptiveSharpening {
  enabled : Bool
  sharpening_strength : Float
  denoise : Bool
} derive(Eq, Debug)

///|
pub fn ContrastAdaptiveSharpening::ContrastAdaptiveSharpening() -> ContrastAdaptiveSharpening {
  { enabled: true, sharpening_strength: 0.6, denoise: false, }
}

///|
pub fn ContrastAdaptiveSharpening::with_enabled(
  self : ContrastAdaptiveSharpening,
  enabled : Bool,
) -> ContrastAdaptiveSharpening {
  if self.enabled == enabled {
    self
  } else {
    { ..self, enabled, }
  }
}

///|
pub fn ContrastAdaptiveSharpening::with_sharpening_strength(
  self : ContrastAdaptiveSharpening,
  sharpening_strength : Float,
) -> ContrastAdaptiveSharpening {
  if self.sharpening_strength == sharpening_strength {
    self
  } else {
    { ..self, sharpening_strength, }
  }
}

///|
pub fn ContrastAdaptiveSharpening::with_denoise(
  self : ContrastAdaptiveSharpening,
  denoise : Bool,
) -> ContrastAdaptiveSharpening {
  if self.denoise == denoise {
    self
  } else {
    { ..self, denoise, }
  }
}

///|
pub struct DenoiseCas {
  enabled : Bool
} derive(Eq, Debug)

///|
pub fn DenoiseCas::DenoiseCas() -> DenoiseCas {
  { enabled: false, }
}

///|
pub struct CasUniform {
  sharpness : Float
} derive(Eq, Debug)

///|
pub fn CasUniform::CasUniform() -> CasUniform {
  { sharpness: 0.0, }
}

///|
let ecs_key_contrast_adaptive_sharpening : @ecs.ComponentKey[
  ContrastAdaptiveSharpening,
] = @ecs.register_component(
  debug_name="mgstudio_anti_alias::ContrastAdaptiveSharpening",
)

///|
let ecs_key_denoise_cas : @ecs.ComponentKey[DenoiseCas] = @ecs.register_component(
  debug_name="mgstudio_anti_alias::DenoiseCas",
)

///|
let ecs_key_cas_uniform : @ecs.ComponentKey[CasUniform] = @ecs.register_component(
  debug_name="mgstudio_anti_alias::CasUniform",
)

///|
pub impl @ecs.Component for ContrastAdaptiveSharpening with fn component() {
  ecs_key_contrast_adaptive_sharpening
}

///|
pub impl @ecs.Component for DenoiseCas with fn component() {
  ecs_key_denoise_cas
}

///|
pub impl @ecs.Component for CasUniform with fn component() {
  ecs_key_cas_uniform
}

///|
pub struct CasRuntimeState {
  enabled_camera_count : Int
  active_camera_count : Int
  denoise_camera_count : Int
} derive(Eq, Debug)

///|
pub fn CasRuntimeState::CasRuntimeState() -> CasRuntimeState {
  { enabled_camera_count: 0, active_camera_count: 0, denoise_camera_count: 0, }
}

///|
pub let ecs_key_cas_runtime_state : @ecs.ResourceKey[CasRuntimeState] = @ecs.register_resource(
  debug_name="anti_alias.cas.runtime_state",
)

///|
priv struct CasCameraComponentPresence {
  contains : (@ecs.World, @core.Entity) -> Bool
}

///|
let cas_camera_component_presence_key : @ecs.ResourceKey[
  CasCameraComponentPresence,
] = @ecs.register_resource(
  debug_name="anti_alias.cas.camera_component_presence",
)

///|
pub fn[T] cas_register_camera_component_key(
  world : @ecs.World,
  key : @ecs.ComponentKey[T],
) -> Unit {
  world.insert_resource(cas_camera_component_presence_key, {
    contains: fn(target_world, entity) {
      try! target_world.contains_by_key(entity, key)
    },
  })
}

///|
pub impl @app.Resource for CasRuntimeState with fn resource() {
  ecs_key_cas_runtime_state
}

///|
pub impl @app.Plugin for CasPlugin with fn name(_self) {
  CAS_PLUGIN_NAME
}

///|
pub impl @app.Plugin for CasPlugin with fn build(self, app) {
  register_embedded_wgsl_sources()
  cas_plugin_with(app, self)
}

///|
pub fn cas_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  cas_plugin_with(app, CasPlugin())
}

///|
pub fn cas_plugin_with(
  app : @app.App[@ecs.World],
  _plugin : CasPlugin,
) -> @app.App[@ecs.World] {
  let next = app
    .init_resource(fn() { CasRuntimeState::CasRuntimeState() })
    .add_system(cas_update_runtime_state)
  @render.try_with_render_app(next, fn(sub_app) {
    if sub_app.world().get_resource(cas_gpu_resources_resource_key) is None {
      sub_app
      .world()
      .insert_resource(cas_gpu_resources_resource_key, CasGpuResources())
    }
    sub_app
  })
}

///|
fn cas_bind_group_layout_descriptor() -> @render_resource.BindGroupLayoutDescriptor {
  let fragment = @wgpu.SHADER_STAGE_FRAGMENT.to_uint()
  @render_resource.BindGroupLayoutDescriptor::new("cas_bind_group_layout", [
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
    @render_resource.BindGroupLayoutEntry::new(
      2,
      fragment,
      BufferBinding(Uniform, false, CAS_UNIFORM_BUFFER_SIZE),
    ),
  ])
}

///|
fn cas_pipeline_descriptor(
  format_raw : UInt,
  denoise : Bool,
) -> @render_resource.RenderPipelineDescriptor {
  let shader_defs : Array[@render_resource.ShaderDefVal] = if denoise {
    [Flag("RCAS_DENOISE")]
  } else {
    []
  }
  @render_resource.RenderPipelineDescriptor::RenderPipelineDescriptor()
  .with_label(Some(if denoise { "cas_denoise" } else { "cas" }))
  .with_layout([cas_bind_group_layout_descriptor()])
  .with_vertex(
    @render_resource.VertexState::new(
      Some(CAS_SHADER_PATH),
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
        Some(CAS_SHADER_PATH),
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
fn cas_pipeline_id(
  resources : CasGpuResources,
  pipeline_cache : @render_resource.PipelineCache,
  format_raw : UInt,
  denoise : Bool,
) -> @render_resource.CachedRenderPipelineId {
  for entry in resources.pipelines {
    if entry.format_raw == format_raw && entry.denoise == denoise {
      return entry.pipeline_id
    }
  }
  let pipeline_id = pipeline_cache.queue_render_pipeline(
    cas_pipeline_descriptor(format_raw, denoise),
  )
  resources.pipelines.push({ format_raw, denoise, pipeline_id, })
  pipeline_id
}

///|
fn cas_gpu_resources_ready(
  world : @ecs.World,
  resources : CasGpuResources,
) -> Bool {
  guard world.get_resource(@render.render_device_resource_key)
    is Some(render_device) else {
    return false
  }
  if resources.sampler is None {
    resources.sampler = Some(
      render_device.wgpu_device().create_sampler_nearest_clamp(),
    )
  }
  if resources.uniform_buffer is None {
    resources.uniform_buffer = Some(
      render_device
      .wgpu_device()
      .create_buffer(
        size=CAS_UNIFORM_BUFFER_SIZE,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      ),
    )
  }
  resources.sampler is Some(_) && resources.uniform_buffer is Some(_)
}

///|
fn cas_uniform_bytes(sharpness : Float) -> Bytes {
  let clamped = if sharpness < 0.0F {
    0.0F
  } else if sharpness > 1.0F {
    1.0F
  } else {
    sharpness
  }
  let bits = clamped.reinterpret_as_uint()
  Bytes::from_array([
    (bits & 0xFFU).reinterpret_as_int().to_byte(),
    ((bits >> 8) & 0xFFU).reinterpret_as_int().to_byte(),
    ((bits >> 16) & 0xFFU).reinterpret_as_int().to_byte(),
    ((bits >> 24) & 0xFFU).reinterpret_as_int().to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
  ])
}

///|
pub fn draw_contrast_adaptive_sharpening(
  world : @ecs.World,
  scene_texture_id : Int,
  sharpness : Float,
  denoise : Bool,
) -> Bool {
  guard scene_texture_id >= 0 else { return false }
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
  guard world.get_resource(cas_gpu_resources_resource_key) is Some(resources) else {
    return false
  }
  let pipeline_id = cas_pipeline_id(
    resources, pipeline_cache, format_raw, denoise,
  )
  guard pipeline_cache.get_render_pipeline(pipeline_id) is Some(pipeline) else {
    return false
  }
  guard cas_gpu_resources_ready(world, resources) else { return false }
  guard resources.sampler is Some(sampler) else { return false }
  guard resources.uniform_buffer is Some(uniform_buffer) else { return false }
  guard world.get_resource(@render.render_queue_resource_key)
    is Some(render_queue) else {
    return false
  }
  render_queue
  .wgpu_queue()
  .write_buffer(uniform_buffer, 0UL, cas_uniform_bytes(sharpness))
  @render.execute_contrast_adaptive_sharpening_pass(
    tracked_pass, scene_texture_id, pipeline, sampler, uniform_buffer,
  ) catch {
    _ => false
  }
}

///|
fn cas_camera_component_present(
  world : @ecs.World,
  entity : @core.Entity,
) -> Bool {
  guard world.get_resource(cas_camera_component_presence_key) is Some(presence) else {
    return false
  }
  (presence.contains)(world, entity)
}

///|
pub fn cas_update_runtime_state(world : @ecs.World) -> Unit {
  let mut enabled_camera_count = 0
  let mut active_camera_count = 0
  let mut denoise_camera_count = 0
  world.for_each_component(ecs_key_contrast_adaptive_sharpening, fn(
    entity,
    cas : ContrastAdaptiveSharpening,
  ) {
    if cas_camera_component_present(world, entity) {
      enabled_camera_count = enabled_camera_count + 1
      if cas.enabled && cas.sharpening_strength > 0.0 {
        active_camera_count = active_camera_count + 1
      }
      if cas.denoise {
        denoise_camera_count = denoise_camera_count + 1
      }
    }
  })
  let next = CasRuntimeState::{
    enabled_camera_count,
    active_camera_count,
    denoise_camera_count,
  }
  let current : CasRuntimeState? = world.get_resource(ecs_key_cas_runtime_state)
  match current {
    Some(state) =>
      if state != next {
        world.insert_resource(ecs_key_cas_runtime_state, next)
      }
    None => world.insert_resource(ecs_key_cas_runtime_state, next)
  }
}

///|
pub extend CasPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend CasRuntimeState with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend CasRuntimeState with Debug::{to_repr}

///|
pub extend CasRuntimeState with Eq::{not_equal, equal}

///|
pub extend CasUniform with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend CasUniform with Debug::{to_repr}

///|
pub extend CasUniform with Eq::{not_equal, equal}

///|
pub extend ContrastAdaptiveSharpening with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend ContrastAdaptiveSharpening with Debug::{to_repr}

///|
pub extend ContrastAdaptiveSharpening with Eq::{not_equal, equal}

///|
pub extend DenoiseCas with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend DenoiseCas with Debug::{to_repr}

///|
pub extend DenoiseCas with Eq::{not_equal, equal}
