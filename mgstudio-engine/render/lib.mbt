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
pub type RenderDevice = @renderer.RenderDevice

///|
pub type RenderQueue = @renderer.RenderQueue

///|
pub type GpuLightProbeEnvironmentGenerator = @renderer.GpuLightProbeEnvironmentGenerator

///|
pub type GpuLightProbeIntermediateTexture = @renderer.GpuLightProbeIntermediateTexture

///|
pub type GpuScatteringMediumResources = @renderer.GpuScatteringMediumResources

///|
pub type GpuAtmosphereResources = @renderer.GpuAtmosphereResources

///|
pub type GpuClusteredDecalsBinding = @renderer.GpuClusteredDecalsBinding

///|
pub type GpuClusteredLightsBinding = @renderer.GpuClusteredLightsBinding

///|
pub type GpuContactShadowsBinding = @renderer.GpuContactShadowsBinding

///|
pub type GpuFogBinding = @renderer.GpuFogBinding

///|
pub type GpuVisibilityRangesBinding = @renderer.GpuVisibilityRangesBinding

///|
pub type GpuShadowSamplersBinding = @renderer.GpuShadowSamplersBinding

///|
pub type GpuSkinBinding = @renderer.GpuSkinBinding

///|
pub type GpuMorphBinding = @renderer.GpuMorphBinding

///|
pub type GpuMorphTargetBinding = @renderer.GpuMorphTargetBinding

///|
pub type GpuVolumetricFogBinding = @renderer.GpuVolumetricFogBinding

///|
pub type GpuLightProbesBinding = @renderer.GpuLightProbesBinding

///|
pub fn new_gpu_clustered_decals_binding(
  buffer : @wgpu.Buffer,
  texture_ids : Array[Int],
  revision : Int,
) -> GpuClusteredDecalsBinding {
  @renderer.GpuClusteredDecalsBinding::new(buffer, texture_ids, revision)
}

///|
pub fn new_gpu_clustered_lights_binding(
  clustered_lights_buffer : @wgpu.Buffer,
  clustered_lights_size : UInt64,
  clusterable_object_index_lists_buffer : @wgpu.Buffer,
  clusterable_object_index_lists_size : UInt64,
  cluster_offsets_and_counts_buffer : @wgpu.Buffer,
  cluster_offsets_and_counts_size : UInt64,
) -> GpuClusteredLightsBinding {
  @renderer.GpuClusteredLightsBinding::new(
    clustered_lights_buffer, clustered_lights_size, clusterable_object_index_lists_buffer,
    clusterable_object_index_lists_size, cluster_offsets_and_counts_buffer, cluster_offsets_and_counts_size,
  )
}

///|
pub fn new_gpu_contact_shadows_binding(
  buffer : @wgpu.Buffer,
  offset : UInt,
) -> GpuContactShadowsBinding {
  @renderer.GpuContactShadowsBinding::new(buffer, offset)
}

///|
pub fn new_gpu_fog_binding(
  buffer : @wgpu.Buffer,
  offset : UInt,
) -> GpuFogBinding {
  @renderer.GpuFogBinding::new(buffer, offset)
}

///|
pub fn new_gpu_visibility_ranges_binding(
  buffer : @wgpu.Buffer,
  size : UInt64,
) -> GpuVisibilityRangesBinding {
  @renderer.GpuVisibilityRangesBinding::new(buffer, size)
}

///|
pub fn new_gpu_shadow_samplers_binding(
  point_light_comparison_sampler : @wgpu.Sampler,
  directional_light_comparison_sampler : @wgpu.Sampler,
) -> GpuShadowSamplersBinding {
  @renderer.GpuShadowSamplersBinding::new(
    point_light_comparison_sampler, directional_light_comparison_sampler,
  )
}

///|
pub fn new_gpu_skin_binding(
  current_buffer : @wgpu.Buffer,
  previous_buffer : @wgpu.Buffer,
  capacity : UInt64,
  revision : Int,
) -> GpuSkinBinding {
  @renderer.GpuSkinBinding::new(
    current_buffer, previous_buffer, capacity, revision,
  )
}

///|
pub fn new_gpu_morph_binding(
  current_buffer : @wgpu.Buffer,
  previous_buffer : @wgpu.Buffer,
  capacity : UInt64,
  descriptors_buffer : @wgpu.Buffer,
  descriptors_capacity : UInt64,
  targets : Array[GpuMorphTargetBinding],
  descriptor_indices_by_weight_offset : Map[Int, UInt],
  revision : Int,
) -> GpuMorphBinding {
  @renderer.GpuMorphBinding::new(
    current_buffer, previous_buffer, capacity, descriptors_buffer, descriptors_capacity,
    targets, descriptor_indices_by_weight_offset, revision,
  )
}

///|
pub fn new_gpu_morph_target_binding(
  id : Int,
  buffer : @wgpu.Buffer,
  byte_size : UInt64,
  vertex_count : Int,
  weight_count : Int,
) -> GpuMorphTargetBinding {
  @renderer.GpuMorphTargetBinding::new(
    id, buffer, byte_size, vertex_count, weight_count,
  )
}

///|
pub fn new_gpu_volumetric_fog_binding(
  buffer : @wgpu.Buffer,
) -> GpuVolumetricFogBinding {
  @renderer.GpuVolumetricFogBinding::new(buffer)
}

///|
pub fn new_gpu_light_probes_binding(
  buffer : @wgpu.Buffer,
  uniform_offset : UInt,
  diffuse_texture_ids : Array[Int],
  specular_texture_ids : Array[Int],
  irradiance_volume_texture_ids : Array[Int],
) -> GpuLightProbesBinding {
  @renderer.GpuLightProbesBinding::new(
    buffer, uniform_offset, diffuse_texture_ids, specular_texture_ids, irradiance_volume_texture_ids,
  )
}

///|
pub type GpuDeferredLightingResources = @renderer.GpuDeferredLightingResources

///|
pub fn new_gpu_deferred_lighting_resources() -> GpuDeferredLightingResources {
  @renderer.GpuDeferredLightingResources::new()
}

///|
pub type GpuScreenSpaceReflectionsResources = @renderer.GpuScreenSpaceReflectionsResources

///|
pub fn new_gpu_screen_space_reflections_resources() -> GpuScreenSpaceReflectionsResources {
  @renderer.GpuScreenSpaceReflectionsResources::new()
}

///|
pub type GpuScreenSpaceAmbientOcclusionResources = @renderer.GpuScreenSpaceAmbientOcclusionResources

///|
pub fn new_gpu_screen_space_ambient_occlusion_resources() -> GpuScreenSpaceAmbientOcclusionResources {
  @renderer.GpuScreenSpaceAmbientOcclusionResources::new()
}

///|
pub type GpuWireframe3dWideResources = @renderer.GpuWireframe3dWideResources

///|
pub fn new_gpu_wireframe_3d_wide_resources() -> GpuWireframe3dWideResources {
  @renderer.GpuWireframe3dWideResources::new()
}

///|
pub(all) struct HostColorGrading {
  balance_x_axis_x : Float
  balance_x_axis_y : Float
  balance_x_axis_z : Float
  balance_y_axis_x : Float
  balance_y_axis_y : Float
  balance_y_axis_z : Float
  balance_z_axis_x : Float
  balance_z_axis_y : Float
  balance_z_axis_z : Float
  saturation_shadows : Float
  saturation_midtones : Float
  saturation_highlights : Float
  contrast_shadows : Float
  contrast_midtones : Float
  contrast_highlights : Float
  gamma_shadows : Float
  gamma_midtones : Float
  gamma_highlights : Float
  gain_shadows : Float
  gain_midtones : Float
  gain_highlights : Float
  lift_shadows : Float
  lift_midtones : Float
  lift_highlights : Float
  midtones_start : Float
  midtones_end : Float
  exposure : Float
  hue : Float
  post_saturation : Float
}

