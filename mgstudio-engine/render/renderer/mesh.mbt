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
/// Shared mesh lookup and index-buffer binding helpers.
///
/// Split from gpu_postprocess2d.mbt so bloom no longer owns generic mesh access.

///|
fn find_mesh(backend : RenderContext, id : Int) -> GpuMeshInfo? {
  for m in backend.mesh_resources.state.val.meshes {
    if m.id == id {
      return Some(m)
    }
  }
  None
}

///|
fn find_mesh_index(backend : RenderContext, id : Int) -> Int? {
  for i in 0..<backend.mesh_resources.state.val.meshes.length() {
    if backend.mesh_resources.state.val.meshes[i].id == id {
      return Some(i)
    }
  }
  None
}

///|
fn mesh3d_allocator_buffer_used_by_meshes(
  meshes : Array[GpuMeshInfo],
  slab_id : Int,
  usage_kind : Int,
) -> Bool {
  for mesh in meshes {
    if usage_kind == 0 && mesh.vertex_slab_id == slab_id {
      return true
    }
    if usage_kind == 1 && mesh.index_slab_id == slab_id {
      return true
    }
  }
  false
}

///|
fn RenderContext::delete_unused_mesh3d_allocator_buffers(
  self : RenderContext,
) -> Unit {
  let mut index = 0
  while index < self.mesh_resources.state.val.mesh_allocator_buffers.length() {
    let allocator_buffer = self.mesh_resources.state.val.mesh_allocator_buffers[index]
    if mesh3d_allocator_buffer_used_by_meshes(
        self.mesh_resources.state.val.meshes,
        allocator_buffer.slab_id,
        allocator_buffer.usage_kind,
      ) {
      index = index + 1
    } else {
      let removed = self.mesh_resources.state.val.mesh_allocator_buffers.remove(
        index,
      )
      removed.buffer.release()
    }
  }
}

///|
fn RenderContext::delete_mesh(
  self : RenderContext,
  allocator : @render_mesh.MeshAllocator,
  mesh_id : Int,
) -> Bool {
  guard find_mesh_index(self, mesh_id) is Some(mesh_index) else { return false }
  let mesh = self.mesh_resources.state.val.meshes[mesh_index]
  ignore(self.mesh_resources.state.val.meshes.remove(mesh_index))
  if mesh.vertex_slab_id >= 0 || mesh.index_slab_id >= 0 {
    allocator.free_mesh(mesh_id)
    self.delete_unused_mesh3d_allocator_buffers()
    if mesh.index_slab_id < 0 {
      mesh.index_buf.release()
    }
  } else {
    mesh.vertex_buf.release()
    mesh.index_buf.release()
  }
  true
}

///|
pub struct HostGpuMeshInfo {
  id : Int
  index_count : Int
  vertex_count : Int
  index_start : Int
  vertex_start : Int
  index_slab_id : Int
  vertex_slab_id : Int
  primitive_topology : UInt
  uses_u32_indices : Bool
} derive(Eq, Debug)

///|
pub fn HostGpuMeshInfo::index_count(self : HostGpuMeshInfo) -> Int {
  self.index_count
}

///|
pub fn HostGpuMeshInfo::vertex_count(self : HostGpuMeshInfo) -> Int {
  self.vertex_count
}

///|
pub fn HostGpuMeshInfo::index_start(self : HostGpuMeshInfo) -> Int {
  self.index_start
}

///|
pub fn HostGpuMeshInfo::vertex_start(self : HostGpuMeshInfo) -> Int {
  self.vertex_start
}

///|
pub fn HostGpuMeshInfo::uses_u32_indices(self : HostGpuMeshInfo) -> Bool {
  self.uses_u32_indices
}

///|
pub fn HostGpuMeshInfo::primitive_topology(self : HostGpuMeshInfo) -> UInt {
  self.primitive_topology
}

///|
fn mesh_info_from_gpu(mesh : GpuMeshInfo) -> HostGpuMeshInfo {
  {
    id: mesh.id,
    index_count: mesh.index_count.reinterpret_as_int(),
    vertex_count: mesh.vertex_count.reinterpret_as_int(),
    index_start: mesh.index_start.reinterpret_as_int(),
    vertex_start: mesh.vertex_start.reinterpret_as_int(),
    index_slab_id: mesh.index_slab_id,
    vertex_slab_id: mesh.vertex_slab_id,
    primitive_topology: mesh.primitive_topology,
    uses_u32_indices: mesh.uses_u32_indices,
  }
}

///|
pub fn mesh_info(world : @ecs.World, mesh_id : Int) -> HostGpuMeshInfo? {
  if render_context_for_world(world) is Some(backend) {
    match find_mesh(backend, mesh_id) {
      Some(mesh) => Some(mesh_info_from_gpu(mesh))
      None => None
    }
  } else {
    None
  }
}

