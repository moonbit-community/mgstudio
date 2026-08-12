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
const SPRITE_VIEW_BUFFER_SIZE : UInt64 = 1024UL

///|
pub struct SpriteGpuResources {
  sprite_instance_buf : Ref[@wgpu.Buffer?]
  sprite_index_buf : Ref[@wgpu.Buffer?]
  sprite_instance_capacity : Ref[UInt64]
  sprite_view_bgl : Ref[@wgpu.BindGroupLayout?]
  sprite_view_buf : Ref[@wgpu.Buffer?]
  sprite_view_bg : Ref[@wgpu.BindGroup?]
  sprite_lut_view : Ref[@wgpu.TextureView?]
  sprite_lut_sampler : Ref[@wgpu.Sampler?]
  sprite_instance_data : Array[Float]
  sprite_batches : Array[SpriteBatch]
  sprite_instance_count : Ref[UInt]
  sprite_batch_pipeline : Ref[@wgpu.RenderPipeline?]
  sprite_batch_pipeline_id : Ref[UInt64]
}

///|
fn SpriteGpuResources::new() -> SpriteGpuResources {
  {
    sprite_instance_buf: Ref(None),
    sprite_index_buf: Ref(None),
    sprite_instance_capacity: Ref(0UL),
    sprite_view_bgl: Ref(None),
    sprite_view_buf: Ref(None),
    sprite_view_bg: Ref(None),
    sprite_lut_view: Ref(None),
    sprite_lut_sampler: Ref(None),
    sprite_instance_data: [],
    sprite_batches: [],
    sprite_instance_count: Ref(0U),
    sprite_batch_pipeline: Ref(None),
    sprite_batch_pipeline_id: Ref(0UL),
  }
}

///|
fn SpriteGpuResources::release(self : SpriteGpuResources) -> Unit {
  if self.sprite_view_bg.val is Some(value) {
    value.release()
  }
  if self.sprite_view_bgl.val is Some(value) {
    value.release()
  }
  if self.sprite_instance_buf.val is Some(value) {
    value.release()
  }
  if self.sprite_index_buf.val is Some(value) {
    value.release()
  }
  if self.sprite_view_buf.val is Some(value) {
    value.release()
  }
  if self.sprite_lut_view.val is Some(value) {
    value.release()
  }
  if self.sprite_lut_sampler.val is Some(value) {
    value.release()
  }
}

///|
let sprite_gpu_resources_resource_key : @ecs.ResourceKey[SpriteGpuResources] = @ecs.register_resource(
  debug_name="mgstudio_sprite_render::SpriteGpuResources",
  finalizer=fn(resources : SpriteGpuResources) { resources.release() },
)

///|
pub fn init_sprite_gpu_resources(world : @ecs.World) -> Unit {
  if world.get_resource(sprite_gpu_resources_resource_key) is None {
    world.insert_resource(
      sprite_gpu_resources_resource_key,
      SpriteGpuResources::new(),
    )
  }
}

///|
fn sprite_gpu_resources_for_world(world : @ecs.World) -> SpriteGpuResources? {
  world.get_resource(sprite_gpu_resources_resource_key)
}

///|
fn ensure_sprite_texture_layout(
  backend : RenderContext,
) -> Unit raise RenderContextError {
  if backend.texture_resources.state.val.sprite_texture_bgl is Some(_) {
    return
  }
  let builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=2UL)
  let fragment_stage = ss(@wgpu.SHADER_STAGE_FRAGMENT)
  let ok = builder.add_texture(
      0U,
      fragment_stage,
      @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT,
      @wgpu.TEXTURE_VIEW_DIMENSION_2D,
    ) &&
    builder.add_sampler(
      1U,
      fragment_stage,
      @wgpu.SAMPLER_BINDING_TYPE_FILTERING,
    )
  if !ok {
    builder.free()
    fatal("wgpu: failed to build shared texture bind group layout")
  }
  backend.texture_resources.state.val.sprite_texture_bgl = Some(
    builder.finish(
      backend.device,
      label="mgstudio_shared_texture_bind_group_layout",
    ),
  )
}

