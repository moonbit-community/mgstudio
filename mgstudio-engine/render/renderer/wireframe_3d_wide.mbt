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
// Bevy source: `bevy/crates/bevy_pbr/src/wireframe.rs::WireframeWideBindGroups`.
const WIREFRAME_3D_VERTEX_PULL_PARAMS_SIZE : UInt64 = 16UL

///|
pub(all) struct Wireframe3dWidePreparedBindGroup {
  mesh_id : Int
  bind_group : @wgpu.BindGroup
}

///|
pub fn GpuWireframe3dWideResources::new() -> GpuWireframe3dWideResources {
  {
    params_buffer: None,
    params_capacity: 0UL,
    params_stride: 0UL,
    params_count: 0,
    bind_group_layout: None,
    bind_groups: [],
  }
}

///|
pub fn GpuWireframe3dWideResources::release(
  self : GpuWireframe3dWideResources,
) -> Unit {
  for entry in self.bind_groups {
    entry.bind_group.release()
  }
  self.bind_groups.clear()
  if self.bind_group_layout is Some(layout) {
    layout.release()
    self.bind_group_layout = None
  }
  if self.params_buffer is Some(buffer) {
    buffer.release()
    self.params_buffer = None
  }
  self.params_capacity = 0UL
  self.params_stride = 0UL
  self.params_count = 0
}

///|
fn wireframe_3d_align_up(value : UInt64, alignment : UInt64) -> UInt64 {
  if alignment == 0UL {
    value
  } else {
    (value + alignment - 1UL) / alignment * alignment
  }
}

///|
fn RenderContext::prepare_wireframe_3d_wide_params(
  self : RenderContext,
  resources : GpuWireframe3dWideResources,
  params_words : Array[UInt],
) -> Bool {
  if params_words.length() % 3 != 0 {
    return false
  }
  let count = params_words.length() / 3
  if count == 0 {
    resources.params_count = 0
    return true
  }
  let alignment = self.device
    .limits_min_uniform_buffer_offset_alignment_u32()
    .to_uint64()
  let stride = wireframe_3d_align_up(
    WIREFRAME_3D_VERTEX_PULL_PARAMS_SIZE,
    alignment,
  )
  let required_size = stride * count.to_uint64()
  if resources.params_buffer is None ||
    resources.params_capacity < required_size ||
    resources.params_stride != stride {
    let next_capacity = if required_size > stride {
      required_size
    } else {
      stride
    }
    let next_buffer = self.device.create_buffer(
      size=next_capacity,
      usage=bu(@wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST),
    )
    next_buffer.set_label("wireframe_3d_wide_params")
    match resources.params_buffer {
      Some(old_buffer) =>
        match self.active_frame() {
          Some(frame) => frame.transient_buffers.push(old_buffer)
          None => old_buffer.release()
        }
      None => ()
    }
    resources.params_buffer = Some(next_buffer)
    resources.params_capacity = next_capacity
    resources.params_stride = stride
  }
  let bytes = Array::make(required_size.to_int(), b'\x00')
  for index in 0..<count {
    let encoded = u32le_pack([
      params_words[index * 3],
      params_words[index * 3 + 1],
      params_words[index * 3 + 2],
      0U,
    ])
    let byte_offset = (index.to_uint64() * stride).to_int()
    for byte_index in 0..<encoded.length() {
      bytes[byte_offset + byte_index] = encoded[byte_index]
    }
  }
  guard resources.params_buffer is Some(params_buffer) else { return false }
  self.queue.write_buffer(params_buffer, 0UL, Bytes::from_array(bytes))
  resources.params_count = count
  true
}

