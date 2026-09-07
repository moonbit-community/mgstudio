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
// Bevy source: `bevy/crates/bevy_anti_alias/src/taa/mod.rs`.

///|
pub type TemporalAntiAliasing = @post_process.TemporalAntiAliasing

///|
pub type TemporalJitter = @post_process.TemporalJitter

///|
pub type MipBias = @post_process.MipBias

///|
pub let ecs_key_temporal_anti_aliasing : @ecs.ComponentKey[TemporalAntiAliasing] = @post_process.ecs_key_temporal_anti_aliasing

///|
pub let ecs_key_temporal_jitter : @ecs.ComponentKey[TemporalJitter] = @post_process.ecs_key_temporal_jitter

///|
pub let ecs_key_mip_bias : @ecs.ComponentKey[MipBias] = @post_process.ecs_key_mip_bias

///|
const TEMPORAL_ANTI_ALIAS_PLUGIN_NAME : String = "mgstudio.anti_alias.taa.TemporalAntiAliasPlugin"

///|
const TAA_SHADER_PATH : String = "anti_alias/taa/taa.wgsl"

///|
priv struct TaaHistoryTextures {
  camera_key_hi : Int
  camera_key_lo : Int
  width : Int
  height : Int
  format_raw : UInt
  texture_0 : @wgpu.Texture
  view_0 : @wgpu.TextureView
  texture_1 : @wgpu.Texture
  view_1 : @wgpu.TextureView
  mut next_write_index : Int
}

///|
fn TaaHistoryTextures::release(self : TaaHistoryTextures) -> Unit {
  self.view_0.release()
  self.view_1.release()
  self.texture_0.release()
  self.texture_1.release()
}

///|
priv struct TaaPipelineEntry {
  format_raw : UInt
  tonemap : Bool
  reset : Bool
  pipeline_id : @render_resource.CachedRenderPipelineId
}

///|
priv struct TaaGpuResources {
  mut nearest_sampler : @wgpu.Sampler?
  mut linear_sampler : @wgpu.Sampler?
  histories : Array[TaaHistoryTextures]
  pipelines : Array[TaaPipelineEntry]
}

///|
fn TaaGpuResources::TaaGpuResources() -> TaaGpuResources {
  { nearest_sampler: None, linear_sampler: None, histories: [], pipelines: [], }
}

///|
fn TaaGpuResources::release(self : TaaGpuResources) -> Unit {
  if self.nearest_sampler is Some(sampler) {
    sampler.release()
    self.nearest_sampler = None
  }
  if self.linear_sampler is Some(sampler) {
    sampler.release()
    self.linear_sampler = None
  }
  for history in self.histories {
    history.release()
  }
  self.histories.clear()
  self.pipelines.clear()
}

///|
let taa_gpu_resources_resource_key : @ecs.ResourceKey[TaaGpuResources] = @ecs.register_resource(
  debug_name="mgstudio_anti_alias::TaaGpuResources",
  finalizer=fn(resources : TaaGpuResources) { resources.release() },
)

///|
pub struct TemporalAntiAliasPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn TemporalAntiAliasPlugin::TemporalAntiAliasPlugin() -> TemporalAntiAliasPlugin {
  TemporalAntiAliasPlugin::{ }
}

///|
pub struct TemporalAntiAliasRuntimeState {
  enabled_camera_count : Int
  reset_requested_count : Int
} derive(Eq, Debug)

///|
pub fn TemporalAntiAliasRuntimeState::TemporalAntiAliasRuntimeState() -> TemporalAntiAliasRuntimeState {
  { enabled_camera_count: 0, reset_requested_count: 0, }
}

///|
pub let ecs_key_temporal_anti_alias_runtime_state : @ecs.ResourceKey[
  TemporalAntiAliasRuntimeState,
] = @ecs.register_resource(debug_name="anti_alias.taa.runtime_state")

///|
pub impl @app.Resource for TemporalAntiAliasRuntimeState with fn resource() {
  ecs_key_temporal_anti_alias_runtime_state
}

///|
pub impl @app.Plugin for TemporalAntiAliasPlugin with fn name(_self) {
  TEMPORAL_ANTI_ALIAS_PLUGIN_NAME
}

