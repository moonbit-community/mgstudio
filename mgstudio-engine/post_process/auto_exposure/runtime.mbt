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
// Bevy source: `bevy/crates/bevy_post_process/src/auto_exposure/mod.rs`,
// `buffers.rs`, and `pipeline.rs`.
const AUTO_EXPOSURE_SHADER_PATH : String = "post_process/auto_exposure/auto_exposure.wgsl"

///|
const AUTO_EXPOSURE_SETTINGS_BUFFER_SIZE : UInt64 = 32UL

///|
const AUTO_EXPOSURE_CURVE_EXTENTS_BUFFER_SIZE : UInt64 = 16UL

///|
const AUTO_EXPOSURE_STATE_BUFFER_SIZE : UInt64 = 4UL

///|
const AUTO_EXPOSURE_HISTOGRAM_BUFFER_SIZE : UInt64 = 256UL

///|
const AUTO_EXPOSURE_CURVE_LUT_WIDTH : Int = 256

///|
pub struct ViewAutoExposurePipeline {
  histogram_pipeline : @render_resource.CachedComputePipelineId
  mean_luminance_pipeline : @render_resource.CachedComputePipelineId
}

///|
pub fn ViewAutoExposurePipeline::new(
  histogram_pipeline : @render_resource.CachedComputePipelineId,
  mean_luminance_pipeline : @render_resource.CachedComputePipelineId,
) -> ViewAutoExposurePipeline {
  { histogram_pipeline, mean_luminance_pipeline, }
}

///|
pub let ecs_key_view_auto_exposure_pipeline : @ecs.ComponentKey[
  ViewAutoExposurePipeline,
] = @ecs.register_component(
  debug_name="mgstudio_post_process::auto_exposure::ViewAutoExposurePipeline",
)

///|
pub impl @ecs.Component for ViewAutoExposurePipeline with fn component() {
  ecs_key_view_auto_exposure_pipeline
}

///|
priv struct AutoExposureViewBuffers {
  settings : @wgpu.Buffer
  state : @wgpu.Buffer
  curve_extents : @wgpu.Buffer
  curve_texture : @wgpu.Texture
  curve_view : @wgpu.TextureView
}

///|
fn AutoExposureViewBuffers::release(self : AutoExposureViewBuffers) -> Unit {
  self.curve_view.release()
  self.curve_texture.release()
  self.curve_extents.release()
  self.state.release()
  self.settings.release()
}

///|
let ecs_key_auto_exposure_view_buffers : @ecs.ComponentKey[
  AutoExposureViewBuffers,
] = @ecs.register_component(
  debug_name="mgstudio_post_process::auto_exposure::AutoExposureViewBuffers",
  finalizer=fn(buffers : AutoExposureViewBuffers) { buffers.release() },
)

///|
priv struct AutoExposureGpuResources {
  layout : @render_resource.BindGroupLayoutDescriptor
  histogram : @wgpu.Buffer
  fallback_mask_texture : @wgpu.Texture
  fallback_mask_view : @wgpu.TextureView
  mut histogram_pipeline : @render_resource.CachedComputePipelineId?
  mut average_pipeline : @render_resource.CachedComputePipelineId?
}

///|
fn AutoExposureGpuResources::release(self : AutoExposureGpuResources) -> Unit {
  self.fallback_mask_view.release()
  self.fallback_mask_texture.release()
  self.histogram.release()
}

///|
let ecs_key_auto_exposure_gpu_resources : @ecs.ResourceKey[
  AutoExposureGpuResources,
] = @ecs.register_resource(
  debug_name="mgstudio_post_process::auto_exposure::AutoExposureGpuResources",
  finalizer=fn(resources : AutoExposureGpuResources) { resources.release() },
)

