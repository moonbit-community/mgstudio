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
// Bevy source: `bevy/crates/bevy_post_process/src/bloom/mod.rs` and its
// downsampling/upsampling pipeline owners.
const BLOOM_SHADER_PATH : String = "post_process/bloom/bloom.wgsl"

///|
const BLOOM_TEXTURE_FORMAT_RAW : UInt = @wgpu.TEXTURE_FORMAT_RG11_B10_UFLOAT

///|
const BLOOM_UNIFORM_SIZE : UInt64 = 48UL

///|
priv struct BloomPipelineEntry {
  signature : String
  pipeline_id : @render_resource.CachedRenderPipelineId
}

///|
priv struct BloomViewResources {
  texture_id : @render_resource.TextureId
  mip_views : Array[@wgpu.TextureView]
  uniform_buffer : @wgpu.Buffer
  mip_count : Int
  width : Int
  height : Int
}

///|
fn BloomViewResources::release(self : BloomViewResources) -> Unit {
  for view in self.mip_views {
    view.release()
  }
  self.mip_views.clear()
  self.uniform_buffer.release()
}

///|
let ecs_key_bloom_view_resources : @ecs.ComponentKey[BloomViewResources] = @ecs.register_component(
  debug_name="mgstudio_post_process::bloom::BloomViewResources",
  finalizer=fn(resources : BloomViewResources) { resources.release() },
)

///|
priv struct BloomPipelineResources {
  mut sampler : @wgpu.Sampler?
  fullscreen_shader : @fullscreen_vertex_shader.FullscreenShader
  pipelines : Array[BloomPipelineEntry]
}

///|
fn BloomPipelineResources::BloomPipelineResources() -> BloomPipelineResources {
  { sampler: None, fullscreen_shader: FullscreenShader(), pipelines: [], }
}

///|
fn BloomPipelineResources::release(self : BloomPipelineResources) -> Unit {
  if self.sampler is Some(sampler) {
    sampler.release()
    self.sampler = None
  }
  self.pipelines.clear()
}

///|
let bloom_pipeline_resource_key : @ecs.ResourceKey[BloomPipelineResources] = @ecs.register_resource(
  debug_name="mgstudio_post_process::bloom::BloomPipelineResources",
  finalizer=fn(resources : BloomPipelineResources) { resources.release() },
)

///|
pub struct BloomPipelineIds {
  downsampling_first : @render_resource.CachedRenderPipelineId
  downsampling_main : @render_resource.CachedRenderPipelineId
  upsampling_main : @render_resource.CachedRenderPipelineId
  upsampling_final : @render_resource.CachedRenderPipelineId
}

///|
pub let ecs_key_bloom_pipeline_ids : @ecs.ComponentKey[BloomPipelineIds] = @ecs.register_component(
  debug_name="mgstudio_post_process::bloom::BloomPipelineIds",
)

///|
fn bloom_bind_group_layout_descriptor() -> @render_resource.BindGroupLayoutDescriptor {
  let fragment = @wgpu.SHADER_STAGE_FRAGMENT.to_uint()
  @render_resource.BindGroupLayoutDescriptor::new(
    "bloom_downsampling_bind_group_layout_with_settings",
    [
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
        BufferBinding(Uniform, false, BLOOM_UNIFORM_SIZE),
      ),
    ],
  )
}

///|
fn bloom_blend_state(mode : BloomCompositeMode) -> @render_resource.BlendState {
  let destination = match mode {
    EnergyConserving => @wgpu.BLEND_FACTOR_ONE_MINUS_CONSTANT
    Additive => @wgpu.BLEND_FACTOR_ONE
  }
  BlendState(
    color=BlendComponent(
      src_factor=@wgpu.BLEND_FACTOR_CONSTANT,
      dst_factor=destination,
      operation=@wgpu.BLEND_OPERATION_ADD,
    ),
    alpha=BlendComponent(
      src_factor=@wgpu.BLEND_FACTOR_ZERO,
      dst_factor=@wgpu.BLEND_FACTOR_ONE,
      operation=@wgpu.BLEND_OPERATION_ADD,
    ),
  )
}

