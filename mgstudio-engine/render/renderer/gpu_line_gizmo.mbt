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
// Bevy source: `bevy/crates/bevy_gizmos_render/src/pipeline_2d.rs` and
// `pipeline_3d.rs`. The gizmo plugin installs this resource in the RenderWorld;
// the renderer only consumes it while encoding the retained draw commands.
priv struct LineGizmoGpuResources {
  mut view_bind_group_layout : @wgpu.BindGroupLayout?
  mut uniform_bind_group_layout : @wgpu.BindGroupLayout?
  queued_draws : Array[GpuQueuedLineGizmoDraw]
  mut released : Bool
}

///|
fn LineGizmoGpuResources::new() -> LineGizmoGpuResources {
  {
    view_bind_group_layout: None,
    uniform_bind_group_layout: None,
    queued_draws: [],
    released: false,
  }
}

///|
fn LineGizmoGpuResources::release(self : LineGizmoGpuResources) -> Unit {
  if self.released {
    return
  }
  self.released = true
  if self.uniform_bind_group_layout is Some(layout) {
    layout.release()
  }
  if self.view_bind_group_layout is Some(layout) {
    layout.release()
  }
  for draw in self.queued_draws {
    draw.release()
  }
  self.queued_draws.clear()
}

///|
let line_gizmo_gpu_resources_resource_key : @ecs.ResourceKey[
  LineGizmoGpuResources,
] = @ecs.register_resource(
  debug_name="mgstudio_gizmos_render::LineGizmoGpuResources",
  finalizer=fn(resources : LineGizmoGpuResources) { resources.release() },
)

///|
pub fn init_line_gizmo_gpu_resources(world : @ecs.World) -> Unit {
  if world.get_resource(line_gizmo_gpu_resources_resource_key) is None {
    world.insert_resource(
      line_gizmo_gpu_resources_resource_key,
      LineGizmoGpuResources::new(),
    )
  }
}

///|
fn line_gizmo_gpu_resources_for_world(
  world : @ecs.World,
) -> LineGizmoGpuResources? {
  world.get_resource(line_gizmo_gpu_resources_resource_key)
}

///|
fn line_gizmo_create_bind_group_layout(
  backend : RenderContext,
  label : String,
  min_binding_size : UInt64,
) -> @wgpu.BindGroupLayout raise RenderContextError {
  let builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=1UL)
  let ok = builder.add_buffer(
    0U,
    ss(@wgpu.SHADER_STAGE_VERTEX),
    @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
    min_binding_size~,
  )
  if !ok {
    builder.free()
    fatal("wgpu: failed to build line gizmo bind group layout")
  }
  builder.finish(backend.device, label~)
}

///|
fn ensure_line_gizmo_bind_group_layouts(
  resources : LineGizmoGpuResources,
  backend : RenderContext,
) -> Unit raise RenderContextError {
  if resources.view_bind_group_layout is None {
    resources.view_bind_group_layout = Some(
      line_gizmo_create_bind_group_layout(
        backend,
        "mgstudio_line_gizmo_view_bgl",
        MESH3D_VIEW_BUFFER_SIZE,
      ),
    )
  }
  if resources.uniform_bind_group_layout is None {
    resources.uniform_bind_group_layout = Some(
      line_gizmo_create_bind_group_layout(
        backend, "mgstudio_line_gizmo_uniform_bgl", 80UL,
      ),
    )
  }
}

///|
pub fn line_gizmo_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  guard render_context_for_world(world) is Some(backend) else { return None }
  guard line_gizmo_gpu_resources_for_world(world) is Some(resources) else {
    return None
  }
  ensure_line_gizmo_bind_group_layouts(resources, backend) catch {
    _ => return None
  }
  guard resources.view_bind_group_layout is Some(view_layout) else {
    return None
  }
  guard resources.uniform_bind_group_layout is Some(uniform_layout) else {
    return None
  }
  Some([view_layout, uniform_layout])
}

///|
fn line_gizmo_draw_buffer(
  kind : Int,
  list_position_buffer : @wgpu.Buffer,
  list_color_buffer : @wgpu.Buffer,
  strip_position_buffer : @wgpu.Buffer,
  strip_color_buffer : @wgpu.Buffer,
) -> @wgpu.Buffer? {
  match kind {
    0 => Some(list_position_buffer)
    1 => Some(list_color_buffer)
    2 => Some(strip_position_buffer)
    3 => Some(strip_color_buffer)
    _ => None
  }
}