///|
fn auto_exposure_layout() -> @render_resource.BindGroupLayoutDescriptor {
  let compute = @wgpu.SHADER_STAGE_COMPUTE.to_uint()
  @render_resource.BindGroupLayoutDescriptor::new(
    "compute histogram bind group",
    [
      @render_resource.BindGroupLayoutEntry::new(
        0,
        compute,
        BufferBinding(Uniform, false, 16UL),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        1,
        compute,
        BufferBinding(Uniform, false, AUTO_EXPOSURE_SETTINGS_BUFFER_SIZE),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        2,
        compute,
        TextureBinding(Float(false), D2, false),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        3,
        compute,
        TextureBinding(Float(false), D2, false),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        4,
        compute,
        TextureBinding(Float(false), D1, false),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        5,
        compute,
        BufferBinding(Uniform, false, AUTO_EXPOSURE_CURVE_EXTENTS_BUFFER_SIZE),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        6,
        compute,
        BufferBinding(
          Storage(false),
          false,
          AUTO_EXPOSURE_HISTOGRAM_BUFFER_SIZE,
        ),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        7,
        compute,
        BufferBinding(Storage(false), false, AUTO_EXPOSURE_STATE_BUFFER_SIZE),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        8,
        compute,
        BufferBinding(
          Storage(false),
          true,
          @render_view.VIEW_UNIFORM_SIZE_BYTES.to_uint64(),
        ),
      ),
    ],
  )
}

///|
fn auto_exposure_pipeline_descriptor(
  layout : @render_resource.BindGroupLayoutDescriptor,
  entry_point : String,
) -> @render_resource.ComputePipelineDescriptor {
  @render_resource.ComputePipelineDescriptor::ComputePipelineDescriptor()
  .with_label(Some("luminance compute pipeline"))
  .with_layout([layout])
  .with_shader(Some(AUTO_EXPOSURE_SHADER_PATH))
  .with_entry_point(Some(entry_point))
}

///|
fn auto_exposure_create_texture_1d(
  device : @wgpu.Device,
  width : Int,
) -> (@wgpu.Texture, @wgpu.TextureView) {
  let texture = device.create_texture_u32(
    width.reinterpret_as_uint(),
    1U,
    1U,
    @wgpu.TextureUsage::from_u64(
      @wgpu.TEXTURE_USAGE_TEXTURE_BINDING | @wgpu.TEXTURE_USAGE_COPY_DST,
    ),
    @wgpu.TextureDimension::from_u32(@wgpu.TEXTURE_DIMENSION_1D),
    @wgpu.TextureFormat::from_u32(@wgpu.TEXTURE_FORMAT_R8_UNORM),
  )
  let view = texture.create_view_u32(
    @wgpu.TextureFormat::from_u32(@wgpu.TEXTURE_FORMAT_R8_UNORM),
    @wgpu.TEXTURE_VIEW_DIMENSION_1D,
    @wgpu.TEXTURE_ASPECT_ALL,
    0U,
    1U,
    0U,
    1U,
  )
  (texture, view)
}

///|
fn auto_exposure_create_fallback_mask(
  device : @wgpu.Device,
  queue : @wgpu.Queue,
) -> (@wgpu.Texture, @wgpu.TextureView) {
  let texture = device.create_texture_u32(
    1U,
    1U,
    1U,
    @wgpu.TextureUsage::from_u64(
      @wgpu.TEXTURE_USAGE_TEXTURE_BINDING | @wgpu.TEXTURE_USAGE_COPY_DST,
    ),
    @wgpu.TextureDimension::from_u32(@wgpu.TEXTURE_DIMENSION_2D),
    @wgpu.TextureFormat::from_u32(@wgpu.TEXTURE_FORMAT_R8_UNORM),
  )
  let view = texture.create_view()
  auto_exposure_write_texture(
    queue,
    texture,
    Bytes::from_array([(255).to_byte()]),
    1,
  )
  (texture, view)
}

///|
fn auto_exposure_write_texture(
  queue : @wgpu.Queue,
  texture : @wgpu.Texture,
  bytes : Bytes,
  width : Int,
) -> Unit {
  let info = @wgpu_c.texel_copy_texture_info_new(
    texture.raw_handle(),
    0U,
    0U,
    0U,
    0U,
  )
  let layout = @wgpu_c.texel_copy_buffer_layout_new(
    0UL,
    width.reinterpret_as_uint(),
    1U,
  )
  let extent = @wgpu_c.extent3d_new(width.reinterpret_as_uint(), 1U, 1U)
  queue.write_texture_ptr(
    info,
    bytes,
    layout,
    extent,
    data_size=bytes.length().to_uint64(),
  )
  @wgpu_c.extent3d_free(extent)
  @wgpu_c.texel_copy_buffer_layout_free(layout)
  @wgpu_c.texel_copy_texture_info_free(info)
}