///|
fn ensure_sprite_resources(
  resources : SpriteGpuResources,
  backend : RenderContext,
) -> Unit raise RenderContextError {
  ensure_sprite_texture_layout(backend)
  if resources.sprite_instance_buf.val is None {
    let instance_usage = bu(
      @wgpu.BUFFER_USAGE_STORAGE |
      @wgpu.BUFFER_USAGE_VERTEX |
      @wgpu.BUFFER_USAGE_COPY_DST,
    )
    let instance_cap = 65536UL
    let instance_buf = backend.device.create_buffer(
      size=instance_cap,
      usage=instance_usage,
    )
    resources.sprite_instance_buf.val = Some(instance_buf)
    resources.sprite_instance_capacity.val = instance_cap
    resources.sprite_instance_data.clear()
    resources.sprite_batches.clear()
    resources.sprite_instance_count.val = 0U
  }
  if resources.sprite_index_buf.val is None {
    let index_usage = bu(@wgpu.BUFFER_USAGE_INDEX | @wgpu.BUFFER_USAGE_COPY_DST)
    // Match Bevy sprite index pattern: [2, 0, 1, 1, 3, 2].
    let index_buf = backend.device.create_buffer_init(
      usage=index_usage,
      u32le_pack([2U, 0U, 1U, 1U, 3U, 2U]),
    )
    resources.sprite_index_buf.val = Some(index_buf)
  }
  if resources.sprite_view_bgl.val is None {
    let view_stage = ss(@wgpu.SHADER_STAGE_VERTEX | @wgpu.SHADER_STAGE_FRAGMENT)
    let fragment_stage = ss(@wgpu.SHADER_STAGE_FRAGMENT)
    let view_builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=3UL)
    let view_ok = view_builder.add_buffer(
        0U,
        view_stage,
        @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
      ) &&
      view_builder.add_texture(
        1U,
        fragment_stage,
        @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT,
        @wgpu.TEXTURE_VIEW_DIMENSION_3D,
      ) &&
      view_builder.add_sampler(
        2U,
        fragment_stage,
        @wgpu.SAMPLER_BINDING_TYPE_FILTERING,
      )
    if !view_ok {
      view_builder.free()
      fatal("wgpu: failed to build sprite view bind group layout")
    }
    let bgl_view = view_builder.finish(
      backend.device,
      label="mgstudio_sprite_view_bind_group_layout",
    )
    let view_buf = backend.device.create_buffer(
      size=SPRITE_VIEW_BUFFER_SIZE,
      usage=bu(@wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST),
    )
    let lut_texture = backend.device.create_texture_u32(
      1U,
      1U,
      1U,
      @wgpu.TextureUsage::from_u64(
        @wgpu.TEXTURE_USAGE_TEXTURE_BINDING | @wgpu.TEXTURE_USAGE_COPY_DST,
      ),
      @wgpu.TextureDimension::from_u32(@wgpu.TEXTURE_DIMENSION_3D),
      tf(@wgpu.TEXTURE_FORMAT_RGBA8_UNORM),
    )
    let lut_view = lut_texture.create_view_u32(
      tf(@wgpu.TEXTURE_FORMAT_RGBA8_UNORM),
      @wgpu.TEXTURE_VIEW_DIMENSION_3D,
      @wgpu.TEXTURE_ASPECT_ALL,
      0U,
      1U,
      0U,
      1U,
    )
    lut_view.set_label("mgstudio_sprite_lut_view")
    let lut_sampler = backend.device.create_sampler_linear_clamp()
    let view_bg_builder = @wgpu.BindGroupBuilder::new(max_entries=3UL)
    let view_bg_ok = view_bg_builder.add_buffer(0U, view_buf) &&
      view_bg_builder.add_texture_view(1U, lut_view) &&
      view_bg_builder.add_sampler(2U, lut_sampler)
    if !view_bg_ok {
      view_bg_builder.free()
      fatal("wgpu: failed to build sprite view bind group")
    }
    let view_bg = view_bg_builder.finish(
      backend.device,
      bgl_view,
      label="mgstudio_sprite_view_bind_group",
    )
    resources.sprite_view_bgl.val = Some(bgl_view)
    resources.sprite_view_buf.val = Some(view_buf)
    resources.sprite_lut_view.val = Some(lut_view)
    resources.sprite_lut_sampler.val = Some(lut_sampler)
    resources.sprite_view_bg.val = Some(view_bg)
    lut_texture.release()
  }
}

