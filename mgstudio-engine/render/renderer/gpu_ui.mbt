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
const UI_VIEW_BUFFER_SIZE : UInt64 = 1024UL

///|
const UI_DRAW_FLAG_ANTIALIAS : Int = 4

///|
const UI_DRAW_FLAG_TEXTURED : Int = 1

///|
const UI_GLOBALS_BUFFER_SIZE : UInt64 = 16UL

///|
pub struct UiGpuResources {
  state : Ref[UiGpuResourcesState]
}

///|
struct UiGpuResourcesState {
  mut ui_view_bgl : @wgpu.BindGroupLayout?
  mut ui_view_buf : @wgpu.Buffer?
  mut ui_view_bg : @wgpu.BindGroup?
  mut ui_vertex_buf : @wgpu.Buffer?
  mut ui_vertex_capacity : UInt64
  ui_vertex_data : Array[UInt]
  ui_batches : Array[UiBatch]
  mut ui_vertex_count : UInt
  mut ui_shadow_view_bgl : @wgpu.BindGroupLayout?
  mut ui_shadow_view_buf : @wgpu.Buffer?
  mut ui_shadow_view_bg : @wgpu.BindGroup?
  mut ui_shadow_vertex_buf : @wgpu.Buffer?
  mut ui_shadow_vertex_capacity : UInt64
  ui_shadow_vertex_data : Array[UInt]
  ui_shadow_batches : Array[UiShadowBatch]
  mut ui_shadow_vertex_count : UInt
  mut ui_slice_view_bgl : @wgpu.BindGroupLayout?
  mut ui_slice_view_buf : @wgpu.Buffer?
  mut ui_slice_globals_buf : @wgpu.Buffer?
  mut ui_slice_view_bg : @wgpu.BindGroup?
  mut ui_slice_vertex_buf : @wgpu.Buffer?
  mut ui_slice_vertex_capacity : UInt64
  ui_slice_vertex_data : Array[UInt]
  ui_slice_batches : Array[UiBatch]
  mut ui_slice_vertex_count : UInt
}

///|
fn UiGpuResources::new() -> UiGpuResources {
  {
    state: Ref({
      ui_view_bgl: None,
      ui_view_buf: None,
      ui_view_bg: None,
      ui_vertex_buf: None,
      ui_vertex_capacity: 0UL,
      ui_vertex_data: [],
      ui_batches: [],
      ui_vertex_count: 0U,
      ui_shadow_view_bgl: None,
      ui_shadow_view_buf: None,
      ui_shadow_view_bg: None,
      ui_shadow_vertex_buf: None,
      ui_shadow_vertex_capacity: 0UL,
      ui_shadow_vertex_data: [],
      ui_shadow_batches: [],
      ui_shadow_vertex_count: 0U,
      ui_slice_view_bgl: None,
      ui_slice_view_buf: None,
      ui_slice_globals_buf: None,
      ui_slice_view_bg: None,
      ui_slice_vertex_buf: None,
      ui_slice_vertex_capacity: 0UL,
      ui_slice_vertex_data: [],
      ui_slice_batches: [],
      ui_slice_vertex_count: 0U,
    }),
  }
}

///|
fn UiGpuResources::release(self : UiGpuResources) -> Unit {
  let state = self.state.val
  if state.ui_view_bg is Some(value) {
    value.release()
  }
  if state.ui_shadow_view_bg is Some(value) {
    value.release()
  }
  if state.ui_slice_view_bg is Some(value) {
    value.release()
  }
  if state.ui_view_bgl is Some(value) {
    value.release()
  }
  if state.ui_shadow_view_bgl is Some(value) {
    value.release()
  }
  if state.ui_slice_view_bgl is Some(value) {
    value.release()
  }
  if state.ui_view_buf is Some(value) {
    value.release()
  }
  if state.ui_vertex_buf is Some(value) {
    value.release()
  }
  if state.ui_shadow_view_buf is Some(value) {
    value.release()
  }
  if state.ui_shadow_vertex_buf is Some(value) {
    value.release()
  }
  if state.ui_slice_view_buf is Some(value) {
    value.release()
  }
  if state.ui_slice_globals_buf is Some(value) {
    value.release()
  }
  if state.ui_slice_vertex_buf is Some(value) {
    value.release()
  }
}

///|
let ui_gpu_resources_resource_key : @ecs.ResourceKey[UiGpuResources] = @ecs.register_resource(
  debug_name="mgstudio_ui_render::UiGpuResources",
  finalizer=fn(resources : UiGpuResources) { resources.release() },
)

///|
pub fn init_ui_gpu_resources(world : @ecs.World) -> Unit {
  if world.get_resource(ui_gpu_resources_resource_key) is None {
    world.insert_resource(ui_gpu_resources_resource_key, UiGpuResources::new())
  }
}

///|
fn ui_gpu_resources_for_world(world : @ecs.World) -> UiGpuResources? {
  world.get_resource(ui_gpu_resources_resource_key)
}

///|
fn attach_ui_gpu_resources(
  frame : GpuFrameState,
  resources : UiGpuResources,
) -> Unit {
  if frame.ui_resources is None {
    resources.state.val.ui_vertex_data.clear()
    resources.state.val.ui_batches.clear()
    resources.state.val.ui_vertex_count = 0U
    resources.state.val.ui_shadow_vertex_data.clear()
    resources.state.val.ui_shadow_batches.clear()
    resources.state.val.ui_shadow_vertex_count = 0U
    resources.state.val.ui_slice_vertex_data.clear()
    resources.state.val.ui_slice_batches.clear()
    resources.state.val.ui_slice_vertex_count = 0U
  }
  frame.ui_resources = Some(resources)
}

///|
fn ui_view_uniform_bytes(pass_state : GpuPassState) -> Bytes {
  let words : Array[UInt] = [
    f32_bits(pass_state.clip_from_world.x_axis_x),
    f32_bits(pass_state.clip_from_world.x_axis_y),
    f32_bits(pass_state.clip_from_world.x_axis_z),
    f32_bits(pass_state.clip_from_world.x_axis_w),
    f32_bits(pass_state.clip_from_world.y_axis_x),
    f32_bits(pass_state.clip_from_world.y_axis_y),
    f32_bits(pass_state.clip_from_world.y_axis_z),
    f32_bits(pass_state.clip_from_world.y_axis_w),
    f32_bits(pass_state.clip_from_world.z_axis_x),
    f32_bits(pass_state.clip_from_world.z_axis_y),
    f32_bits(pass_state.clip_from_world.z_axis_z),
    f32_bits(pass_state.clip_from_world.z_axis_w),
    f32_bits(pass_state.clip_from_world.w_axis_x),
    f32_bits(pass_state.clip_from_world.w_axis_y),
    f32_bits(pass_state.clip_from_world.w_axis_z),
    f32_bits(pass_state.clip_from_world.w_axis_w),
  ]
  let target_word_count = (UI_VIEW_BUFFER_SIZE / 4UL).to_int()
  for _ in words.length()..<target_word_count {
    words.push(0U)
  }
  u32le_pack(words)
}

