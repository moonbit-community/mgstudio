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
pub fn RenderContext::reserve_mesh3d_draw_storage(
  self : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  count : Int,
) -> Int {
  if count <= 0 {
    return -1
  }
  let base = mesh3d_resources.state.val.mesh3d_instance_draw_used /
    MESH3D_DRAW_STORAGE_STRIDE_BYTES.to_int()
  let next_used_int = (base + count) * MESH3D_DRAW_STORAGE_STRIDE_BYTES.to_int()
  if next_used_int < 0 {
    return -1
  }
  guard self.ensure_mesh3d_instance_draw_buffer(
      mesh3d_resources,
      next_used_int.to_uint64(),
    )
    is Some(_) else {
    return -1
  }
  mesh3d_resources.state.val.mesh3d_instance_draw_used = next_used_int
  base
}

///|
pub fn reserve_mesh3d_draw_storage(world : @ecs.World, count~ : Int) -> Int {
  if render_context_for_world(world) is Some(backend) &&
    mesh3d_gpu_resources(world) is Some(mesh3d_resources) {
    backend.reserve_mesh3d_draw_storage(mesh3d_resources, count)
  } else {
    -1
  }
}

///|
pub fn mesh3d_binding_arrays_are_usable(
  world : @ecs.World,
  required_storage_textures_per_shader_stage~ : UInt,
  required_binding_array_sampler_elements_per_shader_stage? : UInt = 0U,
) -> Bool {
  if render_context_for_world(world) is Some(backend) {
    mesh3d_binding_arrays_are_usable_for_backend(
      backend, required_storage_textures_per_shader_stage, required_binding_array_sampler_elements_per_shader_stage,
    )
  } else {
    false
  }
}

///|
fn mesh3d_binding_arrays_are_usable_for_backend(
  backend : RenderContext,
  required_storage_textures_per_shader_stage : UInt,
  required_binding_array_sampler_elements_per_shader_stage : UInt,
) -> Bool {
  let adapter_info = RenderAdapterInfo::from_backend(backend)
  let adreno_model_is_usable = match adapter_info.adreno_model() {
    Some(model) => model > 610
    None => true
  }
  adreno_model_is_usable &&
  backend.device.has_feature_native_texture_binding_array() &&
  backend.device.has_feature_native_sampled_texture_and_storage_buffer_array_non_uniform_indexing() &&
  backend.device.limits_max_storage_textures_per_shader_stage_u32() >=
  required_storage_textures_per_shader_stage &&
  backend.device.limits_max_binding_array_sampler_elements_per_shader_stage_u32() >=
  required_binding_array_sampler_elements_per_shader_stage
}

///|
pub fn GpuClusteredLightsBinding::new(
  clustered_lights_buffer : @wgpu.Buffer,
  clustered_lights_size : UInt64,
  clusterable_object_index_lists_buffer : @wgpu.Buffer,
  clusterable_object_index_lists_size : UInt64,
  cluster_offsets_and_counts_buffer : @wgpu.Buffer,
  cluster_offsets_and_counts_size : UInt64,
) -> GpuClusteredLightsBinding {
  {
    clustered_lights_buffer,
    clustered_lights_size,
    clusterable_object_index_lists_buffer,
    clusterable_object_index_lists_size,
    cluster_offsets_and_counts_buffer,
    cluster_offsets_and_counts_size,
  }
}

///|
pub fn GpuContactShadowsBinding::new(
  buffer : @wgpu.Buffer,
  offset : UInt,
) -> GpuContactShadowsBinding {
  { buffer, offset, }
}

///|
pub fn GpuFogBinding::new(
  buffer : @wgpu.Buffer,
  offset : UInt,
) -> GpuFogBinding {
  { buffer, offset, }
}

///|
pub fn GpuVisibilityRangesBinding::new(
  buffer : @wgpu.Buffer,
  size : UInt64,
) -> GpuVisibilityRangesBinding {
  { buffer, size, }
}

///|
pub fn GpuShadowSamplersBinding::new(
  point_light_comparison_sampler : @wgpu.Sampler,
  directional_light_comparison_sampler : @wgpu.Sampler,
) -> GpuShadowSamplersBinding {
  { point_light_comparison_sampler, directional_light_comparison_sampler, }
}

///|
pub fn GpuSkinBinding::new(
  current_buffer : @wgpu.Buffer,
  previous_buffer : @wgpu.Buffer,
  capacity : UInt64,
  revision : Int,
) -> GpuSkinBinding {
  { current_buffer, previous_buffer, capacity, revision, }
}

///|
pub fn GpuMorphBinding::new(
  current_buffer : @wgpu.Buffer,
  previous_buffer : @wgpu.Buffer,
  capacity : UInt64,
  descriptors_buffer : @wgpu.Buffer,
  descriptors_capacity : UInt64,
  targets : Array[GpuMorphTargetBinding],
  descriptor_indices_by_weight_offset : Map[Int, UInt],
  revision : Int,
) -> GpuMorphBinding {
  {
    current_buffer,
    previous_buffer,
    capacity,
    descriptors_buffer,
    descriptors_capacity,
    targets,
    descriptor_indices_by_weight_offset,
    revision,
  }
}

///|
pub fn GpuMorphTargetBinding::new(
  id : Int,
  buffer : @wgpu.Buffer,
  byte_size : UInt64,
  vertex_count : Int,
  weight_count : Int,
) -> GpuMorphTargetBinding {
  { id, buffer, byte_size, vertex_count, weight_count, }
}