///|
pub fn sprite_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  guard render_context_for_world(world) is Some(backend) else { return None }
  guard sprite_gpu_resources_for_world(world) is Some(resources) else {
    return None
  }
  ensure_sprite_resources(resources, backend) catch {
    _ => return None
  }
  guard resources.sprite_view_bgl.val is Some(view_layout) else { return None }
  guard backend.texture_resources.state.val.sprite_texture_bgl
    is Some(texture_layout) else {
    return None
  }
  Some([view_layout, texture_layout])
}

///|
fn sprite_view_uniform_bytes(pass_state : GpuPassState) -> Bytes {
  let safe_width = if pass_state.width_logical <= 0.0F {
    1.0F
  } else {
    pass_state.width_logical
  }
  let safe_height = if pass_state.height_logical <= 0.0F {
    1.0F
  } else {
    pass_state.height_logical
  }
  let safe_camera_scale = if pass_state.camera_scale == 0.0F {
    1.0F
  } else {
    pass_state.camera_scale
  }
  let cam_cos = cosf(pass_state.camera_rot)
  let cam_sin = sinf(pass_state.camera_rot)
  let ndc_scale_x = 2.0F / safe_width / safe_camera_scale
  let ndc_scale_y = 2.0F / safe_height / safe_camera_scale
  let clip_x_axis_x = cam_cos * ndc_scale_x
  let clip_x_axis_y = cam_sin * ndc_scale_y
  let clip_y_axis_x = -cam_sin * ndc_scale_x
  let clip_y_axis_y = cam_cos * ndc_scale_y
  let clip_w_axis_x = (
      -pass_state.camera_x * cam_cos + pass_state.camera_y * cam_sin
    ) *
    ndc_scale_x
  let clip_w_axis_y = (
      -pass_state.camera_x * cam_sin - pass_state.camera_y * cam_cos
    ) *
    ndc_scale_y
  let floats : Array[Float] = [
    clip_x_axis_x, clip_x_axis_y, 0.0F, 0.0F, clip_y_axis_x, clip_y_axis_y, 0.0F,
    0.0F, 0.0F, 0.0F, 1.0F, 0.0F, clip_w_axis_x, clip_w_axis_y, 0.0F, 1.0F,
  ]
  let target_float_count = (SPRITE_VIEW_BUFFER_SIZE / 4UL).to_int()
  for _ in floats.length()..<target_float_count {
    floats.push(0.0F)
  }
  f32le_pack(floats)
}

///|
fn create_sprite_texture_bind_group(
  backend : RenderContext,
  texture : GpuTextureInfo,
) -> @wgpu.BindGroup? {
  guard backend.texture_resources.state.val.sprite_texture_bgl is Some(layout) else {
    return None
  }
  let b = @wgpu.BindGroupBuilder::new(max_entries=2UL)
  let ok0 = b.add_texture_view(0U, texture.view)
  let ok1 = b.add_sampler(1U, texture.sampler)
  if !ok0 || !ok1 {
    b.free()
    return None
  }
  Some(
    b.finish(
      backend.device,
      layout,
      label="mgstudio_sprite_texture_bind_group_" + texture.id.to_string(),
    ),
  )
}

///|
fn create_sprite_view_bind_group(
  resources : SpriteGpuResources,
  backend : RenderContext,
  view_buf : @wgpu.Buffer,
) -> @wgpu.BindGroup? {
  guard resources.sprite_view_bgl.val is Some(layout) else { return None }
  guard resources.sprite_lut_view.val is Some(lut_view) else { return None }
  guard resources.sprite_lut_sampler.val is Some(lut_sampler) else {
    return None
  }
  let b = @wgpu.BindGroupBuilder::new(max_entries=3UL)
  let ok = b.add_buffer(0U, view_buf) &&
    b.add_texture_view(1U, lut_view) &&
    b.add_sampler(2U, lut_sampler)
  if !ok {
    b.free()
    return None
  }
  Some(
    b.finish(
      backend.device,
      layout,
      label="mgstudio_sprite_transient_view_bind_group",
    ),
  )
}