///|
fn ui_globals_uniform_bytes() -> Bytes {
  u32le_pack([0U, 0U, 0U, 0U])
}

///|
fn ui_box_shadow_sample_count(samples : Int) -> Int {
  if samples < 1 {
    1
  } else if samples > 64 {
    64
  } else {
    samples
  }
}

///|
fn ensure_ui_resources(
  resources : UiGpuResources,
  backend : RenderContext,
) -> Unit raise RenderContextError {
  ensure_sprite_texture_layout(backend)
  if resources.state.val.ui_view_bgl is None {
    let view_builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=1UL)
    let ok = view_builder.add_buffer(
      0U,
      ss(@wgpu.SHADER_STAGE_VERTEX | @wgpu.SHADER_STAGE_FRAGMENT),
      @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
    )
    if !ok {
      view_builder.free()
      fatal("wgpu: failed to build ui view bind group layout")
    }
    let view_bgl = view_builder.finish(
      backend.device,
      label="mgstudio_ui_view_bind_group_layout",
    )
    resources.state.val.ui_view_bgl = Some(view_bgl)
  }
  if resources.state.val.ui_view_buf is None {
    resources.state.val.ui_view_buf = Some(
      backend.device.create_buffer(
        size=UI_VIEW_BUFFER_SIZE,
        usage=bu(@wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST),
      ),
    )
    resources.state.val.ui_view_bg = None
  }
  if resources.state.val.ui_view_bg is None {
    guard resources.state.val.ui_view_bgl is Some(layout) else { return }
    guard resources.state.val.ui_view_buf is Some(view_buf) else { return }
    let builder = @wgpu.BindGroupBuilder::new(max_entries=1UL)
    let ok = builder.add_buffer(0U, view_buf, size=UI_VIEW_BUFFER_SIZE)
    if !ok {
      builder.free()
      fatal("wgpu: failed to build ui view bind group")
    }
    resources.state.val.ui_view_bg = Some(
      builder.finish(
        backend.device,
        layout,
        label="mgstudio_ui_view_bind_group",
      ),
    )
  }
  if resources.state.val.ui_vertex_buf is Some(_) {
    return
  }
  let vertex_usage = bu(@wgpu.BUFFER_USAGE_VERTEX | @wgpu.BUFFER_USAGE_COPY_DST)
  let vertex_cap = 65536UL
  let vertex_buf = backend.device.create_buffer(
    size=vertex_cap,
    usage=vertex_usage,
  )
  resources.state.val.ui_vertex_buf = Some(vertex_buf)
  resources.state.val.ui_vertex_capacity = vertex_cap
  resources.state.val.ui_vertex_data.clear()
  resources.state.val.ui_batches.clear()
  resources.state.val.ui_vertex_count = 0U
}

///|
fn ensure_ui_shadow_resources(
  resources : UiGpuResources,
  backend : RenderContext,
) -> Unit raise RenderContextError {
  if resources.state.val.ui_shadow_view_bgl is None {
    let builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=1UL)
    let ok = builder.add_buffer(
      0U,
      ss(@wgpu.SHADER_STAGE_VERTEX | @wgpu.SHADER_STAGE_FRAGMENT),
      @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
    )
    if !ok {
      builder.free()
      fatal("wgpu: failed to build ui box shadow view bind group layout")
    }
    let view_bgl = builder.finish(
      backend.device,
      label="mgstudio_ui_box_shadow_view_bind_group_layout",
    )
    resources.state.val.ui_shadow_view_bgl = Some(view_bgl)
  }
  if resources.state.val.ui_shadow_view_buf is None {
    resources.state.val.ui_shadow_view_buf = Some(
      backend.device.create_buffer(
        size=UI_VIEW_BUFFER_SIZE,
        usage=bu(@wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST),
      ),
    )
    resources.state.val.ui_shadow_view_bg = None
  }
  if resources.state.val.ui_shadow_view_bg is None {
    guard resources.state.val.ui_shadow_view_bgl is Some(layout) else { return }
    guard resources.state.val.ui_shadow_view_buf is Some(view_buf) else {
      return
    }
    let builder = @wgpu.BindGroupBuilder::new(max_entries=1UL)
    let ok = builder.add_buffer(0U, view_buf, size=UI_VIEW_BUFFER_SIZE)
    if !ok {
      builder.free()
      fatal("wgpu: failed to build ui box shadow view bind group")
    }
    resources.state.val.ui_shadow_view_bg = Some(
      builder.finish(
        backend.device,
        layout,
        label="mgstudio_ui_box_shadow_view_bind_group",
      ),
    )
  }
  if resources.state.val.ui_shadow_vertex_buf is Some(_) {
    return
  }
  let vertex_usage = bu(@wgpu.BUFFER_USAGE_VERTEX | @wgpu.BUFFER_USAGE_COPY_DST)
  let vertex_cap = 65536UL
  let vertex_buf = backend.device.create_buffer(
    size=vertex_cap,
    usage=vertex_usage,
  )
  resources.state.val.ui_shadow_vertex_buf = Some(vertex_buf)
  resources.state.val.ui_shadow_vertex_capacity = vertex_cap
  resources.state.val.ui_shadow_vertex_data.clear()
  resources.state.val.ui_shadow_batches.clear()
  resources.state.val.ui_shadow_vertex_count = 0U
}