///|
fn BloomPipelineResources::downsampling_descriptor(
  self : BloomPipelineResources,
  first : Bool,
  prefilter : Bool,
  uniform_scale : Bool,
) -> @render_resource.RenderPipelineDescriptor {
  let shader_defs : Array[@render_resource.ShaderDefVal] = []
  if first {
    shader_defs.push(Flag("FIRST_DOWNSAMPLE"))
  }
  if prefilter {
    shader_defs.push(Flag("USE_THRESHOLD"))
  }
  if uniform_scale {
    shader_defs.push(Flag("UNIFORM_SCALE"))
  }
  @render_resource.RenderPipelineDescriptor::RenderPipelineDescriptor()
  .with_label(
    Some(
      if first {
        "bloom_downsampling_pipeline_first"
      } else {
        "bloom_downsampling_pipeline"
      },
    ),
  )
  .with_layout([bloom_bind_group_layout_descriptor()])
  .with_vertex(
    @render_resource.VertexState::new(
      Some(self.fullscreen_shader.path()),
      [],
      Some(self.fullscreen_shader.entry_point()),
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
        Some(BLOOM_SHADER_PATH),
        shader_defs,
        Some(if first { "downsample_first" } else { "downsample" }),
        [
          Some(
            @render_resource.ColorTargetState::new(
              BLOOM_TEXTURE_FORMAT_RAW,
              @wgpu.COLOR_WRITE_MASK_ALL,
            ),
          ),
        ],
      ),
    ),
  )
}

///|
fn BloomPipelineResources::upsampling_descriptor(
  self : BloomPipelineResources,
  mode : BloomCompositeMode,
  target_format : UInt,
) -> @render_resource.RenderPipelineDescriptor {
  @render_resource.RenderPipelineDescriptor::RenderPipelineDescriptor()
  .with_label(Some("bloom_upsampling_pipeline"))
  .with_layout([bloom_bind_group_layout_descriptor()])
  .with_vertex(
    @render_resource.VertexState::new(
      Some(self.fullscreen_shader.path()),
      [],
      Some(self.fullscreen_shader.entry_point()),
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
        Some(BLOOM_SHADER_PATH),
        [],
        Some("upsample"),
        [
          Some(
            @render_resource.ColorTargetState::new(
              target_format,
              @wgpu.COLOR_WRITE_MASK_ALL,
              blend=Some(bloom_blend_state(mode)),
            ),
          ),
        ],
      ),
    ),
  )
}

///|
fn BloomPipelineResources::pipeline_id(
  self : BloomPipelineResources,
  pipeline_cache : @render_resource.PipelineCache,
  signature : String,
  descriptor : @render_resource.RenderPipelineDescriptor,
) -> @render_resource.CachedRenderPipelineId {
  for entry in self.pipelines {
    if entry.signature == signature {
      return entry.pipeline_id
    }
  }
  let pipeline_id = pipeline_cache.queue_render_pipeline(descriptor)
  self.pipelines.push({ signature, pipeline_id, })
  pipeline_id
}

///|
fn BloomPipelineResources::downsampling_pipeline_id(
  self : BloomPipelineResources,
  pipeline_cache : @render_resource.PipelineCache,
  first : Bool,
  prefilter : Bool,
  uniform_scale : Bool,
) -> @render_resource.CachedRenderPipelineId {
  let signature = "down|\{first}|\{prefilter}|\{uniform_scale}"
  self.pipeline_id(
    pipeline_cache,
    signature,
    self.downsampling_descriptor(first, prefilter, uniform_scale),
  )
}

