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
fn gpu_clip_matrix_words(matrix : GpuClipMatrix) -> Array[UInt] {
  [
    f32_bits(matrix.x_axis_x),
    f32_bits(matrix.x_axis_y),
    f32_bits(matrix.x_axis_z),
    f32_bits(matrix.x_axis_w),
    f32_bits(matrix.y_axis_x),
    f32_bits(matrix.y_axis_y),
    f32_bits(matrix.y_axis_z),
    f32_bits(matrix.y_axis_w),
    f32_bits(matrix.z_axis_x),
    f32_bits(matrix.z_axis_y),
    f32_bits(matrix.z_axis_z),
    f32_bits(matrix.z_axis_w),
    f32_bits(matrix.w_axis_x),
    f32_bits(matrix.w_axis_y),
    f32_bits(matrix.w_axis_z),
    f32_bits(matrix.w_axis_w),
  ]
}

///|
fn tonemapping_view_uniform_bytes_full(
  pass_state : GpuPassState,
  exposure : Float,
  frame_count : UInt,
  color_grading_balance_x_axis_x : Float,
  color_grading_balance_x_axis_y : Float,
  color_grading_balance_x_axis_z : Float,
  color_grading_balance_y_axis_x : Float,
  color_grading_balance_y_axis_y : Float,
  color_grading_balance_y_axis_z : Float,
  color_grading_balance_z_axis_x : Float,
  color_grading_balance_z_axis_y : Float,
  color_grading_balance_z_axis_z : Float,
  color_grading_saturation_shadows : Float,
  color_grading_saturation_midtones : Float,
  color_grading_saturation_highlights : Float,
  color_grading_contrast_shadows : Float,
  color_grading_contrast_midtones : Float,
  color_grading_contrast_highlights : Float,
  color_grading_gamma_shadows : Float,
  color_grading_gamma_midtones : Float,
  color_grading_gamma_highlights : Float,
  color_grading_gain_shadows : Float,
  color_grading_gain_midtones : Float,
  color_grading_gain_highlights : Float,
  color_grading_lift_shadows : Float,
  color_grading_lift_midtones : Float,
  color_grading_lift_highlights : Float,
  color_grading_midtones_start : Float,
  color_grading_midtones_end : Float,
  color_grading_exposure : Float,
  color_grading_hue : Float,
  color_grading_post_saturation : Float,
) -> Bytes {
  let viewport_x = Float::from_double(pass_state.viewport_x.to_double())
  let viewport_y = Float::from_double(pass_state.viewport_y.to_double())
  let viewport_w = Float::from_double(pass_state.viewport_w.to_double())
  let viewport_h = Float::from_double(pass_state.viewport_h.to_double())
  let words : Array[UInt] = []
  for word in gpu_clip_matrix_words(pass_state.clip_from_world) {
    words.push(word)
  }
  for word in gpu_clip_matrix_words(pass_state.unjittered_clip_from_world) {
    words.push(word)
  }
  for word in gpu_clip_matrix_words(pass_state.world_from_clip) {
    words.push(word)
  }
  for word in gpu_clip_matrix_words(pass_state.world_from_view) {
    words.push(word)
  }
  for word in gpu_clip_matrix_words(pass_state.view_from_world) {
    words.push(word)
  }
  for word in gpu_clip_matrix_words(pass_state.clip_from_view) {
    words.push(word)
  }
  for word in gpu_clip_matrix_words(pass_state.view_from_clip) {
    words.push(word)
  }
  words.push(f32_bits(pass_state.camera_x))
  words.push(f32_bits(pass_state.camera_y))
  words.push(f32_bits(pass_state.camera_z))
  words.push(f32_bits(exposure))
  words.push(f32_bits(viewport_x))
  words.push(f32_bits(viewport_y))
  words.push(f32_bits(viewport_w))
  words.push(f32_bits(viewport_h))
  words.push(f32_bits(viewport_x))
  words.push(f32_bits(viewport_y))
  words.push(f32_bits(viewport_w))
  words.push(f32_bits(viewport_h))
  for _ in 0..<24 {
    words.push(0U)
  }
  words.push(f32_bits(pass_state.camera_x))
  words.push(f32_bits(pass_state.camera_y))
  words.push(f32_bits(pass_state.camera_z))
  words.push(0U)
  words.push(f32_bits(color_grading_balance_x_axis_x))
  words.push(f32_bits(color_grading_balance_x_axis_y))
  words.push(f32_bits(color_grading_balance_x_axis_z))
  words.push(0U)
  words.push(f32_bits(color_grading_balance_y_axis_x))
  words.push(f32_bits(color_grading_balance_y_axis_y))
  words.push(f32_bits(color_grading_balance_y_axis_z))
  words.push(0U)
  words.push(f32_bits(color_grading_balance_z_axis_x))
  words.push(f32_bits(color_grading_balance_z_axis_y))
  words.push(f32_bits(color_grading_balance_z_axis_z))
  words.push(0U)
  words.push(f32_bits(color_grading_saturation_shadows))
  words.push(f32_bits(color_grading_saturation_midtones))
  words.push(f32_bits(color_grading_saturation_highlights))
  words.push(0U)
  words.push(f32_bits(color_grading_contrast_shadows))
  words.push(f32_bits(color_grading_contrast_midtones))
  words.push(f32_bits(color_grading_contrast_highlights))
  words.push(0U)
  words.push(f32_bits(color_grading_gamma_shadows))
  words.push(f32_bits(color_grading_gamma_midtones))
  words.push(f32_bits(color_grading_gamma_highlights))
  words.push(0U)
  words.push(f32_bits(color_grading_gain_shadows))
  words.push(f32_bits(color_grading_gain_midtones))
  words.push(f32_bits(color_grading_gain_highlights))
  words.push(0U)
  words.push(f32_bits(color_grading_lift_shadows))
  words.push(f32_bits(color_grading_lift_midtones))
  words.push(f32_bits(color_grading_lift_highlights))
  words.push(0U)
  words.push(f32_bits(color_grading_midtones_start))
  words.push(f32_bits(color_grading_midtones_end))
  words.push(f32_bits(color_grading_exposure))
  words.push(f32_bits(color_grading_hue))
  words.push(f32_bits(color_grading_post_saturation))
  words.push(0U)
  words.push(0U)
  words.push(0U)
  words.push(f32_bits(0.0F))
  words.push(frame_count)
  let target_word_count = (MESH2D_VIEW_BUFFER_SIZE / 4UL).to_int()
  for _ in words.length()..<target_word_count {
    words.push(0U)
  }
  u32le_pack(words)
}

