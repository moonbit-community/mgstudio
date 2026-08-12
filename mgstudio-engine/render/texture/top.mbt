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
const IMAGE_USAGE_DEFAULT_SAMPLED_BITS : Int = 7

///|
pub fn create_render_target(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
  nearest~ : Bool,
) -> Int {
  @renderer.create_render_target(world, width~, height~, nearest~)
}

///|
pub fn create_render_target_rgba16f(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
  nearest~ : Bool,
  sample_count? : Int = 1,
) -> Int {
  @renderer.create_render_target_rgba16f(
    world,
    width~,
    height~,
    nearest~,
    sample_count~,
  )
}

///|
pub fn create_render_target_rg16f(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
  nearest~ : Bool,
  sample_count? : Int = 1,
) -> Int {
  @renderer.create_render_target_rg16f(
    world,
    width~,
    height~,
    nearest~,
    sample_count~,
  )
}

///|
pub fn create_transmission_source_texture_rgba16f(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
) -> Int {
  @renderer.create_transmission_source_texture_rgba16f(world, width~, height~)
}

///|
pub fn create_motion_vector_prepass_target_rg16f(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
  nearest~ : Bool,
  sample_count? : Int = 1,
) -> Int {
  @renderer.create_motion_vector_prepass_target_rg16f(
    world,
    width~,
    height~,
    nearest~,
    sample_count~,
  )
}

///|
pub fn create_normal_prepass_target_rgb10a2unorm(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
  sample_count? : Int = 1,
) -> Int {
  @renderer.create_normal_prepass_target_rgb10a2unorm(
    world,
    width~,
    height~,
    sample_count~,
  )
}

///|
pub fn create_deferred_prepass_target_rgba32uint(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
  sample_count? : Int = 1,
) -> Int {
  @renderer.create_deferred_prepass_target_rgba32uint(
    world,
    width~,
    height~,
    sample_count~,
  )
}

///|
pub fn create_deferred_lighting_pass_id_target_r8uint(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
  sample_count? : Int = 1,
) -> Int {
  @renderer.create_deferred_lighting_pass_id_target_r8uint(
    world,
    width~,
    height~,
    sample_count~,
  )
}

///|
pub fn create_depth_prepass_target(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
  sample_count? : Int = 1,
  usage_bits~ : Int,
) -> Int {
  @renderer.create_depth_prepass_target(
    world,
    width~,
    height~,
    sample_count~,
    usage_bits~,
  )
}

///|
pub fn copy_texture_to_texture(
  world : @ecs.World,
  dst_texture_id~ : Int,
  dst_x~ : Int,
  dst_y~ : Int,
  src_texture_id~ : Int,
) -> Unit {
  @renderer.frame_copy_texture_to_texture(
    world,
    dst_texture_id~,
    dst_x~,
    dst_y~,
    src_texture_id~,
  )
}

///|
pub fn asset_create_render_target_with_formats(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
  nearest~ : Bool,
  format~ : @wgpu.TextureFormat,
  sample_format~ : @wgpu.TextureFormat?,
  sample_count? : Int = 1,
) -> Int {
  @renderer.create_render_target_with_formats(
    world,
    width~,
    height~,
    nearest~,
    format~,
    sample_format~,
    sample_count~,
  )
}

///|
pub fn create_point_light_shadow_target(
  world : @ecs.World,
  size~ : Int,
  cubes? : Int = 1,
) -> Int {
  @renderer.create_point_light_shadow_target(world, size~, cubes~)
}

///|
pub fn create_directional_light_shadow_target(
  world : @ecs.World,
  size~ : Int,
  layers~ : Int,
) -> Int {
  @renderer.create_directional_light_shadow_target(world, size~, layers~)
}

///|
pub fn asset_create_texture_empty(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
  mip_level_count~ : Int,
  nearest~ : Bool,
  usage_bits? : Int = @asset.IMAGE_USAGE_TEXTURE_BINDING |
    @asset.IMAGE_USAGE_COPY_DST |
    @asset.IMAGE_USAGE_COPY_SRC,
) -> Int {
  @renderer.asset_create_texture_empty(
    world,
    width~,
    height~,
    mip_level_count~,
    nearest~,
    usage_bits~,
  )
}

///|
pub fn asset_create_texture_3d_with_format(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
  depth~ : Int,
  format~ : @wgpu.TextureFormat,
  pixels~ : Bytes,
  label? : String? = None,
) -> Int {
  @renderer.asset_create_texture_3d_with_format(
    world,
    width~,
    height~,
    depth~,
    format~,
    pixels~,
    label~,
  )
}

