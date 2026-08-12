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
fn mesh3d_lightmap_texture_id_at(
  lightmap_texture_id : Int,
  lightmap_slab_texture_ids : Array[Int],
  index : Int,
) -> Int {
  if index >= 0 &&
    index < lightmap_slab_texture_ids.length() &&
    lightmap_slab_texture_ids[index] >= 0 {
    lightmap_slab_texture_ids[index]
  } else if index == 0 {
    lightmap_texture_id
  } else {
    -1
  }
}

///|
fn mesh3d_lightmap_texture_views(
  backend : RenderContext,
  lightmap_texture_id : Int,
  lightmap_slab_texture_ids : Array[Int],
  entry : @render_resource.BindGroupLayoutEntry,
) -> Array[@wgpu.TextureView] {
  let views : Array[@wgpu.TextureView] = []
  let count = mesh3d_layout_binding_count(entry)
  for index in 0..<count {
    let texture_id = mesh3d_lightmap_texture_id_at(
      lightmap_texture_id, lightmap_slab_texture_ids, index,
    )
    match (resolve_mesh3d_texture(backend, texture_id) catch { _ => None }) {
      Some(texture) => views.push(texture.view)
      None => ()
    }
  }
  views
}

///|
fn mesh3d_lightmap_samplers(
  backend : RenderContext,
  lightmap_texture_id : Int,
  lightmap_slab_texture_ids : Array[Int],
  entry : @render_resource.BindGroupLayoutEntry,
) -> Array[@wgpu.Sampler] {
  let samplers : Array[@wgpu.Sampler] = []
  let count = mesh3d_layout_binding_count(entry)
  for index in 0..<count {
    let texture_id = mesh3d_lightmap_texture_id_at(
      lightmap_texture_id, lightmap_slab_texture_ids, index,
    )
    match (resolve_mesh3d_texture(backend, texture_id) catch { _ => None }) {
      Some(texture) => samplers.push(texture.sampler)
      None => ()
    }
  }
  samplers
}

///|
fn mesh3d_add_samplers_for_layout_entry(
  builder : @wgpu.BindGroupBuilder,
  binding : UInt,
  samplers : Array[@wgpu.Sampler],
  entry : @render_resource.BindGroupLayoutEntry,
) -> Bool {
  if samplers.length() == 0 {
    return false
  }
  if entry.count() > 1 {
    let sampler_array : Array[@wgpu.Sampler] = []
    for i in 0..<entry.count() {
      if i < samplers.length() {
        sampler_array.push(samplers[i])
      } else {
        sampler_array.push(samplers[samplers.length() - 1])
      }
    }
    builder.add_sampler_array(binding, sampler_array)
  } else {
    builder.add_sampler(binding, samplers[0])
  }
}

