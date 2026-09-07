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
// Source-owner extension of Bevy's fullscreen post-process pattern. Pipeline
// specialization and per-view uniform storage live in the RenderWorld instead
// of the renderer backend.
const CUSTOM_POST_PROCESS3D_UNIFORM_BUFFER_SIZE : UInt64 = 16UL

///|
priv struct CustomPostProcess3dPipelineEntry {
  shader_path : String
  fragment_entry : String
  target_format : UInt
  pipeline_id : @render_resource.CachedRenderPipelineId
}

///|
priv struct CustomPostProcess3dViewUniform {
  entity : @core.Entity
  buffer : @wgpu.Buffer
  mut last_seen_generation : Int
}

///|
priv struct CustomPostProcess3dPipeline {
  mut sampler : @wgpu.Sampler?
  pipelines : Array[CustomPostProcess3dPipelineEntry]
  view_uniforms : Array[CustomPostProcess3dViewUniform]
  mut prepare_generation : Int
}

///|
fn CustomPostProcess3dPipeline::CustomPostProcess3dPipeline() -> CustomPostProcess3dPipeline {
  { sampler: None, pipelines: [], view_uniforms: [], prepare_generation: 0, }
}

///|
fn CustomPostProcess3dPipeline::release(
  self : CustomPostProcess3dPipeline,
) -> Unit {
  if self.sampler is Some(sampler) {
    sampler.release()
    self.sampler = None
  }
  for entry in self.view_uniforms {
    entry.buffer.release()
  }
  self.view_uniforms.clear()
  self.pipelines.clear()
}

///|
let ecs_key_custom_post_process3d_pipeline : @ecs.ResourceKey[
  CustomPostProcess3dPipeline,
] = @ecs.register_resource(
  debug_name="mgstudio_post_process::CustomPostProcess3dPipeline",
  finalizer=fn(pipeline : CustomPostProcess3dPipeline) { pipeline.release() },
)

///|
pub struct ViewCustomPostProcess3dPipeline {
  pipeline_id : @render_resource.CachedRenderPipelineId
}

///|
pub fn ViewCustomPostProcess3dPipeline::pipeline_id(
  self : ViewCustomPostProcess3dPipeline,
) -> @render_resource.CachedRenderPipelineId {
  self.pipeline_id
}

///|
pub let ecs_key_view_custom_post_process3d_pipeline : @ecs.ComponentKey[
  ViewCustomPostProcess3dPipeline,
] = @ecs.register_component(
  debug_name="mgstudio_post_process::ViewCustomPostProcess3dPipeline",
)

///|
fn custom_post_process3d_bind_group_layout_descriptor() -> @render_resource.BindGroupLayoutDescriptor {
  let fragment = @wgpu.SHADER_STAGE_FRAGMENT.to_uint()
  @render_resource.BindGroupLayoutDescriptor::new(
    "custom_post_process3d_bind_group_layout",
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
        BufferBinding(Uniform, false, CUSTOM_POST_PROCESS3D_UNIFORM_BUFFER_SIZE),
      ),
    ],
  )
}