///|
fn ensure_ui_slice_resources(
  resources : UiGpuResources,
  backend : RenderContext,
) -> Unit raise RenderContextError {
  ensure_sprite_texture_layout(backend)
  if resources.state.val.ui_slice_view_bgl is None {
    let view_builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=2UL)
    let view_ok = view_builder.add_buffer(
        0U,
        ss(@wgpu.SHADER_STAGE_VERTEX | @wgpu.SHADER_STAGE_FRAGMENT),
        @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
      ) &&
      view_builder.add_buffer(
        1U,
        ss(@wgpu.SHADER_STAGE_VERTEX | @wgpu.SHADER_STAGE_FRAGMENT),
        @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
      )
    if !view_ok {
      view_builder.free()
      fatal("wgpu: failed to build ui texture slice view bind group layout")
    }
    let view_bgl = view_builder.finish(
      backend.device,
      label="mgstudio_ui_texture_slice_view_bind_group_layout",
    )
    resources.state.val.ui_slice_view_bgl = Some(view_bgl)
  }
  if resources.state.val.ui_slice_view_buf is None {
    resources.state.val.ui_slice_view_buf = Some(
      backend.device.create_buffer(
        size=UI_VIEW_BUFFER_SIZE,
        usage=bu(@wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST),
      ),
    )
    resources.state.val.ui_slice_view_bg = None
  }
  if resources.state.val.ui_slice_globals_buf is None {
    resources.state.val.ui_slice_globals_buf = Some(
      backend.device.create_buffer(
        size=UI_GLOBALS_BUFFER_SIZE,
        usage=bu(@wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST),
      ),
    )
    resources.state.val.ui_slice_view_bg = None
  }
  if resources.state.val.ui_slice_view_bg is None {
    guard resources.state.val.ui_slice_view_bgl is Some(layout) else { return }
    guard resources.state.val.ui_slice_view_buf is Some(view_buf) else {
      return
    }
    guard resources.state.val.ui_slice_globals_buf is Some(globals_buf) else {
      return
    }
    let builder = @wgpu.BindGroupBuilder::new(max_entries=2UL)
    let ok = builder.add_buffer(0U, view_buf, size=UI_VIEW_BUFFER_SIZE) &&
      builder.add_buffer(1U, globals_buf, size=UI_GLOBALS_BUFFER_SIZE)
    if !ok {
      builder.free()
      fatal("wgpu: failed to build ui texture slice view bind group")
    }
    resources.state.val.ui_slice_view_bg = Some(
      builder.finish(
        backend.device,
        layout,
        label="mgstudio_ui_texture_slice_view_bind_group",
      ),
    )
  }
  if resources.state.val.ui_slice_vertex_buf is Some(_) {
    return
  }
  let vertex_usage = bu(@wgpu.BUFFER_USAGE_VERTEX | @wgpu.BUFFER_USAGE_COPY_DST)
  let vertex_cap = 65536UL
  let vertex_buf = backend.device.create_buffer(
    size=vertex_cap,
    usage=vertex_usage,
  )
  resources.state.val.ui_slice_vertex_buf = Some(vertex_buf)
  resources.state.val.ui_slice_vertex_capacity = vertex_cap
  resources.state.val.ui_slice_vertex_data.clear()
  resources.state.val.ui_slice_batches.clear()
  resources.state.val.ui_slice_vertex_count = 0U
}

///|
pub fn ui_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  guard render_context_for_world(world) is Some(backend) else { return None }
  guard ui_gpu_resources_for_world(world) is Some(resources) else {
    return None
  }
  ensure_ui_resources(resources, backend) catch {
    _ => return None
  }
  guard resources.state.val.ui_view_bgl is Some(view_layout) else {
    return None
  }
  guard backend.texture_resources.state.val.sprite_texture_bgl
    is Some(texture_layout) else {
    return None
  }
  Some([view_layout, texture_layout])
}

///|
pub fn ui_shadow_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  guard render_context_for_world(world) is Some(backend) else { return None }
  guard ui_gpu_resources_for_world(world) is Some(resources) else {
    return None
  }
  ensure_ui_shadow_resources(resources, backend) catch {
    _ => return None
  }
  guard resources.state.val.ui_shadow_view_bgl is Some(view_layout) else {
    return None
  }
  Some([view_layout])
}

///|
pub fn ui_slice_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  guard render_context_for_world(world) is Some(backend) else { return None }
  guard ui_gpu_resources_for_world(world) is Some(resources) else {
    return None
  }
  ensure_ui_slice_resources(resources, backend) catch {
    _ => return None
  }
  guard resources.state.val.ui_slice_view_bgl is Some(view_layout) else {
    return None
  }
  guard backend.texture_resources.state.val.sprite_texture_bgl
    is Some(texture_layout) else {
    return None
  }
  Some([view_layout, texture_layout])
}

///|
fn ui_push_vertex(
  words : Array[UInt],
  center_x : Float,
  center_y : Float,
  cosv : Float,
  sinv : Float,
  local_x : Float,
  local_y : Float,
  uv_x : Float,
  uv_y : Float,
  color_r : Float,
  color_g : Float,
  color_b : Float,
  color_a : Float,
  flags : Int,
  radius_tl : Float,
  radius_tr : Float,
  radius_br : Float,
  radius_bl : Float,
  border_left : Float,
  border_top : Float,
  border_right : Float,
  border_bottom : Float,
  size_x : Float,
  size_y : Float,
) -> Unit {
  let rotated_x = local_x * cosv - local_y * sinv
  let rotated_y = local_x * sinv + local_y * cosv
  words.push(f32_bits(center_x + rotated_x))
  words.push(f32_bits(center_y + rotated_y))
  words.push(f32_bits(0.0F))
  words.push(f32_bits(uv_x))
  words.push(f32_bits(uv_y))
  words.push(f32_bits(color_r))
  words.push(f32_bits(color_g))
  words.push(f32_bits(color_b))
  words.push(f32_bits(color_a))
  words.push(flags.reinterpret_as_uint())
  words.push(f32_bits(radius_tl))
  words.push(f32_bits(radius_tr))
  words.push(f32_bits(radius_br))
  words.push(f32_bits(radius_bl))
  words.push(f32_bits(border_left))
  words.push(f32_bits(border_top))
  words.push(f32_bits(border_right))
  words.push(f32_bits(border_bottom))
  words.push(f32_bits(size_x))
  words.push(f32_bits(size_y))
  words.push(f32_bits(local_x))
  words.push(f32_bits(-local_y))
}

