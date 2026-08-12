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
pub struct GpuPassState {
  frame_count : UInt
  target_id : Int
  target_layer : Int
  secondary_target_id : Int
  prepass_depth_texture_id : Int
  prepass_normal_texture_id : Int
  prepass_motion_vector_texture_id : Int
  prepass_deferred_texture_id : Int
  prepass_deferred_lighting_pass_id_texture_id : Int
  view_depth_texture_id : Int
  view_depth_view : @wgpu.TextureView?
  globals_buffer : @wgpu.Buffer?
  ssao_gpu_resources : GpuScreenSpaceAmbientOcclusionResources?
  atmosphere_resources : GpuAtmosphereResources?
  clustered_decals_binding : GpuClusteredDecalsBinding?
  clustered_lights_binding : GpuClusteredLightsBinding?
  contact_shadows_binding : GpuContactShadowsBinding?
  fog_binding : GpuFogBinding?
  visibility_ranges_binding : GpuVisibilityRangesBinding?
  shadow_samplers_binding : GpuShadowSamplersBinding?
  skin_binding : GpuSkinBinding?
  morph_binding : GpuMorphBinding?
  light_probes_binding : GpuLightProbesBinding?
  ssr_gpu_resources : GpuScreenSpaceReflectionsResources?
  screen_space_reflections : Bool
  msaa_sample_count : Int
  width_logical : Float
  height_logical : Float
  is_3d : Bool
  camera_x : Float
  camera_y : Float
  camera_rot : Float
  camera_scale : Float
  camera_z : Float
  camera_exposure : Float
  camera_rot_x : Float
  camera_rot_y : Float
  camera_rot_z : Float
  camera_rot_w : Float
  clip_from_world : GpuClipMatrix
  unjittered_clip_from_world : GpuClipMatrix
  world_from_clip : GpuClipMatrix
  world_from_view : GpuClipMatrix
  view_from_world : GpuClipMatrix
  clip_from_view : GpuClipMatrix
  view_from_clip : GpuClipMatrix
  previous_clip_from_world : GpuClipMatrix
  pass_kind : Int
  viewport_x : UInt
  viewport_y : UInt
  viewport_w : UInt
  viewport_h : UInt
  viewport_depth_min : Float
  viewport_depth_max : Float
  ambient_r : Float
  ambient_g : Float
  ambient_b : Float
  ambient_brightness : Float
  directional_dir_x : Float
  directional_dir_y : Float
  directional_dir_z : Float
  directional_color_r : Float
  directional_color_g : Float
  directional_color_b : Float
  directional_illuminance : Float
  point_pos_x : Float
  point_pos_y : Float
  point_pos_z : Float
  point_color_r : Float
  point_color_g : Float
  point_color_b : Float
  point_intensity : Float
  point_range : Float
  spot_pos_x : Float
  spot_pos_y : Float
  spot_pos_z : Float
  spot_dir_x : Float
  spot_dir_y : Float
  spot_dir_z : Float
  spot_color_r : Float
  spot_color_g : Float
  spot_color_b : Float
  spot_intensity : Float
  spot_range : Float
  spot_inner_angle : Float
  spot_outer_angle : Float
  transmission_blur_taps : Float
  transmission_steps : Float
  point_shadow_texture_id : Int
  point_shadow_enabled : Float
  point_shadow_depth_bias : Float
  transmission_source_texture_id : Int
  environment_diffuse_texture_id : Int
  environment_specular_texture_id : Int
  environment_map_intensity : Float
  environment_map_rotation_x : Float
  environment_map_rotation_y : Float
  environment_map_rotation_z : Float
  environment_map_rotation_w : Float
  environment_diffuse_texture_ids : Array[Int]
  environment_specular_texture_ids : Array[Int]
  irradiance_volume_texture_ids : Array[Int]
  light_probes_uniform_offset : UInt
  point_shadow_near : Float
  directional_shadow_texture_id : Int
  directional_shadow_enabled : Float
  directional_shadow_depth_bias : Float
  directional_shadow_normal_bias : Float
  directional_shadow_soft_size : Float
  directional_shadow_cascade_count : Int
  directional_shadow_cascade_overlap : Float
  directional_shadow_cascade_data : Array[Float]
  mesh3d_lights_uniform_bytes : Bytes?
  tonemap_in_shader : Bool
  tonemapping_mode : Int
  tonemapping_agx_lut_texture_id : Int
  tonemapping_tony_lut_texture_id : Int
  tonemapping_blender_lut_texture_id : Int
  pbr_blue_noise_texture_id : Int
  pbr_area_light_luts_texture_id : Int
  pbr_dfg_lut_texture_id : Int
  deband_dither_enabled : Bool
}