///|
fn auto_exposure_resources_or_init(
  world : @ecs.World,
) -> AutoExposureGpuResources? {
  if world.get_resource(ecs_key_auto_exposure_gpu_resources) is None {
    guard world.get_resource(@render.render_device_resource_key)
      is Some(render_device) else {
      return None
    }
    guard world.get_resource(@render.render_queue_resource_key)
      is Some(render_queue) else {
      return None
    }
    let device = render_device.wgpu_device()
    let queue = render_queue.wgpu_queue()
    let histogram = device.create_buffer(
      size=AUTO_EXPOSURE_HISTOGRAM_BUFFER_SIZE,
      usage=@wgpu.BufferUsage::from_u64(
        @wgpu.BUFFER_USAGE_STORAGE | @wgpu.BUFFER_USAGE_COPY_DST,
      ),
    )
    queue.write_buffer(
      histogram,
      0UL,
      Bytes::makei(AUTO_EXPOSURE_HISTOGRAM_BUFFER_SIZE.to_int(), _ => 0),
    )
    let (fallback_mask_texture, fallback_mask_view) = auto_exposure_create_fallback_mask(
      device, queue,
    )
    world.insert_resource(ecs_key_auto_exposure_gpu_resources, {
      layout: auto_exposure_layout(),
      histogram,
      fallback_mask_texture,
      fallback_mask_view,
      histogram_pipeline: None,
      average_pipeline: None,
    })
  }
  world.get_resource(ecs_key_auto_exposure_gpu_resources)
}

///|
fn auto_exposure_push_u32(out : Array[Byte], value : UInt) -> Unit {
  out.push((value & 0xFFU).to_byte())
  out.push(((value >> 8) & 0xFFU).to_byte())
  out.push(((value >> 16) & 0xFFU).to_byte())
  out.push(((value >> 24) & 0xFFU).to_byte())
}

///|
fn auto_exposure_f32_bytes(values : Array[Float]) -> Bytes {
  let out : Array[Byte] = []
  for value in values {
    auto_exposure_push_u32(out, value.reinterpret_as_uint())
  }
  Bytes::from_array(out)
}

///|
fn auto_exposure_settings_bytes(settings : AutoExposure) -> Bytes {
  let range = settings.max_ev100 - settings.min_ev100
  auto_exposure_f32_bytes([
    settings.min_ev100,
    1.0F / range,
    range,
    settings.low_percent,
    settings.high_percent,
    settings.speed_brighten,
    settings.speed_darken,
    settings.exponential_transition_distance,
  ])
}

///|
fn auto_exposure_curve_data(
  world : @ecs.World,
  settings : AutoExposure,
) -> (Bytes, Float, Float, Float, Float) {
  let source_world = @render.render_source_world(world)
  let key : @ecs.ResourceKey[@asset.Assets[AutoExposureCompensationCurve]] = @asset.assets_resource_key()
  guard settings.compensation_curve is Some(handle) else {
    return (
      Bytes::makei(AUTO_EXPOSURE_CURVE_LUT_WIDTH, _ => 0),
      0.0F,
      0.0F,
      0.0F,
      0.0F,
    )
  }
  guard source_world.get_resource(key) is Some(curves) else {
    return (
      Bytes::makei(AUTO_EXPOSURE_CURVE_LUT_WIDTH, _ => 0),
      0.0F,
      0.0F,
      0.0F,
      0.0F,
    )
  }
  match curves.get(handle) {
    Some(curve) =>
      (
        curve.lut,
        curve.min_log_lum,
        curve.max_log_lum,
        curve.min_compensation,
        curve.max_compensation,
      )
    None =>
      (
        Bytes::makei(AUTO_EXPOSURE_CURVE_LUT_WIDTH, _ => 0),
        0.0F,
        0.0F,
        0.0F,
        0.0F,
      )
  }
}