///|
fn ui_enqueue_rect(
  resources : UiGpuResources,
  backend : RenderContext,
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
  flags : Int,
  radius_tl : Float,
  radius_tr : Float,
  radius_br : Float,
  radius_bl : Float,
  border_left : Float,
  border_top : Float,
  border_right : Float,
  border_bottom : Float,
) -> Unit raise RenderContextError {
  guard resolve_draw_texture(backend, texture_id) is Some(tex) else { return }
  let anti_alias = (flags & UI_DRAW_FLAG_ANTIALIAS) != 0
  let shader_flags = flags - (flags & UI_DRAW_FLAG_ANTIALIAS)
  let cosv = cosf(rotation)
  let sinv = sinf(rotation)
  let half_width = scale_x * 0.5F
  let half_height = scale_y * 0.5F
  let size_x = half_width.abs() * 2.0F
  let size_y = half_height.abs() * 2.0F
  let first_vertex = resources.state.val.ui_vertex_count
  resources.state.val.ui_vertex_count = first_vertex + 6U
  ui_push_vertex(
    resources.state.val.ui_vertex_data,
    x,
    y,
    cosv,
    sinv,
    -half_width,
    half_height,
    uv_min_x,
    uv_min_y,
    color_r,
    color_g,
    color_b,
    color_a,
    shader_flags,
    radius_tl,
    radius_tr,
    radius_br,
    radius_bl,
    border_left,
    border_top,
    border_right,
    border_bottom,
    size_x,
    size_y,
  )
  ui_push_vertex(
    resources.state.val.ui_vertex_data,
    x,
    y,
    cosv,
    sinv,
    -half_width,
    -half_height,
    uv_min_x,
    uv_max_y,
    color_r,
    color_g,
    color_b,
    color_a,
    shader_flags,
    radius_tl,
    radius_tr,
    radius_br,
    radius_bl,
    border_left,
    border_top,
    border_right,
    border_bottom,
    size_x,
    size_y,
  )
  ui_push_vertex(
    resources.state.val.ui_vertex_data,
    x,
    y,
    cosv,
    sinv,
    half_width,
    -half_height,
    uv_max_x,
    uv_max_y,
    color_r,
    color_g,
    color_b,
    color_a,
    shader_flags,
    radius_tl,
    radius_tr,
    radius_br,
    radius_bl,
    border_left,
    border_top,
    border_right,
    border_bottom,
    size_x,
    size_y,
  )
  ui_push_vertex(
    resources.state.val.ui_vertex_data,
    x,
    y,
    cosv,
    sinv,
    -half_width,
    half_height,
    uv_min_x,
    uv_min_y,
    color_r,
    color_g,
    color_b,
    color_a,
    shader_flags,
    radius_tl,
    radius_tr,
    radius_br,
    radius_bl,
    border_left,
    border_top,
    border_right,
    border_bottom,
    size_x,
    size_y,
  )
  ui_push_vertex(
    resources.state.val.ui_vertex_data,
    x,
    y,
    cosv,
    sinv,
    half_width,
    -half_height,
    uv_max_x,
    uv_max_y,
    color_r,
    color_g,
    color_b,
    color_a,
    shader_flags,
    radius_tl,
    radius_tr,
    radius_br,
    radius_bl,
    border_left,
    border_top,
    border_right,
    border_bottom,
    size_x,
    size_y,
  )
  ui_push_vertex(
    resources.state.val.ui_vertex_data,
    x,
    y,
    cosv,
    sinv,
    half_width,
    half_height,
    uv_max_x,
    uv_min_y,
    color_r,
    color_g,
    color_b,
    color_a,
    shader_flags,
    radius_tl,
    radius_tr,
    radius_br,
    radius_bl,
    border_left,
    border_top,
    border_right,
    border_bottom,
    size_x,
    size_y,
  )
  let batch_count = resources.state.val.ui_batches.length()
  if batch_count > 0 &&
    resources.state.val.ui_batches[batch_count - 1].texture_id == tex.id &&
    resources.state.val.ui_batches[batch_count - 1].anti_alias == anti_alias &&
    resources.state.val.ui_batches[batch_count - 1].pipeline_id == pipeline_id {
    resources.state.val.ui_batches[batch_count - 1].instance_count = resources.state.val.ui_batches[batch_count -
      1].instance_count +
      6U
  } else {
    resources.state.val.ui_batches.push({
      texture_id: tex.id,
      first_instance: first_vertex,
      instance_count: 6U,
      anti_alias,
      pipeline_id,
      pipeline,
    })
  }
}

///|
fn ui_slice_push_vertex(
  words : Array[UInt],
  center_x : Float,
  center_y : Float,
  cosv : Float,
  sinv : Float,
  local_x : Float,
  local_y : Float,
  uv_x : Float,
  uv_y : Float,
  color_r : Float,
  color_g : Float,
  color_b : Float,
  color_a : Float,
  texture_slice_l : Float,
  texture_slice_t : Float,
  texture_slice_r : Float,
  texture_slice_b : Float,
  target_slice_l : Float,
  target_slice_t : Float,
  target_slice_r : Float,
  target_slice_b : Float,
  repeat_side_x : Float,
  repeat_side_y : Float,
  repeat_center_x : Float,
  repeat_center_y : Float,
  atlas_l : Float,
  atlas_t : Float,
  atlas_r : Float,
  atlas_b : Float,
) -> Unit {
  let rotated_x = local_x * cosv - local_y * sinv
  let rotated_y = local_x * sinv + local_y * cosv
  words.push(f32_bits(center_x + rotated_x))
  words.push(f32_bits(center_y + rotated_y))
  words.push(f32_bits(0.0F))
  words.push(f32_bits(uv_x))
  words.push(f32_bits(uv_y))
  words.push(f32_bits(color_r))
  words.push(f32_bits(color_g))
  words.push(f32_bits(color_b))
  words.push(f32_bits(color_a))
  words.push(f32_bits(texture_slice_l))
  words.push(f32_bits(texture_slice_t))
  words.push(f32_bits(texture_slice_r))
  words.push(f32_bits(texture_slice_b))
  words.push(f32_bits(target_slice_l))
  words.push(f32_bits(target_slice_t))
  words.push(f32_bits(target_slice_r))
  words.push(f32_bits(target_slice_b))
  words.push(f32_bits(repeat_side_x))
  words.push(f32_bits(repeat_side_y))
  words.push(f32_bits(repeat_center_x))
  words.push(f32_bits(repeat_center_y))
  words.push(f32_bits(atlas_l))
  words.push(f32_bits(atlas_t))
  words.push(f32_bits(atlas_r))
  words.push(f32_bits(atlas_b))
}

