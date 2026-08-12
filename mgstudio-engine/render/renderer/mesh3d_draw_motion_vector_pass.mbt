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
fn mesh3d_motion_vector_descriptor_view_bind_groups_get_or_create(
  backend : RenderContext,
  material_pipeline_id : UInt64,
  layout_entry : Mesh3dMaterialPipelineLayoutCacheEntry,
  uniforms : Mesh3dPassUniformState,
) -> (@wgpu.BindGroup, @wgpu.BindGroup, @wgpu.BindGroup)? {
  guard backend.active_frame() is Some(frame) else { return None }
  for entry in frame.mesh3d.motion_vector_view_bind_group_cache {
    if entry.material_pipeline_id == material_pipeline_id &&
      entry.frame_count == uniforms.frame_count &&
      entry.camera_key_hi == uniforms.camera_key_hi &&
      entry.camera_key_lo == uniforms.camera_key_lo &&
      entry.pass_kind == uniforms.pass_kind {
      return Some(
        (
          entry.view_bind_group,
          entry.empty_bind_group,
          entry.empty_material_bind_group,
        ),
      )
    }
  }
  guard backend.active_pass_state() is Some(pass_state) else { return None }
  guard pass_state.globals_buffer is Some(globals_buf) else { return None }
  guard pass_state.visibility_ranges_binding is Some(visibility_ranges) else {
    return None
  }
  let view_entries = layout_entry.view_bind_group_layout_descriptor.entries()
  let builder = @wgpu.BindGroupBuilder::new(
    max_entries=view_entries.length().to_uint64(),
  )
  for entry in view_entries {
    let ok = match entry.binding() {
      0 =>
        builder.add_buffer(
          0U,
          uniforms.motion_view_buffer,
          size=MESH2D_VIEW_BUFFER_SIZE,
        )
      1 =>
        builder.add_buffer(
          1U,
          globals_buf,
          size=MESH3D_PREPASS_GLOBALS_BUFFER_SIZE,
        )
      2 =>
        builder.add_buffer(
          2U,
          uniforms.motion_previous_view_buffer,
          size=MESH3D_PREPASS_PREVIOUS_VIEW_BUFFER_SIZE,
        )
      14 =>
        builder.add_buffer(
          14U,
          visibility_ranges.buffer,
          size=visibility_ranges.size,
        )
      _ => false
    }
    if !ok {
      builder.free()
      return None
    }
  }
  let view_bg = builder.finish(
    backend.device,
    layout_entry.view_bind_group_layout,
    label="mgstudio_motion_vector_descriptor_view_bg",
  )
  let empty_bg = mesh3d_create_empty_bind_group(
    backend,
    layout_entry.binding_arrays_bind_group_layout,
    "mgstudio_motion_vector_descriptor_empty_bg",
  )
  frame.transient_bind_groups.push(view_bg)
  frame.transient_bind_groups.push(empty_bg)
  frame.mesh3d.motion_vector_view_bind_group_cache.push({
    material_pipeline_id,
    frame_count: uniforms.frame_count,
    camera_key_hi: uniforms.camera_key_hi,
    camera_key_lo: uniforms.camera_key_lo,
    pass_kind: uniforms.pass_kind,
    view_bind_group: view_bg,
    empty_bind_group: empty_bg,
    empty_material_bind_group: empty_bg,
  })
  Some((view_bg, empty_bg, empty_bg))
}

