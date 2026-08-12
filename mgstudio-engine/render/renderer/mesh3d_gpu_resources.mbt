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
// Bevy source: `bevy_pbr/src/render/mesh.rs` and material pipeline owners.
pub struct Mesh3dGpuResources {
  state : Ref[Mesh3dGpuResourcesState]
}

///|
struct Mesh3dGpuResourcesState {
  mut mesh3d_bgl_view : @wgpu.BindGroupLayout?
  mut mesh3d_bgl_binding_arrays : @wgpu.BindGroupLayout?
  mut mesh3d_bgl_draw : @wgpu.BindGroupLayout?
  mut mesh3d_bgl_material : @wgpu.BindGroupLayout?
  mut mesh3d_pipeline_layout : @wgpu.PipelineLayout?
  mut mesh3d_shadow_bgl_view : @wgpu.BindGroupLayout?
  mut mesh3d_shadow_bgl_empty : @wgpu.BindGroupLayout?
  mut mesh3d_shadow_pipeline_layout_depth_only : @wgpu.PipelineLayout?
  mut mesh3d_shadow_pipeline_layout_material : @wgpu.PipelineLayout?
  mut mesh3d_shadow_empty_bg : @wgpu.BindGroup?
  mesh3d_material_pipeline_layout_cache : Array[
    Mesh3dMaterialPipelineLayoutCacheEntry,
  ]
  mesh3d_draw_slots : Array[GpuStorageSlot]
  mesh3d_draw_slot_skin_revisions : Array[Int]
  mesh3d_draw_slot_morph_revisions : Array[Int]
  mesh3d_draw_slot_material_pipeline_ids : Array[UInt64]
  mesh3d_draw_slot_lightmap_slab_indices : Array[Int]
  mesh3d_draw_slot_morph_target_texture_ids : Array[Int]
  mut mesh3d_draw_slot_used : Int
  mesh3d_instance_vertex_buffers : Array[GpuMesh3dInstanceVertexBufferInfo]
  mut mesh3d_instance_draw_buf : @wgpu.Buffer?
  mut mesh3d_instance_draw_bg : @wgpu.BindGroup?
  mut mesh3d_instance_draw_capacity : UInt64
  mut mesh3d_instance_draw_skin_revision : Int
  mut mesh3d_instance_draw_morph_revision : Int
  mut mesh3d_instance_draw_material_pipeline_id : UInt64
  mut mesh3d_instance_draw_lightmap_slab_index : Int
  mut mesh3d_instance_draw_morph_target_texture_id : Int
  mut mesh3d_instance_draw_used : Int
  mut mesh3d_prepared_draw_camera_key_hi : Int
  mut mesh3d_prepared_draw_camera_key_lo : Int
  mut mesh3d_prepared_draw_pass_kind : Int
  mut mesh3d_prepared_draw_count : Int
  mesh3d_material_bg_cache : Array[Mesh3dMaterialBindGroupCacheEntry]
}

///|
fn Mesh3dGpuResources::new() -> Mesh3dGpuResources {
  {
    state: Ref({
      mesh3d_bgl_view: None,
      mesh3d_bgl_binding_arrays: None,
      mesh3d_bgl_draw: None,
      mesh3d_bgl_material: None,
      mesh3d_pipeline_layout: None,
      mesh3d_shadow_bgl_view: None,
      mesh3d_shadow_bgl_empty: None,
      mesh3d_shadow_pipeline_layout_depth_only: None,
      mesh3d_shadow_pipeline_layout_material: None,
      mesh3d_shadow_empty_bg: None,
      mesh3d_material_pipeline_layout_cache: [],
      mesh3d_draw_slots: [],
      mesh3d_draw_slot_skin_revisions: [],
      mesh3d_draw_slot_morph_revisions: [],
      mesh3d_draw_slot_material_pipeline_ids: [],
      mesh3d_draw_slot_lightmap_slab_indices: [],
      mesh3d_draw_slot_morph_target_texture_ids: [],
      mesh3d_draw_slot_used: 0,
      mesh3d_instance_vertex_buffers: [],
      mesh3d_instance_draw_buf: None,
      mesh3d_instance_draw_bg: None,
      mesh3d_instance_draw_capacity: 0UL,
      mesh3d_instance_draw_skin_revision: -1,
      mesh3d_instance_draw_morph_revision: -1,
      mesh3d_instance_draw_material_pipeline_id: MESH3D_DEFAULT_MATERIAL_PIPELINE_ID,
      mesh3d_instance_draw_lightmap_slab_index: -1,
      mesh3d_instance_draw_morph_target_texture_id: -1,
      mesh3d_instance_draw_used: 0,
      mesh3d_prepared_draw_camera_key_hi: -1,
      mesh3d_prepared_draw_camera_key_lo: -1,
      mesh3d_prepared_draw_pass_kind: -1,
      mesh3d_prepared_draw_count: 0,
      mesh3d_material_bg_cache: [],
    }),
  }
}

///|
fn Mesh3dGpuResources::release(self : Mesh3dGpuResources) -> Unit {
  let state = self.state.val
  for entry in state.mesh3d_material_bg_cache {
    entry.bind_group.release()
    entry.material_uniform_buffer.release()
    if entry.forward_decal_uniform_buffer is Some(buffer) {
      buffer.release()
    }
    for buffer in entry.material_extension_uniform_buffers {
      buffer.release()
    }
  }
  if state.mesh3d_shadow_empty_bg is Some(value) {
    value.release()
  }
  for slot in state.mesh3d_draw_slots {
    slot.release()
  }
  if state.mesh3d_instance_draw_bg is Some(value) {
    value.release()
  }
  for entry in state.mesh3d_material_pipeline_layout_cache {
    entry.release()
  }
  let pipeline_layouts = [
    state.mesh3d_shadow_pipeline_layout_material,
    state.mesh3d_shadow_pipeline_layout_depth_only,
    state.mesh3d_pipeline_layout,
  ]
  for layout in pipeline_layouts {
    if layout is Some(value) {
      value.release()
    }
  }
  let layouts = [
    state.mesh3d_shadow_bgl_empty,
    state.mesh3d_shadow_bgl_view,
    state.mesh3d_bgl_material,
    state.mesh3d_bgl_draw,
    state.mesh3d_bgl_binding_arrays,
    state.mesh3d_bgl_view,
  ]
  for layout in layouts {
    if layout is Some(value) {
      value.release()
    }
  }
  for entry in state.mesh3d_instance_vertex_buffers {
    entry.buffer.release()
  }
  if state.mesh3d_instance_draw_buf is Some(value) {
    value.release()
  }
}

///|
let mesh3d_gpu_resources_key : @ecs.ResourceKey[Mesh3dGpuResources] = @ecs.register_resource(
  debug_name="mgstudio_pbr::Mesh3dGpuResources",
  finalizer=fn(resources : Mesh3dGpuResources) { resources.release() },
)

///|
pub fn init_mesh3d_gpu_resources(world : @ecs.World) -> Unit {
  if world.get_resource(mesh3d_gpu_resources_key) is None {
    world.insert_resource(mesh3d_gpu_resources_key, Mesh3dGpuResources::new())
  }
}

///|
pub fn mesh3d_gpu_resources(world : @ecs.World) -> Mesh3dGpuResources? {
  world.get_resource(mesh3d_gpu_resources_key)
}