///|
pub fn GpuVolumetricFogBinding::new(
  buffer : @wgpu.Buffer,
) -> GpuVolumetricFogBinding {
  { buffer, }
}

///|
pub fn GpuLightProbesBinding::new(
  buffer : @wgpu.Buffer,
  uniform_offset : UInt,
  diffuse_texture_ids : Array[Int],
  specular_texture_ids : Array[Int],
  irradiance_volume_texture_ids : Array[Int],
) -> GpuLightProbesBinding {
  {
    buffer,
    uniform_offset,
    diffuse_texture_ids,
    specular_texture_ids,
    irradiance_volume_texture_ids,
  }
}

///|
pub struct HostMesh3dMainPassDrawEntry {
  draw_storage_index : Int
  world_from_local : Array[Float]?
  x : Float
  y : Float
  z : Float
  rotation_x : Float
  rotation_y : Float
  rotation_z : Float
  rotation_w : Float
  scale_x : Float
  scale_y : Float
  scale_z : Float
  color_r : Float
  color_g : Float
  color_b : Float
  color_a : Float
  texture_id : Int
  uv_transform_a : Float
  uv_transform_b : Float
  uv_transform_c : Float
  uv_transform_d : Float
  uv_transform_tx : Float
  uv_transform_ty : Float
  uv_transform_mode : Float
  normal_texture_id : Int
  emissive_texture_id : Int
  metallic_roughness_texture_id : Int
  occlusion_texture_id : Int
  depth_texture_id : Int
  emissive_r : Float
  emissive_g : Float
  emissive_b : Float
  emissive_exposure_weight : Float
  metallic : Float
  roughness : Float
  reflectance : Float
  parallax_depth_scale : Float
  max_parallax_layer_count : Float
  max_relief_mapping_search_steps : Float
  anisotropy_texture_id : Int
  anisotropy_strength : Float
  anisotropy_rotation : Float
  specular_texture_id : Int
  specular_tint_texture_id : Int
  clearcoat_texture_id : Int
  clearcoat_roughness_texture_id : Int
  clearcoat_normal_texture_id : Int
  specular_tint_r : Float
  specular_tint_g : Float
  specular_tint_b : Float
  diffuse_transmission : Float
  specular_transmission : Float
  thickness : Float
  ior : Float
  attenuation_color_r : Float
  attenuation_color_g : Float
  attenuation_color_b : Float
  attenuation_distance : Float
  clearcoat : Float
  clearcoat_perceptual_roughness : Float
  alpha_cutoff : Float
  material_flags : UInt
  material_bind_group_slot : Int
  lightmap_exposure : Float
  lightmap_texture_id : Int
  lightmap_slab_index : Int
  lightmap_slot_index : Int
  lightmap_slab_texture_ids : Array[Int]
  lightmap_uv_min_x : Float
  lightmap_uv_min_y : Float
  lightmap_uv_max_x : Float
  lightmap_uv_max_y : Float
  deferred_lighting_pass_id : Int
  point_shadow_texture_id : Int
  point_shadow_enabled : Float
  point_shadow_depth_bias : Float
  mesh_flags : UInt
  skinning_key_hi : Int
  morph_weights_index : Int
  previous_morph_weights_index : Int
  morph_targets_texture_id : Int
  first_vertex_index : UInt
}