///|
fn BloomPipelineResources::upsampling_pipeline_id(
  self : BloomPipelineResources,
  pipeline_cache : @render_resource.PipelineCache,
  mode : BloomCompositeMode,
  target_format : UInt,
) -> @render_resource.CachedRenderPipelineId {
  let mode_key = if mode == EnergyConserving { "energy" } else { "additive" }
  self.pipeline_id(
    pipeline_cache,
    "up|\{mode_key}|\{target_format}",
    self.upsampling_descriptor(mode, target_format),
  )
}

///|
fn bloom_ilog2_floor(value : Int) -> Int {
  let mut remaining = value.max(1)
  let mut power = 0
  while remaining > 1 {
    remaining = remaining / 2
    power = power + 1
  }
  power
}

///|
fn bloom_mip_count(max_mip_dimension : Int) -> Int {
  (bloom_ilog2_floor(max_mip_dimension.max(4)).max(2) - 1).max(1)
}

///|
fn bloom_create_mip_views(
  texture : @render_resource.Texture,
  mip_count : Int,
) -> Array[@wgpu.TextureView] {
  let views : Array[@wgpu.TextureView] = []
  let format = @wgpu.TextureFormat::from_u32(BLOOM_TEXTURE_FORMAT_RAW)
  for mip in 0..<mip_count {
    let view = texture
      .into_inner()
      .create_view_u32(
        format,
        @wgpu.TEXTURE_VIEW_DIMENSION_2D,
        @wgpu.TEXTURE_ASPECT_ALL,
        0U,
        1U,
        mip.reinterpret_as_uint(),
        1U,
      )
    view.set_label("bloom_mip_\{mip}")
    views.push(view)
  }
  views
}

///|
fn bloom_view_resources(
  world : @ecs.World,
  texture_cache : @render_texture.TextureCache,
  render_device : @render.RenderDevice,
  entity : @core.Entity,
  viewport_width : Int,
  viewport_height : Int,
  max_mip_dimension : Int,
) -> BloomViewResources {
  let safe_viewport_width = viewport_width.max(1)
  let safe_viewport_height = viewport_height.max(1)
  let safe_max_dimension = max_mip_dimension.max(4)
  let ratio = Float::from_double(safe_max_dimension.to_double()) /
    Float::from_double(safe_viewport_height.to_double())
  let width = (Float::from_double(safe_viewport_width.to_double()) * ratio)
    .round()
    .to_int()
    .max(1)
  let height = (Float::from_double(safe_viewport_height.to_double()) * ratio)
    .round()
    .to_int()
    .max(1)
  let mip_count = bloom_mip_count(safe_max_dimension)
  let cached_texture = texture_cache.get(
    render_device,
    @render_texture.TextureCacheDescriptor::new(
      label=Some("bloom_texture"),
      width~,
      height~,
      mip_level_count=mip_count,
      format_raw=BLOOM_TEXTURE_FORMAT_RAW,
      usage_bits=@wgpu.TEXTURE_USAGE_RENDER_ATTACHMENT |
        @wgpu.TEXTURE_USAGE_TEXTURE_BINDING,
    ),
  )
  if (try! world.get_by_key(entity, ecs_key_bloom_view_resources))
    is Some(entry) &&
    entry.texture_id == cached_texture.texture_id() &&
    entry.mip_count == mip_count {
    return entry
  }
  let usage = @wgpu.BufferUsage::from_u64(
    @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
  )
  let uniform_buffer = render_device
    .wgpu_device()
    .create_buffer(size=BLOOM_UNIFORM_SIZE, usage~)
  uniform_buffer.set_label("bloom uniform")
  let entry = {
    texture_id: cached_texture.texture_id(),
    mip_views: bloom_create_mip_views(cached_texture.texture(), mip_count),
    uniform_buffer,
    mip_count,
    width,
    height,
  }
  try! world.set_by_key(entity, ecs_key_bloom_view_resources, entry)
  entry
}