///|
pub fn HostColorGrading::HostColorGrading() -> HostColorGrading {
  {
    balance_x_axis_x: 1.0F,
    balance_x_axis_y: 0.0F,
    balance_x_axis_z: 0.0F,
    balance_y_axis_x: 0.0F,
    balance_y_axis_y: 1.0F,
    balance_y_axis_z: 0.0F,
    balance_z_axis_x: 0.0F,
    balance_z_axis_y: 0.0F,
    balance_z_axis_z: 1.0F,
    saturation_shadows: 1.0F,
    saturation_midtones: 1.0F,
    saturation_highlights: 1.0F,
    contrast_shadows: 1.0F,
    contrast_midtones: 1.0F,
    contrast_highlights: 1.0F,
    gamma_shadows: 1.0F,
    gamma_midtones: 1.0F,
    gamma_highlights: 1.0F,
    gain_shadows: 1.0F,
    gain_midtones: 1.0F,
    gain_highlights: 1.0F,
    lift_shadows: 0.0F,
    lift_midtones: 0.0F,
    lift_highlights: 0.0F,
    midtones_start: 0.2F,
    midtones_end: 0.7F,
    exposure: 0.0F,
    hue: 0.0F,
    post_saturation: 1.0F,
  }
}

///|
pub type HostMaterial2dBindingValue = @renderer.HostMaterial2dBindingValue

///|
pub type HostMaterial2dTextureSampleType = @renderer.HostMaterial2dTextureSampleType

///|
pub type HostMaterial2dTextureViewDimension = @renderer.HostMaterial2dTextureViewDimension

///|
pub type HostMaterial2dBinding = @renderer.HostMaterial2dBinding

///|
pub type HostMaterial2dBindGroup = @renderer.HostMaterial2dBindGroup

///|
pub type HostGpuMeshInfo = @renderer.HostGpuMeshInfo

///|
pub type ShaderDefVal = @render_resource.ShaderDefVal

///|
pub type VertexState = @render_resource.VertexState

///|
pub type FragmentState = @render_resource.FragmentState

///|
pub type PrimitiveState = @render_resource.PrimitiveState

///|
pub type RenderPipelineDescriptor = @render_resource.RenderPipelineDescriptor

///|
pub fn mesh2d_vertex_layout(
  world : @ecs.World,
  mesh_id~ : Int,
) -> @mesh.MeshVertexBufferLayout? {
  @renderer.mesh2d_vertex_layout(world, mesh_id)
}

///|
pub fn delete_mesh(world : @ecs.World, mesh_id~ : Int) -> Bool {
  @renderer.delete_mesh(world, mesh_id)
}

///|
pub type HostMesh3dMainPassDrawEntry = @renderer.HostMesh3dMainPassDrawEntry

///|
pub type HostMesh3dVolumetricFogVolume = @renderer.HostMesh3dVolumetricFogVolume

///|
pub type HostMesh3dPreprocessShaderWorkItem = @renderer.HostMesh3dPreprocessShaderWorkItem

///|
pub type HostMesh3dPreprocessMeshInput = @renderer.HostMesh3dPreprocessMeshInput

///|
pub const MESH3D_SKINNING_STORAGE_STRIDE_BYTES : UInt64 = @renderer.MESH3D_SKINNING_STORAGE_STRIDE_BYTES

///|
pub fn mesh3d_binding_arrays_are_usable(
  world : @ecs.World,
  required_storage_textures_per_shader_stage~ : UInt,
  required_binding_array_sampler_elements_per_shader_stage? : UInt = 0U,
) -> Bool {
  @renderer.mesh3d_binding_arrays_are_usable(
    world,
    required_storage_textures_per_shader_stage~,
    required_binding_array_sampler_elements_per_shader_stage~,
  )
}

///|
pub fn host_mesh3d_volumetric_fog_volume(
  density_texture_id~ : Int,
  uniform_buffer_offset~ : UInt,
  exterior~ : Bool,
) -> HostMesh3dVolumetricFogVolume {
  HostMesh3dVolumetricFogVolume(
    density_texture_id~,
    uniform_buffer_offset~,
    exterior~,
  )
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
  @renderer.host_mesh3d_main_pass_draw_entry(
    draw_storage_index~,
    world_from_local~,
    x~,
    y~,
    z~,
    rotation_x~,
    rotation_y~,
    rotation_z~,
    rotation_w~,
    scale_x~,
    scale_y~,
    scale_z~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    texture_id~,
    uv_transform_a~,
    uv_transform_b~,
    uv_transform_c~,
    uv_transform_d~,
    uv_transform_tx~,
    uv_transform_ty~,
    uv_transform_mode~,
    normal_texture_id~,
    emissive_texture_id~,
    metallic_roughness_texture_id~,
    occlusion_texture_id~,
    depth_texture_id~,
    emissive_r~,
    emissive_g~,
    emissive_b~,
    emissive_exposure_weight~,
    metallic~,
    roughness~,
    reflectance~,
    parallax_depth_scale~,
    max_parallax_layer_count~,
    max_relief_mapping_search_steps~,
    anisotropy_texture_id~,
    anisotropy_strength~,
    anisotropy_rotation~,
    specular_texture_id~,
    specular_tint_texture_id~,
    clearcoat_texture_id~,
    clearcoat_roughness_texture_id~,
    clearcoat_normal_texture_id~,
    specular_tint_r~,
    specular_tint_g~,
    specular_tint_b~,
    diffuse_transmission~,
    specular_transmission~,
    thickness~,
    ior~,
    attenuation_color_r~,
    attenuation_color_g~,
    attenuation_color_b~,
    attenuation_distance~,
    clearcoat~,
    clearcoat_perceptual_roughness~,
    alpha_cutoff~,
    material_flags~,
    material_bind_group_slot~,
    lightmap_exposure~,
    lightmap_texture_id~,
    lightmap_slab_index~,
    lightmap_slot_index~,
    lightmap_slab_texture_ids~,
    lightmap_uv_min_x~,
    lightmap_uv_min_y~,
    lightmap_uv_max_x~,
    lightmap_uv_max_y~,
    deferred_lighting_pass_id~,
    point_shadow_texture_id~,
    point_shadow_enabled~,
    point_shadow_depth_bias~,
    mesh_flags~,
    skinning_key_hi~,
    morph_weights_index~,
    previous_morph_weights_index~,
    morph_targets_texture_id~,
    first_vertex_index~,
  )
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
  @renderer.prepare_mesh3d_material_bind_group(
    world,
    texture_id~,
    normal_texture_id~,
    emissive_texture_id~,
    metallic_roughness_texture_id~,
    occlusion_texture_id~,
    depth_texture_id~,
    anisotropy_texture_id~,
    specular_texture_id~,
    specular_tint_texture_id~,
    clearcoat_texture_id~,
    clearcoat_roughness_texture_id~,
    clearcoat_normal_texture_id~,
  )
}

///|
pub fn mesh3d_volumetric_fog_pipeline_key_inputs(
  world : @ecs.World,
  target_id~ : Int,
  hull_mesh_id~ : Int,
) -> (UInt, @mesh.VertexBufferLayout)? {
  @renderer.mesh3d_volumetric_fog_pipeline_key_inputs(
    world,
    target_id~,
    hull_mesh_id~,
  )
}

///|
pub fn prepare_mesh3d_ssao_resources(
  world : @ecs.World,
  resources : GpuScreenSpaceAmbientOcclusionResources,
  width~ : Int,
  height~ : Int,
  constant_object_thickness~ : Float,
) -> Unit {
  @renderer.prepare_mesh3d_ssao_resources(
    world,
    resources,
    width~,
    height~,
    constant_object_thickness~,
  )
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
  @renderer.prepare_mesh3d_ssao_pipeline(
    world,
    resources,
    quality_level~,
    custom_slice_count~,
    custom_samples_per_slice_side~,
    temporal_jitter~,
  )
}