///|
fn ui_enqueue_texture_slice(
  resources : UiGpuResources,
  backend : RenderContext,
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
  texture_slice_l : Float,
  texture_slice_t : Float,
  texture_slice_r : Float,
  texture_slice_b : Float,
  target_slice_l : Float,
  target_slice_t : Float,
  target_slice_r : Float,
  target_slice_b : Float,
  repeat_side_x : Float,
  repeat_side_y : Float,
  repeat_center_x : Float,
  repeat_center_y : Float,
  atlas_l : Float,
  atlas_t : Float,
  atlas_r : Float,
  atlas_b : Float,
) -> Unit raise RenderContextError {
  guard resolve_draw_texture(backend, texture_id) is Some(tex) else { return }
  let cosv = cosf(rotation)
  let sinv = sinf(rotation)
  let half_width = scale_x * 0.5F
  let half_height = scale_y * 0.5F
  let first_vertex = resources.state.val.ui_slice_vertex_count
  resources.state.val.ui_slice_vertex_count = first_vertex + 6U
  ui_slice_push_vertex(
    resources.state.val.ui_slice_vertex_data,
    x,
    y,
    cosv,
    sinv,
    -half_width,
    half_height,
    0.0F,
    0.0F,
    color_r,
    color_g,
    color_b,
    color_a,
    texture_slice_l,
    texture_slice_t,
    texture_slice_r,
    texture_slice_b,
    target_slice_l,
    target_slice_t,
    target_slice_r,
    target_slice_b,
    repeat_side_x,
    repeat_side_y,
    repeat_center_x,
    repeat_center_y,
    atlas_l,
    atlas_t,
    atlas_r,
    atlas_b,
  )
  ui_slice_push_vertex(
    resources.state.val.ui_slice_vertex_data,
    x,
    y,
    cosv,
    sinv,
    -half_width,
    -half_height,
    0.0F,
    1.0F,
    color_r,
    color_g,
    color_b,
    color_a,
    texture_slice_l,
    texture_slice_t,
    texture_slice_r,
    texture_slice_b,
    target_slice_l,
    target_slice_t,
    target_slice_r,
    target_slice_b,
    repeat_side_x,
    repeat_side_y,
    repeat_center_x,
    repeat_center_y,
    atlas_l,
    atlas_t,
    atlas_r,
    atlas_b,
  )
  ui_slice_push_vertex(
    resources.state.val.ui_slice_vertex_data,
    x,
    y,
    cosv,
    sinv,
    half_width,
    -half_height,
    1.0F,
    1.0F,
    color_r,
    color_g,
    color_b,
    color_a,
    texture_slice_l,
    texture_slice_t,
    texture_slice_r,
    texture_slice_b,
    target_slice_l,
    target_slice_t,
    target_slice_r,
    target_slice_b,
    repeat_side_x,
    repeat_side_y,
    repeat_center_x,
    repeat_center_y,
    atlas_l,
    atlas_t,
    atlas_r,
    atlas_b,
  )
  ui_slice_push_vertex(
    resources.state.val.ui_slice_vertex_data,
    x,
    y,
    cosv,
    sinv,
    -half_width,
    half_height,
    0.0F,
    0.0F,
    color_r,
    color_g,
    color_b,
    color_a,
    texture_slice_l,
    texture_slice_t,
    texture_slice_r,
    texture_slice_b,
    target_slice_l,
    target_slice_t,
    target_slice_r,
    target_slice_b,
    repeat_side_x,
    repeat_side_y,
    repeat_center_x,
    repeat_center_y,
    atlas_l,
    atlas_t,
    atlas_r,
    atlas_b,
  )
  ui_slice_push_vertex(
    resources.state.val.ui_slice_vertex_data,
    x,
    y,
    cosv,
    sinv,
    half_width,
    -half_height,
    1.0F,
    1.0F,
    color_r,
    color_g,
    color_b,
    color_a,
    texture_slice_l,
    texture_slice_t,
    texture_slice_r,
    texture_slice_b,
    target_slice_l,
    target_slice_t,
    target_slice_r,
    target_slice_b,
    repeat_side_x,
    repeat_side_y,
    repeat_center_x,
    repeat_center_y,
    atlas_l,
    atlas_t,
    atlas_r,
    atlas_b,
  )
  ui_slice_push_vertex(
    resources.state.val.ui_slice_vertex_data,
    x,
    y,
    cosv,
    sinv,
    half_width,
    half_height,
    1.0F,
    0.0F,
    color_r,
    color_g,
    color_b,
    color_a,
    texture_slice_l,
    texture_slice_t,
    texture_slice_r,
    texture_slice_b,
    target_slice_l,
    target_slice_t,
    target_slice_r,
    target_slice_b,
    repeat_side_x,
    repeat_side_y,
    repeat_center_x,
    repeat_center_y,
    atlas_l,
    atlas_t,
    atlas_r,
    atlas_b,
  )
  let batch_count = resources.state.val.ui_slice_batches.length()
  if batch_count > 0 &&
    resources.state.val.ui_slice_batches[batch_count - 1].texture_id == tex.id &&
    resources.state.val.ui_slice_batches[batch_count - 1].pipeline_id ==
    pipeline_id {
    resources.state.val.ui_slice_batches[batch_count - 1].instance_count = resources.state.val.ui_slice_batches[batch_count -
      1].instance_count +
      6U
  } else {
    resources.state.val.ui_slice_batches.push({
      texture_id: tex.id,
      first_instance: first_vertex,
      instance_count: 6U,
      anti_alias: false,
      pipeline_id,
      pipeline,
    })
  }
}

///|
fn ui_shadow_push_vertex(
  words : Array[UInt],
  center_x : Float,
  center_y : Float,
  cosv : Float,
  sinv : Float,
  local_x : Float,
  local_y : Float,
  uv_x : Float,
  uv_y : Float,
  color_r : Float,
  color_g : Float,
  color_b : Float,
  color_a : Float,
  size_x : Float,
  size_y : Float,
  radius_tl : Float,
  radius_tr : Float,
  radius_br : Float,
  radius_bl : Float,
  blur : Float,
  bounds_x : Float,
  bounds_y : Float,
) -> Unit {
  let rotated_x = local_x * cosv - local_y * sinv
  let rotated_y = local_x * sinv + local_y * cosv
  words.push(f32_bits(center_x + rotated_x))
  words.push(f32_bits(center_y + rotated_y))
  words.push(f32_bits(0.0F))
  words.push(f32_bits(uv_x))
  words.push(f32_bits(uv_y))
  words.push(f32_bits(color_r))
  words.push(f32_bits(color_g))
  words.push(f32_bits(color_b))
  words.push(f32_bits(color_a))
  words.push(f32_bits(size_x))
  words.push(f32_bits(size_y))
  words.push(f32_bits(radius_tl))
  words.push(f32_bits(radius_tr))
  words.push(f32_bits(radius_br))
  words.push(f32_bits(radius_bl))
  words.push(f32_bits(blur))
  words.push(f32_bits(bounds_x))
  words.push(f32_bits(bounds_y))
}