///|
fn bloom_pack_f32(values : Array[Float]) -> Bytes {
  let out : Array[Byte] = []
  for value in values {
    let bits = value.reinterpret_as_uint()
    out.push((bits & 0xFFU).reinterpret_as_int().to_byte())
    out.push(((bits >> 8) & 0xFFU).reinterpret_as_int().to_byte())
    out.push(((bits >> 16) & 0xFFU).reinterpret_as_int().to_byte())
    out.push(((bits >> 24) & 0xFFU).reinterpret_as_int().to_byte())
  }
  Bytes::from_array(out)
}

///|
fn bloom_uniform_bytes(
  settings : Bloom,
  source_width : Int,
  source_height : Int,
  viewport_x : Int,
  viewport_y : Int,
  viewport_width : Int,
  viewport_height : Int,
) -> Bytes {
  let threshold = settings.prefilter.threshold.max(0.0F)
  let knee = threshold *
    settings.prefilter.threshold_softness.clamp(min=0.0F, max=1.0F)
  let source_width_f = Float::from_double(source_width.max(1).to_double())
  let source_height_f = Float::from_double(source_height.max(1).to_double())
  let viewport_width_f = Float::from_double(viewport_width.max(1).to_double())
  let viewport_height_f = Float::from_double(viewport_height.max(1).to_double())
  bloom_pack_f32([
    threshold,
    threshold - knee,
    2.0F * knee,
    0.25F / (knee + 0.00001F),
    Float::from_double(viewport_x.to_double()) / source_width_f,
    Float::from_double(viewport_y.to_double()) / source_height_f,
    viewport_width_f / source_width_f,
    viewport_height_f / source_height_f,
    settings.scale.x.max(0.0F),
    settings.scale.y.max(0.0F),
    viewport_width_f / viewport_height_f,
    0.0F,
  ])
}

///|
pub fn prepare_view_bloom(
  world : @ecs.World,
  view_entity : @core.Entity,
  settings : Bloom,
  source_width : Int,
  source_height : Int,
) -> Unit {
  if settings.intensity <= 0.0F {
    return
  }
  guard (try! world.get_by_key(view_entity, @render_view.ecs_key_extracted_view))
    is Some(extracted_view) else {
    return
  }
  guard world.get_resource(@render.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return
  }
  guard world.get_resource(bloom_pipeline_resource_key) is Some(resources) else {
    return
  }
  guard world.get_resource(@render.render_device_resource_key)
    is Some(render_device) else {
    return
  }
  guard world.get_resource(@render_texture.TextureCache::resource())
    is Some(texture_cache) else {
    return
  }
  guard world.get_resource(@render.render_queue_resource_key)
    is Some(render_queue) else {
    return
  }
  if resources.sampler is None {
    resources.sampler = Some(
      render_device.wgpu_device().create_sampler_linear_clamp(),
    )
  }
  let viewport_width = if extracted_view.viewport_z() > 0 {
    extracted_view.viewport_z()
  } else {
    source_width
  }
  let viewport_height = if extracted_view.viewport_w() > 0 {
    extracted_view.viewport_w()
  } else {
    source_height
  }
  let view_resources = bloom_view_resources(
    world,
    texture_cache,
    render_device,
    view_entity,
    viewport_width,
    viewport_height,
    settings.max_mip_dimension,
  )
  render_queue
  .wgpu_queue()
  .write_buffer(
    view_resources.uniform_buffer,
    0UL,
    bloom_uniform_bytes(
      settings,
      source_width,
      source_height,
      extracted_view.viewport_x(),
      extracted_view.viewport_y(),
      viewport_width,
      viewport_height,
    ),
  )
  let prefilter = settings.prefilter.threshold > 0.0F
  let uniform_scale = settings.scale.x == 1.0F && settings.scale.y == 1.0F
  let ids = {
    downsampling_first: resources.downsampling_pipeline_id(
      pipeline_cache, true, prefilter, uniform_scale,
    ),
    downsampling_main: resources.downsampling_pipeline_id(
      pipeline_cache, false, prefilter, uniform_scale,
    ),
    upsampling_main: resources.upsampling_pipeline_id(
      pipeline_cache,
      settings.composite_mode,
      BLOOM_TEXTURE_FORMAT_RAW,
    ),
    upsampling_final: resources.upsampling_pipeline_id(
      pipeline_cache,
      settings.composite_mode,
      extracted_view.target_format_raw(),
    ),
  }
  try! world.set_by_key(view_entity, ecs_key_bloom_pipeline_ids, ids)
}