///|
fn line_gizmo_bind_group(
  backend : RenderContext,
  layout : @wgpu.BindGroupLayout,
  buffer : @wgpu.Buffer,
  label : String,
  size : UInt64,
) -> @wgpu.BindGroup? {
  let builder = @wgpu.BindGroupBuilder::new(max_entries=1UL)
  let ok = builder.add_buffer(0U, buffer, size~)
  if !ok {
    builder.free()
    return None
  }
  Some(builder.finish(backend.device, layout, label~))
}

///|
fn RenderContext::draw_line_gizmo_phase(
  self : RenderContext,
  resources : LineGizmoGpuResources,
  pipeline : @wgpu.RenderPipeline,
  line_uniform_bytes : Bytes,
  list_position_buffer : @wgpu.Buffer,
  list_color_buffer : @wgpu.Buffer,
  strip_position_buffer : @wgpu.Buffer,
  strip_color_buffer : @wgpu.Buffer,
  binding_buffer_kinds : Array[Int],
  binding_slots : Array[UInt],
  binding_offsets : Array[UInt64],
  binding_sizes : Array[UInt64],
  vertex_count : UInt,
  instance_count : UInt,
) -> Bool raise RenderContextError {
  if vertex_count == 0U || instance_count == 0U {
    return true
  }
  if binding_buffer_kinds.length() != binding_slots.length() ||
    binding_buffer_kinds.length() != binding_offsets.length() ||
    binding_buffer_kinds.length() != binding_sizes.length() {
    return false
  }
  guard self.active_frame() is Some(frame) else { return false }
  guard frame.pass is Some(pass) else { return false }
  guard self.active_pass_state() is Some(pass_state) else { return false }
  ensure_line_gizmo_bind_group_layouts(resources, self)
  guard resources.view_bind_group_layout is Some(view_layout) else {
    return false
  }
  guard resources.uniform_bind_group_layout is Some(uniform_layout) else {
    return false
  }
  let uniform_usage = bu(
    @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
  )
  let view_buffer = self.device.create_buffer_init(
    usage=uniform_usage,
    mesh3d_view_uniform_bytes(pass_state),
  )
  let uniform_buffer = self.device.create_buffer_init(
    usage=uniform_usage,
    line_uniform_bytes,
  )
  guard line_gizmo_bind_group(
      self,
      view_layout,
      view_buffer,
      "mgstudio_line_gizmo_view_bg",
      MESH3D_VIEW_BUFFER_SIZE,
    )
    is Some(view_bind_group) else {
    frame.transient_buffers.push(view_buffer)
    frame.transient_buffers.push(uniform_buffer)
    return false
  }
  guard line_gizmo_bind_group(
      self, uniform_layout, uniform_buffer, "mgstudio_line_gizmo_uniform_bg", 80UL,
    )
    is Some(uniform_bind_group) else {
    frame.transient_buffers.push(view_buffer)
    frame.transient_buffers.push(uniform_buffer)
    frame.transient_bind_groups.push(view_bind_group)
    return false
  }
  frame.transient_buffers.push(view_buffer)
  frame.transient_buffers.push(uniform_buffer)
  frame.transient_bind_groups.push(view_bind_group)
  frame.transient_bind_groups.push(uniform_bind_group)
  pass.set_pipeline(pipeline)
  pass.set_bind_group(0U, view_bind_group, [])
  pass.set_bind_group(1U, uniform_bind_group, [])
  for index in 0..<binding_buffer_kinds.length() {
    guard line_gizmo_draw_buffer(
        binding_buffer_kinds[index],
        list_position_buffer,
        list_color_buffer,
        strip_position_buffer,
        strip_color_buffer,
      )
      is Some(buffer) else {
      return false
    }
    pass.set_vertex_buffer(
      binding_slots[index],
      buffer,
      binding_offsets[index],
      binding_sizes[index],
    )
  }
  pass.draw(vertex_count, instance_count, 0U, 0U)
  true
}