///|
fn ui_enqueue_box_shadow(
  resources : UiGpuResources,
  pipeline : @wgpu.RenderPipeline,
  pipeline_id : UInt64,
  x : Float,
  y : Float,
  rotation : Float,
  bounds_x : Float,
  bounds_y : Float,
  color_r : Float,
  color_g : Float,
  color_b : Float,
  color_a : Float,
  size_x : Float,
  size_y : Float,
  radius_tl : Float,
  radius_tr : Float,
  radius_br : Float,
  radius_bl : Float,
  blur : Float,
  samples : Int,
) -> Unit {
  let effective_samples = ui_box_shadow_sample_count(samples)
  let cosv = cosf(rotation)
  let sinv = sinf(rotation)
  let half_width = bounds_x * 0.5F
  let half_height = bounds_y * 0.5F
  let first_vertex = resources.state.val.ui_shadow_vertex_count
  resources.state.val.ui_shadow_vertex_count = first_vertex + 6U
  ui_shadow_push_vertex(
    resources.state.val.ui_shadow_vertex_data,
    x,
    y,
    cosv,
    sinv,
    -half_width,
    half_height,
    0.0F,
    0.0F,
    color_r,
    color_g,
    color_b,
    color_a,
    size_x,
    size_y,
    radius_tl,
    radius_tr,
    radius_br,
    radius_bl,
    blur,
    bounds_x,
    bounds_y,
  )
  ui_shadow_push_vertex(
    resources.state.val.ui_shadow_vertex_data,
    x,
    y,
    cosv,
    sinv,
    -half_width,
    -half_height,
    0.0F,
    1.0F,
    color_r,
    color_g,
    color_b,
    color_a,
    size_x,
    size_y,
    radius_tl,
    radius_tr,
    radius_br,
    radius_bl,
    blur,
    bounds_x,
    bounds_y,
  )
  ui_shadow_push_vertex(
    resources.state.val.ui_shadow_vertex_data,
    x,
    y,
    cosv,
    sinv,
    half_width,
    -half_height,
    1.0F,
    1.0F,
    color_r,
    color_g,
    color_b,
    color_a,
    size_x,
    size_y,
    radius_tl,
    radius_tr,
    radius_br,
    radius_bl,
    blur,
    bounds_x,
    bounds_y,
  )
  ui_shadow_push_vertex(
    resources.state.val.ui_shadow_vertex_data,
    x,
    y,
    cosv,
    sinv,
    -half_width,
    half_height,
    0.0F,
    0.0F,
    color_r,
    color_g,
    color_b,
    color_a,
    size_x,
    size_y,
    radius_tl,
    radius_tr,
    radius_br,
    radius_bl,
    blur,
    bounds_x,
    bounds_y,
  )
  ui_shadow_push_vertex(
    resources.state.val.ui_shadow_vertex_data,
    x,
    y,
    cosv,
    sinv,
    half_width,
    -half_height,
    1.0F,
    1.0F,
    color_r,
    color_g,
    color_b,
    color_a,
    size_x,
    size_y,
    radius_tl,
    radius_tr,
    radius_br,
    radius_bl,
    blur,
    bounds_x,
    bounds_y,
  )
  ui_shadow_push_vertex(
    resources.state.val.ui_shadow_vertex_data,
    x,
    y,
    cosv,
    sinv,
    half_width,
    half_height,
    1.0F,
    0.0F,
    color_r,
    color_g,
    color_b,
    color_a,
    size_x,
    size_y,
    radius_tl,
    radius_tr,
    radius_br,
    radius_bl,
    blur,
    bounds_x,
    bounds_y,
  )
  let batch_count = resources.state.val.ui_shadow_batches.length()
  if batch_count > 0 &&
    resources.state.val.ui_shadow_batches[batch_count - 1].samples ==
    effective_samples &&
    resources.state.val.ui_shadow_batches[batch_count - 1].pipeline_id ==
    pipeline_id {
    resources.state.val.ui_shadow_batches[batch_count - 1].instance_count = resources.state.val.ui_shadow_batches[batch_count -
      1].instance_count +
      6U
  } else {
    resources.state.val.ui_shadow_batches.push({
      first_instance: first_vertex,
      instance_count: 6U,
      samples: effective_samples,
      pipeline_id,
      pipeline,
    })
  }
}

///|
fn flush_ui_shadow_batches(backend : RenderContext) -> Unit {
  guard backend.active_frame() is Some(frame) else { return }
  guard frame.ui_resources is Some(resources) else { return }
  guard frame.pass is Some(pass) else { return }
  if resources.state.val.ui_shadow_vertex_count == 0U {
    return
  }
  guard backend.active_pass_state() is Some(pass_state) else { return }
  let word_count = resources.state.val.ui_shadow_vertex_data.length()
  if word_count <= 0 {
    resources.state.val.ui_shadow_vertex_data.clear()
    resources.state.val.ui_shadow_batches.clear()
    resources.state.val.ui_shadow_vertex_count = 0U
    return
  }
  let required_bytes = (word_count * 4).to_uint64()
  if required_bytes > resources.state.val.ui_shadow_vertex_capacity {
    let new_cap = if required_bytes < 256UL { 256UL } else { required_bytes }
    let usage = bu(@wgpu.BUFFER_USAGE_VERTEX | @wgpu.BUFFER_USAGE_COPY_DST)
    let new_buf = backend.device.create_buffer(size=new_cap, usage~)
    if resources.state.val.ui_shadow_vertex_buf is Some(old) {
      old.release()
    }
    resources.state.val.ui_shadow_vertex_buf = Some(new_buf)
    resources.state.val.ui_shadow_vertex_capacity = new_cap
  }
  guard resources.state.val.ui_shadow_vertex_buf is Some(vertex_buf) else {
    return
  }
  guard resources.state.val.ui_shadow_view_buf is Some(view_buf) else { return }
  guard resources.state.val.ui_shadow_view_bg is Some(view_bg) else { return }
  let bytes = u32le_pack(resources.state.val.ui_shadow_vertex_data)
  backend.queue.write_buffer(vertex_buf, 0UL, bytes)
  backend.queue.write_buffer(view_buf, 0UL, ui_view_uniform_bytes(pass_state))
  pass.set_vertex_buffer(0U, vertex_buf, 0UL, required_bytes)
  pass.set_bind_group(0U, view_bg, [])
  for batch in resources.state.val.ui_shadow_batches {
    pass.set_pipeline(batch.pipeline)
    pass.draw(batch.instance_count, 1U, batch.first_instance, 0U)
  }
  resources.state.val.ui_shadow_vertex_data.clear()
  resources.state.val.ui_shadow_batches.clear()
  resources.state.val.ui_shadow_vertex_count = 0U
}