///|
fn custom_post_process3d_pipeline_descriptor(
  shader_path : String,
  fragment_entry : String,
  target_format : UInt,
) -> @render_resource.RenderPipelineDescriptor {
  let fullscreen = @fullscreen_vertex_shader.FullscreenShader::FullscreenShader()
  @render_resource.RenderPipelineDescriptor::RenderPipelineDescriptor()
  .with_label(Some("custom post process 3d (\{shader_path}:\{fragment_entry})"))
  .with_layout([custom_post_process3d_bind_group_layout_descriptor()])
  .with_vertex(
    @render_resource.VertexState::new(
      Some(fullscreen.path()),
      [],
      Some(fullscreen.entry_point()),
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
        Some(shader_path),
        [],
        Some(fragment_entry),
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
fn CustomPostProcess3dPipeline::pipeline_id(
  self : CustomPostProcess3dPipeline,
  pipeline_cache : @render_resource.PipelineCache,
  shader_path : String,
  fragment_entry : String,
  target_format : UInt,
) -> @render_resource.CachedRenderPipelineId {
  for entry in self.pipelines {
    if entry.shader_path == shader_path &&
      entry.fragment_entry == fragment_entry &&
      entry.target_format == target_format {
      return entry.pipeline_id
    }
  }
  let pipeline_id = pipeline_cache.queue_render_pipeline(
    custom_post_process3d_pipeline_descriptor(
      shader_path, fragment_entry, target_format,
    ),
  )
  self.pipelines.push({
    shader_path,
    fragment_entry,
    target_format,
    pipeline_id,
  })
  pipeline_id
}

///|
fn custom_post_process3d_same_entity(
  left : @core.Entity,
  right : @core.Entity,
) -> Bool {
  left.id == right.id && left.generation == right.generation
}

///|
fn CustomPostProcess3dPipeline::view_uniform(
  self : CustomPostProcess3dPipeline,
  render_device : @render.RenderDevice,
  entity : @core.Entity,
) -> @wgpu.Buffer {
  for entry in self.view_uniforms {
    if custom_post_process3d_same_entity(entry.entity, entity) {
      entry.last_seen_generation = self.prepare_generation
      return entry.buffer
    }
  }
  let usage = @wgpu.BufferUsage::from_u64(
    @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
  )
  let buffer = render_device
    .wgpu_device()
    .create_buffer(size=CUSTOM_POST_PROCESS3D_UNIFORM_BUFFER_SIZE, usage~)
  self.view_uniforms.push({
    entity,
    buffer,
    last_seen_generation: self.prepare_generation,
  })
  buffer
}

///|
pub fn custom_post_process3d_begin_prepare(world : @ecs.World) -> Unit {
  guard world.get_resource(ecs_key_custom_post_process3d_pipeline)
    is Some(owner) else {
    return
  }
  owner.prepare_generation = owner.prepare_generation + 1
}

///|
pub fn custom_post_process3d_finish_prepare(world : @ecs.World) -> Unit {
  guard world.get_resource(ecs_key_custom_post_process3d_pipeline)
    is Some(owner) else {
    return
  }
  let mut index = owner.view_uniforms.length() - 1
  while index >= 0 {
    if owner.view_uniforms[index].last_seen_generation !=
      owner.prepare_generation {
      let removed = owner.view_uniforms.remove(index)
      removed.buffer.release()
    }
    index = index - 1
  }
}

///|
fn custom_post_process3d_resolved_fragment_entry(
  settings : CustomPostProcess3d,
) -> String {
  let entry = settings.fragment_entry.trim().to_owned()
  if entry == "" {
    "fragment_main"
  } else {
    entry
  }
}

///|
pub fn prepare_view_custom_post_process3d_pipeline(
  world : @ecs.World,
  view_entity : @core.Entity,
  settings : CustomPostProcess3d,
) -> Unit {
  if !settings.enabled {
    return
  }
  let shader_path = settings.shader_path.trim().to_owned()
  if shader_path == "" {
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
  guard world.get_resource(ecs_key_custom_post_process3d_pipeline)
    is Some(owner) else {
    return
  }
  guard world.get_resource(@render.render_device_resource_key)
    is Some(render_device) else {
    return
  }
  ignore(owner.view_uniform(render_device, view_entity))
  let pipeline_id = owner.pipeline_id(
    pipeline_cache,
    shader_path,
    custom_post_process3d_resolved_fragment_entry(settings),
    extracted_view.target_format_raw(),
  )
  try! world.set_by_key(
    view_entity,
    ecs_key_view_custom_post_process3d_pipeline,
    { pipeline_id, },
  )
}

///|
fn custom_post_process3d_uniform_bytes(settings : CustomPostProcess3d) -> Bytes {
  let words = [
    settings.uniform_x.reinterpret_as_uint(),
    settings.uniform_y.reinterpret_as_uint(),
    settings.uniform_z.reinterpret_as_uint(),
    settings.uniform_w.reinterpret_as_uint(),
  ]
  let bytes : Array[Byte] = Array::make(words.length() * 4, (0).to_byte())
  for index in 0..<words.length() {
    let value = words[index]
    let offset = index * 4
    bytes[offset] = (value & 0xFFU).reinterpret_as_int().to_byte()
    bytes[offset + 1] = ((value >> 8) & 0xFFU).reinterpret_as_int().to_byte()
    bytes[offset + 2] = ((value >> 16) & 0xFFU).reinterpret_as_int().to_byte()
    bytes[offset + 3] = ((value >> 24) & 0xFFU).reinterpret_as_int().to_byte()
  }
  Bytes::from_array(bytes)
}

///|
pub fn draw_custom_post_process3d(
  world : @ecs.World,
  view_entity : @core.Entity,
  scene_texture_id : Int,
  settings : CustomPostProcess3d,
) -> Bool {
  guard settings.enabled && scene_texture_id >= 0 else { return false }
  guard world.get_resource(@render.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return false
  }
  guard world.get_resource(ecs_key_custom_post_process3d_pipeline)
    is Some(owner) else {
    return false
  }
  guard (try! world.get_by_key(
      view_entity, ecs_key_view_custom_post_process3d_pipeline,
    ))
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
  guard world.get_resource(@render.render_queue_resource_key)
    is Some(render_queue) else {
    return false
  }
  if owner.sampler is None {
    owner.sampler = Some(
      render_device.wgpu_device().create_sampler_linear_clamp(),
    )
  }
  guard owner.sampler is Some(sampler) else { return false }
  let uniform_buffer = owner.view_uniform(render_device, view_entity)
  render_queue
  .wgpu_queue()
  .write_buffer(
    uniform_buffer,
    0UL,
    custom_post_process3d_uniform_bytes(settings),
  )
  guard @render.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return false
  }
  @render.execute_custom_post_process3d_pass(
    tracked_pass, scene_texture_id, pipeline, sampler, uniform_buffer,
  ) catch {
    _ => false
  }
}