///|
fn tonemapping_mode_clamped(tonemapping_mode : Int) -> Int {
  if tonemapping_mode < 0 {
    0
  } else if tonemapping_mode > 8 {
    8
  } else {
    tonemapping_mode
  }
}

///|
fn tonemapping_method_define(tonemapping_mode : Int) -> String {
  match tonemapping_mode_clamped(tonemapping_mode) {
    0 => "TONEMAP_METHOD_NONE"
    1 => "TONEMAP_METHOD_REINHARD"
    2 => "TONEMAP_METHOD_REINHARD_LUMINANCE"
    3 => "TONEMAP_METHOD_ACES_FITTED"
    4 => "TONEMAP_METHOD_AGX"
    5 => "TONEMAP_METHOD_SOMEWHAT_BORING_DISPLAY_TRANSFORM"
    6 => "TONEMAP_METHOD_TONY_MC_MAPFACE"
    7 => "TONEMAP_METHOD_BLENDER_FILMIC"
    _ => "TONEMAP_METHOD_PBR_NEUTRAL"
  }
}

///|
fn ensure_tonemapping_fallback_lut_texture(
  backend : RenderContext,
) -> GpuTextureInfo raise RenderContextError {
  if backend.texture_resources.state.val.tonemapping_fallback_lut_texture_id > 0 {
    if find_texture(
        backend,
        backend.texture_resources.state.val.tonemapping_fallback_lut_texture_id,
      )
      is Some(texture) {
      return texture
    }
    backend.texture_resources.state.val.tonemapping_fallback_lut_texture_id = -1
  }
  let bytes = Bytes::makei(4, _ => (255).to_byte())
  let texture_id = backend.create_texture_3d_with_format(
    1,
    1,
    1,
    tf(@wgpu.TEXTURE_FORMAT_RGBA8_UNORM),
    [bytes],
  )
  backend.texture_resources.state.val.tonemapping_fallback_lut_texture_id = texture_id
  if find_texture(backend, texture_id) is Some(texture) {
    texture
  } else {
    fatal(
      "wgpu: tonemapping fallback LUT texture missing after creation (id=\{texture_id})",
    )
  }
}

///|
fn tonemapping_is_3d_lut_texture(texture : GpuTextureInfo) -> Bool {
  texture.texture.dimension_u32().raw == @wgpu.TEXTURE_DIMENSION_3D &&
  texture.texture.sample_count_u32() == 1U
}

///|
fn tonemapping_find_3d_lut_texture(
  backend : RenderContext,
  texture_id : Int,
) -> GpuTextureInfo? {
  if texture_id < 0 {
    return None
  }
  match find_texture(backend, texture_id) {
    Some(texture) if tonemapping_is_3d_lut_texture(texture) => Some(texture)
    _ => None
  }
}

///|
fn tonemapping_selected_lut_texture(
  backend : RenderContext,
  tonemapping_mode : Int,
  agx_lut_texture_id : Int,
  tony_lut_texture_id : Int,
  blender_lut_texture_id : Int,
) -> GpuTextureInfo raise RenderContextError {
  let selected_lut_texture_id = if tonemapping_mode == 4 {
    agx_lut_texture_id
  } else if tonemapping_mode == 6 {
    tony_lut_texture_id
  } else if tonemapping_mode == 7 {
    blender_lut_texture_id
  } else {
    -1
  }
  if tonemapping_find_3d_lut_texture(backend, selected_lut_texture_id)
    is Some(lut_texture) {
    return lut_texture
  }
  if tonemapping_find_3d_lut_texture(backend, agx_lut_texture_id)
    is Some(lut_texture) {
    return lut_texture
  }
  if tonemapping_find_3d_lut_texture(backend, tony_lut_texture_id)
    is Some(lut_texture) {
    return lut_texture
  }
  if tonemapping_find_3d_lut_texture(backend, blender_lut_texture_id)
    is Some(lut_texture) {
    return lut_texture
  }
  ensure_tonemapping_fallback_lut_texture(backend)
}