///|
fn RenderContext::create_mesh3d_draw_bind_group(
  self : RenderContext,
  skin_binding : GpuSkinBinding?,
  morph_binding : GpuMorphBinding?,
  bgl : @wgpu.BindGroupLayout,
  layout_descriptor : @render_resource.BindGroupLayoutDescriptor,
  draw_buf : @wgpu.Buffer,
  draw_size : UInt64,
  lightmap_texture_id : Int,
  lightmap_slab_texture_ids : Array[Int],
  morph_target_texture_id : Int,
  label : String,
) -> @wgpu.BindGroup? {
  let entries = layout_descriptor.entries()
  let builder = @wgpu.BindGroupBuilder::new(
    max_entries=entries.length().to_uint64(),
  )
  for entry in entries {
    let ok = match entry.binding() {
      0 => builder.add_buffer(0U, draw_buf, size=draw_size)
      1 => {
        guard skin_binding is Some(binding) else { false }
        builder.add_buffer(1U, binding.current_buffer, size=binding.capacity)
      }
      2 => {
        guard morph_binding is Some(binding) else { false }
        builder.add_buffer(2U, binding.current_buffer, size=binding.capacity)
      }
      3 => {
        guard find_gpu_morph_target_buffer(
            morph_binding, morph_target_texture_id,
          )
          is Some(morph_target_buffer) else {
          false
        }
        builder.add_buffer(
          3U,
          morph_target_buffer.buffer,
          size=morph_target_buffer.byte_size,
        )
      }
      6 => {
        guard skin_binding is Some(binding) else { false }
        builder.add_buffer(6U, binding.previous_buffer, size=binding.capacity)
      }
      7 => {
        guard morph_binding is Some(binding) else { false }
        builder.add_buffer(7U, binding.previous_buffer, size=binding.capacity)
      }
      8 => {
        guard morph_binding is Some(binding) else { false }
        builder.add_buffer(
          8U,
          binding.descriptors_buffer,
          size=binding.descriptors_capacity,
        )
      }
      4 => {
        guard lightmap_texture_id >= 0 else { false }
        mesh3d_add_texture_views_for_layout_entry(
          builder,
          4U,
          mesh3d_lightmap_texture_views(
            self, lightmap_texture_id, lightmap_slab_texture_ids, entry,
          ),
          entry,
        )
      }
      5 => {
        guard lightmap_texture_id >= 0 else { false }
        mesh3d_add_samplers_for_layout_entry(
          builder,
          5U,
          mesh3d_lightmap_samplers(
            self, lightmap_texture_id, lightmap_slab_texture_ids, entry,
          ),
          entry,
        )
      }
      _ => false
    }
    if !ok {
      builder.free()
      return None
    }
  }
  Some(builder.finish(self.device, bgl, label~))
}

///|
fn mesh3d_draw_layout_has_binding(
  layout_descriptor : @render_resource.BindGroupLayoutDescriptor,
  binding : Int,
) -> Bool {
  for entry in layout_descriptor.entries() {
    if entry.binding() == binding {
      return true
    }
  }
  false
}

///|
fn mesh3d_draw_layout_morph_revision(
  morph_binding : GpuMorphBinding?,
  layout_descriptor : @render_resource.BindGroupLayoutDescriptor,
) -> Int {
  if mesh3d_draw_layout_has_binding(layout_descriptor, 2) ||
    mesh3d_draw_layout_has_binding(layout_descriptor, 7) ||
    mesh3d_draw_layout_has_binding(layout_descriptor, 8) {
    let weights_revision = match morph_binding {
      Some(binding) => binding.revision
      None => -1
    }
    weights_revision
  } else {
    -1
  }
}

///|
fn mesh3d_draw_layout_morph_target_texture_id(
  layout_descriptor : @render_resource.BindGroupLayoutDescriptor,
  morph_target_texture_id : Int,
) -> Int {
  if mesh3d_draw_layout_has_binding(layout_descriptor, 3) {
    morph_target_texture_id
  } else {
    -1
  }
}

///|
fn RenderContext::retire_mesh3d_draw_bind_group(
  self : RenderContext,
  bind_group : @wgpu.BindGroup,
) -> Unit {
  if self.active_frame() is Some(frame) {
    frame.transient_bind_groups.push(bind_group)
  } else {
    bind_group.release()
  }
}