///|
pub fn prepare_mesh3d_atmosphere_resources(
  world : @ecs.World,
  current : GpuAtmosphereResources?,
  atmosphere_uniform_bytes~ : Bytes,
  atmosphere_transform_bytes~ : Bytes,
  atmosphere_settings_bytes~ : Bytes,
  transmittance_width~ : Int,
  transmittance_height~ : Int,
  multiscattering_width~ : Int,
  multiscattering_height~ : Int,
  sky_view_width~ : Int,
  sky_view_height~ : Int,
  aerial_view_width~ : Int,
  aerial_view_height~ : Int,
  aerial_view_depth~ : Int,
) -> GpuAtmosphereResources? {
  @renderer.prepare_mesh3d_atmosphere_resources(
    world,
    current,
    atmosphere_uniform_bytes~,
    atmosphere_transform_bytes~,
    atmosphere_settings_bytes~,
    transmittance_width~,
    transmittance_height~,
    multiscattering_width~,
    multiscattering_height~,
    sky_view_width~,
    sky_view_height~,
    aerial_view_width~,
    aerial_view_height~,
    aerial_view_depth~,
  )
}

///|
pub fn dispatch_mesh3d_atmosphere_luts(
  world : @ecs.World,
  atmosphere : GpuAtmosphereResources,
  medium : GpuScatteringMediumResources,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
) -> Unit {
  @renderer.dispatch_mesh3d_atmosphere_luts(
    world,
    atmosphere,
    medium,
    camera_key_hi~,
    camera_key_lo~,
  )
}

///|
pub fn dispatch_mesh3d_atmosphere_environment(
  world : @ecs.World,
  atmosphere : GpuAtmosphereResources,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
  environment_texture_id~ : Int,
  environment_width~ : Int,
  environment_height~ : Int,
) -> Unit {
  @renderer.dispatch_mesh3d_atmosphere_environment(
    world,
    atmosphere,
    camera_key_hi~,
    camera_key_lo~,
    environment_texture_id~,
    environment_width~,
    environment_height~,
  )
}

///|
pub fn create_light_probe_environment_generator(
  world : @ecs.World,
) -> GpuLightProbeEnvironmentGenerator? {
  @renderer.create_light_probe_environment_generator_for_world(world)
}

///|
pub fn create_light_probe_intermediate_texture(
  world : @ecs.World,
  source_texture_id~ : Int,
  base_size~ : Int,
  mip_count~ : Int,
) -> GpuLightProbeIntermediateTexture? {
  @renderer.create_light_probe_intermediate_texture_for_world(
    world,
    source_texture_id~,
    base_size~,
    mip_count~,
  )
}

///|
pub fn execute_environment_map_light_generation(
  world : @ecs.World,
  generator : GpuLightProbeEnvironmentGenerator,
  intermediate : GpuLightProbeIntermediateTexture,
  source_texture_id~ : Int,
  diffuse_texture_id~ : Int,
  specular_texture_id~ : Int,
  blue_noise_texture_id~ : Int,
) -> Unit {
  @renderer.execute_environment_map_light_generation_for_world(
    world,
    generator,
    intermediate,
    source_texture_id~,
    diffuse_texture_id~,
    specular_texture_id~,
    blue_noise_texture_id~,
  )
}

///|
pub fn draw_mesh3d_atmosphere_sky(
  world : @ecs.World,
  atmosphere : GpuAtmosphereResources,
  medium : GpuScatteringMediumResources,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
) -> Unit {
  @renderer.draw_mesh3d_atmosphere_sky(
    world,
    atmosphere,
    medium,
    camera_key_hi~,
    camera_key_lo~,
  )
}

///|
pub fn draw_mesh3d_deferred_lighting(
  world : @ecs.World,
  resources : GpuDeferredLightingResources,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
  screen_space_ambient_occlusion~ : Bool,
  screen_space_reflections~ : Bool,
  distance_fog~ : Bool,
  atmosphere~ : Bool,
) -> Unit {
  @renderer.draw_mesh3d_deferred_lighting(
    world,
    resources,
    camera_key_hi~,
    camera_key_lo~,
    screen_space_ambient_occlusion~,
    screen_space_reflections~,
    distance_fog~,
    atmosphere~,
  )
}

///|
pub fn prepare_mesh3d_screen_space_reflections_settings(
  world : @ecs.World,
  resources : GpuScreenSpaceReflectionsResources,
  min_perceptual_roughness_start~ : Float,
  min_perceptual_roughness_end~ : Float,
  max_perceptual_roughness_start~ : Float,
  max_perceptual_roughness_end~ : Float,
  edge_fadeout_start~ : Float,
  edge_fadeout_end~ : Float,
  thickness~ : Float,
  linear_steps~ : Int,
  linear_march_exponent~ : Float,
  bisection_steps~ : Int,
  use_secant~ : Bool,
) -> Unit {
  @renderer.prepare_mesh3d_screen_space_reflections_settings(
    world,
    resources,
    min_perceptual_roughness_start~,
    min_perceptual_roughness_end~,
    max_perceptual_roughness_start~,
    max_perceptual_roughness_end~,
    edge_fadeout_start~,
    edge_fadeout_end~,
    thickness~,
    linear_steps~,
    linear_march_exponent~,
    bisection_steps~,
    use_secant~,
  )
}

///|
pub fn draw_mesh3d_screen_space_reflections(
  world : @ecs.World,
  resources : GpuScreenSpaceReflectionsResources,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
  source_texture_id~ : Int,
  ping_target_id~ : Int,
  atmosphere~ : Bool,
) -> Unit {
  @renderer.draw_mesh3d_screen_space_reflections(
    world,
    resources,
    camera_key_hi~,
    camera_key_lo~,
    source_texture_id~,
    ping_target_id~,
    atmosphere~,
  )
}

///|
pub fn prepare_scattering_medium_resources(
  world : @ecs.World,
  current : GpuScatteringMediumResources?,
  density_width~ : Int,
  density_height~ : Int,
  density_bytes~ : Bytes,
  scattering_width~ : Int,
  scattering_height~ : Int,
  scattering_bytes~ : Bytes,
) -> GpuScatteringMediumResources? {
  @renderer.prepare_scattering_medium_resources_for_world(
    world,
    current,
    density_width~,
    density_height~,
    density_bytes~,
    scattering_width~,
    scattering_height~,
    scattering_bytes~,
  )
}

///|
pub type ClipMatrix = @renderer.GpuClipMatrix

///|
pub type HostMesh3dPreprocessFrustumPlane = @renderer.HostMesh3dPreprocessFrustumPlane

///|
pub type HostMesh3dPreprocessView = @renderer.HostMesh3dPreprocessView

///|
pub type HostMesh3dPreprocessPreviousView = @renderer.HostMesh3dPreprocessPreviousView

///|
pub type HostMesh3dPreprocessMeshCullingData = @renderer.HostMesh3dPreprocessMeshCullingData

///|
pub type HostMesh3dPreprocessIndirectParametersCpuMetadata = @renderer.HostMesh3dPreprocessIndirectParametersCpuMetadata

///|
pub type HostMesh3dPreprocessIndirectParametersGpuMetadata = @renderer.HostMesh3dPreprocessIndirectParametersGpuMetadata

///|
pub type HostMesh3dPreprocessIndirectBatchSet = @renderer.HostMesh3dPreprocessIndirectBatchSet

///|
pub type HostMesh3dPreprocessDispatchMetadata = @renderer.HostMesh3dPreprocessDispatchMetadata

///|
pub type HostMesh3dPreprocessCameraPayload = @renderer.HostMesh3dPreprocessCameraPayload

///|
pub const MESH3D_PREPROCESS_PHASE_MAIN : Int = @renderer.MESH3D_PREPROCESS_PHASE_MAIN

///|
pub const MESH3D_PREPROCESS_INPUT_FLAG_NO_FRUSTUM_CULLING : UInt = 1U << 28

///|
pub const MESH3D_PREPROCESS_PHASE_EARLY_OCCLUSION : Int = @renderer.MESH3D_PREPROCESS_PHASE_EARLY_OCCLUSION