///|
pub fn install_temporal_anti_alias_required_components() -> Unit {
  ignore(
    @ecs.component_metadata_builder(ecs_key_temporal_anti_aliasing)
    .require_with_if_missing(ecs_key_temporal_jitter, fn() { TemporalJitter() })
    .require_with_if_missing(ecs_key_mip_bias, fn() { MipBias() })
    .require_with_if_missing(@core_pipeline.ecs_key_depth_prepass, fn() {
      DepthPrepass()
    })
    .require_with_if_missing(@core_pipeline.ecs_key_motion_vector_prepass, fn() {
      MotionVectorPrepass()
    }),
  )
}

///|
pub impl @app.Plugin for TemporalAntiAliasPlugin with fn build(self, app) {
  install_temporal_anti_alias_required_components()
  register_embedded_wgsl_sources()
  temporal_anti_alias_plugin_with(app, self)
}

///|
pub fn temporal_anti_alias_plugin(
  app : @app.App[@ecs.World],
) -> @app.App[@ecs.World] {
  temporal_anti_alias_plugin_with(app, TemporalAntiAliasPlugin())
}

///|
pub fn temporal_anti_alias_plugin_with(
  app : @app.App[@ecs.World],
  _plugin : TemporalAntiAliasPlugin,
) -> @app.App[@ecs.World] {
  let next = app
    .init_resource(fn() {
      TemporalAntiAliasRuntimeState::TemporalAntiAliasRuntimeState()
    })
    .add_system(temporal_anti_alias_update_runtime_state)
    .add_system(prepare_taa_jitter)
  @render.try_with_render_app(next, fn(sub_app) {
    if sub_app.world().get_resource(taa_gpu_resources_resource_key) is None {
      sub_app
      .world()
      .insert_resource(taa_gpu_resources_resource_key, TaaGpuResources())
    }
    sub_app
  })
}

///|
fn temporal_anti_alias_camera_component_present(
  world : @ecs.World,
  entity : @core.Entity,
) -> Bool {
  try! world.contains_by_key(entity, @camera_camera.ecs_key_camera)
}

///|
pub fn temporal_anti_alias_update_runtime_state(world : @ecs.World) -> Unit {
  let mut enabled_camera_count = 0
  let mut reset_requested_count = 0
  let reset_entities : Array[@core.Entity] = []
  world.for_each_component(ecs_key_temporal_anti_aliasing, fn(
    entity,
    taa : TemporalAntiAliasing,
  ) {
    if temporal_anti_alias_camera_component_present(world, entity) {
      enabled_camera_count = enabled_camera_count + 1
      if taa.reset {
        reset_requested_count = reset_requested_count + 1
        reset_entities.push(entity)
      }
    }
  })
  for entity in reset_entities {
    try! world.set_by_key(
      entity,
      ecs_key_temporal_anti_aliasing,
      TemporalAntiAliasing::new(false),
    )
  }
  let next = TemporalAntiAliasRuntimeState::{
    enabled_camera_count,
    reset_requested_count,
  }
  let current : TemporalAntiAliasRuntimeState? = world.get_resource(
    ecs_key_temporal_anti_alias_runtime_state,
  )
  match current {
    Some(state) =>
      if state != next {
        world.insert_resource(ecs_key_temporal_anti_alias_runtime_state, next)
      }
    None =>
      world.insert_resource(ecs_key_temporal_anti_alias_runtime_state, next)
  }
}

///|
pub fn temporal_anti_alias_halton_offset(frame_count : Int) -> @math.Vec2 {
  // Bevy source: `bevy_anti_alias/src/taa/mod.rs::prepare_taa_jitter`.
  let halton_sequence = [
    @math.Vec2::new(0.0F, 0.0F),
    @math.Vec2::new(0.0F, -0.16666666F),
    @math.Vec2::new(-0.25F, 0.16666669F),
    @math.Vec2::new(0.25F, -0.3888889F),
    @math.Vec2::new(-0.375F, -0.055555552F),
    @math.Vec2::new(0.125F, 0.2777778F),
    @math.Vec2::new(-0.125F, -0.2777778F),
    @math.Vec2::new(0.375F, 0.055555582F),
  ]
  halton_sequence[frame_count % halton_sequence.length()]
}