///|
fn RenderContext::ensure_mesh3d_draw_slot_with_layout(
  self : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  skin_binding : GpuSkinBinding?,
  morph_binding : GpuMorphBinding?,
  slot_index : Int,
  material_pipeline_id : UInt64,
  bgl : @wgpu.BindGroupLayout,
  layout_descriptor : @render_resource.BindGroupLayoutDescriptor,
  lightmap_texture_id : Int,
  lightmap_slab_index : Int,
  lightmap_slab_texture_ids : Array[Int],
  morph_target_texture_id : Int,
) -> GpuStorageSlot? {
  let skin_revision = match skin_binding {
    Some(binding) => binding.revision
    None => -1
  }
  let morph_revision = mesh3d_draw_layout_morph_revision(
    morph_binding, layout_descriptor,
  )
  let resolved_morph_target_texture_id = mesh3d_draw_layout_morph_target_texture_id(
    layout_descriptor, morph_target_texture_id,
  )
  if slot_index < mesh3d_resources.state.val.mesh3d_draw_slots.length() &&
    slot_index <
    mesh3d_resources.state.val.mesh3d_draw_slot_skin_revisions.length() &&
    slot_index <
    mesh3d_resources.state.val.mesh3d_draw_slot_morph_revisions.length() &&
    slot_index <
    mesh3d_resources.state.val.mesh3d_draw_slot_material_pipeline_ids.length() &&
    slot_index <
    mesh3d_resources.state.val.mesh3d_draw_slot_lightmap_slab_indices.length() &&
    slot_index <
    mesh3d_resources.state.val.mesh3d_draw_slot_morph_target_texture_ids.length() &&
    mesh3d_resources.state.val.mesh3d_draw_slot_skin_revisions[slot_index] ==
    skin_revision &&
    mesh3d_resources.state.val.mesh3d_draw_slot_morph_revisions[slot_index] ==
    morph_revision &&
    mesh3d_resources.state.val.mesh3d_draw_slot_material_pipeline_ids[slot_index] ==
    material_pipeline_id &&
    mesh3d_resources.state.val.mesh3d_draw_slot_lightmap_slab_indices[slot_index] ==
    lightmap_slab_index &&
    mesh3d_resources.state.val.mesh3d_draw_slot_morph_target_texture_ids[slot_index] ==
    resolved_morph_target_texture_id {
    return Some(mesh3d_resources.state.val.mesh3d_draw_slots[slot_index])
  }
  let usage = bu(@wgpu.BUFFER_USAGE_STORAGE | @wgpu.BUFFER_USAGE_COPY_DST)
  while mesh3d_resources.state.val.mesh3d_draw_slots.length() <= slot_index {
    let draw_buf = self.device.create_buffer(
      size=MESH3D_DRAW_STORAGE_STRIDE_BYTES,
      usage~,
    )
    guard self.create_mesh3d_draw_bind_group(
        skin_binding,
        morph_binding,
        bgl,
        layout_descriptor,
        draw_buf,
        MESH3D_DRAW_STORAGE_STRIDE_BYTES,
        lightmap_texture_id,
        lightmap_slab_texture_ids,
        morph_target_texture_id,
        "mgstudio_mesh3d_draw_slot_bg",
      )
      is Some(draw_bg) else {
      return None
    }
    mesh3d_resources.state.val.mesh3d_draw_slots.push({
      buffer: draw_buf,
      bind_group: draw_bg,
    })
    mesh3d_resources.state.val.mesh3d_draw_slot_skin_revisions.push(
      skin_revision,
    )
    mesh3d_resources.state.val.mesh3d_draw_slot_morph_revisions.push(
      morph_revision,
    )
    mesh3d_resources.state.val.mesh3d_draw_slot_material_pipeline_ids.push(
      material_pipeline_id,
    )
    mesh3d_resources.state.val.mesh3d_draw_slot_lightmap_slab_indices.push(
      lightmap_slab_index,
    )
    mesh3d_resources.state.val.mesh3d_draw_slot_morph_target_texture_ids.push(
      resolved_morph_target_texture_id,
    )
  }
  if mesh3d_resources.state.val.mesh3d_draw_slot_skin_revisions[slot_index] !=
    skin_revision ||
    mesh3d_resources.state.val.mesh3d_draw_slot_morph_revisions[slot_index] !=
    morph_revision ||
    mesh3d_resources.state.val.mesh3d_draw_slot_material_pipeline_ids[slot_index] !=
    material_pipeline_id ||
    mesh3d_resources.state.val.mesh3d_draw_slot_lightmap_slab_indices[slot_index] !=
    lightmap_slab_index ||
    mesh3d_resources.state.val.mesh3d_draw_slot_morph_target_texture_ids[slot_index] !=
    resolved_morph_target_texture_id {
    let slot = mesh3d_resources.state.val.mesh3d_draw_slots[slot_index]
    guard self.create_mesh3d_draw_bind_group(
        skin_binding,
        morph_binding,
        bgl,
        layout_descriptor,
        slot.buffer,
        MESH3D_DRAW_STORAGE_STRIDE_BYTES,
        lightmap_texture_id,
        lightmap_slab_texture_ids,
        morph_target_texture_id,
        "mgstudio_mesh3d_draw_slot_bg",
      )
      is Some(draw_bg) else {
      return None
    }
    self.retire_mesh3d_draw_bind_group(slot.bind_group)
    mesh3d_resources.state.val.mesh3d_draw_slots[slot_index] = {
      buffer: slot.buffer,
      bind_group: draw_bg,
    }
    mesh3d_resources.state.val.mesh3d_draw_slot_skin_revisions[slot_index] = skin_revision
    mesh3d_resources.state.val.mesh3d_draw_slot_morph_revisions[slot_index] = morph_revision
    mesh3d_resources.state.val.mesh3d_draw_slot_material_pipeline_ids[slot_index] = material_pipeline_id
    mesh3d_resources.state.val.mesh3d_draw_slot_lightmap_slab_indices[slot_index] = lightmap_slab_index
    mesh3d_resources.state.val.mesh3d_draw_slot_morph_target_texture_ids[slot_index] = resolved_morph_target_texture_id
  }
  Some(mesh3d_resources.state.val.mesh3d_draw_slots[slot_index])
}

