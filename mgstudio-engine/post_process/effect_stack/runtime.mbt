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
// Bevy source: `bevy/crates/bevy_post_process/src/effect_stack/mod.rs`.
const EFFECT_STACK_SHADER_PATH : String = "post_process/effect_stack/post_process.wgsl"

///|
const EFFECT_STACK_CHROMATIC_UNIFORM_SIZE : UInt64 = 16UL

///|
const EFFECT_STACK_VIGNETTE_UNIFORM_SIZE : UInt64 = 48UL

///|
const EFFECT_STACK_LENS_DISTORTION_UNIFORM_SIZE : UInt64 = 32UL

///|
priv struct PostProcessingPipelineEntry {
  target_format : UInt
  pipeline_id : @render_resource.CachedRenderPipelineId
}

///|
priv struct PostProcessingViewUniforms {
  entity : @core.Entity
  chromatic_aberration : @wgpu.Buffer
  vignette : @wgpu.Buffer
  lens_distortion : @wgpu.Buffer
  mut last_seen_generation : Int
}

///|
priv struct PostProcessingPipeline {
  mut common_sampler : @wgpu.Sampler?
  fullscreen_shader : @fullscreen_vertex_shader.FullscreenShader
  pipelines : Array[PostProcessingPipelineEntry]
  view_uniforms : Array[PostProcessingViewUniforms]
  mut prepare_generation : Int
}

///|
fn PostProcessingPipeline::PostProcessingPipeline() -> PostProcessingPipeline {
  {
    common_sampler: None,
    fullscreen_shader: FullscreenShader(),
    pipelines: [],
    view_uniforms: [],
    prepare_generation: 0,
  }
}

///|
fn PostProcessingPipeline::release(self : PostProcessingPipeline) -> Unit {
  if self.common_sampler is Some(sampler) {
    sampler.release()
    self.common_sampler = None
  }
  for entry in self.view_uniforms {
    entry.chromatic_aberration.release()
    entry.vignette.release()
    entry.lens_distortion.release()
  }
  self.view_uniforms.clear()
  self.pipelines.clear()
}

///|
let post_processing_pipeline_resource_key : @ecs.ResourceKey[
  PostProcessingPipeline,
] = @ecs.register_resource(
  debug_name="mgstudio_post_process::effect_stack::PostProcessingPipeline",
  finalizer=fn(pipeline : PostProcessingPipeline) { pipeline.release() },
)

///|
priv struct DefaultChromaticAberrationLut {
  handle : @asset.Handle[@asset.Image]
}

///|
let default_chromatic_aberration_lut_resource_key : @ecs.ResourceKey[
  DefaultChromaticAberrationLut,
] = @ecs.register_resource(
  debug_name="mgstudio_post_process::effect_stack::DefaultChromaticAberrationLut",
)

///|
pub struct PostProcessingPipelineId {
  pipeline_id : @render_resource.CachedRenderPipelineId
}

///|
pub fn PostProcessingPipelineId::pipeline_id(
  self : PostProcessingPipelineId,
) -> @render_resource.CachedRenderPipelineId {
  self.pipeline_id
}

///|
pub let ecs_key_post_processing_pipeline_id : @ecs.ComponentKey[
  PostProcessingPipelineId,
] = @ecs.register_component(
  debug_name="mgstudio_post_process::effect_stack::PostProcessingPipelineId",
)