///|
pub const MESH3D_PREPROCESS_PHASE_LATE_OCCLUSION : Int = @renderer.MESH3D_PREPROCESS_PHASE_LATE_OCCLUSION

///|
pub const MESH3D_BUILD_INDIRECT_PHASE_MAIN : Int = @renderer.MESH3D_BUILD_INDIRECT_PHASE_MAIN

///|
pub const MESH3D_BUILD_INDIRECT_PHASE_EARLY : Int = @renderer.MESH3D_BUILD_INDIRECT_PHASE_EARLY

///|
pub const MESH3D_BUILD_INDIRECT_PHASE_LATE : Int = @renderer.MESH3D_BUILD_INDIRECT_PHASE_LATE

///|
pub const MESH3D_BUILD_INDIRECT_PHASE_OCCLUSION_MAIN : Int = @renderer.MESH3D_BUILD_INDIRECT_PHASE_OCCLUSION_MAIN

///|
pub fn register_wgsl_source(rel_path : String, source : String) -> Unit {
  @renderer.register_wgsl_source(rel_path, source)
}

///|
pub fn clip_matrix(
  x_axis_x : Float,
  x_axis_y : Float,
  x_axis_z : Float,
  x_axis_w : Float,
  y_axis_x : Float,
  y_axis_y : Float,
  y_axis_z : Float,
  y_axis_w : Float,
  z_axis_x : Float,
  z_axis_y : Float,
  z_axis_z : Float,
  z_axis_w : Float,
  w_axis_x : Float,
  w_axis_y : Float,
  w_axis_z : Float,
  w_axis_w : Float,
) -> ClipMatrix {
  @renderer.gpu_clip_matrix(
    x_axis_x, x_axis_y, x_axis_z, x_axis_w, y_axis_x, y_axis_y, y_axis_z, y_axis_w,
    z_axis_x, z_axis_y, z_axis_z, z_axis_w, w_axis_x, w_axis_y, w_axis_z, w_axis_w,
  )
}

///|
pub fn clear_registered_wgsl_source_registry() -> Unit {
  @renderer.clear_registered_wgsl_source_registry()
}

///|
pub const MESH3D_PREPROCESS_MAIN_PHASE_ID : String = @renderer.MESH3D_PREPROCESS_MAIN_PHASE_ID

///|
pub fn upload_mesh3d_preprocess_camera_payload(
  world : @ecs.World,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
  payload~ : HostMesh3dPreprocessCameraPayload,
  visibility_ranges~ : GpuVisibilityRangesBinding,
  phase_id? : String = @renderer.MESH3D_PREPROCESS_MAIN_PHASE_ID,
) -> Unit {
  @renderer.upload_mesh3d_preprocess_camera_payload(
    world,
    camera_key_hi~,
    camera_key_lo~,
    payload~,
    visibility_ranges~,
    phase_id~,
  )
}

///|
pub fn delete_old_mesh3d_preprocess_work_item_buffers(
  world : @ecs.World,
  retained_camera_keys~ : Array[UInt64],
) -> Unit {
  @renderer.delete_old_mesh3d_preprocess_work_item_buffers(
    world,
    retained_camera_keys~,
  )
}

///|
pub fn build_mesh3d_indirect_parameters(
  world : @ecs.World,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
  phase_kind? : Int = MESH3D_BUILD_INDIRECT_PHASE_MAIN,
  phase_id? : String = @renderer.MESH3D_PREPROCESS_MAIN_PHASE_ID,
) -> Unit {
  @renderer.build_mesh3d_indirect_parameters(
    world,
    camera_key_hi~,
    camera_key_lo~,
    phase_kind~,
    phase_id~,
  )
}

///|
pub fn preprocess_mesh3d(
  world : @ecs.World,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
  phase_kind? : Int = MESH3D_PREPROCESS_PHASE_MAIN,
  phase_id? : String = @renderer.MESH3D_PREPROCESS_MAIN_PHASE_ID,
) -> Unit {
  @renderer.preprocess_mesh3d(
    world,
    camera_key_hi~,
    camera_key_lo~,
    phase_kind~,
    phase_id~,
  )
}

///|
pub fn downsample_mesh3d_depth_pyramid(
  world : @ecs.World,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
) -> Unit {
  @renderer.downsample_mesh3d_depth_pyramid(
    world,
    camera_key_hi~,
    camera_key_lo~,
  )
}

///|
pub fn begin_pass_for_world(
  world : @ecs.World,
  target_id~ : Int,
  width~ : Int,
  height~ : Int,
  clear_r~ : Float,
  clear_g~ : Float,
  clear_b~ : Float,
  clear_a~ : Float,
  camera_x~ : Float,
  camera_y~ : Float,
  camera_rotation~ : Float,
  camera_scale~ : Float,
  viewport_x~ : Int,
  viewport_y~ : Int,
  viewport_width~ : Int,
  viewport_height~ : Int,
  viewport_depth_min~ : Float,
  viewport_depth_max~ : Float,
  clear_enabled~ : Int,
) -> Unit {
  @render_phase_api.begin_pass_for_world(
    world,
    target_id~,
    width~,
    height~,
    clear_r~,
    clear_g~,
    clear_b~,
    clear_a~,
    camera_x~,
    camera_y~,
    camera_rotation~,
    camera_scale~,
    viewport_x~,
    viewport_y~,
    viewport_width~,
    viewport_height~,
    viewport_depth_min~,
    viewport_depth_max~,
    clear_enabled~,
  )
}

///|
pub fn set_scissor(
  world : @ecs.World,
  x~ : Int,
  y~ : Int,
  width~ : Int,
  height~ : Int,
) -> Unit {
  @renderer.set_scissor(world, x~, y~, width~, height~)
}

///|
pub fn clear_scissor(world : @ecs.World) -> Unit {
  @renderer.clear_scissor(world)
}

///|
pub fn draw_sprite_uv(
  world : @ecs.World,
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
) -> Unit {
  let render_pipeline = match world.get_resource(pipeline_cache_resource_key) {
    Some(cache) =>
      cache
      .get_render_pipeline(
        @render_resource.CachedRenderPipelineId::new(pipeline_id),
      )
      .map(fn(pipeline) { pipeline.into_inner() })
    None => None
  }
  @renderer.draw_sprite_uv(
    world,
    render_pipeline~,
    pipeline_id~,
    texture_id~,
    x~,
    y~,
    rotation~,
    scale_x~,
    scale_y~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    uv_min_x~,
    uv_min_y~,
    uv_max_x~,
    uv_max_y~,
  )
}

///|
pub fn draw_sprite_uv_slices(
  world : @ecs.World,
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
  let render_pipeline = match world.get_resource(pipeline_cache_resource_key) {
    Some(cache) =>
      cache
      .get_render_pipeline(
        @render_resource.CachedRenderPipelineId::new(pipeline_id),
      )
      .map(fn(pipeline) { pipeline.into_inner() })
    None => None
  }
  @renderer.draw_sprite_uv_slices(
    world,
    render_pipeline~,
    pipeline_id~,
    texture_id~,
    rotation~,
    scale_x~,
    scale_y~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    slices_xy_uv~,
  )
}

///|
/// Draw a UI rectangle (background or border) using the dedicated UI pipeline.
///
/// Parameters intentionally mirror `gpu_draw_sprite_uv` plus UI-specific fields:
/// - `flags`: bitset defined by the engine-side UI extraction. This follows the
///   Bevy UI shader contract for `TEXTURED` and per-edge `BORDER_*` bits, plus
///   a local transport bit for `ANTI_ALIAS` pipeline selection.
/// - `radius_*`: corner radii in logical pixels (top-left, top-right, bottom-right, bottom-left).
/// - `border_*`: border thickness in logical pixels (left, top, right, bottom).
pub fn draw_ui_rect(
  world : @ecs.World,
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
  let render_pipeline = match world.get_resource(pipeline_cache_resource_key) {
    Some(cache) =>
      cache
      .get_render_pipeline(
        @render_resource.CachedRenderPipelineId::new(pipeline_id),
      )
      .map(fn(pipeline) { pipeline.into_inner() })
    None => None
  }
  @renderer.draw_ui_rect(
    world,
    render_pipeline~,
    pipeline_id~,
    texture_id~,
    x~,
    y~,
    rotation~,
    scale_x~,
    scale_y~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    uv_min_x~,
    uv_min_y~,
    uv_max_x~,
    uv_max_y~,
    flags~,
    radius_tl~,
    radius_tr~,
    radius_br~,
    radius_bl~,
    border_left~,
    border_top~,
    border_right~,
    border_bottom~,
  )
}

