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
test "render/texture: GpuImage descriptor access does not initialize renderer" {
  let format = @wgpu.TextureFormat::from_u32(@wgpu.TEXTURE_FORMAT_RGBA16_FLOAT)
  let image = GpuImage::{
    texture_id: 7,
    texture_descriptor: TextureCacheDescriptor::new(
      width=16,
      height=8,
      mip_level_count=4,
      format_raw=format.to_u32(),
      usage_bits=@wgpu.TEXTURE_USAGE_TEXTURE_BINDING,
    ),
    texture_view_descriptor: Some({
      format: Some(format),
      dimension_raw: @wgpu.TEXTURE_VIEW_DIMENSION_2D,
      base_array_layer: 0,
      array_layer_count: 1,
      base_mip_level: 1,
      mip_level_count: 3,
    }),
    had_data: true,
    texture: None,
    view: None,
    sampler: None,
  }
  inspect(image.width(), content="16")
  inspect(image.height(), content="8")
  inspect(image.size_2d().x, content="16")
  inspect(image.size_2d().y, content="8")
  inspect(image.aspect_ratio().ratio(), content="2")
  inspect(image.mip_level_count(), content="4")
  inspect(image.base_mip_level(), content="1")
  inspect(
    image.view_format().to_u32() == @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT,
    content="true",
  )
  inspect(image.had_data(), content="true")
  inspect(image.texture() is None, content="true")
  inspect(image.view() is None, content="true")
  inspect(image.sampler() is None, content="true")
}