///|
pub fn RenderContext::ensure_mesh3d_draw_slot(
  self : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  slot_index : Int,
  skin_binding? : GpuSkinBinding? = None,
  morph_binding? : GpuMorphBinding? = None,
) -> GpuStorageSlot? {
  guard mesh3d_resources.state.val.mesh3d_bgl_draw is Some(bgl) else {
    return None
  }
  self.ensure_mesh3d_draw_slot_with_layout(
    mesh3d_resources,
    skin_binding,
    morph_binding,
    slot_index,
    MESH3D_DEFAULT_MATERIAL_PIPELINE_ID,
    bgl,
    mesh3d_default_draw_bind_group_layout_descriptor(),
    -1,
    -1,
    [],
    -1,
  )
}

///|
fn RenderContext::ensure_mesh3d_instance_draw_buffer(
  self : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  required_size : UInt64,
) -> @wgpu.Buffer? {
  if mesh3d_resources.state.val.mesh3d_instance_draw_buf is Some(buffer) &&
    mesh3d_resources.state.val.mesh3d_instance_draw_capacity >= required_size {
    return Some(buffer)
  }
  let mut next_capacity = if mesh3d_resources.state.val.mesh3d_instance_draw_capacity >
    0UL {
    mesh3d_resources.state.val.mesh3d_instance_draw_capacity
  } else {
    MESH3D_DRAW_STORAGE_STRIDE_BYTES * 16384UL
  }
  while next_capacity < required_size {
    next_capacity = next_capacity * 2UL
  }
  let usage = bu(@wgpu.BUFFER_USAGE_STORAGE | @wgpu.BUFFER_USAGE_COPY_DST)
  let buffer = self.device.create_buffer(size=next_capacity, usage~)
  if mesh3d_resources.state.val.mesh3d_instance_draw_bg is Some(bind_group) {
    self.retire_mesh3d_draw_bind_group(bind_group)
    mesh3d_resources.state.val.mesh3d_instance_draw_bg = None
  }
  mesh3d_resources.state.val.mesh3d_instance_draw_buf = Some(buffer)
  mesh3d_resources.state.val.mesh3d_instance_draw_capacity = next_capacity
  Some(buffer)
}