///|
pub fn host_mesh3d_main_pass_draw_entry(
  draw_storage_index~ : Int,
  world_from_local? : Array[Float]? = None,
  x~ : Float,
  y~ : Float,
  z~ : Float,
  rotation_x~ : Float,
  rotation_y~ : Float,
  rotation_z~ : Float,
  rotation_w~ : Float,
  scale_x~ : Float,
  scale_y~ : Float,
  scale_z~ : Float,
  color_r~ : Float,
  color_g~ : Float,
  color_b~ : Float,
  color_a~ : Float,
  texture_id~ : Int,
  uv_transform_a~ : Float,
  uv_transform_b~ : Float,
  uv_transform_c~ : Float,
  uv_transform_d~ : Float,
  uv_transform_tx~ : Float,
  uv_transform_ty~ : Float,
  uv_transform_mode~ : Float,
  normal_texture_id~ : Int,
  emissive_texture_id~ : Int,
  metallic_roughness_texture_id~ : Int,
  occlusion_texture_id~ : Int,
  depth_texture_id~ : Int,
  emissive_r~ : Float,
  emissive_g~ : Float,
  emissive_b~ : Float,
  emissive_exposure_weight? : Float = 0.0F,
  metallic~ : Float,
  roughness~ : Float,
  reflectance~ : Float,
  parallax_depth_scale~ : Float,
  max_parallax_layer_count~ : Float,
  max_relief_mapping_search_steps~ : Float,
  anisotropy_texture_id~ : Int,
  anisotropy_strength~ : Float,
  anisotropy_rotation~ : Float,
  specular_texture_id? : Int = -1,
  specular_tint_texture_id~ : Int,
  clearcoat_texture_id? : Int = -1,
  clearcoat_roughness_texture_id? : Int = -1,
  clearcoat_normal_texture_id? : Int = -1,
  specular_tint_r~ : Float,
  specular_tint_g~ : Float,
  specular_tint_b~ : Float,
  diffuse_transmission~ : Float,
  specular_transmission~ : Float,
  thickness~ : Float,
  ior~ : Float,
  attenuation_color_r? : Float = 1.0F,
  attenuation_color_g? : Float = 1.0F,
  attenuation_color_b? : Float = 1.0F,
  attenuation_distance? : Float = 1.0F / 0.0F,
  clearcoat? : Float = 0.0F,
  clearcoat_perceptual_roughness? : Float = 0.5F,
  alpha_cutoff~ : Float,
  material_flags~ : UInt,
  material_bind_group_slot? : Int = 0,
  lightmap_exposure? : Float = 1.0F,
  lightmap_texture_id? : Int = -1,
  lightmap_slab_index? : Int = -1,
  lightmap_slot_index? : Int = -1,
  lightmap_slab_texture_ids? : Array[Int] = [],
  lightmap_uv_min_x? : Float = 0.0F,
  lightmap_uv_min_y? : Float = 0.0F,
  lightmap_uv_max_x? : Float = 0.0F,
  lightmap_uv_max_y? : Float = 0.0F,
  deferred_lighting_pass_id? : Int = 1,
  point_shadow_texture_id~ : Int,
  point_shadow_enabled~ : Float,
  point_shadow_depth_bias~ : Float,
  mesh_flags~ : UInt,
  skinning_key_hi~ : Int,
  morph_weights_index? : Int = -1,
  previous_morph_weights_index? : Int = -1,
  morph_targets_texture_id? : Int = -1,
  first_vertex_index? : UInt = 0U,
) -> HostMesh3dMainPassDrawEntry {
  {
    draw_storage_index,
    world_from_local,
    x,
    y,
    z,
    rotation_x,
    rotation_y,
    rotation_z,
    rotation_w,
    scale_x,
    scale_y,
    scale_z,
    color_r,
    color_g,
    color_b,
    color_a,
    texture_id,
    uv_transform_a,
    uv_transform_b,
    uv_transform_c,
    uv_transform_d,
    uv_transform_tx,
    uv_transform_ty,
    uv_transform_mode,
    normal_texture_id,
    emissive_texture_id,
    metallic_roughness_texture_id,
    occlusion_texture_id,
    depth_texture_id,
    emissive_r,
    emissive_g,
    emissive_b,
    emissive_exposure_weight,
    metallic,
    roughness,
    reflectance,
    parallax_depth_scale,
    max_parallax_layer_count,
    max_relief_mapping_search_steps,
    anisotropy_texture_id,
    anisotropy_strength,
    anisotropy_rotation,
    specular_texture_id,
    specular_tint_texture_id,
    clearcoat_texture_id,
    clearcoat_roughness_texture_id,
    clearcoat_normal_texture_id,
    specular_tint_r,
    specular_tint_g,
    specular_tint_b,
    diffuse_transmission,
    specular_transmission,
    thickness,
    ior,
    attenuation_color_r,
    attenuation_color_g,
    attenuation_color_b,
    attenuation_distance,
    clearcoat,
    clearcoat_perceptual_roughness,
    alpha_cutoff,
    material_flags,
    material_bind_group_slot,
    lightmap_exposure,
    lightmap_texture_id,
    lightmap_slab_index,
    lightmap_slot_index,
    lightmap_slab_texture_ids,
    lightmap_uv_min_x,
    lightmap_uv_min_y,
    lightmap_uv_max_x,
    lightmap_uv_max_y,
    deferred_lighting_pass_id,
    point_shadow_texture_id,
    point_shadow_enabled,
    point_shadow_depth_bias,
    mesh_flags,
    skinning_key_hi,
    morph_weights_index,
    previous_morph_weights_index,
    morph_targets_texture_id,
    first_vertex_index,
  }
}

///|
fn RenderContext::write_mesh3d_main_pass_draw_entry(
  self : RenderContext,
  packed_bytes : FixedArray[Byte],
  byte_offset : Int,
  entry : HostMesh3dMainPassDrawEntry,
) -> Bool raise RenderContextError {
  let resolved_normal_texture_id = if entry.normal_texture_id < 0 {
    ensure_normal_map_fallback_texture(self).id
  } else {
    entry.normal_texture_id
  }
  guard resolve_mesh3d_texture(self, resolved_normal_texture_id)
    is Some(normal_texture) else {
    return false
  }
  let textured = entry.texture_id >= 0
  let normal_textured = entry.normal_texture_id >= 0
  let emissive_textured = entry.emissive_texture_id >= 0
  let metallic_roughness_textured = entry.metallic_roughness_texture_id >= 0
  let occlusion_textured = entry.occlusion_texture_id >= 0
  let depth_textured = entry.depth_texture_id >= 0
  let anisotropy_textured = entry.anisotropy_texture_id >= 0
  let specular_tint_textured = entry.specular_tint_texture_id >= 0
  let runtime_material_flags = mesh3d_runtime_material_flags(
    entry.material_flags,
    entry.normal_texture_id,
    normal_texture,
  )
  let uv_transform_mode = if entry.uv_transform_mode < 0.0F {
    -1.0F
  } else if textured ||
    normal_textured ||
    emissive_textured ||
    metallic_roughness_textured ||
    occlusion_textured ||
    depth_textured ||
    anisotropy_textured ||
    specular_tint_textured {
    1.0F
  } else {
    0.0F
  }
  let point_shadow_textured = entry.point_shadow_texture_id >= 0
  let draw_point_shadow_depth_bias = if point_shadow_textured {
    entry.point_shadow_depth_bias
  } else {
    0.0F
  }
  if byte_offset < 0 ||
    byte_offset + MESH3D_DRAW_STORAGE_STRIDE_BYTES.to_int() >
    packed_bytes.length() {
    return false
  }
  mesh3d_draw_uniform_write(
    packed_bytes,
    byte_offset,
    entry.world_from_local,
    entry.x,
    entry.y,
    entry.z,
    entry.rotation_x,
    entry.rotation_y,
    entry.rotation_z,
    entry.rotation_w,
    entry.scale_x,
    entry.scale_y,
    entry.scale_z,
    entry.color_r,
    entry.color_g,
    entry.color_b,
    entry.color_a,
    entry.uv_transform_a,
    entry.uv_transform_b,
    entry.uv_transform_c,
    entry.uv_transform_d,
    entry.uv_transform_tx,
    entry.uv_transform_ty,
    uv_transform_mode,
    entry.emissive_r,
    entry.emissive_g,
    entry.emissive_b,
    entry.metallic,
    entry.roughness,
    entry.reflectance,
    entry.parallax_depth_scale,
    entry.max_parallax_layer_count,
    entry.max_relief_mapping_search_steps,
    entry.anisotropy_strength,
    entry.anisotropy_rotation,
    entry.specular_tint_r,
    entry.specular_tint_g,
    entry.specular_tint_b,
    entry.diffuse_transmission,
    entry.specular_transmission,
    entry.thickness,
    entry.ior,
    entry.alpha_cutoff,
    runtime_material_flags,
    if entry.skinning_key_hi >= 0 {
      entry.skinning_key_hi.reinterpret_as_uint()
    } else {
      0xFFFFFFFFU
    },
    entry.mesh_flags,
    draw_point_shadow_depth_bias,
    entry.material_bind_group_slot,
    entry.lightmap_texture_id,
    entry.lightmap_slot_index,
    entry.lightmap_uv_min_x,
    entry.lightmap_uv_min_y,
    entry.lightmap_uv_max_x,
    entry.lightmap_uv_max_y,
    entry.first_vertex_index,
    0U,
  )
  true
}

