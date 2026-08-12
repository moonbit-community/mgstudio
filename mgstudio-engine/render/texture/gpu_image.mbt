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
// Bevy source: `bevy/crates/bevy_render/src/texture/gpu_image.rs`.

///|
pub(all) struct GpuImageTextureViewDescriptor {
  format : @wgpu.TextureFormat?
  dimension_raw : UInt
  base_array_layer : Int
  array_layer_count : Int
  base_mip_level : Int
  mip_level_count : Int
}

///|
pub(all) struct GpuImage {
  texture_id : Int
  texture_descriptor : TextureCacheDescriptor
  texture_view_descriptor : GpuImageTextureViewDescriptor?
  had_data : Bool
  texture : @wgpu.Texture?
  view : @wgpu.TextureView?
  sampler : @wgpu.Sampler?
}

///|
pub fn GpuImage::texture_id(self : GpuImage) -> Int {
  self.texture_id
}

///|
pub fn GpuImage::width(self : GpuImage) -> Int {
  self.texture_descriptor.width()
}

///|
pub fn GpuImage::height(self : GpuImage) -> Int {
  self.texture_descriptor.height()
}

///|
pub fn GpuImage::mip_level_count(self : GpuImage) -> Int {
  self.texture_descriptor.mip_level_count()
}

///|
pub fn GpuImage::base_mip_level(self : GpuImage) -> Int {
  match self.texture_view_descriptor {
    Some(descriptor) => descriptor.base_mip_level
    None => 0
  }
}

///|
pub fn GpuImage::view_dimension_raw(self : GpuImage) -> UInt {
  match self.texture_view_descriptor {
    Some(descriptor) => descriptor.dimension_raw
    None => @wgpu.TEXTURE_VIEW_DIMENSION_2D
  }
}

///|
pub fn GpuImage::base_array_layer(self : GpuImage) -> Int {
  match self.texture_view_descriptor {
    Some(descriptor) => descriptor.base_array_layer
    None => 0
  }
}

///|
pub fn GpuImage::array_layer_count(self : GpuImage) -> Int {
  match self.texture_view_descriptor {
    Some(descriptor) => descriptor.array_layer_count
    None => 1
  }
}

///|
pub fn GpuImage::format(self : GpuImage) -> @wgpu.TextureFormat? {
  Some(self.view_format())
}

///|
pub fn GpuImage::aspect_ratio(self : GpuImage) -> @math.AspectRatio {
  try! @math.AspectRatio::try_from_pixels(self.width(), self.height())
}

///|
pub fn GpuImage::size_2d(self : GpuImage) -> @math.UVec2 {
  @math.UVec2::new(self.width(), self.height())
}

///|
pub fn GpuImage::view_format(self : GpuImage) -> @wgpu.TextureFormat {
  match self.texture_view_descriptor {
    Some({ format: Some(format), .. }) => format
    _ => @wgpu.TextureFormat::from_u32(self.texture_descriptor.format_raw())
  }
}

///|
pub fn GpuImage::texture_descriptor(self : GpuImage) -> TextureCacheDescriptor {
  self.texture_descriptor
}

///|
pub fn GpuImage::had_data(self : GpuImage) -> Bool {
  self.had_data
}

///|
pub fn GpuImage::texture(self : GpuImage) -> @wgpu.Texture? {
  self.texture
}

///|
pub fn GpuImage::view(self : GpuImage) -> @wgpu.TextureView? {
  self.view
}

///|
pub fn GpuImage::sampler(self : GpuImage) -> @wgpu.Sampler? {
  self.sampler
}

///|
pub fn GpuImage::release_owned(self : GpuImage) -> Unit {
  if self.view is Some(view) {
    view.release()
  }
  if self.sampler is Some(sampler) {
    sampler.release()
  }
  if self.texture is Some(texture) {
    texture.release()
  }
}