///|
fn RenderContext::wireframe_3d_wide_bind_group_layout(
  self : RenderContext,
  resources : GpuWireframe3dWideResources,
) -> @wgpu.BindGroupLayout? {
  match resources.bind_group_layout {
    Some(layout) => Some(layout)
    None => {
      let vertex = ss(@wgpu.SHADER_STAGE_VERTEX)
      let builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=3UL)
      let ok = builder.add_buffer(
          0U,
          vertex,
          @wgpu.BUFFER_BINDING_TYPE_READ_ONLY_STORAGE,
        ) &&
        builder.add_buffer(
          1U,
          vertex,
          @wgpu.BUFFER_BINDING_TYPE_READ_ONLY_STORAGE,
        ) &&
        builder.add_buffer(
          2U,
          vertex,
          @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
          has_dynamic_offset=true,
          min_binding_size=WIREFRAME_3D_VERTEX_PULL_PARAMS_SIZE,
        )
      if !ok {
        builder.free()
        return None
      }
      let layout = builder.finish(
        self.device,
        label="wireframe_wide_bind_group_layout",
      )
      resources.bind_group_layout = Some(layout)
      Some(layout)
    }
  }
}

///|
fn RenderContext::prepare_wireframe_3d_wide_bind_groups(
  self : RenderContext,
  resources : GpuWireframe3dWideResources,
  mesh_ids : Array[Int],
  params_words : Array[UInt],
) -> Bool {
  guard mesh_ids.length() == params_words.length() / 3 else { return false }
  guard self.prepare_wireframe_3d_wide_params(resources, params_words) else {
    return false
  }
  for entry in resources.bind_groups {
    match self.active_frame() {
      Some(frame) => frame.transient_bind_groups.push(entry.bind_group)
      None => entry.bind_group.release()
    }
  }
  resources.bind_groups.clear()
  if mesh_ids.length() == 0 {
    return true
  }
  guard resources.params_buffer is Some(params_buffer) else { return false }
  guard self.wireframe_3d_wide_bind_group_layout(resources) is Some(layout) else {
    return false
  }
  for mesh_id in mesh_ids {
    guard mesh_id >= 0 else { continue }
    guard find_mesh(self, mesh_id) is Some(mesh) else { continue }
    let storage_usage = @wgpu.BUFFER_USAGE_STORAGE
    if (mesh.vertex_buf.usage_u64().raw & storage_usage) == 0UL ||
      (mesh.index_buf.usage_u64().raw & storage_usage) == 0UL {
      return false
    }
    let builder = @wgpu.BindGroupBuilder::new(max_entries=3UL)
    let ok = builder.add_buffer(0U, mesh.vertex_buf) &&
      builder.add_buffer(1U, mesh.index_buf) &&
      builder.add_buffer(
        2U,
        params_buffer,
        size=WIREFRAME_3D_VERTEX_PULL_PARAMS_SIZE,
      )
    if !ok {
      builder.free()
      return false
    }
    let bind_group = builder.finish(
      self.device,
      layout,
      label="wireframe_3d_wide_bind_group",
    )
    resources.bind_groups.push({ mesh_id, bind_group, })
  }
  true
}

///|
pub fn prepare_wireframe_3d_wide_bind_groups(
  world : @ecs.World,
  resources : GpuWireframe3dWideResources,
  mesh_ids : Array[Int],
  params_words : Array[UInt],
) -> Bool {
  guard render_context_for_world(world) is Some(backend) else { return false }
  backend.prepare_wireframe_3d_wide_bind_groups(
    resources, mesh_ids, params_words,
  )
}

///|
fn GpuWireframe3dWideResources::bind_group(
  self : GpuWireframe3dWideResources,
  mesh : GpuMeshInfo,
) -> @wgpu.BindGroup? {
  for entry in self.bind_groups {
    if entry.mesh_id == mesh.id {
      return Some(entry.bind_group)
    }
  }
  None
}

///|
fn GpuWireframe3dWideResources::dynamic_offset(
  self : GpuWireframe3dWideResources,
  params_index : Int,
) -> UInt? {
  if params_index < 0 || params_index >= self.params_count {
    return None
  }
  let offset = params_index.to_uint64() * self.params_stride
  if offset > 0xffffffffUL {
    return None
  }
  Some(offset.to_uint())
}