///|
fn flush_ui_slice_batches(
  backend : RenderContext,
) -> Unit raise RenderContextError {
  guard backend.active_frame() is Some(frame) else { return }
  guard frame.ui_resources is Some(resources) else { return }
  guard frame.pass is Some(pass) else { return }
  if resources.state.val.ui_slice_vertex_count == 0U {
    return
  }
  guard backend.active_pass_state() is Some(pass_state) else { return }
  let word_count = resources.state.val.ui_slice_vertex_data.length()
  if word_count <= 0 {
    resources.state.val.ui_slice_vertex_data.clear()
    resources.state.val.ui_slice_batches.clear()
    resources.state.val.ui_slice_vertex_count = 0U
    return
  }
  let required_bytes = (word_count * 4).to_uint64()
  if required_bytes > resources.state.val.ui_slice_vertex_capacity {
    let new_cap = if required_bytes < 256UL { 256UL } else { required_bytes }
    let usage = bu(@wgpu.BUFFER_USAGE_VERTEX | @wgpu.BUFFER_USAGE_COPY_DST)
    let new_buf = backend.device.create_buffer(size=new_cap, usage~)
    if resources.state.val.ui_slice_vertex_buf is Some(old) {
      old.release()
    }
    resources.state.val.ui_slice_vertex_buf = Some(new_buf)
    resources.state.val.ui_slice_vertex_capacity = new_cap
  }
  guard resources.state.val.ui_slice_vertex_buf is Some(vertex_buf) else {
    return
  }
  guard resources.state.val.ui_slice_view_buf is Some(view_buf) else { return }
  guard resources.state.val.ui_slice_globals_buf is Some(globals_buf) else {
    return
  }
  guard resources.state.val.ui_slice_view_bg is Some(view_bg) else { return }
  let bytes = u32le_pack(resources.state.val.ui_slice_vertex_data)
  backend.queue.write_buffer(vertex_buf, 0UL, bytes)
  backend.queue.write_buffer(view_buf, 0UL, ui_view_uniform_bytes(pass_state))
  backend.queue.write_buffer(globals_buf, 0UL, ui_globals_uniform_bytes())
  pass.set_vertex_buffer(0U, vertex_buf, 0UL, required_bytes)
  pass.set_bind_group(0U, view_bg, [])
  for batch in resources.state.val.ui_slice_batches {
    guard resolve_draw_texture(backend, batch.texture_id) is Some(tex) else {
      continue
    }
    guard texture_bind_group_for_draw(backend, tex) is Some(texture_bind_group) else {
      continue
    }
    pass.set_pipeline(batch.pipeline)
    pass.set_bind_group(1U, texture_bind_group, [])
    pass.draw(batch.instance_count, 1U, batch.first_instance, 0U)
  }
  resources.state.val.ui_slice_vertex_data.clear()
  resources.state.val.ui_slice_batches.clear()
  resources.state.val.ui_slice_vertex_count = 0U
}

///|
fn flush_ui_batches(backend : RenderContext) -> Unit raise RenderContextError {
  guard backend.active_frame() is Some(frame) else { return }
  guard frame.ui_resources is Some(resources) else { return }
  guard frame.pass is Some(pass) else { return }
  if resources.state.val.ui_vertex_count == 0U {
    return
  }
  guard backend.active_pass_state() is Some(pass_state) else { return }
  let word_count = resources.state.val.ui_vertex_data.length()
  if word_count <= 0 {
    resources.state.val.ui_vertex_data.clear()
    resources.state.val.ui_batches.clear()
    resources.state.val.ui_vertex_count = 0U
    return
  }
  let required_bytes = (word_count * 4).to_uint64()
  if required_bytes > resources.state.val.ui_vertex_capacity {
    let new_cap = if required_bytes < 256UL { 256UL } else { required_bytes }
    let usage = bu(@wgpu.BUFFER_USAGE_VERTEX | @wgpu.BUFFER_USAGE_COPY_DST)
    let new_buf = backend.device.create_buffer(size=new_cap, usage~)
    if resources.state.val.ui_vertex_buf is Some(old) {
      old.release()
    }
    resources.state.val.ui_vertex_buf = Some(new_buf)
    resources.state.val.ui_vertex_capacity = new_cap
  }
  guard resources.state.val.ui_vertex_buf is Some(vertex_buf) else { return }
  guard resources.state.val.ui_view_buf is Some(view_buf) else { return }
  guard resources.state.val.ui_view_bg is Some(view_bg) else { return }
  let bytes = u32le_pack(resources.state.val.ui_vertex_data)
  backend.queue.write_buffer(vertex_buf, 0UL, bytes)
  backend.queue.write_buffer(view_buf, 0UL, ui_view_uniform_bytes(pass_state))
  pass.set_vertex_buffer(0U, vertex_buf, 0UL, required_bytes)
  pass.set_bind_group(0U, view_bg, [])
  for batch in resources.state.val.ui_batches {
    guard resolve_draw_texture(backend, batch.texture_id) is Some(tex) else {
      continue
    }
    pass.set_pipeline(batch.pipeline)
    guard texture_bind_group_for_draw(backend, tex) is Some(texture_bind_group) else {
      continue
    }
    pass.set_bind_group(1U, texture_bind_group, [])
    pass.draw(batch.instance_count, 1U, batch.first_instance, 0U)
  }
  resources.state.val.ui_vertex_data.clear()
  resources.state.val.ui_batches.clear()
  resources.state.val.ui_vertex_count = 0U
}

///|
pub fn RenderContext::draw_ui_rect(
  self : RenderContext,
  resources : UiGpuResources,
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
  flags : Int,
  radius_tl : Float,
  radius_tr : Float,
  radius_br : Float,
  radius_bl : Float,
  border_left : Float,
  border_top : Float,
  border_right : Float,
  border_bottom : Float,
) -> Unit raise RenderContextError {
  guard self.active_frame() is Some(frame) else { return }
  attach_ui_gpu_resources(frame, resources)
  guard self.active_pass_state() is Some(_) else { return }
  flush_mesh2d_batches(self)
  flush_ui_shadow_batches(self)
  flush_ui_slice_batches(self)
  flush_sprite_batches(self)
  ensure_ui_resources(resources, self)
  ui_enqueue_rect(
    resources, self, pipeline, pipeline_id, texture_id, x, y, rotation, scale_x,
    scale_y, color_r, color_g, color_b, color_a, uv_min_x, uv_min_y, uv_max_x, uv_max_y,
    flags, radius_tl, radius_tr, radius_br, radius_bl, border_left, border_top, border_right,
    border_bottom,
  )
}

///|
pub fn RenderContext::draw_ui_rect_uv_slices(
  self : RenderContext,
  resources : UiGpuResources,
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
  attach_ui_gpu_resources(frame, resources)
  guard self.active_pass_state() is Some(_) else { return }
  if slices_xy_uv.length() < 6 {
    return
  }
  flush_mesh2d_batches(self)
  flush_ui_shadow_batches(self)
  flush_ui_slice_batches(self)
  flush_sprite_batches(self)
  ensure_ui_resources(resources, self)
  guard resolve_draw_texture(self, texture_id) is Some(tex) else { return }
  let mut i = 0
  while i + 5 < slices_xy_uv.length() {
    let x = slices_xy_uv[i]
    let y = slices_xy_uv[i + 1]
    let uv_min_x = slices_xy_uv[i + 2]
    let uv_min_y = slices_xy_uv[i + 3]
    let uv_max_x = slices_xy_uv[i + 4]
    let uv_max_y = slices_xy_uv[i + 5]
    let (_, region_w) = sprite_uv_axis_metrics(uv_min_x, uv_max_x, tex.width)
    let (_, region_h) = sprite_uv_axis_metrics(uv_min_y, uv_max_y, tex.height)
    ui_enqueue_rect(
      resources,
      self,
      pipeline,
      pipeline_id,
      texture_id,
      x,
      y,
      rotation,
      scale_x * region_w,
      scale_y * region_h,
      color_r,
      color_g,
      color_b,
      color_a,
      uv_min_x,
      uv_min_y,
      uv_max_x,
      uv_max_y,
      UI_DRAW_FLAG_TEXTURED,
      0.0F,
      0.0F,
      0.0F,
      0.0F,
      0.0F,
      0.0F,
      0.0F,
      0.0F,
    )
    i = i + 6
  }
}