///|
pub fn mesh2d_vertex_layout(
  world : @ecs.World,
  mesh_id : Int,
) -> @mesh.MeshVertexBufferLayout? {
  guard render_context_for_world(world) is Some(backend) else { return None }
  guard find_mesh(backend, mesh_id) is Some(mesh) else { return None }
  mesh.mesh_vertex_layout
}

///|
pub fn delete_mesh(world : @ecs.World, mesh_id : Int) -> Bool {
  guard render_context_for_world(world) is Some(backend) else { return false }
  guard world.get_resource_mut(@render_mesh.MeshAllocator::resource())
    is Some(allocator) else {
    return false
  }
  allocator.modify(fn(allocator) { backend.delete_mesh(allocator, mesh_id) })
}

///|
fn gpu_mesh_bind_index_buffer(
  pass : @wgpu.RenderPass,
  mesh : GpuMeshInfo,
) -> Unit {
  let index_bytes = mesh.index_buf.size()
  if mesh.uses_u32_indices {
    pass.set_index_buffer_u32(mesh.index_buf, 0UL, index_bytes)
  } else {
    pass.set_index_buffer_u16(mesh.index_buf, 0UL, index_bytes)
  }
}

///|
pub fn create_mesh2d_vertex_buffer(
  world : @ecs.World,
  vertex_bytes~ : Bytes,
  vertex_count~ : Int,
  indices~ : Array[Int],
  primitive_topology~ : Int,
  mesh_vertex_layout~ : @mesh.MeshVertexBufferLayout,
) -> Int {
  if render_context_for_world(world) is Some(backend) {
    let mesh_id = backend.create_mesh2d_vertex_buffer(
      vertex_bytes, vertex_count, indices, primitive_topology, mesh_vertex_layout,
    )
    if mesh_id <= 0 {
      debug(
        "[renderer] create_mesh2d_vertex_buffer failed: bytes=\{vertex_bytes.length().to_string()}, vertices=\{vertex_count.to_string()}, indices=\{indices.length().to_string()}, topology=\{primitive_topology.to_string()}",
      )
    }
    return mesh_id
  }
  0
}

///|
pub fn create_mesh3d_xyznuvrgba(
  world : @ecs.World,
  vertices_xyznuvrgba~ : Array[Float],
  primitive_topology~ : Int,
) -> Int {
  if render_context_for_world(world) is Some(backend) &&
    world.get_resource_mut(@render_mesh.MeshAllocator::resource())
    is Some(allocator) {
    let mesh_id = allocator.modify(fn(allocator) {
      backend.create_mesh3d_xyznuvrgba(
        allocator, vertices_xyznuvrgba, primitive_topology,
      )
    })
    if mesh_id <= 0 {
      debug(
        "[renderer] create_mesh3d_xyznuvrgba failed: values=\{vertices_xyznuvrgba.length().to_string()}, topology=\{primitive_topology.to_string()}",
      )
    }
    return mesh_id
  }
  0
}

///|
pub fn prepare_mesh3d_allocator_asset(
  world : @ecs.World,
  mesh_id~ : Int,
  plan~ : @render_mesh.MeshAllocatorRenderMeshPlan,
  vertex_bytes~ : Bytes,
  vertex_count~ : Int,
  indices~ : Array[Int],
  uses_u32_indices~ : Bool,
  primitive_topology~ : Int,
  mesh_vertex_layout~ : @mesh.MeshVertexBufferLayout,
  vertex_start~ : Int,
  index_start~ : Int,
  extra_buffer_usages? : UInt64 = 0UL,
) -> Bool {
  match render_context_for_world(world) {
    Some(backend) =>
      backend.prepare_mesh3d_allocator_asset(
        mesh_id,
        plan,
        vertex_bytes,
        vertex_count,
        indices,
        uses_u32_indices,
        primitive_topology,
        mesh_vertex_layout,
        vertex_start,
        index_start,
        extra_buffer_usages~,
      )
    None => false
  }
}

///|
pub fn update_mesh3d_xyznuvrgba(
  world : @ecs.World,
  mesh_id~ : Int,
  vertices_xyznuvrgba~ : Array[Float],
  primitive_topology~ : Int,
) -> Bool {
  if render_context_for_world(world) is Some(backend) {
    return backend.update_mesh3d_xyznuvrgba(
      mesh_id, vertices_xyznuvrgba, primitive_topology,
    )
  }
  false
}

///|

///|
pub extend HostGpuMeshInfo with Debug::{to_repr}

///|
pub extend HostGpuMeshInfo with Eq::{not_equal, equal}