///|
fn auto_exposure_curve_extents_bytes(
  min_log_lum : Float,
  max_log_lum : Float,
  min_compensation : Float,
  max_compensation : Float,
) -> Bytes {
  let range = max_log_lum - min_log_lum
  auto_exposure_f32_bytes([
    min_log_lum,
    if range <= 0.0F {
      0.0F
    } else {
      1.0F / range
    },
    min_compensation,
    max_compensation - min_compensation,
  ])
}

///|
fn auto_exposure_view_buffers_or_init(
  world : @ecs.World,
  view_entity : @core.Entity,
  settings : AutoExposure,
) -> AutoExposureViewBuffers? {
  guard world.is_alive(view_entity) else { return None }
  guard world.get_resource(@render.render_device_resource_key)
    is Some(render_device) else {
    return None
  }
  guard world.get_resource(@render.render_queue_resource_key)
    is Some(render_queue) else {
    return None
  }
  let device = render_device.wgpu_device()
  let queue = render_queue.wgpu_queue()
  if (try! world.get_by_key(view_entity, ecs_key_auto_exposure_view_buffers))
    is None {
    let settings_buffer = device.create_buffer(
      size=AUTO_EXPOSURE_SETTINGS_BUFFER_SIZE,
      usage=@wgpu.BufferUsage::from_u64(
        @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
      ),
    )
    let state = device.create_buffer(
      size=AUTO_EXPOSURE_STATE_BUFFER_SIZE,
      usage=@wgpu.BufferUsage::from_u64(
        @wgpu.BUFFER_USAGE_STORAGE | @wgpu.BUFFER_USAGE_COPY_DST,
      ),
    )
    let curve_extents = device.create_buffer(
      size=AUTO_EXPOSURE_CURVE_EXTENTS_BUFFER_SIZE,
      usage=@wgpu.BufferUsage::from_u64(
        @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
      ),
    )
    let (curve_texture, curve_view) = auto_exposure_create_texture_1d(
      device,
      AUTO_EXPOSURE_CURVE_LUT_WIDTH,
    )
    let initial = 0.0F.max(settings.min_ev100).min(settings.max_ev100)
    queue.write_buffer(state, 0UL, auto_exposure_f32_bytes([initial]))
    try! world.set_by_key(view_entity, ecs_key_auto_exposure_view_buffers, {
      settings: settings_buffer,
      state,
      curve_extents,
      curve_texture,
      curve_view,
    })
  }
  guard (try! world.get_by_key(view_entity, ecs_key_auto_exposure_view_buffers))
    is Some(buffers) else {
    return None
  }
  queue.write_buffer(
    buffers.settings,
    0UL,
    auto_exposure_settings_bytes(settings),
  )
  let (lut, min_log_lum, max_log_lum, min_compensation, max_compensation) = auto_exposure_curve_data(
    world, settings,
  )
  let upload = Bytes::makei(AUTO_EXPOSURE_CURVE_LUT_WIDTH, index => {
    lut.get(index).unwrap_or((0).to_byte())
  })
  auto_exposure_write_texture(
    queue,
    buffers.curve_texture,
    upload,
    AUTO_EXPOSURE_CURVE_LUT_WIDTH,
  )
  queue.write_buffer(
    buffers.curve_extents,
    0UL,
    auto_exposure_curve_extents_bytes(
      min_log_lum, max_log_lum, min_compensation, max_compensation,
    ),
  )
  Some(buffers)
}

///|
pub fn prepare_view_auto_exposure(
  world : @ecs.World,
  view_entity : @core.Entity,
  settings : AutoExposure,
) -> Unit {
  guard auto_exposure_resources_or_init(world) is Some(resources) else {
    return
  }
  guard world.get_resource(@render.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return
  }
  if resources.histogram_pipeline is None {
    resources.histogram_pipeline = Some(
      pipeline_cache.queue_compute_pipeline(
        auto_exposure_pipeline_descriptor(resources.layout, "compute_histogram"),
      ),
    )
  }
  if resources.average_pipeline is None {
    resources.average_pipeline = Some(
      pipeline_cache.queue_compute_pipeline(
        auto_exposure_pipeline_descriptor(resources.layout, "compute_average"),
      ),
    )
  }
  guard resources.histogram_pipeline is Some(histogram_pipeline) &&
    resources.average_pipeline is Some(mean_luminance_pipeline) else {
    return
  }
  ignore(auto_exposure_view_buffers_or_init(world, view_entity, settings))
  try! world.set_by_key(
    view_entity,
    ecs_key_view_auto_exposure_pipeline,
    ViewAutoExposurePipeline::new(histogram_pipeline, mean_luminance_pipeline),
  )
}