///|
fn RenderContext::ensure_mesh3d_instance_draw_binding_with_layout(
  self : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  skin_binding : GpuSkinBinding?,
  morph_binding : GpuMorphBinding?,
  material_pipeline_id : UInt64,
  bgl : @wgpu.BindGroupLayout,
  layout_descriptor : @render_resource.BindGroupLayoutDescriptor,
  required_size : UInt64,
  lightmap_texture_id : Int,
  lightmap_slab_index : Int,
  lightmap_slab_texture_ids : Array[Int],
  morph_target_texture_id : Int,
) -> (@wgpu.Buffer, @wgpu.BindGroup)? {
  let skin_revision = match skin_binding {
    Some(binding) => binding.revision
    None => -1
  }
  let morph_revision = mesh3d_draw_layout_morph_revision(
    morph_binding, layout_descriptor,
  )
  let resolved_morph_target_texture_id = mesh3d_draw_layout_morph_target_texture_id(
    layout_descriptor, morph_target_texture_id,
  )
  if mesh3d_resources.state.val.mesh3d_instance_draw_buf is Some(draw_buf) &&
    mesh3d_resources.state.val.mesh3d_instance_draw_bg is Some(draw_bg) &&
    mesh3d_resources.state.val.mesh3d_instance_draw_capacity >= required_size &&
    mesh3d_resources.state.val.mesh3d_instance_draw_skin_revision ==
    skin_revision &&
    mesh3d_resources.state.val.mesh3d_instance_draw_morph_revision ==
    morph_revision &&
    mesh3d_resources.state.val.mesh3d_instance_draw_material_pipeline_id ==
    material_pipeline_id &&
    mesh3d_resources.state.val.mesh3d_instance_draw_lightmap_slab_index ==
    lightmap_slab_index &&
    mesh3d_resources.state.val.mesh3d_instance_draw_morph_target_texture_id ==
    resolved_morph_target_texture_id {
    return Some((draw_buf, draw_bg))
  }
  guard self.ensure_mesh3d_instance_draw_buffer(mesh3d_resources, required_size)
    is Some(draw_buf) else {
    return None
  }
  let next_capacity = mesh3d_resources.state.val.mesh3d_instance_draw_capacity
  guard self.create_mesh3d_draw_bind_group(
      skin_binding, morph_binding, bgl, layout_descriptor, draw_buf, next_capacity,
      lightmap_texture_id, lightmap_slab_texture_ids, morph_target_texture_id, "mgstudio_mesh3d_instance_draw_bg",
    )
    is Some(draw_bg) else {
    return None
  }
  if mesh3d_resources.state.val.mesh3d_instance_draw_bg is Some(old_bg) {
    self.retire_mesh3d_draw_bind_group(old_bg)
  }
  // Keep old buffer alive: commands recorded earlier in this frame may still
  // reference it when capacity grows mid-frame.
  mesh3d_resources.state.val.mesh3d_instance_draw_buf = Some(draw_buf)
  mesh3d_resources.state.val.mesh3d_instance_draw_bg = Some(draw_bg)
  mesh3d_resources.state.val.mesh3d_instance_draw_capacity = next_capacity
  mesh3d_resources.state.val.mesh3d_instance_draw_skin_revision = skin_revision
  mesh3d_resources.state.val.mesh3d_instance_draw_morph_revision = morph_revision
  mesh3d_resources.state.val.mesh3d_instance_draw_material_pipeline_id = material_pipeline_id
  mesh3d_resources.state.val.mesh3d_instance_draw_lightmap_slab_index = lightmap_slab_index
  mesh3d_resources.state.val.mesh3d_instance_draw_morph_target_texture_id = resolved_morph_target_texture_id
  Some((draw_buf, draw_bg))
}

///|
pub fn RenderContext::ensure_mesh3d_instance_draw_binding(
  self : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  required_size : UInt64,
  skin_binding? : GpuSkinBinding? = None,
  morph_binding? : GpuMorphBinding? = None,
) -> (@wgpu.Buffer, @wgpu.BindGroup)? {
  guard mesh3d_resources.state.val.mesh3d_bgl_draw is Some(bgl) else {
    return None
  }
  self.ensure_mesh3d_instance_draw_binding_with_layout(
    mesh3d_resources,
    skin_binding,
    morph_binding,
    MESH3D_DEFAULT_MATERIAL_PIPELINE_ID,
    bgl,
    mesh3d_default_draw_bind_group_layout_descriptor(),
    required_size,
    -1,
    -1,
    [],
    -1,
  )
}

///|
fn RenderContext::clear_mesh3d_preprocess_phase_draw_bind_groups(
  self : RenderContext,
  preprocess_resources : Mesh3dPreprocessGpuResources,
  state_index : Int,
) -> Unit {
  for
    entry in preprocess_resources.state.val.mesh3d_preprocess_camera_upload_states[state_index].phase_draw_bind_groups {
    self.retire_mesh3d_draw_bind_group(entry.bind_group)
  }
  preprocess_resources.state.val.mesh3d_preprocess_camera_upload_states[state_index].phase_draw_bind_groups.clear()
}