///|
pub fn RenderContext::prepare_mesh3d_main_pass_draw_batch(
  self : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  preprocess_camera_key_hi : Int,
  preprocess_camera_key_lo : Int,
  pass_kind : Int,
  entries : Array[HostMesh3dMainPassDrawEntry],
) -> Unit raise RenderContextError {
  mesh3d_resources.state.val.mesh3d_prepared_draw_camera_key_hi = -1
  mesh3d_resources.state.val.mesh3d_prepared_draw_camera_key_lo = -1
  mesh3d_resources.state.val.mesh3d_prepared_draw_pass_kind = -1
  mesh3d_resources.state.val.mesh3d_prepared_draw_count = 0
  let mut min_draw_storage_index = -1
  let mut max_draw_storage_index = -1
  for entry in entries {
    if entry.draw_storage_index >= 0 &&
      (
        min_draw_storage_index < 0 ||
        entry.draw_storage_index < min_draw_storage_index
      ) {
      min_draw_storage_index = entry.draw_storage_index
    }
    if entry.draw_storage_index > max_draw_storage_index {
      max_draw_storage_index = entry.draw_storage_index
    }
  }
  if min_draw_storage_index < 0 ||
    max_draw_storage_index < min_draw_storage_index {
    return
  }
  let required_size = (max_draw_storage_index + 1).to_uint64() *
    MESH3D_DRAW_STORAGE_STRIDE_BYTES
  guard self.ensure_mesh3d_instance_draw_buffer(mesh3d_resources, required_size)
    is Some(draw_buffer) else {
    return
  }
  let packed_len = (max_draw_storage_index - min_draw_storage_index + 1) *
    MESH3D_DRAW_STORAGE_STRIDE_BYTES.to_int()
  if packed_len <= 0 {
    return
  }
  let staging_bytes = bytes_fixed_staging_make(packed_len)
  for entry in entries {
    if entry.draw_storage_index < 0 {
      continue
    }
    let base = (entry.draw_storage_index - min_draw_storage_index) *
      MESH3D_DRAW_STORAGE_STRIDE_BYTES.to_int()
    guard self.write_mesh3d_main_pass_draw_entry(staging_bytes, base, entry) else {
      continue
    }
  }
  self.queue.write_buffer(
    draw_buffer,
    min_draw_storage_index.to_uint64() * MESH3D_DRAW_STORAGE_STRIDE_BYTES,
    staging_bytes.unsafe_reinterpret_as_bytes(),
  )
  mesh3d_resources.state.val.mesh3d_prepared_draw_camera_key_hi = preprocess_camera_key_hi
  mesh3d_resources.state.val.mesh3d_prepared_draw_camera_key_lo = preprocess_camera_key_lo
  mesh3d_resources.state.val.mesh3d_prepared_draw_pass_kind = pass_kind
  mesh3d_resources.state.val.mesh3d_prepared_draw_count = max_draw_storage_index +
    1
  let next_used_int = (max_draw_storage_index + 1) *
    MESH3D_DRAW_STORAGE_STRIDE_BYTES.to_int()
  if mesh3d_resources.state.val.mesh3d_instance_draw_used < next_used_int {
    mesh3d_resources.state.val.mesh3d_instance_draw_used = next_used_int
  }
}

///|
pub fn prepare_mesh3d_main_pass_draw_batch(
  world : @ecs.World,
  preprocess_camera_key_hi~ : Int,
  preprocess_camera_key_lo~ : Int,
  pass_kind~ : Int,
  entries~ : Array[HostMesh3dMainPassDrawEntry],
) -> Unit {
  if render_context_for_world(world) is Some(backend) &&
    mesh3d_gpu_resources(world) is Some(mesh3d_resources) {
    backend.prepare_mesh3d_main_pass_draw_batch(
      mesh3d_resources, preprocess_camera_key_hi, preprocess_camera_key_lo, pass_kind,
      entries,
    ) catch {
      err => debug_runtime_error("prepare_mesh3d_main_pass_draw_batch", err)
    }
  }
}

