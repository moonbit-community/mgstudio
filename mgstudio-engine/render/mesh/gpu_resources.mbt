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
// Bevy source: `bevy/crates/bevy_mesh/src/mesh_allocator.rs` and
// `bevy/crates/bevy_render/src/render_asset.rs` (`RenderAssets<RenderMesh>`).
pub(all) struct GpuMeshInfo {
  id : Int
  index_count : UInt
  vertex_count : UInt
  index_start : UInt
  vertex_start : UInt
  index_slab_id : Int
  vertex_slab_id : Int
  primitive_topology : UInt
  vertex_stride_bytes : UInt64
  mesh_vertex_layout : @asset_mesh.MeshVertexBufferLayout?
  vertex_layout : @asset_mesh.VertexBufferLayout?
  index_stride_bytes : UInt64
  uses_u32_indices : Bool
  vertex_buf : @wgpu.Buffer
  index_buf : @wgpu.Buffer
}

///|
pub(all) struct GpuMeshAllocatorBuffer {
  slab_id : Int
  usage_kind : Int
  buffer : @wgpu.Buffer
}

///|
pub(all) struct MeshGpuResources {
  state : Ref[MeshGpuResourcesState]
}

///|
pub(all) struct MeshGpuResourcesState {
  mut released : Bool
  meshes : Array[GpuMeshInfo]
  mesh_allocator_buffers : Array[GpuMeshAllocatorBuffer]
}

///|
pub fn MeshGpuResources::new() -> MeshGpuResources {
  {
    state: Ref({
      released: false,
      meshes: [],
      mesh_allocator_buffers: [],
    }),
  }
}

///|
pub fn MeshGpuResources::release(self : MeshGpuResources) -> Unit {
  let state = self.state.val
  if state.released {
    return
  }
  state.released = true
  for mesh in state.meshes {
    if mesh.vertex_slab_id < 0 {
      mesh.vertex_buf.release()
    }
    if mesh.index_slab_id < 0 {
      mesh.index_buf.release()
    }
  }
  for allocator_buffer in state.mesh_allocator_buffers {
    allocator_buffer.buffer.release()
  }
}

///|
let mesh_gpu_resources_key : @ecs.ResourceKey[MeshGpuResources] = @ecs.register_resource(
  debug_name="mgstudio_render::mesh::MeshGpuResources",
  finalizer=fn(resources : MeshGpuResources) { resources.release() },
)

///|
pub fn MeshGpuResources::resource() -> @ecs.ResourceKey[MeshGpuResources] {
  mesh_gpu_resources_key
}

///|
pub impl @app.Resource for MeshGpuResources with fn resource() {
  MeshGpuResources::resource()
}