///|
fn effect_stack_default_lut(world : @ecs.World) -> @asset.Handle[@asset.Image] {
  @asset.asset_with_world(world, fn() {
    let images_key : @ecs.ResourceKey[@asset.Assets[@asset.Image]] = @asset.assets_resource_key()
    guard world.get_resource_mut(images_key) is Some(images) else {
      abort("EffectStackPlugin requires Assets<Image>")
    }
    let handle_ref : Ref[@asset.Handle[@asset.Image]] = Ref(
      @asset.Handle::new(0),
    )
    ignore(
      images.modify(fn(assets) {
        handle_ref.val = assets.add(
          @asset.Image::new(
            3,
            1,
            Bytes::from_array([
              (255).to_byte(),
              (0).to_byte(),
              (0).to_byte(),
              (255).to_byte(),
              (0).to_byte(),
              (255).to_byte(),
              (0).to_byte(),
              (255).to_byte(),
              (0).to_byte(),
              (0).to_byte(),
              (255).to_byte(),
              (255).to_byte(),
            ]),
          ).with_format(Rgba8UnormSrgb),
        )
        assets
      }),
    )
    let handle = handle_ref.val
    if world.get_resource(@asset.AssetServer::resource()) is Some(asset_server) {
      asset_server.set_image_render_asset_usages(
        handle,
        @asset.RenderAssetUsages::render_world(),
      )
    }
    handle
  })
}

///|
pub fn effect_stack_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  register_embedded_wgsl_sources()
  let lut = match
    app.world().get_resource(default_chromatic_aberration_lut_resource_key) {
    Some(resource) => resource.handle
    None => {
      let handle = effect_stack_default_lut(app.world())
      app
      .world()
      .insert_resource(default_chromatic_aberration_lut_resource_key, {
        handle,
      })
      handle
    }
  }
  @render.try_with_render_app(app, fn(sub_app) {
    if sub_app.world().get_resource(post_processing_pipeline_resource_key)
      is None {
      sub_app
      .world()
      .insert_resource(
        post_processing_pipeline_resource_key,
        PostProcessingPipeline(),
      )
    }
    sub_app
    .world()
    .insert_resource(default_chromatic_aberration_lut_resource_key, {
      handle: lut,
    })
    sub_app
  })
}

///|
fn effect_stack_bind_group_layout_descriptor() -> @render_resource.BindGroupLayoutDescriptor {
  let fragment = @wgpu.SHADER_STAGE_FRAGMENT.to_uint()
  @render_resource.BindGroupLayoutDescriptor::new(
    "postprocessing bind group layout",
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
        TextureBinding(Float(true), D2, false),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        3,
        fragment,
        BufferBinding(Uniform, false, EFFECT_STACK_CHROMATIC_UNIFORM_SIZE),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        4,
        fragment,
        BufferBinding(Uniform, false, EFFECT_STACK_VIGNETTE_UNIFORM_SIZE),
      ),
      @render_resource.BindGroupLayoutEntry::new(
        5,
        fragment,
        BufferBinding(Uniform, false, EFFECT_STACK_LENS_DISTORTION_UNIFORM_SIZE),
      ),
    ],
  )
}

///|
fn PostProcessingPipeline::specialize(
  self : PostProcessingPipeline,
  target_format : UInt,
) -> @render_resource.RenderPipelineDescriptor {
  @render_resource.RenderPipelineDescriptor::RenderPipelineDescriptor()
  .with_label(Some("postprocessing"))
  .with_layout([effect_stack_bind_group_layout_descriptor()])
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
        Some(EFFECT_STACK_SHADER_PATH),
        [],
        Some("fragment_main"),
        [
          Some(
            @render_resource.ColorTargetState::new(
              target_format,
              @wgpu.COLOR_WRITE_MASK_ALL,
            ),
          ),
        ],
      ),
    ),
  )
}

///|
fn PostProcessingPipeline::pipeline_id(
  self : PostProcessingPipeline,
  pipeline_cache : @render_resource.PipelineCache,
  target_format : UInt,
) -> @render_resource.CachedRenderPipelineId {
  for entry in self.pipelines {
    if entry.target_format == target_format {
      return entry.pipeline_id
    }
  }
  let pipeline_id = pipeline_cache.queue_render_pipeline(
    self.specialize(target_format),
  )
  self.pipelines.push({ target_format, pipeline_id, })
  pipeline_id
}

///|
fn effect_stack_same_entity(left : @core.Entity, right : @core.Entity) -> Bool {
  left.id == right.id && left.generation == right.generation
}