///|
fn mesh3d_instance_vertex_buffer_size_for_bytes(bytes : Bytes) -> UInt64 {
  let byte_len = bytes.length()
  if byte_len <= 0 {
    4UL
  } else {
    byte_len.to_uint64()
  }
}

///|
fn RenderContext::mesh3d_instance_vertex_buffer_index(
  self : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  buffer_id : Int,
) -> Int? {
  self |> ignore
  for
    index in 0..<mesh3d_resources.state.val.mesh3d_instance_vertex_buffers.length() {
    if mesh3d_resources.state.val.mesh3d_instance_vertex_buffers[index].id ==
      buffer_id {
      return Some(index)
    }
  }
  None
}

///|
fn RenderContext::prepare_mesh3d_instance_vertex_buffer(
  self : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  buffer_id : Int,
  bytes : Bytes,
  length : Int,
) -> Unit {
  if buffer_id < 0 || length <= 0 || bytes.length() == 0 {
    return
  }
  let byte_size = mesh3d_instance_vertex_buffer_size_for_bytes(bytes)
  let usage = bu(@wgpu.BUFFER_USAGE_VERTEX | @wgpu.BUFFER_USAGE_COPY_DST)
  match self.mesh3d_instance_vertex_buffer_index(mesh3d_resources, buffer_id) {
    Some(index) => {
      let current = mesh3d_resources.state.val.mesh3d_instance_vertex_buffers[index]
      let buffer = if current.byte_size < byte_size {
        current.buffer.release()
        self.device.create_buffer(size=byte_size, usage~)
      } else {
        current.buffer
      }
      self.queue.write_buffer(buffer, 0UL, bytes)
      mesh3d_resources.state.val.mesh3d_instance_vertex_buffers[index] = {
        id: buffer_id,
        buffer,
        byte_size: if current.byte_size < byte_size {
          byte_size
        } else {
          current.byte_size
        },
        length,
      }
    }
    None => {
      let buffer = self.device.create_buffer_init(usage~, bytes)
      mesh3d_resources.state.val.mesh3d_instance_vertex_buffers.push({
        id: buffer_id,
        buffer,
        byte_size,
        length,
      })
    }
  }
}

///|
pub fn prepare_mesh3d_instance_vertex_buffer(
  world : @ecs.World,
  buffer_id~ : Int,
  bytes~ : Bytes,
  length~ : Int,
) -> Unit {
  if render_context_for_world(world) is Some(backend) &&
    mesh3d_gpu_resources(world) is Some(mesh3d_resources) {
    backend.prepare_mesh3d_instance_vertex_buffer(
      mesh3d_resources, buffer_id, bytes, length,
    )
  }
}

///|
fn RenderContext::mesh3d_instance_vertex_buffer(
  self : RenderContext,
  mesh3d_resources : Mesh3dGpuResources,
  buffer_id : Int,
) -> GpuMesh3dInstanceVertexBufferInfo? {
  match self.mesh3d_instance_vertex_buffer_index(mesh3d_resources, buffer_id) {
    Some(index) =>
      Some(mesh3d_resources.state.val.mesh3d_instance_vertex_buffers[index])
    None => None
  }
}

///|
pub fn meshlet_required_rust_features_u64() -> UInt64 {
  @wgpu.FEATURES_TEXTURE_INT64_ATOMIC |
  @wgpu.FEATURES_TEXTURE_ATOMIC |
  @wgpu.FEATURES_SHADER_INT64 |
  @wgpu.FEATURES_SUBGROUP |
  @wgpu.FEATURES_DEPTH_CLIP_CONTROL |
  @wgpu.FEATURES_PUSH_CONSTANTS
}

///|
pub fn meshlet_missing_rust_features_u64(world : @ecs.World) -> UInt64 {
  let required = meshlet_required_rust_features_u64()
  if render_context_for_world(world) is Some(backend) {
    return backend.device.missing_rust_features_u64(required)
  }
  required
}

///|
pub fn meshlet_required_features_supported(world : @ecs.World) -> Bool {
  if render_context_for_world(world) is Some(backend) {
    let backend_type = backend.device.info_backend_type_u32()
    if backend_type != @wgpu.BACKEND_TYPE_VULKAN &&
      backend_type != @wgpu.BACKEND_TYPE_METAL {
      return false
    }
    if !backend.device.supports_rust_features_u64(
        meshlet_required_rust_features_u64(),
      ) {
      return false
    }
    if meshlet_missing_native_subgroup_barrier(world) {
      return false
    }
    if meshlet_missing_native_r64uint_storage_texture_api() {
      return false
    }
    return true
  }
  false
}

///|
pub fn meshlet_missing_native_subgroup_barrier(world : @ecs.World) -> Bool {
  if render_context_for_world(world) is Some(backend) {
    return !backend.device.has_feature_native_subgroup_barrier()
  }
  true
}

///|
pub fn meshlet_missing_native_r64uint_storage_texture_api() -> Bool {
  // Bevy's meshlet visibility buffer is `texture_storage_2d<r64uint, atomic>`.
  // The current wgpu C ABI exposed through wgpu_mbt cannot create that exact
  // texture format/access pair, so the meshlet renderer must stay unavailable
  // instead of running a different visibility-buffer resource shape.
  true
}

///|
pub fn meshlet_missing_native_immediates(world : @ecs.World) -> Bool {
  if render_context_for_world(world) is Some(backend) {
    return !backend.device.has_feature_native_immediates()
  }
  true
}