///|
fn retain_queued_line_gizmo_phase(
  backend : RenderContext,
  resources : LineGizmoGpuResources,
  phase_kind : Int,
) -> Unit {
  let retained : Array[GpuQueuedLineGizmoDraw] = []
  for draw in resources.queued_draws {
    if draw.phase_kind != phase_kind {
      retained.push(draw)
    } else {
      backend.retire_or_release_line_gizmo_buffer(draw.list_position_buffer)
      backend.retire_or_release_line_gizmo_buffer(draw.list_color_buffer)
      backend.retire_or_release_line_gizmo_buffer(draw.strip_position_buffer)
      backend.retire_or_release_line_gizmo_buffer(draw.strip_color_buffer)
    }
  }
  resources.queued_draws.clear()
  for draw in retained {
    resources.queued_draws.push(draw)
  }
}

///|
pub fn clear_line_gizmo_phase_draws(
  world : @ecs.World,
  phase_kind~ : Int,
) -> Unit {
  guard render_context_for_world(world) is Some(backend) else { return }
  guard line_gizmo_gpu_resources_for_world(world) is Some(resources) else {
    return
  }
  retain_queued_line_gizmo_phase(backend, resources, phase_kind)
}

///|
fn RenderContext::retire_or_release_line_gizmo_buffer(
  self : RenderContext,
  buffer : @wgpu.Buffer,
) -> Unit {
  if self.active_frame() is Some(frame) {
    frame.transient_buffers.push(buffer)
  } else {
    buffer.release()
  }
}

///|
pub fn retire_or_release_buffer(
  world : @ecs.World,
  buffer : @wgpu.Buffer,
) -> Unit {
  match render_context_for_world(world) {
    Some(backend) => backend.retire_or_release_line_gizmo_buffer(buffer)
    None => buffer.release()
  }
}

///|
pub fn queue_line_gizmo_phase_draw(
  world : @ecs.World,
  phase_kind~ : Int,
  render_layers_mask~ : Int,
  pipeline_id~ : UInt64,
  line_uniform_bytes~ : Bytes,
  list_position_buffer~ : @wgpu.Buffer,
  list_color_buffer~ : @wgpu.Buffer,
  strip_position_buffer~ : @wgpu.Buffer,
  strip_color_buffer~ : @wgpu.Buffer,
  binding_buffer_kinds~ : Array[Int],
  binding_slots~ : Array[UInt],
  binding_offsets~ : Array[UInt64],
  binding_sizes~ : Array[UInt64],
  vertex_count~ : UInt,
  instance_count~ : UInt,
) -> Unit {
  guard line_gizmo_gpu_resources_for_world(world) is Some(resources) else {
    return
  }
  resources.queued_draws.push({
    phase_kind,
    render_layers_mask,
    pipeline_id,
    line_uniform_bytes,
    list_position_buffer: list_position_buffer.add_ref(),
    list_color_buffer: list_color_buffer.add_ref(),
    strip_position_buffer: strip_position_buffer.add_ref(),
    strip_color_buffer: strip_color_buffer.add_ref(),
    binding_buffer_kinds,
    binding_slots,
    binding_offsets,
    binding_sizes,
    vertex_count,
    instance_count,
  })
}

///|
pub fn execute_queued_line_gizmo_phase_draws(
  world : @ecs.World,
  pipeline_cache : @render_resource.PipelineCache,
  phase_kind~ : Int,
  view_layers_mask~ : Int,
) -> Int {
  guard render_context_for_world(world) is Some(backend) else { return 0 }
  guard line_gizmo_gpu_resources_for_world(world) is Some(resources) else {
    return 0
  }
  let draws = resources.queued_draws.copy()
  let mut drawn = 0
  for draw in draws {
    if draw.phase_kind != phase_kind {
      continue
    }
    if (draw.render_layers_mask & view_layers_mask) == 0 {
      continue
    }
    guard pipeline_cache.get_render_pipeline(
        @render_resource.CachedRenderPipelineId::new(draw.pipeline_id),
      )
      is Some(pipeline) else {
      continue
    }
    let ok = backend.draw_line_gizmo_phase(
      resources,
      pipeline.into_inner(),
      draw.line_uniform_bytes,
      draw.list_position_buffer,
      draw.list_color_buffer,
      draw.strip_position_buffer,
      draw.strip_color_buffer,
      draw.binding_buffer_kinds,
      draw.binding_slots,
      draw.binding_offsets,
      draw.binding_sizes,
      draw.vertex_count,
      draw.instance_count,
    ) catch {
      err => {
        debug_runtime_error("execute_queued_line_gizmo_phase_draws", err)
        false
      }
    }
    if ok {
      drawn = drawn + 1
    }
  }
  drawn
}

///|