///|
fn bloom_blend_factor(settings : Bloom, mip : Float, max_mip : Float) -> Float {
  let safe_max_mip = max_mip.max(1.0F)
  let mip_ratio = mip / safe_max_mip
  let curvature = settings.low_frequency_boost_curvature.clamp(
    min=0.0F,
    max=0.999999F,
  )
  let low_frequency_power = Float::from_double(
    @coremath.pow(
      (1.0F - mip_ratio).to_double(),
      (1.0F / (1.0F - curvature)).to_double(),
    ),
  )
  let mode_factor = if settings.composite_mode == EnergyConserving {
    1.0F - settings.intensity.max(0.0F)
  } else {
    1.0F
  }
  let low_frequency = (1.0F - low_frequency_power) *
    settings.low_frequency_boost.clamp(min=0.0F, max=1.0F) *
    mode_factor
  let high_pass = settings.high_pass_frequency.clamp(min=0.000001F, max=1.0F)
  let high_pass_lq = 1.0F -
    ((mip_ratio - high_pass) / high_pass).clamp(min=0.0F, max=1.0F)
  (settings.intensity.max(0.0F) + low_frequency) * high_pass_lq
}

///|
pub fn draw_bloom(
  world : @ecs.World,
  view_entity : @core.Entity,
  scene_texture_id : Int,
  settings : Bloom,
) -> Bool {
  if scene_texture_id < 0 || settings.intensity <= 0.0F {
    return false
  }
  guard world.get_resource(@render.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return false
  }
  guard world.get_resource(bloom_pipeline_resource_key) is Some(resources) else {
    return false
  }
  guard resources.sampler is Some(sampler) else { return false }
  guard (try! world.get_by_key(view_entity, ecs_key_bloom_view_resources))
    is Some(view_resources) else {
    return false
  }
  guard (try! world.get_by_key(view_entity, ecs_key_bloom_pipeline_ids))
    is Some(ids) else {
    return false
  }
  guard pipeline_cache.get_render_pipeline(ids.downsampling_first)
    is Some(downsampling_first) else {
    return false
  }
  guard pipeline_cache.get_render_pipeline(ids.downsampling_main)
    is Some(downsampling_main) else {
    return false
  }
  guard pipeline_cache.get_render_pipeline(ids.upsampling_main)
    is Some(upsampling_main) else {
    return false
  }
  guard pipeline_cache.get_render_pipeline(ids.upsampling_final)
    is Some(upsampling_final) else {
    return false
  }
  let max_mip = (view_resources.mip_count - 1).max(1)
  let blends : Array[Float] = []
  let mut mip = view_resources.mip_count - 1
  while mip >= 1 {
    blends.push(
      bloom_blend_factor(
        settings,
        Float::from_double(mip.to_double()),
        Float::from_double(max_mip.to_double()),
      ),
    )
    mip = mip - 1
  }
  guard @render.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return false
  }
  @render.execute_bloom_pass(
    tracked_pass,
    scene_texture_id,
    downsampling_first,
    downsampling_main,
    upsampling_main,
    upsampling_final,
    sampler,
    view_resources.uniform_buffer,
    view_resources.mip_views,
    view_resources.width,
    view_resources.height,
    blends,
    bloom_blend_factor(settings, 0.0F, Float::from_double(max_mip.to_double())),
  ) catch {
    _ => false
  }
}