///|
pub fn draw_ui_rect_uv_slices(
  world : @ecs.World,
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
  let render_pipeline = match world.get_resource(pipeline_cache_resource_key) {
    Some(cache) =>
      cache
      .get_render_pipeline(
        @render_resource.CachedRenderPipelineId::new(pipeline_id),
      )
      .map(fn(pipeline) { pipeline.into_inner() })
    None => None
  }
  @renderer.draw_ui_rect_uv_slices(
    world,
    render_pipeline~,
    pipeline_id~,
    texture_id~,
    rotation~,
    scale_x~,
    scale_y~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    slices_xy_uv~,
  )
}

///|
/// Draw a UI box shadow using the dedicated box-shadow pipeline.
///
/// Parameters:
/// - `x/y/rotation`: world-space transform for the shadow quad (centered).
/// - `scale_x/scale_y`: quad bounds (shadow size + 6*blur) in world units.
/// - `size_x/size_y`: inner shadow size (node size + spread) in world units.
/// - `radius_*`: corner radii (top-left, top-right, bottom-right, bottom-left) in world units.
/// - `blur`: blur radius in world units.
/// - `samples`: integration steps for the gaussian approximation (>= 1 recommended).
pub fn draw_ui_box_shadow(
  world : @ecs.World,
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
  let render_pipeline = match world.get_resource(pipeline_cache_resource_key) {
    Some(cache) =>
      cache
      .get_render_pipeline(
        @render_resource.CachedRenderPipelineId::new(pipeline_id),
      )
      .map(fn(pipeline) { pipeline.into_inner() })
    None => None
  }
  @renderer.draw_ui_box_shadow(
    world,
    render_pipeline~,
    pipeline_id~,
    texture_id~,
    x~,
    y~,
    rotation~,
    scale_x~,
    scale_y~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    size_x~,
    size_y~,
    radius_tl~,
    radius_tr~,
    radius_br~,
    radius_bl~,
    blur~,
    samples~,
  )
}

///|
/// Draw a UI texture slice (9-slice / tiled) using the Bevy-aligned texture
/// slicing shader.
///
/// Parameters:
/// - `scale_x/scale_y`: quad bounds in world units.
/// - `texture_slices`: normalized texture slice dividing lines (left, top, right, bottom).
/// - `target_slices`: normalized target slice dividing lines (left, top, right, bottom).
/// - `repeat`: repeat factors (side_x, side_y, center_x, center_y).
/// - `atlas_rect`: normalized atlas rect (left, top, right, bottom).
pub fn draw_ui_texture_slice(
  world : @ecs.World,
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
  let render_pipeline = match world.get_resource(pipeline_cache_resource_key) {
    Some(cache) =>
      cache
      .get_render_pipeline(
        @render_resource.CachedRenderPipelineId::new(pipeline_id),
      )
      .map(fn(pipeline) { pipeline.into_inner() })
    None => None
  }
  @renderer.draw_ui_texture_slice(
    world,
    render_pipeline~,
    pipeline_id~,
    texture_id~,
    x~,
    y~,
    rotation~,
    scale_x~,
    scale_y~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    texture_slice_l~,
    texture_slice_t~,
    texture_slice_r~,
    texture_slice_b~,
    target_slice_l~,
    target_slice_t~,
    target_slice_r~,
    target_slice_b~,
    repeat_side_x~,
    repeat_side_y~,
    repeat_center_x~,
    repeat_center_y~,
    atlas_l~,
    atlas_t~,
    atlas_r~,
    atlas_b~,
  )
}

///|
pub fn draw_mesh_material(
  world : @ecs.World,
  mesh_id~ : Int,
  x~ : Float,
  y~ : Float,
  rotation~ : Float,
  scale_x~ : Float,
  scale_y~ : Float,
  alpha_mode_kind~ : Int,
  material_bind_group~ : @renderer.HostMaterial2dBindGroup,
  vertex_shader_path? : String? = None,
  fragment_shader_path? : String? = None,
  pipeline_id~ : UInt64,
) -> Unit {
  let render_pipeline = match world.get_resource(pipeline_cache_resource_key) {
    Some(cache) =>
      cache
      .get_render_pipeline(
        @render_resource.CachedRenderPipelineId::new(pipeline_id),
      )
      .map(fn(pipeline) { pipeline.into_inner() })
    None => None
  }
  @renderer.draw_mesh_material(
    world,
    mesh_id~,
    x~,
    y~,
    rotation~,
    scale_x~,
    scale_y~,
    alpha_mode_kind~,
    material_bind_group~,
    vertex_shader_path~,
    fragment_shader_path~,
    render_pipeline~,
    pipeline_id~,
  )
}

///|
pub fn mesh2d_material_pipeline_bind_group_layouts(
  world : @ecs.World,
  bind_group : @renderer.HostMaterial2dBindGroup,
) -> Array[@wgpu.BindGroupLayout]? {
  @renderer.mesh2d_material_pipeline_bind_group_layouts(world, bind_group)
}

///|
pub fn mesh2d_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  @renderer.mesh2d_pipeline_bind_group_layouts(world)
}

///|
pub fn mesh2d_wireframe_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  @renderer.mesh2d_wireframe_pipeline_bind_group_layouts(world)
}

///|
pub fn draw_mesh2d_pipeline(
  world : @ecs.World,
  mesh_id~ : Int,
  x~ : Float,
  y~ : Float,
  rotation~ : Float,
  scale_x~ : Float,
  scale_y~ : Float,
  pipeline_id~ : UInt64,
) -> Unit {
  let render_pipeline = match world.get_resource(pipeline_cache_resource_key) {
    Some(cache) =>
      cache
      .get_render_pipeline(
        @render_resource.CachedRenderPipelineId::new(pipeline_id),
      )
      .map(fn(pipeline) { pipeline.into_inner() })
    None => None
  }
  @renderer.draw_mesh2d_pipeline(
    world,
    mesh_id~,
    x~,
    y~,
    rotation~,
    scale_x~,
    scale_y~,
    render_pipeline,
  )
}

///|
pub fn draw_mesh_wireframe(
  world : @ecs.World,
  mesh_id~ : Int,
  x~ : Float,
  y~ : Float,
  rotation~ : Float,
  scale_x~ : Float,
  scale_y~ : Float,
  color_r~ : Float,
  color_g~ : Float,
  color_b~ : Float,
  color_a~ : Float,
  pipeline_id~ : UInt64,
) -> Unit {
  let render_pipeline = match world.get_resource(pipeline_cache_resource_key) {
    Some(cache) =>
      cache
      .get_render_pipeline(
        @render_resource.CachedRenderPipelineId::new(pipeline_id),
      )
      .map(fn(pipeline) { pipeline.into_inner() })
    None => None
  }
  @renderer.draw_mesh_wireframe(
    world,
    mesh_id~,
    x~,
    y~,
    rotation~,
    scale_x~,
    scale_y~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    render_pipeline,
  )
}

///|
pub fn prepare_mesh3d_main_pass_draw_batch(
  world : @ecs.World,
  preprocess_camera_key_hi~ : Int,
  preprocess_camera_key_lo~ : Int,
  pass_kind~ : Int,
  entries~ : Array[@renderer.HostMesh3dMainPassDrawEntry],
) -> Unit {
  @renderer.prepare_mesh3d_main_pass_draw_batch(
    world,
    preprocess_camera_key_hi~,
    preprocess_camera_key_lo~,
    pass_kind~,
    entries~,
  )
}