///|
pub fn meshlet_adapter_supports_mesh_shader() -> Bool {
  // `wgpu_mbt` does not expose mesh-shader feature constants yet.
  // Keep this value conservative until upstream exposes the capability surface.
  false
}

///|
pub fn delete_old_mesh3d_preprocess_work_item_buffers(
  world : @ecs.World,
  retained_camera_keys~ : Array[UInt64],
) -> Unit {
  guard mesh3d_preprocess_gpu_resources(world) is Some(preprocess_resources) else {
    return
  }
  delete_old_mesh3d_preprocess_work_item_buffers_owned(
    preprocess_resources, retained_camera_keys,
  )
}

///|
pub fn upload_mesh3d_preprocess_camera_payload(
  world : @ecs.World,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
  payload~ : HostMesh3dPreprocessCameraPayload,
  visibility_ranges~ : GpuVisibilityRangesBinding,
  phase_id? : String = MESH3D_PREPROCESS_MAIN_PHASE_ID,
) -> Unit {
  guard mesh3d_preprocess_gpu_resources(world) is Some(preprocess_resources) else {
    return
  }
  if render_context_for_world(world) is Some(backend) {
    let frame_count = match window_surface_runtime_state_for_world(world) {
      Some(state) => state.frame_count
      None => 0U
    }
    backend.upload_mesh3d_preprocess_camera_payload(
      preprocess_resources,
      camera_key_hi,
      camera_key_lo,
      payload,
      visibility_ranges,
      phase_id~,
      frame_count~,
    )
  }
}

///|
pub fn build_mesh3d_indirect_parameters(
  world : @ecs.World,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
  phase_kind? : Int = MESH3D_BUILD_INDIRECT_PHASE_MAIN,
  phase_id? : String = MESH3D_PREPROCESS_MAIN_PHASE_ID,
) -> Unit {
  guard mesh3d_preprocess_gpu_resources(world) is Some(preprocess_resources) else {
    return
  }
  if render_context_for_active_frame_in_world(world) is Some(backend) {
    backend.build_mesh3d_indirect_parameters(
      preprocess_resources,
      camera_key_hi,
      camera_key_lo,
      phase_kind,
      phase_id~,
    ) catch {
      ShaderNotReady(_) => ()
      Fatal(message) =>
        debug("[renderer] build_mesh3d_indirect_parameters: Fatal(\{message})")
    }
  }
}

///|
pub fn preprocess_mesh3d(
  world : @ecs.World,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
  phase_kind? : Int = MESH3D_PREPROCESS_PHASE_MAIN,
  phase_id? : String = MESH3D_PREPROCESS_MAIN_PHASE_ID,
) -> Unit {
  guard mesh3d_preprocess_gpu_resources(world) is Some(preprocess_resources) else {
    return
  }
  if render_context_for_active_frame_in_world(world) is Some(backend) {
    backend.preprocess_mesh3d(
      preprocess_resources,
      camera_key_hi,
      camera_key_lo,
      phase_kind,
      phase_id~,
    ) catch {
      ShaderNotReady(_) => ()
      Fatal(message) => debug("[renderer] preprocess_mesh3d: Fatal(\{message})")
    }
  }
}

///|
pub fn downsample_mesh3d_depth_pyramid(
  world : @ecs.World,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
) -> Unit {
  guard mesh3d_preprocess_gpu_resources(world) is Some(preprocess_resources) else {
    return
  }
  if render_context_for_world(world) is Some(backend) {
    backend.downsample_mesh3d_depth_pyramid(
      preprocess_resources, camera_key_hi, camera_key_lo,
    ) catch {
      ShaderNotReady(_) => ()
      Fatal(message) =>
        debug("[renderer] downsample_mesh3d_depth_pyramid: Fatal(\{message})")
    }
  }
}

///|
pub fn prepare_mesh3d_material_bind_group(
  world : @ecs.World,
  texture_id~ : Int,
  normal_texture_id~ : Int,
  emissive_texture_id~ : Int,
  metallic_roughness_texture_id~ : Int,
  occlusion_texture_id~ : Int,
  depth_texture_id~ : Int,
  anisotropy_texture_id~ : Int,
  specular_texture_id? : Int = -1,
  specular_tint_texture_id~ : Int,
  clearcoat_texture_id? : Int = -1,
  clearcoat_roughness_texture_id? : Int = -1,
  clearcoat_normal_texture_id? : Int = -1,
) -> Unit {
  if render_context_for_world(world) is Some(backend) &&
    mesh3d_gpu_resources(world) is Some(mesh3d_resources) {
    backend.prepare_mesh3d_material_bind_group(
      mesh3d_resources, texture_id, normal_texture_id, emissive_texture_id, metallic_roughness_texture_id,
      occlusion_texture_id, depth_texture_id, anisotropy_texture_id, specular_texture_id,
      specular_tint_texture_id, clearcoat_texture_id, clearcoat_roughness_texture_id,
      clearcoat_normal_texture_id,
    ) catch {
      err => debug_runtime_error("prepare_mesh3d_material_bind_group", err)
    }
  }
}

///|
pub fn mesh3d_volumetric_fog_pipeline_key_inputs(
  world : @ecs.World,
  target_id~ : Int,
  hull_mesh_id~ : Int,
) -> (UInt, @mesh.VertexBufferLayout)? {
  if render_context_for_world(world) is Some(backend) {
    return backend.mesh3d_volumetric_fog_pipeline_key_inputs(
      target_id, hull_mesh_id,
    )
  }
  None
}