///|
fn flush_sprite_batches(
  backend : RenderContext,
) -> Unit raise RenderContextError {
  guard backend.active_frame() is Some(frame) else { return }
  guard frame.sprite_resources is Some(resources) else { return }
  guard frame.pass is Some(pass) else { return }
  if resources.sprite_instance_count.val == 0U {
    return
  }
  guard resources.sprite_batch_pipeline.val is Some(pipeline) else { return }
  let float_count = resources.sprite_instance_data.length()
  if float_count <= 0 {
    resources.sprite_instance_data.clear()
    resources.sprite_batches.clear()
    resources.sprite_instance_count.val = 0U
    return
  }
  let required_bytes = (float_count * 4).to_uint64()
  guard backend.active_pass_state() is Some(pass_state) else { return }
  guard resources.sprite_index_buf.val is Some(index_buf) else { return }
  let view_bytes = sprite_view_uniform_bytes(pass_state)
  let bytes = f32le_pack(resources.sprite_instance_data)
  let use_persistent_buffers = frame.sprite_flush_count == 0
  let (view_bg, instance_buf) = if use_persistent_buffers {
    if required_bytes > resources.sprite_instance_capacity.val {
      let new_cap = if required_bytes < 256UL { 256UL } else { required_bytes }
      let usage = bu(
        @wgpu.BUFFER_USAGE_STORAGE |
        @wgpu.BUFFER_USAGE_VERTEX |
        @wgpu.BUFFER_USAGE_COPY_DST,
      )
      let new_buf = backend.device.create_buffer(size=new_cap, usage~)
      if resources.sprite_instance_buf.val is Some(old) {
        old.release()
      }
      resources.sprite_instance_buf.val = Some(new_buf)
      resources.sprite_instance_capacity.val = new_cap
    }
    guard resources.sprite_view_buf.val is Some(view_buf) else { return }
    guard resources.sprite_view_bg.val is Some(view_bg) else { return }
    guard resources.sprite_instance_buf.val is Some(instance_buf) else {
      return
    }
    backend.queue.write_buffer(view_buf, 0UL, view_bytes)
    backend.queue.write_buffer(instance_buf, 0UL, bytes)
    (view_bg, instance_buf)
  } else {
    let view_usage = bu(
      @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
    )
    let instance_usage = bu(
      @wgpu.BUFFER_USAGE_STORAGE |
      @wgpu.BUFFER_USAGE_VERTEX |
      @wgpu.BUFFER_USAGE_COPY_DST,
    )
    let transient_view_buf = backend.device.create_buffer_init(
      usage=view_usage,
      view_bytes,
    )
    let transient_instance_buf = backend.device.create_buffer_init(
      usage=instance_usage,
      bytes,
    )
    guard create_sprite_view_bind_group(resources, backend, transient_view_buf)
      is Some(transient_view_bg) else {
      transient_view_buf.release()
      transient_instance_buf.release()
      return
    }
    frame.transient_buffers.push(transient_view_buf)
    frame.transient_buffers.push(transient_instance_buf)
    frame.transient_bind_groups.push(transient_view_bg)
    (transient_view_bg, transient_instance_buf)
  }
  frame.sprite_flush_count = frame.sprite_flush_count + 1
  pass.set_pipeline(pipeline)
  pass.set_bind_group(0U, view_bg, [])
  pass.set_index_buffer_u32(index_buf, 0UL, 24UL)
  pass.set_vertex_buffer(0U, instance_buf, 0UL, required_bytes)
  for batch in resources.sprite_batches {
    guard resolve_draw_texture(backend, batch.texture_id) is Some(tex) else {
      continue
    }
    guard create_sprite_texture_bind_group(backend, tex) is Some(tex_bg) else {
      continue
    }
    pass.set_bind_group(1U, tex_bg, [])
    pass.draw_indexed(6U, batch.instance_count, 0U, 0, batch.first_instance)
    frame.transient_bind_groups.push(tex_bg)
  }
  resources.sprite_instance_data.clear()
  resources.sprite_batches.clear()
  resources.sprite_instance_count.val = 0U
  resources.sprite_batch_pipeline.val = None
  resources.sprite_batch_pipeline_id.val = 0UL
}

///|
fn sprite_uv_axis_metrics(
  uv_min : Float,
  uv_max : Float,
  texture_extent : Int,
) -> (Float, Float) {
  let raw_uv_scale = uv_max - uv_min
  let abs_uv_scale = if raw_uv_scale < 0.0F {
    -raw_uv_scale
  } else {
    raw_uv_scale
  }
  let safe_abs_uv_scale = if abs_uv_scale <= 0.0F { 1.0F } else { abs_uv_scale }
  let signed_uv_scale = if abs_uv_scale <= 0.0F { 1.0F } else { raw_uv_scale }
  let texture_extent_f = Float::from_double(texture_extent.to_double())
  (signed_uv_scale, texture_extent_f * safe_abs_uv_scale)
}