///|
pub fn prepare_taa_jitter(world : @ecs.World) -> Unit {
  let frame_count = match
    world.get_resource(@frame_count.FrameCount::resource()) {
    Some(frame_count) => frame_count.value
    None => 0
  }
  let offset = temporal_anti_alias_halton_offset(frame_count)
  world.for_each_component(ecs_key_temporal_anti_aliasing, fn(entity, _taa) {
    let is_camera3d = try! world.contains_by_key(
      entity, @camera_components3d.ecs_key_camera3d,
    )
    let has_jitter = try! world.contains_by_key(entity, ecs_key_temporal_jitter)
    let has_depth_prepass = try! world.contains_by_key(
      entity, @core_pipeline.ecs_key_depth_prepass,
    )
    let has_motion_vector_prepass = try! world.contains_by_key(
      entity, @core_pipeline.ecs_key_motion_vector_prepass,
    )
    if is_camera3d &&
      has_jitter &&
      has_depth_prepass &&
      has_motion_vector_prepass {
      try! world.set_by_key(
        entity,
        ecs_key_temporal_jitter,
        TemporalJitter::new(offset),
      )
    }
  })
}

///|
fn taa_bind_group_layout_descriptor() -> @render_resource.BindGroupLayoutDescriptor {
  let fragment = @wgpu.SHADER_STAGE_FRAGMENT.to_uint()
  @render_resource.BindGroupLayoutDescriptor::new("taa_bind_group_layout", [
    @render_resource.BindGroupLayoutEntry::new(
      0,
      fragment,
      TextureBinding(Float(true), D2, false),
    ),
    @render_resource.BindGroupLayoutEntry::new(
      1,
      fragment,
      TextureBinding(Float(true), D2, false),
    ),
    @render_resource.BindGroupLayoutEntry::new(
      2,
      fragment,
      TextureBinding(Float(true), D2, false),
    ),
    @render_resource.BindGroupLayoutEntry::new(
      3,
      fragment,
      TextureBinding(Depth, D2, false),
    ),
    @render_resource.BindGroupLayoutEntry::new(
      4,
      fragment,
      SamplerBinding(NonFiltering),
    ),
    @render_resource.BindGroupLayoutEntry::new(
      5,
      fragment,
      SamplerBinding(Filtering),
    ),
  ])
}

///|
fn taa_pipeline_descriptor(
  format_raw : UInt,
  tonemap : Bool,
  reset : Bool,
) -> @render_resource.RenderPipelineDescriptor {
  let shader_defs : Array[@render_resource.ShaderDefVal] = []
  if tonemap {
    shader_defs.push(Flag("TONEMAP"))
  }
  if reset {
    shader_defs.push(Flag("RESET"))
  }
  let color_target = Some(
    @render_resource.ColorTargetState::new(
      format_raw,
      @wgpu.COLOR_WRITE_MASK_ALL,
    ),
  )
  @render_resource.RenderPipelineDescriptor::RenderPipelineDescriptor()
  .with_label(Some("taa_pipeline"))
  .with_layout([taa_bind_group_layout_descriptor()])
  .with_vertex(
    @render_resource.VertexState::new(
      Some(@fullscreen_vertex_shader.FULLSCREEN_SHADER_PATH),
      [],
      Some(@fullscreen_vertex_shader.FULLSCREEN_SHADER_ENTRY_POINT),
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
        Some(TAA_SHADER_PATH),
        shader_defs,
        Some("taa"),
        [color_target, color_target],
      ),
    ),
  )
}

///|
fn TaaGpuResources::pipeline_id(
  self : TaaGpuResources,
  pipeline_cache : @render_resource.PipelineCache,
  format_raw : UInt,
  tonemap : Bool,
  reset : Bool,
) -> @render_resource.CachedRenderPipelineId {
  for entry in self.pipelines {
    if entry.format_raw == format_raw &&
      entry.tonemap == tonemap &&
      entry.reset == reset {
      return entry.pipeline_id
    }
  }
  let pipeline_id = pipeline_cache.queue_render_pipeline(
    taa_pipeline_descriptor(format_raw, tonemap, reset),
  )
  self.pipelines.push({ format_raw, tonemap, reset, pipeline_id, })
  pipeline_id
}

///|
fn taa_create_history_texture(
  render_device : @render.RenderDevice,
  width : Int,
  height : Int,
  format_raw : UInt,
  label : String,
) -> (@wgpu.Texture, @wgpu.TextureView) {
  let format = @wgpu.TextureFormat::from_u32(format_raw)
  let texture = render_device
    .wgpu_device()
    .create_texture_u32(
      if width <= 0 {
        1U
      } else {
        width.reinterpret_as_uint()
      },
      if height <= 0 {
        1U
      } else {
        height.reinterpret_as_uint()
      },
      1U,
      @wgpu.TextureUsage::from_u64(
        @wgpu.TEXTURE_USAGE_TEXTURE_BINDING |
        @wgpu.TEXTURE_USAGE_RENDER_ATTACHMENT,
      ),
      @wgpu.TextureDimension::from_u32(@wgpu.TEXTURE_DIMENSION_2D),
      format,
      sample_count=1U,
    )
  texture.set_label(label)
  let view = texture.create_view_u32(
    format,
    @wgpu.TEXTURE_VIEW_DIMENSION_2D,
    @wgpu.TEXTURE_ASPECT_ALL,
    0U,
    1U,
    0U,
    1U,
  )
  view.set_label("\{label}_view")
  (texture, view)
}