///|
fn effect_stack_create_uniform_buffer(
  render_device : @render.RenderDevice,
  size : UInt64,
  label : String,
) -> @wgpu.Buffer {
  let usage = @wgpu.BufferUsage::from_u64(
    @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
  )
  let buffer = render_device.wgpu_device().create_buffer(size~, usage~)
  buffer.set_label(label)
  buffer
}

///|
fn PostProcessingPipeline::view_uniforms(
  self : PostProcessingPipeline,
  render_device : @render.RenderDevice,
  entity : @core.Entity,
) -> PostProcessingViewUniforms {
  for entry in self.view_uniforms {
    if effect_stack_same_entity(entry.entity, entity) {
      entry.last_seen_generation = self.prepare_generation
      return entry
    }
  }
  let entry = {
    entity,
    chromatic_aberration: effect_stack_create_uniform_buffer(
      render_device,
      EFFECT_STACK_CHROMATIC_UNIFORM_SIZE,
      "postprocessing chromatic aberration uniform",
    ),
    vignette: effect_stack_create_uniform_buffer(
      render_device,
      EFFECT_STACK_VIGNETTE_UNIFORM_SIZE,
      "postprocessing vignette uniform",
    ),
    lens_distortion: effect_stack_create_uniform_buffer(
      render_device,
      EFFECT_STACK_LENS_DISTORTION_UNIFORM_SIZE,
      "postprocessing lens distortion uniform",
    ),
    last_seen_generation: self.prepare_generation,
  }
  self.view_uniforms.push(entry)
  entry
}

///|
fn effect_stack_pack_words(words : Array[UInt]) -> Bytes {
  let out : Array[Byte] = []
  for value in words {
    out.push((value & 0xFFU).reinterpret_as_int().to_byte())
    out.push(((value >> 8) & 0xFFU).reinterpret_as_int().to_byte())
    out.push(((value >> 16) & 0xFFU).reinterpret_as_int().to_byte())
    out.push(((value >> 24) & 0xFFU).reinterpret_as_int().to_byte())
  }
  Bytes::from_array(out)
}

///|
fn effect_stack_f32_bits(value : Float) -> UInt {
  value.reinterpret_as_uint()
}

///|
fn effect_stack_chromatic_uniform_bytes(
  settings : ChromaticAberration?,
) -> Bytes {
  match settings {
    Some(value) =>
      effect_stack_pack_words([
        effect_stack_f32_bits(value.intensity.max(0.0F)),
        value.max_samples.max(1).reinterpret_as_uint(),
        0U,
        0U,
      ])
    None => effect_stack_pack_words([0U, 1U, 0U, 0U])
  }
}

///|
fn effect_stack_vignette_uniform_bytes(settings : Vignette?) -> Bytes {
  match settings {
    Some(value) =>
      effect_stack_pack_words([
        effect_stack_f32_bits(value.intensity.clamp(min=0.0F, max=1.0F)),
        effect_stack_f32_bits(value.radius.max(0.000001F)),
        effect_stack_f32_bits(value.smoothness.max(0.0F)),
        effect_stack_f32_bits(
          value.roundness.clamp(min=0.000001F, max=1.999999F),
        ),
        effect_stack_f32_bits(value.center.x),
        effect_stack_f32_bits(value.center.y),
        effect_stack_f32_bits(value.edge_compensation.clamp(min=0.0F, max=1.0F)),
        0U,
        effect_stack_f32_bits(value.color.r),
        effect_stack_f32_bits(value.color.g),
        effect_stack_f32_bits(value.color.b),
        effect_stack_f32_bits(value.color.a),
      ])
    None => effect_stack_pack_words(Array::make(12, 0U))
  }
}

///|
fn effect_stack_lens_distortion_default_uniform_bytes() -> Bytes {
  effect_stack_pack_words(Array::make(8, 0U))
}

///|
pub fn effect_stack_begin_prepare(world : @ecs.World) -> Unit {
  guard world.get_resource(post_processing_pipeline_resource_key) is Some(owner) else {
    return
  }
  owner.prepare_generation = owner.prepare_generation + 1
}