///|
pub struct GpuFrameState {
  surface_tex : @wgpu.SurfaceTexture
  surface_texture : @wgpu.Texture
  mut surface_view : @wgpu.TextureView
  mut present_view : @wgpu.TextureView?
  mut screenshot_capture_texture : @wgpu.Texture?
  mut screenshot_capture_format_raw : UInt
  encoder : @wgpu.CommandEncoder
  mut pass : @wgpu.RenderPass?
  mut pass_state : GpuPassState?
  frame_count : UInt
  prepass_attachments_used : Map[Int, Bool]
  mesh3d : GpuFrameMesh3dState
  mut sprite_resources : SpriteGpuResources?
  mut sprite_flush_count : Int
  mut ui_resources : UiGpuResources?
  mut mesh2d_resources : Mesh2dGpuResources?
  mut mesh3d_resources : Mesh3dGpuResources?
  mut motion_vector_resources : Mesh3dMotionVectorGpuResources?
  transient_buffers : Array[@wgpu.Buffer]
  transient_bind_groups : Array[@wgpu.BindGroup]
  transient_texture_views : Array[@wgpu.TextureView]
}

///|
struct GpuFrameMesh3dState {
  pass_uniform_states : Array[Mesh3dPassUniformState]
  view_bind_group_cache : Array[Mesh3dFrameViewBindGroupCacheEntry]
  motion_vector_view_bind_group_cache : Array[
    Mesh3dMotionVectorViewBindGroupCacheEntry,
  ]
}

///|
fn gpu_frame_mesh3d_state_default() -> GpuFrameMesh3dState {
  {
    pass_uniform_states: [],
    view_bind_group_cache: [],
    motion_vector_view_bind_group_cache: [],
  }
}

///|
pub fn GpuPassState::view_depth_texture_id(self : GpuPassState) -> Int {
  self.view_depth_texture_id
}

///|
fn mesh3d_irradiance_volume_texture_ids_have_loaded_texture(
  texture_ids : Array[Int],
) -> Bool {
  for texture_id in texture_ids {
    if texture_id >= 0 {
      return true
    }
  }
  false
}

///|
pub struct GpuSurfaceState {
  surface_id : Int
  target_id : Int
  mut active : Bool
  surface : @wgpu.Surface
  mut surface_format : @wgpu.TextureFormat?
  mut configured_width : Int
  mut configured_height : Int
  mut configured_present_mode : UInt
  mut configured_alpha_mode : UInt
  mut configured_desired_maximum_frame_latency : UInt
  mut msaa_texture : @wgpu.Texture?
  mut msaa_view : @wgpu.TextureView?
  mut msaa_width : Int
  mut msaa_height : Int
  mut msaa_sample_count : Int
  mut msaa_format : @wgpu.TextureFormat?
  depth_attachments : Map[Int, GpuDepthAttachment]
  mut frame : GpuFrameState?
  mut cleared_this_frame : Bool
}

///|
struct GpuDepthAttachment {
  width : Int
  height : Int
  sample_count : Int
  texture : @wgpu.Texture
  view : @wgpu.TextureView
}