///|
pub fn asset_create_texture_stacked_2d_with_format(
  world : @ecs.World,
  width~ : Int,
  height_per_slice~ : Int,
  slice_count~ : Int,
  format~ : @wgpu.TextureFormat,
  levels~ : Array[Bytes],
  nearest~ : Bool,
  usage_bits? : Int = @asset.IMAGE_USAGE_TEXTURE_BINDING |
    @asset.IMAGE_USAGE_COPY_DST |
    @asset.IMAGE_USAGE_COPY_SRC,
  label? : String? = None,
) -> Int {
  @renderer.asset_create_texture_stacked_2d_with_format(
    world,
    width~,
    height_per_slice~,
    slice_count~,
    format~,
    levels~,
    nearest~,
    usage_bits~,
    label~,
  )
}

///|
pub fn asset_create_texture_cube_with_format(
  world : @ecs.World,
  width~ : Int,
  height~ : Int,
  format~ : @wgpu.TextureFormat,
  levels~ : Array[Bytes],
  nearest~ : Bool,
  usage_bits? : Int = IMAGE_USAGE_DEFAULT_SAMPLED_BITS,
  label? : String? = None,
) -> Int {
  @renderer.asset_create_texture_cube_with_format(
    world,
    width~,
    height~,
    format~,
    levels~,
    nearest~,
    usage_bits~,
    label~,
  )
}

///|
pub fn asset_replace_texture_cube_with_format(
  world : @ecs.World,
  texture_id~ : Int,
  width~ : Int,
  height~ : Int,
  format~ : @wgpu.TextureFormat,
  levels~ : Array[Bytes],
  nearest~ : Bool,
  usage_bits? : Int = IMAGE_USAGE_DEFAULT_SAMPLED_BITS,
) -> Bool {
  @renderer.asset_replace_texture_cube_with_format(
    world,
    texture_id~,
    width~,
    height~,
    format~,
    levels~,
    nearest~,
    usage_bits~,
  )
}

///|
pub fn asset_write_texture_region_rgba8(
  world : @ecs.World,
  texture_id~ : Int,
  x~ : Int,
  y~ : Int,
  width~ : Int,
  height~ : Int,
  pixels_rgba8~ : Bytes,
) -> Unit {
  @renderer.asset_write_texture_region_rgba8(
    world,
    texture_id~,
    x~,
    y~,
    width~,
    height~,
    pixels_rgba8~,
  )
}

///|
pub fn asset_write_texture_region_rgba8_mip(
  world : @ecs.World,
  texture_id~ : Int,
  x~ : Int,
  y~ : Int,
  width~ : Int,
  height~ : Int,
  mip_level~ : Int,
  pixels_rgba8~ : Bytes,
) -> Unit {
  @renderer.asset_write_texture_region_rgba8_mip(
    world,
    texture_id~,
    x~,
    y~,
    width~,
    height~,
    mip_level~,
    pixels_rgba8~,
  )
}

///|
pub fn asset_texture_width(world : @ecs.World, texture_id~ : Int) -> Int {
  @renderer.asset_texture_width(world, texture_id~)
}

///|
pub fn asset_texture_height(world : @ecs.World, texture_id~ : Int) -> Int {
  @renderer.asset_texture_height(world, texture_id~)
}

///|
pub fn asset_texture_format_raw(world : @ecs.World, texture_id~ : Int) -> UInt {
  match @renderer.asset_texture_info(world, texture_id~) {
    Some(info) => info.format.to_u32()
    None => 0U
  }
}

///|
pub fn asset_is_texture_loaded(world : @ecs.World, texture_id~ : Int) -> Bool {
  @renderer.asset_is_texture_loaded(world, texture_id~)
}

///|
pub fn asset_supported_compressed_image_formats(world : @ecs.World) -> Int {
  @renderer.asset_supported_compressed_image_formats(world)
}

///|
pub fn asset_copy_texture_to_texture(
  world : @ecs.World,
  dst_texture_id~ : Int,
  dst_x~ : Int,
  dst_y~ : Int,
  src_texture_id~ : Int,
) -> Unit {
  @renderer.asset_copy_texture_to_texture(
    world,
    dst_texture_id~,
    dst_x~,
    dst_y~,
    src_texture_id~,
  )
}