///|
pub fn RenderContext::draw_sprite_uv(
  self : RenderContext,
  resources : SpriteGpuResources,
  pipeline : @wgpu.RenderPipeline,
  pipeline_id : UInt64,
  texture_id : Int,
  x : Float,
  y : Float,
  rotation : Float,
  scale_x : Float,
  scale_y : Float,
  color_r : Float,
  color_g : Float,
  color_b : Float,
  color_a : Float,
  uv_min_x : Float,
  uv_min_y : Float,
  uv_max_x : Float,
  uv_max_y : Float,
) -> Unit raise RenderContextError {
  guard self.active_frame() is Some(frame) else { return }
  let first_sprite_use = frame.sprite_resources is None
  frame.sprite_resources = Some(resources)
  if first_sprite_use {
    resources.sprite_instance_data.clear()
    resources.sprite_batches.clear()
    resources.sprite_instance_count.val = 0U
    resources.sprite_batch_pipeline.val = None
    resources.sprite_batch_pipeline_id.val = 0UL
  }
  guard self.active_pass_state() is Some(_) else { return }
  flush_mesh2d_batches(self)
  flush_ui_shadow_batches(self)
  flush_ui_slice_batches(self)
  flush_ui_batches(self)
  ensure_sprite_resources(resources, self)
  if resources.sprite_instance_count.val > 0U &&
    resources.sprite_batch_pipeline_id.val != pipeline_id {
    flush_sprite_batches(self)
  }
  resources.sprite_batch_pipeline.val = Some(pipeline)
  resources.sprite_batch_pipeline_id.val = pipeline_id
  guard resolve_draw_texture(self, texture_id) is Some(tex) else { return }
  let (uv_scale_x, region_w) = sprite_uv_axis_metrics(
    uv_min_x,
    uv_max_x,
    tex.width,
  )
  let (uv_scale_y, region_h) = sprite_uv_axis_metrics(
    uv_min_y,
    uv_max_y,
    tex.height,
  )
  let base_size = 128.0F
  let tex_scale_x = if region_w > 0.0F { region_w / base_size } else { 1.0F }
  let tex_scale_y = if region_h > 0.0F { region_h / base_size } else { 1.0F }
  let sprite_scale_x = scale_x * tex_scale_x
  let sprite_scale_y = scale_y * tex_scale_y
  let cosv = cosf(rotation)
  let sinv = sinf(rotation)
  let width = base_size * sprite_scale_x
  let height = base_size * sprite_scale_y
  let axis_x_x = cosv * width
  let axis_x_y = sinv * width
  let axis_y_x = sinv * height
  let axis_y_y = -cosv * height
  let translation_x = x - 0.5F * axis_x_x - 0.5F * axis_y_x
  let translation_y = y - 0.5F * axis_x_y - 0.5F * axis_y_y
  let first_instance = resources.sprite_instance_count.val
  resources.sprite_instance_count.val = first_instance + 1U
  // i_model_transpose_col0
  resources.sprite_instance_data.push(axis_x_x)
  resources.sprite_instance_data.push(axis_y_x)
  resources.sprite_instance_data.push(0.0F)
  resources.sprite_instance_data.push(translation_x)
  // i_model_transpose_col1
  resources.sprite_instance_data.push(axis_x_y)
  resources.sprite_instance_data.push(axis_y_y)
  resources.sprite_instance_data.push(0.0F)
  resources.sprite_instance_data.push(translation_y)
  // i_model_transpose_col2
  resources.sprite_instance_data.push(0.0F)
  resources.sprite_instance_data.push(0.0F)
  resources.sprite_instance_data.push(1.0F)
  resources.sprite_instance_data.push(0.0F)
  // i_color
  resources.sprite_instance_data.push(color_r)
  resources.sprite_instance_data.push(color_g)
  resources.sprite_instance_data.push(color_b)
  resources.sprite_instance_data.push(color_a)
  // i_uv_offset_scale
  resources.sprite_instance_data.push(uv_min_x)
  resources.sprite_instance_data.push(uv_min_y)
  resources.sprite_instance_data.push(uv_scale_x)
  resources.sprite_instance_data.push(uv_scale_y)
  let batch_count = resources.sprite_batches.length()
  if batch_count > 0 &&
    resources.sprite_batches[batch_count - 1].texture_id == tex.id {
    resources.sprite_batches[batch_count - 1].instance_count = resources.sprite_batches[batch_count -
      1].instance_count +
      1U
  } else {
    resources.sprite_batches.push({
      texture_id: tex.id,
      first_instance,
      instance_count: 1U,
    })
  }
}