///|
pub fn draw_mesh3d_volumetric_fog(
  world : @ecs.World,
  uniform_binding~ : GpuVolumetricFogBinding,
  textureless_pipeline~ : @render_resource.RenderPipeline,
  textured_pipeline~ : @render_resource.RenderPipeline,
  camera_key_hi~ : Int,
  camera_key_lo~ : Int,
  point_shadow_texture_id~ : Int,
  directional_shadow_texture_id~ : Int,
  plane_mesh_id~ : Int,
  cube_mesh_id~ : Int,
  atmosphere~ : Bool,
  volumes~ : Array[@renderer.HostMesh3dVolumetricFogVolume],
) -> Unit {
  @renderer.draw_mesh3d_volumetric_fog(
    world,
    uniform_binding~,
    textureless_pipeline~,
    textured_pipeline~,
    camera_key_hi~,
    camera_key_lo~,
    point_shadow_texture_id~,
    directional_shadow_texture_id~,
    plane_mesh_id~,
    cube_mesh_id~,
    atmosphere~,
    volumes~,
  )
}

///|
pub fn reserve_mesh3d_draw_storage(world : @ecs.World, count~ : Int) -> Int {
  @renderer.reserve_mesh3d_draw_storage(world, count~)
}

///|
pub fn prepare_mesh3d_instance_vertex_buffer(
  world : @ecs.World,
  buffer_id~ : Int,
  bytes~ : Bytes,
  length~ : Int,
) -> Unit {
  @renderer.prepare_mesh3d_instance_vertex_buffer(
    world,
    buffer_id~,
    bytes~,
    length~,
  )
}

///|
fn mesh3d_material_pipeline_for_draw(
  world : @ecs.World,
  material_pipeline_id : UInt64,
) -> (@render_resource.RenderPipelineDescriptor?, @wgpu.RenderPipeline?) {
  if material_pipeline_id == 0xffffffffffffffffUL {
    return (None, None)
  }
  guard world.get_resource(pipeline_cache_resource_key) is Some(cache) else {
    return (None, None)
  }
  let cached_id = @render_resource.CachedRenderPipelineId::new(
    material_pipeline_id,
  )
  let descriptor = Some(cache.get_render_pipeline_descriptor(cached_id)) catch {
    _ => None
  }
  let pipeline = match cache.get_render_pipeline(cached_id) {
    Some(value) => Some(value.into_inner())
    None => None
  }
  (descriptor, pipeline)
}

///|
pub fn draw_mesh3d(
  world : @ecs.World,
  mesh_id~ : Int,
  preprocess_camera_key_hi? : Int = 0,
  preprocess_camera_key_lo? : Int = 0,
  preprocess_phase_id? : String = @renderer.MESH3D_PREPROCESS_MAIN_PHASE_ID,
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
  material_pipeline_id? : UInt64 = 0xffffffffffffffffUL,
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
  let (material_pipeline_descriptor, material_render_pipeline) = mesh3d_material_pipeline_for_draw(
    world, material_pipeline_id,
  )
  @renderer.draw_mesh3d(
    world,
    mesh_id~,
    preprocess_camera_key_hi~,
    preprocess_camera_key_lo~,
    preprocess_phase_id~,
    draw_storage_index~,
    indirect_kind~,
    indirect_parameters_index~,
    indirect_draw_count~,
    instance_vertex_buffer_id~,
    x~,
    y~,
    z~,
    rotation_x~,
    rotation_y~,
    rotation_z~,
    rotation_w~,
    scale_x~,
    scale_y~,
    scale_z~,
    previous_x~,
    previous_y~,
    previous_z~,
    previous_rotation_x~,
    previous_rotation_y~,
    previous_rotation_z~,
    previous_rotation_w~,
    previous_scale_x~,
    previous_scale_y~,
    previous_scale_z~,
    world_from_local~,
    previous_world_from_local~,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
    texture_id~,
    uv_transform_a~,
    uv_transform_b~,
    uv_transform_c~,
    uv_transform_d~,
    uv_transform_tx~,
    uv_transform_ty~,
    uv_transform_mode~,
    normal_texture_id~,
    emissive_texture_id~,
    metallic_roughness_texture_id~,
    occlusion_texture_id~,
    depth_texture_id~,
    emissive_r~,
    emissive_g~,
    emissive_b~,
    emissive_exposure_weight~,
    metallic~,
    roughness~,
    reflectance~,
    parallax_depth_scale~,
    max_parallax_layer_count~,
    max_relief_mapping_search_steps~,
    anisotropy_texture_id~,
    anisotropy_strength~,
    anisotropy_rotation~,
    specular_texture_id~,
    specular_tint_texture_id~,
    clearcoat_texture_id~,
    clearcoat_roughness_texture_id~,
    clearcoat_normal_texture_id~,
    specular_tint_r~,
    specular_tint_g~,
    specular_tint_b~,
    diffuse_transmission~,
    specular_transmission~,
    thickness~,
    ior~,
    attenuation_color_r~,
    attenuation_color_g~,
    attenuation_color_b~,
    attenuation_distance~,
    clearcoat~,
    clearcoat_perceptual_roughness~,
    alpha_cutoff~,
    material_flags~,
    forward_decal_inv_depth_fade_factor~,
    material_pipeline_id~,
    material_pipeline_descriptor~,
    material_render_pipeline~,
    material_bind_group_slot~,
    lightmap_exposure~,
    lightmap_texture_id~,
    lightmap_slab_index~,
    lightmap_slot_index~,
    lightmap_slab_texture_ids~,
    lightmap_uv_min_x~,
    lightmap_uv_min_y~,
    lightmap_uv_max_x~,
    lightmap_uv_max_y~,
    deferred_lighting_pass_id~,
    transmission_source_texture_id~,
    transmission_blur_taps~,
    transmission_steps~,
    point_shadow_texture_id~,
    point_shadow_enabled~,
    point_shadow_depth_bias~,
    mesh_flags~,
    environment_diffuse_texture_id~,
    environment_specular_texture_id~,
    environment_map_intensity~,
    environment_map_rotation_x~,
    environment_map_rotation_y~,
    environment_map_rotation_z~,
    environment_map_rotation_w~,
    cull_mode~,
    vertex_shader_path~,
    fragment_shader_path~,
    material_extension_bind_group_data~,
    skinning_key_hi~,
    skinning_key_lo~,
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
  )
}

///|
pub fn execute_blit_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  pipeline : @render_resource.RenderPipeline,
  sampler : @wgpu.Sampler,
) -> Bool raise @renderer.RenderContextError {
  @renderer.execute_blit_pass(tracked_pass, scene_texture_id, pipeline, sampler)
}

///|
pub fn execute_tonemapping_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  pipeline : @render_resource.RenderPipeline,
  hdr_sampler : @wgpu.Sampler,
  view_uniform_buffer : @wgpu.Buffer,
  view_uniform_offset : UInt,
  lut_view : @wgpu.TextureView,
  lut_sampler : @wgpu.Sampler,
) -> Bool raise @renderer.RenderContextError {
  @renderer.execute_tonemapping_pass(
    tracked_pass,
    scene_texture_id,
    pipeline,
    hdr_sampler,
    view_uniform_buffer,
    view_uniform_offset,
    @render_view.VIEW_UNIFORM_SIZE_BYTES.to_uint64(),
    lut_view,
    lut_sampler,
  )
}