///|
// Bevy source: `bevy_pbr/src/render/mesh.rs::prepare_mesh_bind_groups` creates
// a distinct `MeshPhaseBindGroups` entry for every render phase output buffer.
fn RenderContext::mesh3d_preprocess_phase_draw_bind_group_get_or_create(
  self : RenderContext,
  preprocess_resources : Mesh3dPreprocessGpuResources,
  skin_binding : GpuSkinBinding?,
  morph_binding : GpuMorphBinding?,
  state_index : Int,
  material_pipeline_id : UInt64,
  bgl : @wgpu.BindGroupLayout,
  layout_descriptor : @render_resource.BindGroupLayoutDescriptor,
  lightmap_texture_id : Int,
  lightmap_slab_index : Int,
  lightmap_slab_texture_ids : Array[Int],
  morph_target_texture_id : Int,
) -> (@wgpu.Buffer, @wgpu.BindGroup)? {
  let skin_revision = match skin_binding {
    Some(binding) => binding.revision
    None => -1
  }
  guard preprocess_resources.state.val.mesh3d_preprocess_camera_upload_states[state_index].output_buffer
    is Some(output_buffer) else {
    return None
  }
  let output_capacity = preprocess_resources.state.val.mesh3d_preprocess_camera_upload_states[state_index].output_capacity
  if output_capacity == 0UL {
    return None
  }
  let morph_revision = mesh3d_draw_layout_morph_revision(
    morph_binding, layout_descriptor,
  )
  let resolved_morph_target_texture_id = mesh3d_draw_layout_morph_target_texture_id(
    layout_descriptor, morph_target_texture_id,
  )
  for
    entry in preprocess_resources.state.val.mesh3d_preprocess_camera_upload_states[state_index].phase_draw_bind_groups {
    if entry.material_pipeline_id == material_pipeline_id &&
      entry.skin_revision == skin_revision &&
      entry.morph_revision == morph_revision &&
      entry.lightmap_slab_index == lightmap_slab_index &&
      entry.morph_target_texture_id == resolved_morph_target_texture_id {
      return Some((output_buffer, entry.bind_group))
    }
  }
  guard self.create_mesh3d_draw_bind_group(
      skin_binding, morph_binding, bgl, layout_descriptor, output_buffer, output_capacity,
      lightmap_texture_id, lightmap_slab_texture_ids, morph_target_texture_id, "mgstudio_mesh3d_preprocess_phase_draw_bg",
    )
    is Some(bind_group) else {
    return None
  }
  preprocess_resources.state.val.mesh3d_preprocess_camera_upload_states[state_index].phase_draw_bind_groups.push({
      material_pipeline_id,
      skin_revision,
      morph_revision,
      lightmap_slab_index,
      morph_target_texture_id: resolved_morph_target_texture_id,
      bind_group,
    },
  )
  Some((output_buffer, bind_group))
}

///|
fn mesh3d_draw_bind_group_dynamic_offsets(
  layout_descriptor : @render_resource.BindGroupLayoutDescriptor,
  current_morph_weights_index : Int,
  previous_morph_weights_index : Int,
) -> Array[UInt] {
  let offsets : Array[UInt] = []
  for entry in layout_descriptor.entries() {
    match entry.kind() {
      BufferBinding(_, has_dynamic_offset, _) =>
        if has_dynamic_offset {
          match entry.binding() {
            2 =>
              offsets.push(
                if current_morph_weights_index >= 0 {
                  current_morph_weights_index.reinterpret_as_uint()
                } else {
                  0U
                },
              )
            7 =>
              offsets.push(
                if previous_morph_weights_index >= 0 {
                  previous_morph_weights_index.reinterpret_as_uint()
                } else {
                  0U
                },
              )
            _ => offsets.push(0U)
          }
        }
      _ => ()
    }
  }
  offsets
}