///|
pub fn RenderContext::draw_sprite_uv_slices(
  self : RenderContext,
  resources : SpriteGpuResources,
  pipeline : @wgpu.RenderPipeline,
  pipeline_id : UInt64,
  texture_id : Int,
  rotation : Float,
  scale_x : Float,
  scale_y : Float,
  color_r : Float,
  color_g : Float,
  color_b : Float,
  color_a : Float,
  slices_xy_uv : Array[Float],
) -> Unit raise RenderContextError {
  guard self.active_frame() is Some(frame) else { return }
  let first_sprite_use = frame.sprite_resources is None
  frame.sprite_resources = Some(resources)
  if first_sprite_use {
    resources.sprite_instance_data.clear()
    resources.sprite_batches.clear()
    resources.sprite_instance_count.val = 0U
    resources.sprite_batch_pipeline.val = None
    resources.sprite_batch_pipeline_id.val = 0UL
  }
  guard self.active_pass_state() is Some(_) else { return }
  if slices_xy_uv.length() < 6 {
    return
  }
  flush_mesh2d_batches(self)
  flush_ui_shadow_batches(self)
  flush_ui_slice_batches(self)
  flush_ui_batches(self)
  ensure_sprite_resources(resources, self)
  if resources.sprite_instance_count.val > 0U &&
    resources.sprite_batch_pipeline_id.val != pipeline_id {
    flush_sprite_batches(self)
  }
  resources.sprite_batch_pipeline.val = Some(pipeline)
  resources.sprite_batch_pipeline_id.val = pipeline_id
  guard resolve_draw_texture(self, texture_id) is Some(tex) else { return }
  let cosv = cosf(rotation)
  let sinv = sinf(rotation)
  let base_size = 128.0F
  let mut i = 0
  let batch_first_instance = resources.sprite_instance_count.val
  let mut batch_instance_count = 0U
  while i + 5 < slices_xy_uv.length() {
    let x = slices_xy_uv[i]
    let y = slices_xy_uv[i + 1]
    let uv_min_x = slices_xy_uv[i + 2]
    let uv_min_y = slices_xy_uv[i + 3]
    let uv_max_x = slices_xy_uv[i + 4]
    let uv_max_y = slices_xy_uv[i + 5]
    let (uv_scale_x, region_w) = sprite_uv_axis_metrics(
      uv_min_x,
      uv_max_x,
      tex.width,
    )
    let (uv_scale_y, region_h) = sprite_uv_axis_metrics(
      uv_min_y,
      uv_max_y,
      tex.height,
    )
    let tex_scale_x = if region_w > 0.0F { region_w / base_size } else { 1.0F }
    let tex_scale_y = if region_h > 0.0F { region_h / base_size } else { 1.0F }
    let sprite_scale_x = scale_x * tex_scale_x
    let sprite_scale_y = scale_y * tex_scale_y
    let width = base_size * sprite_scale_x
    let height = base_size * sprite_scale_y
    let axis_x_x = cosv * width
    let axis_x_y = sinv * width
    let axis_y_x = sinv * height
    let axis_y_y = -cosv * height
    let translation_x = x - 0.5F * axis_x_x - 0.5F * axis_y_x
    let translation_y = y - 0.5F * axis_x_y - 0.5F * axis_y_y
    // i_model_transpose_col0
    resources.sprite_instance_data.push(axis_x_x)
    resources.sprite_instance_data.push(axis_y_x)
    resources.sprite_instance_data.push(0.0F)
    resources.sprite_instance_data.push(translation_x)
    // i_model_transpose_col1
    resources.sprite_instance_data.push(axis_x_y)
    resources.sprite_instance_data.push(axis_y_y)
    resources.sprite_instance_data.push(0.0F)
    resources.sprite_instance_data.push(translation_y)
    // i_model_transpose_col2
    resources.sprite_instance_data.push(0.0F)
    resources.sprite_instance_data.push(0.0F)
    resources.sprite_instance_data.push(1.0F)
    resources.sprite_instance_data.push(0.0F)
    // i_color
    resources.sprite_instance_data.push(color_r)
    resources.sprite_instance_data.push(color_g)
    resources.sprite_instance_data.push(color_b)
    resources.sprite_instance_data.push(color_a)
    // i_uv_offset_scale
    resources.sprite_instance_data.push(uv_min_x)
    resources.sprite_instance_data.push(uv_min_y)
    resources.sprite_instance_data.push(uv_scale_x)
    resources.sprite_instance_data.push(uv_scale_y)
    resources.sprite_instance_count.val = resources.sprite_instance_count.val +
      1U
    batch_instance_count = batch_instance_count + 1U
    i = i + 6
  }
  if batch_instance_count == 0U {
    return
  }
  let batch_count = resources.sprite_batches.length()
  if batch_count > 0 &&
    resources.sprite_batches[batch_count - 1].texture_id == tex.id {
    resources.sprite_batches[batch_count - 1].instance_count = resources.sprite_batches[batch_count -
      1].instance_count +
      batch_instance_count
  } else {
    resources.sprite_batches.push({
      texture_id: tex.id,
      first_instance: batch_first_instance,
      instance_count: batch_instance_count,
    })
  }
}