///|
pub fn execute_auto_exposure_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  histogram_pipeline : @render_resource.ComputePipeline,
  average_pipeline : @render_resource.ComputePipeline,
  globals_buffer : @wgpu.Buffer,
  settings_buffer : @wgpu.Buffer,
  mask_view : @wgpu.TextureView,
  curve_view : @wgpu.TextureView,
  curve_extents_buffer : @wgpu.Buffer,
  histogram_buffer : @wgpu.Buffer,
  state_buffer : @wgpu.Buffer,
  view_uniform_buffer : @wgpu.Buffer,
  view_uniform_offset : UInt,
  view_width : Int,
  view_height : Int,
) -> Bool raise @renderer.RenderContextError {
  @renderer.execute_auto_exposure_pass(
    tracked_pass, scene_texture_id, histogram_pipeline, average_pipeline, globals_buffer,
    settings_buffer, mask_view, curve_view, curve_extents_buffer, histogram_buffer,
    state_buffer, view_uniform_buffer, view_uniform_offset, view_width, view_height,
  )
}

///|
pub fn execute_custom_post_process3d_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  pipeline : @render_resource.RenderPipeline,
  sampler : @wgpu.Sampler,
  uniform_buffer : @wgpu.Buffer,
) -> Bool raise @renderer.RenderContextError {
  @renderer.execute_custom_post_process3d_pass(
    tracked_pass, scene_texture_id, pipeline, sampler, uniform_buffer,
  )
}

///|
pub fn execute_effect_stack_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  pipeline : @render_resource.RenderPipeline,
  common_sampler : @wgpu.Sampler,
  lut_view : @wgpu.TextureView,
  chromatic_aberration_uniform : @wgpu.Buffer,
  vignette_uniform : @wgpu.Buffer,
  lens_distortion_uniform : @wgpu.Buffer,
) -> Bool raise @renderer.RenderContextError {
  @renderer.execute_effect_stack_pass(
    tracked_pass, scene_texture_id, pipeline, common_sampler, lut_view, chromatic_aberration_uniform,
    vignette_uniform, lens_distortion_uniform,
  )
}

///|
pub fn execute_bloom_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  downsampling_first : @render_resource.RenderPipeline,
  downsampling_main : @render_resource.RenderPipeline,
  upsampling_main : @render_resource.RenderPipeline,
  upsampling_final : @render_resource.RenderPipeline,
  sampler : @wgpu.Sampler,
  uniform_buffer : @wgpu.Buffer,
  mip_views : Array[@wgpu.TextureView],
  bloom_width : Int,
  bloom_height : Int,
  upsample_blends : Array[Float],
  final_blend : Float,
) -> Bool raise @renderer.RenderContextError {
  @renderer.execute_bloom_pass(
    tracked_pass, scene_texture_id, downsampling_first, downsampling_main, upsampling_main,
    upsampling_final, sampler, uniform_buffer, mip_views, bloom_width, bloom_height,
    upsample_blends, final_blend,
  )
}

///|
pub fn execute_motion_blur_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  velocity_texture_id : Int,
  pipeline : @render_resource.RenderPipeline,
  sampler : @render_resource.Sampler,
  settings_buffer : @wgpu.Buffer,
  settings_offset : UInt,
  globals_buffer : @wgpu.Buffer,
) -> Bool raise @renderer.RenderContextError {
  @renderer.execute_motion_blur_pass(
    tracked_pass, scene_texture_id, velocity_texture_id, pipeline, sampler, settings_buffer,
    settings_offset, globals_buffer,
  )
}

///|
pub fn execute_temporal_anti_aliasing_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  motion_vector_texture_id : Int,
  depth_texture_id : Int,
  pipeline : @render_resource.RenderPipeline,
  nearest_sampler : @wgpu.Sampler,
  linear_sampler : @wgpu.Sampler,
  history_read_view : @wgpu.TextureView,
  history_write_view : @wgpu.TextureView,
) -> Bool raise @renderer.RenderContextError {
  @renderer.execute_temporal_anti_aliasing_pass(
    tracked_pass, scene_texture_id, motion_vector_texture_id, depth_texture_id, pipeline,
    nearest_sampler, linear_sampler, history_read_view, history_write_view,
  )
}

///|
pub fn execute_fxaa_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  pipeline : @render_resource.RenderPipeline,
  sampler : @wgpu.Sampler,
) -> Bool raise @renderer.RenderContextError {
  @renderer.execute_fxaa_pass(tracked_pass, scene_texture_id, pipeline, sampler)
}

///|
pub fn execute_contrast_adaptive_sharpening_pass(
  tracked_pass : TrackedRenderPass,
  scene_texture_id : Int,
  pipeline : @render_resource.RenderPipeline,
  sampler : @wgpu.Sampler,
  uniform_buffer : @wgpu.Buffer,
) -> Bool raise @renderer.RenderContextError {
  @renderer.execute_contrast_adaptive_sharpening_pass(
    tracked_pass, scene_texture_id, pipeline, sampler, uniform_buffer,
  )
}

///|
priv struct LegacyGizmoSpritePipelineEntry {
  key : String
  id : @render_resource.CachedRenderPipelineId
}

///|
priv struct LegacyGizmoSpritePipeline {
  entries : Array[LegacyGizmoSpritePipelineEntry]
}

///|
let legacy_gizmo_sprite_pipeline_resource_key : @ecs.ResourceKey[
  LegacyGizmoSpritePipeline,
] = @ecs.register_resource(
  debug_name="mgstudio_render::LegacyGizmoSpritePipeline",
)

///|
fn legacy_gizmo_sprite_pipeline_id(
  world : @ecs.World,
) -> @render_resource.CachedRenderPipelineId? {
  guard world.get_resource(pipeline_cache_resource_key) is Some(cache) else {
    return None
  }
  guard sprite_pipeline_bind_group_layouts(world) is Some(native_layout) else {
    return None
  }
  guard active_tracked_render_pass(world) is Some(tracked_pass) else {
    return None
  }
  guard tracked_pass.color_format_raw() is Some(target_format) else {
    return None
  }
  let sample_count = tracked_pass.msaa_sample_count()
  let with_depth = tracked_pass.has_depth()
  let owner = match
    world.get_resource(legacy_gizmo_sprite_pipeline_resource_key) {
    Some(owner) => owner
    None => {
      let owner = LegacyGizmoSpritePipeline::{ entries: [], }
      world.insert_resource(legacy_gizmo_sprite_pipeline_resource_key, owner)
      owner
    }
  }
  let key = "\{target_format.to_string()}:\{sample_count.to_string()}:\{with_depth.to_string()}"
  for entry in owner.entries {
    if entry.key == key {
      return Some(entry.id)
    }
  }
  let instance_layout = @mesh.VertexBufferLayout::new(
    array_stride=80,
    step_mode=Instance,
    attributes=[
      @mesh.VertexAttribute::new(offset=0, format=Float32x4, shader_location=0),
      @mesh.VertexAttribute::new(offset=16, format=Float32x4, shader_location=1),
      @mesh.VertexAttribute::new(offset=32, format=Float32x4, shader_location=2),
      @mesh.VertexAttribute::new(offset=48, format=Float32x4, shader_location=3),
      @mesh.VertexAttribute::new(offset=64, format=Float32x4, shader_location=4),
    ],
  )
  let shader_path = "sprite_render/render/sprite.wgsl"
  let base = RenderPipelineDescriptor::RenderPipelineDescriptor()
    .with_label(Some("mgstudio_legacy_gizmo_sprite_pipeline"))
    .with_native_layout(native_layout)
    .with_vertex(
      VertexState::new(Some(shader_path), [], Some("vertex"), [instance_layout]),
    )
    .with_fragment(
      Some(
        FragmentState::new(Some(shader_path), [], Some("fragment"), [
          Some(
            @render_resource.ColorTargetState::new(
              target_format,
              @wgpu.COLOR_WRITE_MASK_ALL,
              blend=Some(@render_resource.BlendState::alpha_blending()),
            ),
          ),
        ]),
      ),
    )
    .with_primitive(
      PrimitiveState::PrimitiveState()
      .with_topology(@wgpu.PRIMITIVE_TOPOLOGY_TRIANGLE_LIST)
      .with_cull_mode(Some(@wgpu.CULL_MODE_NONE)),
    )
    .with_multisample(@render_resource.MultisampleState::new(sample_count))
  let descriptor = if with_depth {
    base.with_depth_stencil(
      Some(
        @render_resource.DepthStencilState::new(
          @wgpu.TEXTURE_FORMAT_DEPTH32_FLOAT,
          false,
          @wgpu.COMPARE_FUNCTION_GREATER_EQUAL,
        ),
      ),
    )
  } else {
    base
  }
  let id = cache.queue_render_pipeline(descriptor)
  owner.entries.push({ key, id, })
  Some(id)
}