///|
pub fn RenderContext::draw_mesh3d_motion_vector_pass(
  self : RenderContext,
  motion_resources : Mesh3dMotionVectorGpuResources,
  preprocess_resources : Mesh3dPreprocessGpuResources,
  mesh3d_resources : Mesh3dGpuResources,
  pass : @wgpu.RenderPass,
  ps : GpuPassState,
  mesh : GpuMeshInfo,
  preprocess_camera_key_hi : Int,
  preprocess_camera_key_lo : Int,
  preprocess_phase_id : String,
  draw_storage_index : Int,
  indirect_kind : Int,
  indirect_parameters_index : Int,
  x : Float,
  y : Float,
  z : Float,
  rotation_x : Float,
  rotation_y : Float,
  rotation_z : Float,
  rotation_w : Float,
  scale_x : Float,
  scale_y : Float,
  scale_z : Float,
  previous_x : Float,
  previous_y : Float,
  previous_z : Float,
  previous_rotation_x : Float,
  previous_rotation_y : Float,
  previous_rotation_z : Float,
  previous_rotation_w : Float,
  previous_scale_x : Float,
  previous_scale_y : Float,
  previous_scale_z : Float,
  world_from_local : Array[Float]?,
  previous_world_from_local : Array[Float]?,
  skinning_key_hi : Int,
  skinning_key_lo : Int,
  morph_weights_index : Int,
  previous_morph_weights_index : Int,
  morph_target_texture_id : Int,
  color_r : Float,
  color_g : Float,
  color_b : Float,
  color_a : Float,
  texture_id : Int,
  uv_transform_a : Float,
  uv_transform_b : Float,
  uv_transform_c : Float,
  uv_transform_d : Float,
  uv_transform_tx : Float,
  uv_transform_ty : Float,
  emissive_r : Float,
  emissive_g : Float,
  emissive_b : Float,
  emissive_exposure_weight : Float,
  metallic : Float,
  roughness : Float,
  reflectance : Float,
  attenuation_color_r : Float,
  attenuation_color_g : Float,
  attenuation_color_b : Float,
  attenuation_distance : Float,
  clearcoat : Float,
  clearcoat_perceptual_roughness : Float,
  parallax_depth_scale : Float,
  max_parallax_layer_count : Float,
  max_relief_mapping_search_steps : Float,
  anisotropy_strength : Float,
  anisotropy_rotation : Float,
  specular_tint_r : Float,
  specular_tint_g : Float,
  specular_tint_b : Float,
  diffuse_transmission : Float,
  specular_transmission : Float,
  thickness : Float,
  ior : Float,
  alpha_cutoff : Float,
  material_flags : UInt,
  lightmap_exposure : Float,
  deferred_lighting_pass_id : Int,
  material_pipeline_id : UInt64,
  material_pipeline_descriptor : @render_resource.RenderPipelineDescriptor?,
  material_render_pipeline : @wgpu.RenderPipeline?,
  transparent : Bool,
  material_extension_bind_group_data : @render_resource.MaterialBindGroupResolvedData,
) -> Unit raise RenderContextError {
  if mesh.primitive_topology != MESH3D_TOPOLOGY_TRIANGLE_LIST {
    return
  }
  if transparent {
    return
  }
  let is_skinned = skinning_key_hi >= 0
  let has_previous_skin = is_skinned && skinning_key_lo > 0
  let is_morphed = morph_weights_index >= 0 && morph_target_texture_id >= 0
  let has_previous_morph = is_morphed && previous_morph_weights_index >= 0
  let material_layout_entry = mesh3d_material_pipeline_layout_get_or_create(
    self, mesh3d_resources, material_pipeline_id, material_pipeline_descriptor,
  )
  guard material_render_pipeline is Some(pipeline) else { return }
  let mesh_bgl = material_layout_entry.draw_bind_group_layout
  let mesh_layout_descriptor = material_layout_entry.draw_bind_group_layout_descriptor
  let mesh_layout_mask = mesh3d_motion_vector_mesh_layout_mask(
    is_skinned, has_previous_skin, is_morphed, has_previous_morph,
  )
  guard mesh3d_pass_uniform_state_get_or_create(
      self,
      ps,
      preprocess_camera_key_hi,
      preprocess_camera_key_lo,
      ps.pass_kind,
    )
    is Some(uniforms) else {
    return
  }
  let (view_bg, empty_bg, empty_material_bg) = match
    mesh3d_motion_vector_descriptor_view_bind_groups_get_or_create(
      self, material_pipeline_id, material_layout_entry, uniforms,
    ) {
    Some(groups) => groups
    None => return
  }
  let preprocess_state_index = mesh3d_preprocess_camera_upload_state_index(
    preprocess_resources,
    preprocess_camera_key_hi,
    preprocess_camera_key_lo,
    phase_id=preprocess_phase_id,
  )
  let preprocess_state = if preprocess_state_index is Some(state_index) {
    Some(
      preprocess_resources.state.val.mesh3d_preprocess_camera_upload_states[state_index],
    )
  } else {
    None
  }
  let indirect_first_instance_supported = self.device.supported_features_contains_u32(
    @wgpu.FEATURE_NAME_INDIRECT_FIRST_INSTANCE,
  )
  let use_indirect = indirect_first_instance_supported &&
    indirect_parameters_index >= 0 &&
    indirect_kind != MESH3D_DRAW_INDIRECT_KIND_NONE
  let mut mesh_buffer : @wgpu.Buffer? = None
  let mut mesh_bind_group : @wgpu.BindGroup? = None
  let mut mesh_write_offset = 0UL
  let mut mesh_index = 0U
  let morph_descriptor_index = gpu_morph_descriptor_index(
    ps.morph_binding,
    morph_weights_index,
  )
  let mut writes_motion_vector_mesh = true
  if (use_indirect || draw_storage_index >= 0) &&
    preprocess_state is Some(preprocess_state) &&
    preprocess_state.output_count > 0 &&
    preprocess_state_index is Some(state_index) &&
    mesh3d_preprocess_motion_vector_mesh_bind_group_get_or_create(
      self,
      preprocess_resources,
      ps.skin_binding,
      ps.morph_binding,
      state_index,
      mesh_bgl,
      mesh_layout_descriptor,
      mesh_layout_mask,
      morph_target_texture_id,
    )
    is Some(preprocess_mesh_bg) {
    mesh_bind_group = Some(preprocess_mesh_bg)
    mesh_index = if use_indirect {
      0U
    } else {
      draw_storage_index.reinterpret_as_uint()
    }
    writes_motion_vector_mesh = false
  } else if draw_storage_index >= 0 || use_indirect {
    let desired_mesh_index = if draw_storage_index >= 0 {
      draw_storage_index
    } else {
      motion_resources.state.val.mesh3d_motion_vector_instance_mesh_used /
      MESH3D_PREPASS_MESH_BUFFER_SIZE.to_int()
    }
    let next_used_int = (desired_mesh_index + 1) *
      MESH3D_PREPASS_MESH_BUFFER_SIZE.to_int()
    if next_used_int < 0 {
      return
    }
    let required_size = next_used_int.to_uint64()
    guard ensure_mesh3d_motion_vector_instance_mesh_binding(
        self,
        motion_resources,
        ps.skin_binding,
        ps.morph_binding,
        mesh_bgl,
        mesh_layout_descriptor,
        mesh_layout_mask,
        required_size,
        morph_target_texture_id,
      )
      is Some((instance_mesh_buf, instance_mesh_bg)) else {
      return
    }
    mesh_index = desired_mesh_index.reinterpret_as_uint()
    mesh_buffer = Some(instance_mesh_buf)
    mesh_bind_group = Some(instance_mesh_bg)
    mesh_write_offset = desired_mesh_index.to_uint64() *
      MESH3D_PREPASS_MESH_BUFFER_SIZE
    if motion_resources.state.val.mesh3d_motion_vector_instance_mesh_used <
      next_used_int {
      motion_resources.state.val.mesh3d_motion_vector_instance_mesh_used = next_used_int
    }
  } else {
    let mesh_slot_index = motion_resources.state.val.mesh3d_motion_vector_mesh_slot_used
    guard ensure_mesh3d_motion_vector_mesh_slot(
        self,
        motion_resources,
        ps.skin_binding,
        ps.morph_binding,
        mesh_slot_index,
        mesh_bgl,
        mesh_layout_descriptor,
        mesh_layout_mask,
        morph_target_texture_id,
      )
      is Some(mesh_slot) else {
      return
    }
    motion_resources.state.val.mesh3d_motion_vector_mesh_slot_used = mesh_slot_index +
      1
    mesh_buffer = Some(mesh_slot.buffer)
    mesh_bind_group = Some(mesh_slot.bind_group)
    mesh_write_offset = 0UL
    mesh_index = 0U
  }
  guard mesh_bind_group is Some(active_mesh_bg) else { return }
  if writes_motion_vector_mesh {
    guard mesh_buffer is Some(active_mesh_buffer) else { return }
    self.queue.write_buffer(
      active_mesh_buffer,
      mesh_write_offset,
      mesh3d_motion_vector_mesh_bytes(
        world_from_local, previous_world_from_local, x, y, z, rotation_x, rotation_y,
        rotation_z, rotation_w, scale_x, scale_y, scale_z, previous_x, previous_y,
        previous_z, previous_rotation_x, previous_rotation_y, previous_rotation_z,
        previous_rotation_w, previous_scale_x, previous_scale_y, previous_scale_z,
        skinning_key_hi, morph_descriptor_index,
      ),
    )
  }
  let material_bg = if mesh3d_descriptor_material_layout(
      material_pipeline_descriptor,
    )
    is Some(_) {
    let default_texture = ensure_default_texture(self)
    guard resolve_mesh3d_texture(self, texture_id) is Some(base_color_texture) else {
      return
    }
    let normal_texture = ensure_normal_map_fallback_texture(self)
    mesh3d_material_cache_get_or_create(
      self,
      mesh3d_resources,
      material_pipeline_id,
      material_pipeline_descriptor,
      base_color_texture,
      normal_texture,
      default_texture,
      default_texture,
      default_texture,
      default_texture,
      default_texture,
      default_texture,
      default_texture,
      default_texture,
      default_texture,
      normal_texture,
      mesh3d_standard_material_uniform_bytes(
        color_r, color_g, color_b, color_a, uv_transform_a, uv_transform_b, uv_transform_c,
        uv_transform_d, uv_transform_tx, uv_transform_ty, emissive_r, emissive_g,
        emissive_b, emissive_exposure_weight, metallic, roughness, reflectance, attenuation_color_r,
        attenuation_color_g, attenuation_color_b, attenuation_distance, clearcoat,
        clearcoat_perceptual_roughness, parallax_depth_scale, max_parallax_layer_count,
        max_relief_mapping_search_steps, anisotropy_strength, anisotropy_rotation,
        specular_tint_r, specular_tint_g, specular_tint_b, diffuse_transmission,
        specular_transmission, thickness, ior, alpha_cutoff, material_flags, lightmap_exposure,
        deferred_lighting_pass_id,
      ),
      material_extension_bind_group_data~,
    )
  } else {
    empty_material_bg
  }
  pass.set_pipeline(pipeline)
  pass.set_bind_group(
    0U,
    view_bg,
    mesh3d_descriptor_view_bind_group_dynamic_offsets(
      self,
      material_pipeline_descriptor,
      0,
      light_probes_uniform_offset=ps.light_probes_uniform_offset,
    ),
  )
  pass.set_bind_group(1U, empty_bg, [])
  pass.set_bind_group(
    2U,
    active_mesh_bg,
    mesh3d_draw_bind_group_dynamic_offsets(
      mesh_layout_descriptor, morph_weights_index, previous_morph_weights_index,
    ),
  )
  if material_pipeline_descriptor is Some(_) {
    pass.set_bind_group(3U, material_bg, [])
  }
  pass.set_vertex_buffer(0U, mesh.vertex_buf, 0UL, mesh.vertex_buf.size())
  if use_indirect && preprocess_state is Some(preprocess_state) {
    if indirect_kind == MESH3D_DRAW_INDIRECT_KIND_INDEXED &&
      preprocess_state.indexed_indirect_parameters_buffer
      is Some(indexed_indirect_parameters_buffer) {
      gpu_mesh_bind_index_buffer(pass, mesh)
      pass.draw_indexed_indirect(
        indexed_indirect_parameters_buffer,
        mesh3d_indexed_indirect_offset(indirect_parameters_index),
      )
    } else if indirect_kind == MESH3D_DRAW_INDIRECT_KIND_NON_INDEXED &&
      preprocess_state.non_indexed_indirect_parameters_buffer
      is Some(non_indexed_indirect_parameters_buffer) {
      pass.draw_indirect(
        non_indexed_indirect_parameters_buffer,
        mesh3d_non_indexed_indirect_offset(indirect_parameters_index),
      )
    } else if mesh.index_count == 0U {
      pass.draw(mesh.vertex_count, 1U, mesh.vertex_start, mesh_index)
    } else {
      gpu_mesh_bind_index_buffer(pass, mesh)
      pass.draw_indexed(
        mesh.index_count,
        1U,
        mesh.index_start,
        mesh.vertex_start.reinterpret_as_int(),
        mesh_index,
      )
    }
  } else if mesh.index_count == 0U {
    pass.draw(mesh.vertex_count, 1U, mesh.vertex_start, mesh_index)
  } else {
    gpu_mesh_bind_index_buffer(pass, mesh)
    pass.draw_indexed(
      mesh.index_count,
      1U,
      mesh.index_start,
      mesh.vertex_start.reinterpret_as_int(),
      mesh_index,
    )
  }
}