///|
pub fn draw_sprite(
  world : @ecs.World,
  render_pipeline~ : @wgpu.RenderPipeline?,
  pipeline_id~ : UInt64,
  texture_id~ : Int,
  x~ : Float,
  y~ : Float,
  rotation~ : Float,
  scale_x~ : Float,
  scale_y~ : Float,
  color_r~ : Float,
  color_g~ : Float,
  color_b~ : Float,
  color_a~ : Float,
) -> Unit {
  draw_sprite_uv(
    world,
    render_pipeline~,
    pipeline_id~,
    texture_id~,
    x~,
    y~,
    rotation~,
    scale_x~,
    scale_y~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    uv_min_x=0.0F,
    uv_min_y=0.0F,
    uv_max_x=1.0F,
    uv_max_y=1.0F,
  )
}

///|
pub fn draw_sprite_uv(
  world : @ecs.World,
  render_pipeline~ : @wgpu.RenderPipeline?,
  pipeline_id~ : UInt64,
  texture_id~ : Int,
  x~ : Float,
  y~ : Float,
  rotation~ : Float,
  scale_x~ : Float,
  scale_y~ : Float,
  color_r~ : Float,
  color_g~ : Float,
  color_b~ : Float,
  color_a~ : Float,
  uv_min_x~ : Float,
  uv_min_y~ : Float,
  uv_max_x~ : Float,
  uv_max_y~ : Float,
) -> Unit {
  guard sprite_gpu_resources_for_world(world) is Some(resources) else { return }
  guard render_pipeline is Some(pipeline) else { return }
  if render_context_for_world(world) is Some(backend) {
    backend.draw_sprite_uv(
      resources, pipeline, pipeline_id, texture_id, x, y, rotation, scale_x, scale_y,
      color_r, color_g, color_b, color_a, uv_min_x, uv_min_y, uv_max_x, uv_max_y,
    ) catch {
      err => debug_runtime_error("draw_sprite_uv", err)
    }
  }
}

///|
pub fn draw_sprite_uv_slices(
  world : @ecs.World,
  render_pipeline~ : @wgpu.RenderPipeline?,
  pipeline_id~ : UInt64,
  texture_id~ : Int,
  rotation~ : Float,
  scale_x~ : Float,
  scale_y~ : Float,
  color_r~ : Float,
  color_g~ : Float,
  color_b~ : Float,
  color_a~ : Float,
  slices_xy_uv~ : Array[Float],
) -> Unit {
  guard sprite_gpu_resources_for_world(world) is Some(resources) else { return }
  guard render_pipeline is Some(pipeline) else { return }
  if render_context_for_world(world) is Some(backend) {
    backend.draw_sprite_uv_slices(
      resources, pipeline, pipeline_id, texture_id, rotation, scale_x, scale_y, color_r,
      color_g, color_b, color_a, slices_xy_uv,
    ) catch {
      err => debug_runtime_error("draw_sprite_uv_slices", err)
    }
  }
}