///|
fn TaaGpuResources::history_get_or_create(
  self : TaaGpuResources,
  render_device : @render.RenderDevice,
  camera_key_hi : Int,
  camera_key_lo : Int,
  width : Int,
  height : Int,
  format_raw : UInt,
) -> (TaaHistoryTextures, Bool) {
  for history in self.histories {
    if history.camera_key_hi == camera_key_hi &&
      history.camera_key_lo == camera_key_lo &&
      history.width == width &&
      history.height == height &&
      history.format_raw == format_raw {
      return (history, false)
    }
  }
  let (texture_0, view_0) = taa_create_history_texture(
    render_device, width, height, format_raw, "taa_history_1_texture",
  )
  let (texture_1, view_1) = taa_create_history_texture(
    render_device, width, height, format_raw, "taa_history_2_texture",
  )
  let history = TaaHistoryTextures::{
    camera_key_hi,
    camera_key_lo,
    width,
    height,
    format_raw,
    texture_0,
    view_0,
    texture_1,
    view_1,
    next_write_index: 0,
  }
  self.histories.push(history)
  (history, true)
}

///|
pub fn draw_temporal_anti_aliasing(
  world : @ecs.World,
  camera_key_hi : Int,
  camera_key_lo : Int,
  scene_texture_id : Int,
  motion_vector_texture_id : Int,
  depth_texture_id : Int,
  reset : Bool,
  tonemap : Bool,
  view_width : Int,
  view_height : Int,
) -> Bool {
  guard scene_texture_id >= 0 &&
    motion_vector_texture_id >= 0 &&
    depth_texture_id >= 0 else {
    return false
  }
  guard @render.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return false
  }
  guard tracked_pass.color_format_raw() is Some(format_raw) else {
    return false
  }
  guard world.get_resource(@render.render_device_resource_key)
    is Some(render_device) else {
    return false
  }
  guard world.get_resource(@render.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return false
  }
  guard world.get_resource(taa_gpu_resources_resource_key) is Some(resources) else {
    return false
  }
  let (history, history_created) = resources.history_get_or_create(
    render_device, camera_key_hi, camera_key_lo, view_width, view_height, format_raw,
  )
  let pipeline_id = resources.pipeline_id(
    pipeline_cache,
    format_raw,
    tonemap,
    reset || history_created,
  )
  guard pipeline_cache.get_render_pipeline(pipeline_id) is Some(pipeline) else {
    return false
  }
  if resources.nearest_sampler is None {
    resources.nearest_sampler = Some(
      render_device.wgpu_device().create_sampler_nearest_clamp(),
    )
  }
  if resources.linear_sampler is None {
    resources.linear_sampler = Some(
      render_device.wgpu_device().create_sampler_linear_clamp(),
    )
  }
  guard resources.nearest_sampler is Some(nearest_sampler) else { return false }
  guard resources.linear_sampler is Some(linear_sampler) else { return false }
  let write_is_zero = history.next_write_index == 0
  let history_write_view = if write_is_zero {
    history.view_0
  } else {
    history.view_1
  }
  let history_read_view = if write_is_zero {
    history.view_1
  } else {
    history.view_0
  }
  let drew = @render.execute_temporal_anti_aliasing_pass(
    tracked_pass, scene_texture_id, motion_vector_texture_id, depth_texture_id, pipeline,
    nearest_sampler, linear_sampler, history_read_view, history_write_view,
  ) catch {
    _ => false
  }
  if drew {
    history.next_write_index = if write_is_zero { 1 } else { 0 }
  }
  drew
}

///|
pub extend TemporalAntiAliasPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend TemporalAntiAliasRuntimeState with @Milky2018/mgstudio/app.Resource::{
  resource,
}

///|
pub extend TemporalAntiAliasRuntimeState with Debug::{to_repr}

///|
pub extend TemporalAntiAliasRuntimeState with Eq::{not_equal, equal}