///|
fn auto_exposure_mask_view(
  world : @ecs.World,
  settings : AutoExposure,
  fallback : @wgpu.TextureView,
) -> @wgpu.TextureView {
  guard settings.metering_mask is Some(handle) else { return fallback }
  let key : @ecs.ResourceKey[@render.RenderAssets[@render_texture.GpuImage]] = @render.RenderAssets::resource()
  guard world.get_resource(key) is Some(images) else { return fallback }
  guard images.get(handle.id()) is Some(image) else { return fallback }
  image.view().unwrap_or(fallback)
}

///|
pub fn draw_auto_exposure(
  world : @ecs.World,
  view_entity : @core.Entity,
  scene_texture_id : Int,
  settings : AutoExposure,
  view_width : Int,
  view_height : Int,
) -> Bool {
  guard scene_texture_id >= 0 else { return false }
  guard world.get_resource(ecs_key_auto_exposure_gpu_resources)
    is Some(resources) else {
    return false
  }
  guard (try! world.get_by_key(view_entity, ecs_key_view_auto_exposure_pipeline))
    is Some(view_pipeline) else {
    return false
  }
  guard (try! world.get_by_key(view_entity, ecs_key_auto_exposure_view_buffers))
    is Some(buffers) else {
    return false
  }
  guard world.get_resource(@render.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return false
  }
  guard pipeline_cache.get_compute_pipeline(view_pipeline.histogram_pipeline)
    is Some(histogram_pipeline) else {
    return false
  }
  guard pipeline_cache.get_compute_pipeline(
      view_pipeline.mean_luminance_pipeline,
    )
    is Some(average_pipeline) else {
    return false
  }
  guard world.get_resource(@render.GlobalsBuffer::resource()) is Some(globals) &&
    globals.binding() is Some(globals_buffer) else {
    return false
  }
  guard world.get_resource(@render_view.ViewUniforms::resource())
    is Some(view_uniforms) &&
    view_uniforms.binding() is Some(view_uniform_buffer) else {
    return false
  }
  guard (try! world.get_by_key(
      view_entity, @render_view.ecs_key_view_uniform_offset,
    ))
    is Some(view_uniform_offset) else {
    return false
  }
  let mask_view = auto_exposure_mask_view(
    world,
    settings,
    resources.fallback_mask_view,
  )
  guard @render.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return false
  }
  @render.execute_auto_exposure_pass(
    tracked_pass,
    scene_texture_id,
    histogram_pipeline,
    average_pipeline,
    globals_buffer,
    buffers.settings,
    mask_view,
    buffers.curve_view,
    buffers.curve_extents,
    resources.histogram,
    buffers.state,
    view_uniform_buffer,
    view_uniform_offset.offset(),
    view_width,
    view_height,
  ) catch {
    _ => false
  }
}

///|
pub struct AutoExposurePlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn AutoExposurePlugin::AutoExposurePlugin() -> AutoExposurePlugin {
  AutoExposurePlugin::{ }
}

///|
pub impl @app.Plugin for AutoExposurePlugin with fn name(_self) {
  "mgstudio.post_process.auto_exposure.AutoExposurePlugin"
}

///|
pub impl @app.Plugin for AutoExposurePlugin with fn build(_self, app) {
  @shader_source.load_embedded_shader_source(
    AUTO_EXPOSURE_SHADER_PATH,
    auto_exposure_wgsl_source,
  )
  @render.try_with_render_app(app, fn(render_app) {
    ignore(auto_exposure_resources_or_init(render_app.world()))
    render_app
  })
}

///|
pub extend AutoExposurePlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend ViewAutoExposurePipeline with @Milky2018/mgstudio/ecs.Component::{
  component,
}
