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
pub struct Mesh3dMotionVectorGpuResources {
  state : Ref[Mesh3dMotionVectorGpuResourcesState]
}

///|
struct Mesh3dMotionVectorGpuResourcesState {
  mesh3d_motion_vector_mesh_slots : Array[GpuStorageSlot]
  mesh3d_motion_vector_mesh_slot_skin_revisions : Array[Int]
  mesh3d_motion_vector_mesh_slot_morph_revisions : Array[Int]
  mesh3d_motion_vector_mesh_slot_morph_target_texture_ids : Array[Int]
  mesh3d_motion_vector_mesh_slot_layout_masks : Array[Int]
  mut mesh3d_motion_vector_mesh_slot_used : Int
  mut mesh3d_motion_vector_instance_mesh_buf : @wgpu.Buffer?
  mut mesh3d_motion_vector_instance_mesh_bg : @wgpu.BindGroup?
  mut mesh3d_motion_vector_instance_mesh_capacity : UInt64
  mut mesh3d_motion_vector_instance_mesh_used : Int
  mut mesh3d_motion_vector_instance_mesh_skin_revision : Int
  mut mesh3d_motion_vector_instance_mesh_morph_revision : Int
  mut mesh3d_motion_vector_instance_mesh_morph_target_texture_id : Int
  mut mesh3d_motion_vector_instance_mesh_layout_mask : Int
}

///|
fn Mesh3dMotionVectorGpuResources::new() -> Mesh3dMotionVectorGpuResources {
  {
    state: Ref({
      mesh3d_motion_vector_mesh_slots: [],
      mesh3d_motion_vector_mesh_slot_skin_revisions: [],
      mesh3d_motion_vector_mesh_slot_morph_revisions: [],
      mesh3d_motion_vector_mesh_slot_morph_target_texture_ids: [],
      mesh3d_motion_vector_mesh_slot_layout_masks: [],
      mesh3d_motion_vector_mesh_slot_used: 0,
      mesh3d_motion_vector_instance_mesh_buf: None,
      mesh3d_motion_vector_instance_mesh_bg: None,
      mesh3d_motion_vector_instance_mesh_capacity: 0UL,
      mesh3d_motion_vector_instance_mesh_used: 0,
      mesh3d_motion_vector_instance_mesh_skin_revision: -1,
      mesh3d_motion_vector_instance_mesh_morph_revision: -1,
      mesh3d_motion_vector_instance_mesh_morph_target_texture_id: -1,
      mesh3d_motion_vector_instance_mesh_layout_mask: -1,
    }),
  }
}

///|
fn Mesh3dMotionVectorGpuResources::release(
  self : Mesh3dMotionVectorGpuResources,
) -> Unit {
  let state = self.state.val
  for slot in state.mesh3d_motion_vector_mesh_slots {
    slot.release()
  }
  if state.mesh3d_motion_vector_instance_mesh_bg is Some(value) {
    value.release()
  }
  if state.mesh3d_motion_vector_instance_mesh_buf is Some(value) {
    value.release()
  }
}

///|
let mesh3d_motion_vector_gpu_resources_key : @ecs.ResourceKey[
  Mesh3dMotionVectorGpuResources,
] = @ecs.register_resource(
  debug_name="mgstudio_pbr::Mesh3dMotionVectorGpuResources",
  finalizer=fn(resources : Mesh3dMotionVectorGpuResources) {
    resources.release()
  },
)

///|
pub fn init_mesh3d_motion_vector_gpu_resources(world : @ecs.World) -> Unit {
  if world.get_resource(mesh3d_motion_vector_gpu_resources_key) is None {
    world.insert_resource(
      mesh3d_motion_vector_gpu_resources_key,
      Mesh3dMotionVectorGpuResources::new(),
    )
  }
}

///|
pub fn mesh3d_motion_vector_gpu_resources(
  world : @ecs.World,
) -> Mesh3dMotionVectorGpuResources? {
  world.get_resource(mesh3d_motion_vector_gpu_resources_key)
}