///|
pub fn RenderContext::draw_ui_texture_slice(
  self : RenderContext,
  resources : UiGpuResources,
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
  texture_slice_l : Float,
  texture_slice_t : Float,
  texture_slice_r : Float,
  texture_slice_b : Float,
  target_slice_l : Float,
  target_slice_t : Float,
  target_slice_r : Float,
  target_slice_b : Float,
  repeat_side_x : Float,
  repeat_side_y : Float,
  repeat_center_x : Float,
  repeat_center_y : Float,
  atlas_l : Float,
  atlas_t : Float,
  atlas_r : Float,
  atlas_b : Float,
) -> Unit raise RenderContextError {
  guard self.active_frame() is Some(frame) else { return }
  attach_ui_gpu_resources(frame, resources)
  guard self.active_pass_state() is Some(_) else { return }
  flush_mesh2d_batches(self)
  flush_ui_shadow_batches(self)
  flush_sprite_batches(self)
  flush_ui_batches(self)
  ensure_ui_slice_resources(resources, self)
  ui_enqueue_texture_slice(
    resources, self, pipeline, pipeline_id, texture_id, x, y, rotation, scale_x,
    scale_y, color_r, color_g, color_b, color_a, texture_slice_l, texture_slice_t,
    texture_slice_r, texture_slice_b, target_slice_l, target_slice_t, target_slice_r,
    target_slice_b, repeat_side_x, repeat_side_y, repeat_center_x, repeat_center_y,
    atlas_l, atlas_t, atlas_r, atlas_b,
  )
}

///|
pub fn RenderContext::draw_ui_box_shadow(
  self : RenderContext,
  resources : UiGpuResources,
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
  size_x : Float,
  size_y : Float,
  radius_tl : Float,
  radius_tr : Float,
  radius_br : Float,
  radius_bl : Float,
  blur : Float,
  samples : Int,
) -> Unit raise RenderContextError {
  guard self.active_frame() is Some(frame) else { return }
  attach_ui_gpu_resources(frame, resources)
  guard self.active_pass_state() is Some(_) else { return }
  texture_id |> ignore
  flush_mesh2d_batches(self)
  flush_ui_slice_batches(self)
  flush_ui_batches(self)
  flush_sprite_batches(self)
  ensure_ui_shadow_resources(resources, self)
  ui_enqueue_box_shadow(
    resources, pipeline, pipeline_id, x, y, rotation, scale_x, scale_y, color_r,
    color_g, color_b, color_a, size_x, size_y, radius_tl, radius_tr, radius_br, radius_bl,
    blur, samples,
  )
}

///|
pub fn draw_ui_rect(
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
  flags~ : Int,
  radius_tl~ : Float,
  radius_tr~ : Float,
  radius_br~ : Float,
  radius_bl~ : Float,
  border_left~ : Float,
  border_top~ : Float,
  border_right~ : Float,
  border_bottom~ : Float,
) -> Unit {
  guard ui_gpu_resources_for_world(world) is Some(resources) else { return }
  guard render_pipeline is Some(pipeline) else { return }
  if render_context_for_world(world) is Some(backend) {
    backend.draw_ui_rect(
      resources, pipeline, pipeline_id, texture_id, x, y, rotation, scale_x, scale_y,
      color_r, color_g, color_b, color_a, uv_min_x, uv_min_y, uv_max_x, uv_max_y,
      flags, radius_tl, radius_tr, radius_br, radius_bl, border_left, border_top,
      border_right, border_bottom,
    ) catch {
      err => debug_runtime_error("draw_ui_rect", err)
    }
  }
}

///|
pub fn draw_ui_rect_uv_slices(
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
  guard ui_gpu_resources_for_world(world) is Some(resources) else { return }
  guard render_pipeline is Some(pipeline) else { return }
  if render_context_for_world(world) is Some(backend) {
    backend.draw_ui_rect_uv_slices(
      resources, pipeline, pipeline_id, texture_id, rotation, scale_x, scale_y, color_r,
      color_g, color_b, color_a, slices_xy_uv,
    ) catch {
      err => debug_runtime_error("draw_ui_rect_uv_slices", err)
    }
  }
}

///|
pub fn draw_ui_box_shadow(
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
  size_x~ : Float,
  size_y~ : Float,
  radius_tl~ : Float,
  radius_tr~ : Float,
  radius_br~ : Float,
  radius_bl~ : Float,
  blur~ : Float,
  samples~ : Int,
) -> Unit {
  guard ui_gpu_resources_for_world(world) is Some(resources) else { return }
  guard render_pipeline is Some(pipeline) else { return }
  if render_context_for_world(world) is Some(backend) {
    backend.draw_ui_box_shadow(
      resources, pipeline, pipeline_id, texture_id, x, y, rotation, scale_x, scale_y,
      color_r, color_g, color_b, color_a, size_x, size_y, radius_tl, radius_tr, radius_br,
      radius_bl, blur, samples,
    ) catch {
      err => debug_runtime_error("draw_ui_box_shadow", err)
    }
  }
}

///|
pub fn draw_ui_texture_slice(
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
  texture_slice_l~ : Float,
  texture_slice_t~ : Float,
  texture_slice_r~ : Float,
  texture_slice_b~ : Float,
  target_slice_l~ : Float,
  target_slice_t~ : Float,
  target_slice_r~ : Float,
  target_slice_b~ : Float,
  repeat_side_x~ : Float,
  repeat_side_y~ : Float,
  repeat_center_x~ : Float,
  repeat_center_y~ : Float,
  atlas_l~ : Float,
  atlas_t~ : Float,
  atlas_r~ : Float,
  atlas_b~ : Float,
) -> Unit {
  guard ui_gpu_resources_for_world(world) is Some(resources) else { return }
  guard render_pipeline is Some(pipeline) else { return }
  if render_context_for_world(world) is Some(backend) {
    backend.draw_ui_texture_slice(
      resources, pipeline, pipeline_id, texture_id, x, y, rotation, scale_x, scale_y,
      color_r, color_g, color_b, color_a, texture_slice_l, texture_slice_t, texture_slice_r,
      texture_slice_b, target_slice_l, target_slice_t, target_slice_r, target_slice_b,
      repeat_side_x, repeat_side_y, repeat_center_x, repeat_center_y, atlas_l, atlas_t,
      atlas_r, atlas_b,
    ) catch {
      err => debug_runtime_error("draw_ui_texture_slice", err)
    }
  }
}