///|
pub fn draw_gizmo_line(
  world : @ecs.World,
  start_x~ : Float,
  start_y~ : Float,
  start_r~ : Float,
  start_g~ : Float,
  start_b~ : Float,
  start_a~ : Float,
  end_x~ : Float,
  end_y~ : Float,
  end_r~ : Float,
  end_g~ : Float,
  end_b~ : Float,
  end_a~ : Float,
  line_width~ : Float,
  style_kind~ : Int,
  gap_scale~ : Float,
  line_scale~ : Float,
) -> Unit {
  guard legacy_gizmo_sprite_pipeline_id(world) is Some(pipeline_id) else {
    return
  }
  let render_pipeline = match world.get_resource(pipeline_cache_resource_key) {
    Some(cache) =>
      cache
      .get_render_pipeline(pipeline_id)
      .map(fn(value) { value.into_inner() })
    None => None
  }
  @renderer.draw_gizmo_line(
    world,
    render_pipeline~,
    pipeline_id=pipeline_id.id(),
    start_x~,
    start_y~,
    start_r~,
    start_g~,
    start_b~,
    start_a~,
    end_x~,
    end_y~,
    end_r~,
    end_g~,
    end_b~,
    end_a~,
    line_width~,
    style_kind~,
    gap_scale~,
    line_scale~,
  )
}

///|
pub const LINE_GIZMO_PHASE_2D : Int = 0

///|
pub const LINE_GIZMO_PHASE_3D : Int = 1

///|
pub fn init_line_gizmo_gpu_resources(world : @ecs.World) -> Unit {
  @renderer.init_line_gizmo_gpu_resources(world)
}

///|
pub fn line_gizmo_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  @renderer.line_gizmo_pipeline_bind_group_layouts(world)
}

///|
pub fn init_sprite_gpu_resources(world : @ecs.World) -> Unit {
  @renderer.init_sprite_gpu_resources(world)
}

///|
pub fn sprite_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  @renderer.sprite_pipeline_bind_group_layouts(world)
}

///|
pub fn init_mesh2d_gpu_resources(world : @ecs.World) -> Unit {
  @renderer.init_mesh2d_gpu_resources(world)
}

///|
pub fn init_ui_gpu_resources(world : @ecs.World) -> Unit {
  @renderer.init_ui_gpu_resources(world)
}

///|
pub fn ui_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  @renderer.ui_pipeline_bind_group_layouts(world)
}

///|
pub fn ui_shadow_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  @renderer.ui_shadow_pipeline_bind_group_layouts(world)
}

///|
pub fn ui_slice_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  @renderer.ui_slice_pipeline_bind_group_layouts(world)
}

///|
pub fn init_mesh3d_motion_vector_gpu_resources(world : @ecs.World) -> Unit {
  @renderer.init_mesh3d_motion_vector_gpu_resources(world)
}

///|
pub fn init_mesh3d_preprocess_gpu_resources(world : @ecs.World) -> Unit {
  @renderer.init_mesh3d_preprocess_gpu_resources(world)
}

///|
pub fn init_mesh3d_gpu_resources(world : @ecs.World) -> Unit {
  @renderer.init_mesh3d_gpu_resources(world)
}

///|
pub fn init_meshlet_gpu_resources(world : @ecs.World) -> Unit {
  @renderer.init_meshlet_gpu_resources(world)
}

///|
pub fn clear_line_gizmo_phase_draws(
  world : @ecs.World,
  phase_kind~ : Int,
) -> Unit {
  @renderer.clear_line_gizmo_phase_draws(world, phase_kind~)
}

///|
pub fn retire_or_release_buffer(
  world : @ecs.World,
  buffer : @wgpu.Buffer,
) -> Unit {
  @renderer.retire_or_release_buffer(world, buffer)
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
  @renderer.queue_line_gizmo_phase_draw(
    world,
    phase_kind~,
    render_layers_mask~,
    pipeline_id~,
    line_uniform_bytes~,
    list_position_buffer~,
    list_color_buffer~,
    strip_position_buffer~,
    strip_color_buffer~,
    binding_buffer_kinds~,
    binding_slots~,
    binding_offsets~,
    binding_sizes~,
    vertex_count~,
    instance_count~,
  )
}

///|
pub fn execute_queued_line_gizmo_phase_draws(
  world : @ecs.World,
  phase_kind~ : Int,
  view_layers_mask~ : Int,
) -> Int {
  guard world.get_resource(pipeline_cache_resource_key) is Some(cache) else {
    return 0
  }
  @renderer.execute_queued_line_gizmo_phase_draws(
    world,
    cache,
    phase_kind~,
    view_layers_mask~,
  )
}

///|
pub fn end_pass_for_world(world : @ecs.World) -> Unit {
  @render_phase_api.end_pass_for_world(world)
}

///|
pub fn begin_wireframe_3d_pass(world : @ecs.World) -> Bool {
  @renderer.begin_wireframe_3d_pass(world)
}

///|
pub fn prepare_wireframe_3d_wide_bind_groups(
  world : @ecs.World,
  resources : GpuWireframe3dWideResources,
  mesh_ids : Array[Int],
  params_words : Array[UInt],
) -> Bool {
  @renderer.prepare_wireframe_3d_wide_bind_groups(
    world, resources, mesh_ids, params_words,
  )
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
  @renderer.create_mesh2d_vertex_buffer(
    world,
    vertex_bytes~,
    vertex_count~,
    indices~,
    primitive_topology~,
    mesh_vertex_layout~,
  )
}

///|
pub fn create_mesh3d_xyznuvrgba(
  world : @ecs.World,
  vertices_xyznuvrgba~ : Array[Float],
  primitive_topology~ : Int,
) -> Int {
  @renderer.create_mesh3d_xyznuvrgba(
    world,
    vertices_xyznuvrgba~,
    primitive_topology~,
  )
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
  @renderer.prepare_mesh3d_allocator_asset(
    world,
    mesh_id~,
    plan~,
    vertex_bytes~,
    vertex_count~,
    indices~,
    uses_u32_indices~,
    primitive_topology~,
    mesh_vertex_layout~,
    vertex_start~,
    index_start~,
    extra_buffer_usages~,
  )
}

///|
pub fn mesh_info(world : @ecs.World, mesh_id : Int) -> HostGpuMeshInfo? {
  @renderer.mesh_info(world, mesh_id)
}

///|
pub fn update_mesh3d_xyznuvrgba(
  world : @ecs.World,
  mesh_id~ : Int,
  vertices_xyznuvrgba~ : Array[Float],
  primitive_topology~ : Int,
) -> Bool {
  @renderer.update_mesh3d_xyznuvrgba(
    world,
    mesh_id~,
    vertices_xyznuvrgba~,
    primitive_topology~,
  )
}

///|
pub fn host_debug_string(value~ : String) -> Unit {
  @renderer.host_debug_string(value~)
}

///|
pub fn render_diagnostics_snapshot(
  world : @ecs.World,
) -> @renderer.RenderDiagnosticsSnapshot {
  @render_diagnostic.render_diagnostics_snapshot(world)
}

///|
pub fn render_diagnostics_commit_current_frame_snapshot(
  world : @ecs.World,
) -> Unit {
  @render_diagnostic.render_diagnostics_commit_current_frame_snapshot(world)
}

///|
pub fn render_diagnostics_reset_current_frame_counters(
  world : @ecs.World,
) -> Unit {
  @render_diagnostic.render_diagnostics_reset_current_frame_counters(world)
}