///|
pub fn prepare_mesh3d_ssao_resources(
  world : @ecs.World,
  resources : GpuScreenSpaceAmbientOcclusionResources,
  width~ : Int,
  height~ : Int,
  constant_object_thickness~ : Float,
) -> Unit {
  if render_context_for_world(world) is Some(backend) {
    backend.prepare_mesh3d_ssao_resources(
      resources, width, height, constant_object_thickness,
    ) catch {
      err => debug_runtime_error("prepare_mesh3d_ssao_resources", err)
    }
  }
}

///|
pub fn prepare_mesh3d_ssao_pipeline(
  world : @ecs.World,
  resources : GpuScreenSpaceAmbientOcclusionResources,
  quality_level~ : Int,
  custom_slice_count~ : Int,
  custom_samples_per_slice_side~ : Int,
  temporal_jitter~ : Bool,
) -> Unit {
  if render_context_for_world(world) is Some(backend) {
    backend.prepare_mesh3d_ssao_pipeline(
      resources, quality_level, custom_slice_count, custom_samples_per_slice_side,
      temporal_jitter,
    ) catch {
      err => debug_runtime_error("prepare_mesh3d_ssao_pipeline", err)
    }
  }
}

///|
pub fn draw_mesh3d(
  world : @ecs.World,
  mesh_id~ : Int,
  preprocess_camera_key_hi? : Int = 0,
  preprocess_camera_key_lo? : Int = 0,
  preprocess_phase_id? : String = MESH3D_PREPROCESS_MAIN_PHASE_ID,
  draw_storage_index? : Int = -1,
  indirect_kind? : Int = 0,
  indirect_parameters_index? : Int = -1,
  indirect_draw_count? : Int = 1,
  instance_vertex_buffer_id? : Int = -1,
  x~ : Float,
  y~ : Float,
  z~ : Float,
  rotation_x~ : Float,
  rotation_y~ : Float,
  rotation_z~ : Float,
  rotation_w~ : Float,
  scale_x~ : Float,
  scale_y~ : Float,
  scale_z~ : Float,
  previous_x~ : Float,
  previous_y~ : Float,
  previous_z~ : Float,
  previous_rotation_x~ : Float,
  previous_rotation_y~ : Float,
  previous_rotation_z~ : Float,
  previous_rotation_w~ : Float,
  previous_scale_x~ : Float,
  previous_scale_y~ : Float,
  previous_scale_z~ : Float,
  world_from_local? : Array[Float]? = None,
  previous_world_from_local? : Array[Float]? = None,
  color_r~ : Float,
  color_g~ : Float,
  color_b~ : Float,
  color_a~ : Float,
  texture_id~ : Int,
  uv_transform_a~ : Float,
  uv_transform_b~ : Float,
  uv_transform_c~ : Float,
  uv_transform_d~ : Float,
  uv_transform_tx~ : Float,
  uv_transform_ty~ : Float,
  uv_transform_mode~ : Float,
  normal_texture_id~ : Int,
  emissive_texture_id~ : Int,
  metallic_roughness_texture_id~ : Int,
  occlusion_texture_id~ : Int,
  depth_texture_id~ : Int,
  emissive_r~ : Float,
  emissive_g~ : Float,
  emissive_b~ : Float,
  emissive_exposure_weight? : Float = 0.0F,
  metallic~ : Float,
  roughness~ : Float,
  reflectance~ : Float,
  parallax_depth_scale~ : Float,
  max_parallax_layer_count~ : Float,
  max_relief_mapping_search_steps~ : Float,
  anisotropy_texture_id~ : Int,
  anisotropy_strength~ : Float,
  anisotropy_rotation~ : Float,
  specular_texture_id? : Int = -1,
  specular_tint_texture_id~ : Int,
  clearcoat_texture_id? : Int = -1,
  clearcoat_roughness_texture_id? : Int = -1,
  clearcoat_normal_texture_id? : Int = -1,
  specular_tint_r~ : Float,
  specular_tint_g~ : Float,
  specular_tint_b~ : Float,
  diffuse_transmission~ : Float,
  specular_transmission~ : Float,
  thickness~ : Float,
  ior~ : Float,
  attenuation_color_r? : Float = 1.0F,
  attenuation_color_g? : Float = 1.0F,
  attenuation_color_b? : Float = 1.0F,
  attenuation_distance? : Float = 1.0F / 0.0F,
  clearcoat? : Float = 0.0F,
  clearcoat_perceptual_roughness? : Float = 0.5F,
  alpha_cutoff~ : Float,
  material_flags~ : UInt,
  forward_decal_inv_depth_fade_factor? : Float = 1.0F / 8.0F,
  material_pipeline_id? : UInt64 = MESH3D_DEFAULT_MATERIAL_PIPELINE_ID,
  material_pipeline_descriptor? : @render_resource.RenderPipelineDescriptor? = None,
  material_render_pipeline? : @wgpu.RenderPipeline? = None,
  material_bind_group_slot? : Int = 0,
  lightmap_exposure? : Float = 1.0F,
  lightmap_texture_id? : Int = -1,
  lightmap_slab_index? : Int = -1,
  lightmap_slot_index? : Int = -1,
  lightmap_slab_texture_ids? : Array[Int] = [],
  lightmap_uv_min_x? : Float = 0.0F,
  lightmap_uv_min_y? : Float = 0.0F,
  lightmap_uv_max_x? : Float = 0.0F,
  lightmap_uv_max_y? : Float = 0.0F,
  deferred_lighting_pass_id? : Int = 1,
  transmission_source_texture_id~ : Int,
  transmission_blur_taps~ : Float,
  transmission_steps~ : Float,
  point_shadow_texture_id~ : Int,
  point_shadow_enabled~ : Float,
  point_shadow_depth_bias~ : Float,
  mesh_flags~ : UInt,
  environment_diffuse_texture_id? : Int = -1,
  environment_specular_texture_id? : Int = -1,
  environment_map_intensity? : Float = 0.0F,
  environment_map_rotation_x? : Float = 0.0F,
  environment_map_rotation_y? : Float = 0.0F,
  environment_map_rotation_z? : Float = 0.0F,
  environment_map_rotation_w? : Float = 1.0F,
  cull_mode~ : Int,
  vertex_shader_path? : String? = None,
  fragment_shader_path? : String? = None,
  material_extension_bind_group_data? : @render_resource.MaterialBindGroupResolvedData = MaterialBindGroupResolvedData(),
  skinning_key_hi? : Int = -1,
  skinning_key_lo? : Int = -1,
  morph_weights_index? : Int = -1,
  previous_morph_weights_index? : Int = -1,
  morph_targets_texture_id? : Int = -1,
  skinning_matrices? : Array[Float]? = None,
  immediate_bytes? : Bytes? = None,
  wireframe_wide_gpu_resources? : GpuWireframe3dWideResources? = None,
  wireframe_wide_params_index? : Int = -1,
  wireframe_pulled_first_vertex? : Int = -1,
  wireframe_pulled_vertex_count? : Int = -1,
  wireframe_indirect_batch_set_count_offset? : Int = -1,
) -> Unit {
  guard render_context_for_world(world) is Some(backend) else { return }
  render_diagnostics_record_mesh3d_draw(backend, mesh_id)
  if mesh3d_motion_vector_gpu_resources(world) is Some(motion_resources) &&
    mesh3d_preprocess_gpu_resources(world) is Some(preprocess_resources) &&
    mesh3d_gpu_resources(world) is Some(mesh3d_resources) {
    backend.draw_mesh3d(
      motion_resources,
      preprocess_resources,
      mesh3d_resources,
      mesh_id,
      preprocess_camera_key_hi,
      preprocess_camera_key_lo,
      preprocess_phase_id,
      draw_storage_index,
      indirect_kind,
      indirect_parameters_index,
      indirect_draw_count,
      instance_vertex_buffer_id,
      x,
      y,
      z,
      rotation_x,
      rotation_y,
      rotation_z,
      rotation_w,
      scale_x,
      scale_y,
      scale_z,
      previous_x,
      previous_y,
      previous_z,
      previous_rotation_x,
      previous_rotation_y,
      previous_rotation_z,
      previous_rotation_w,
      previous_scale_x,
      previous_scale_y,
      previous_scale_z,
      world_from_local,
      previous_world_from_local,
      color_r,
      color_g,
      color_b,
      color_a,
      texture_id,
      uv_transform_a,
      uv_transform_b,
      uv_transform_c,
      uv_transform_d,
      uv_transform_tx,
      uv_transform_ty,
      uv_transform_mode,
      normal_texture_id,
      emissive_texture_id,
      metallic_roughness_texture_id,
      occlusion_texture_id,
      depth_texture_id,
      emissive_r,
      emissive_g,
      emissive_b,
      emissive_exposure_weight,
      metallic,
      roughness,
      reflectance,
      parallax_depth_scale,
      max_parallax_layer_count,
      max_relief_mapping_search_steps,
      anisotropy_texture_id,
      anisotropy_strength,
      anisotropy_rotation,
      specular_texture_id,
      specular_tint_texture_id,
      clearcoat_texture_id,
      clearcoat_roughness_texture_id,
      clearcoat_normal_texture_id,
      specular_tint_r,
      specular_tint_g,
      specular_tint_b,
      diffuse_transmission,
      specular_transmission,
      thickness,
      ior,
      attenuation_color_r,
      attenuation_color_g,
      attenuation_color_b,
      attenuation_distance,
      clearcoat,
      clearcoat_perceptual_roughness,
      alpha_cutoff,
      material_flags,
      forward_decal_inv_depth_fade_factor,
      material_pipeline_id,
      material_pipeline_descriptor,
      material_render_pipeline,
      material_bind_group_slot,
      lightmap_exposure,
      lightmap_texture_id,
      lightmap_slab_index,
      lightmap_slot_index,
      lightmap_slab_texture_ids,
      lightmap_uv_min_x,
      lightmap_uv_min_y,
      lightmap_uv_max_x,
      lightmap_uv_max_y,
      deferred_lighting_pass_id,
      transmission_source_texture_id,
      transmission_blur_taps,
      transmission_steps,
      point_shadow_texture_id,
      point_shadow_enabled,
      point_shadow_depth_bias,
      mesh_flags,
      environment_diffuse_texture_id,
      environment_specular_texture_id,
      environment_map_intensity,
      environment_map_rotation_x,
      environment_map_rotation_y,
      environment_map_rotation_z,
      environment_map_rotation_w,
      cull_mode,
      vertex_shader_path,
      fragment_shader_path,
      material_extension_bind_group_data,
      skinning_key_hi,
      skinning_key_lo,
      morph_weights_index~,
      previous_morph_weights_index~,
      morph_targets_texture_id~,
      skinning_matrices~,
      immediate_bytes~,
      wireframe_wide_gpu_resources~,
      wireframe_wide_params_index~,
      wireframe_pulled_first_vertex~,
      wireframe_pulled_vertex_count~,
      wireframe_indirect_batch_set_count_offset~,
    ) catch {
      err => debug_runtime_error("draw_mesh3d", err)
    }
  }
}