///|
pub fn prepare_view_effect_stack(
  world : @ecs.World,
  view_entity : @core.Entity,
  chromatic_aberration : ChromaticAberration?,
  vignette : Vignette?,
) -> Unit {
  if chromatic_aberration is None && vignette is None {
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
  guard world.get_resource(post_processing_pipeline_resource_key) is Some(owner) else {
    return
  }
  guard world.get_resource(@render.render_device_resource_key)
    is Some(render_device) else {
    return
  }
  guard world.get_resource(@render.render_queue_resource_key)
    is Some(render_queue) else {
    return
  }
  let view_uniforms = owner.view_uniforms(render_device, view_entity)
  let queue = render_queue.wgpu_queue()
  queue.write_buffer(
    view_uniforms.chromatic_aberration,
    0UL,
    effect_stack_chromatic_uniform_bytes(chromatic_aberration),
  )
  queue.write_buffer(
    view_uniforms.vignette,
    0UL,
    effect_stack_vignette_uniform_bytes(vignette),
  )
  queue.write_buffer(
    view_uniforms.lens_distortion,
    0UL,
    effect_stack_lens_distortion_default_uniform_bytes(),
  )
  let pipeline_id = owner.pipeline_id(
    pipeline_cache,
    extracted_view.target_format_raw(),
  )
  try! world.set_by_key(view_entity, ecs_key_post_processing_pipeline_id, {
    pipeline_id,
  })
}

///|
pub fn effect_stack_finish_prepare(world : @ecs.World) -> Unit {
  guard world.get_resource(post_processing_pipeline_resource_key) is Some(owner) else {
    return
  }
  let mut index = owner.view_uniforms.length() - 1
  while index >= 0 {
    if owner.view_uniforms[index].last_seen_generation !=
      owner.prepare_generation {
      let removed = owner.view_uniforms.remove(index)
      removed.chromatic_aberration.release()
      removed.vignette.release()
      removed.lens_distortion.release()
    }
    index = index - 1
  }
}

///|
pub fn draw_effect_stack(
  world : @ecs.World,
  view_entity : @core.Entity,
  scene_texture_id : Int,
  chromatic_aberration : ChromaticAberration?,
  vignette : Vignette?,
) -> Bool {
  if chromatic_aberration is None && vignette is None {
    return false
  }
  guard world.get_resource(@render.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return false
  }
  guard world.get_resource(post_processing_pipeline_resource_key) is Some(owner) else {
    return false
  }
  guard (try! world.get_by_key(view_entity, ecs_key_post_processing_pipeline_id))
    is Some(view_pipeline) else {
    return false
  }
  guard pipeline_cache.get_render_pipeline(view_pipeline.pipeline_id())
    is Some(pipeline) else {
    return false
  }
  guard world.get_resource(@render.render_device_resource_key)
    is Some(render_device) else {
    return false
  }
  if owner.common_sampler is None {
    owner.common_sampler = Some(
      render_device.wgpu_device().create_sampler_linear_clamp(),
    )
  }
  guard owner.common_sampler is Some(common_sampler) else { return false }
  let uniforms = owner.view_uniforms(render_device, view_entity)
  guard world.get_resource(default_chromatic_aberration_lut_resource_key)
    is Some(default_lut) else {
    return false
  }
  let lut_handle = match chromatic_aberration {
    Some({ color_lut: Some(handle), .. }) => handle
    _ => default_lut.handle
  }
  let images_key : @ecs.ResourceKey[
    @render.RenderAssets[@render_texture.GpuImage],
  ] = @render.RenderAssets::resource()
  guard world.get_resource(images_key) is Some(images) else { return false }
  guard images.get(lut_handle.id()) is Some(lut) else { return false }
  guard lut.view() is Some(lut_view) else { return false }
  guard @render.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return false
  }
  @render.execute_effect_stack_pass(
    tracked_pass,
    scene_texture_id,
    pipeline,
    common_sampler,
    lut_view,
    uniforms.chromatic_aberration,
    uniforms.vignette,
    uniforms.lens_distortion,
  ) catch {
    _ => false
  }
}
