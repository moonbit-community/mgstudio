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
const PI : Float = 3.141592653589793F

///|
const MESH3D_DEFAULT_MATERIAL_PIPELINE_ID : UInt64 = 0xffffffffffffffffUL

///|
fn cosf(x : Float) -> Float {
  Float::from_double(@coremath.cos(x.to_double()))
}

///|
fn sinf(x : Float) -> Float {
  Float::from_double(@coremath.sin(x.to_double()))
}

///|
fn atan2f(y : Float, x : Float) -> Float {
  Float::from_double(@coremath.atan2(y.to_double(), x.to_double()))
}

///|
fn quat_to_z_rotation(x : Float, y : Float, z : Float, w : Float) -> Float {
  let siny_cosp = 2.0F * (w * z + x * y)
  let cosy_cosp = 1.0F - 2.0F * (y * y + z * z)
  atan2f(siny_cosp, cosy_cosp)
}

///|
pub(all) suberror RenderContextError {
  Fatal(String)
  ShaderNotReady(String)
} derive(Debug)

///|
fn[T] fatal(message : String) -> T raise RenderContextError {
  raise Fatal(message)
}

///|
fn ss(raw : UInt64) -> @wgpu.ShaderStage {
  @wgpu.ShaderStage::from_u64(raw)
}

///|
fn bu(raw : UInt64) -> @wgpu.BufferUsage {
  @wgpu.BufferUsage::from_u64(raw)
}

///|
fn tf(raw : UInt) -> @wgpu.TextureFormat {
  @wgpu.TextureFormat::from_u32(raw)
}

///|
priv struct TextureBlockInfo {
  block_width : Int
  block_height : Int
  block_bytes : Int
}

///|
fn texture_block_info(format_raw : UInt) -> TextureBlockInfo? {
  if format_raw == @wgpu.TEXTURE_FORMAT_R8_UNORM {
    return Some({ block_width: 1, block_height: 1, block_bytes: 1, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_RGBA8_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_RGBA8_UNORM_SRGB {
    return Some({ block_width: 1, block_height: 1, block_bytes: 4, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_RGB9_E5_UFLOAT {
    return Some({ block_width: 1, block_height: 1, block_bytes: 4, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_RG11_B10_UFLOAT {
    return Some({ block_width: 1, block_height: 1, block_bytes: 4, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_R32_FLOAT {
    return Some({ block_width: 1, block_height: 1, block_bytes: 4, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_RG16_FLOAT {
    return Some({ block_width: 1, block_height: 1, block_bytes: 4, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_RGBA16_UINT {
    return Some({ block_width: 1, block_height: 1, block_bytes: 8, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT {
    return Some({ block_width: 1, block_height: 1, block_bytes: 8, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_BC7_RGBA_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_BC7_RGBA_UNORM_SRGB {
    return Some({ block_width: 4, block_height: 4, block_bytes: 16, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_ETC2_RGBA8_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_ETC2_RGBA8_UNORM_SRGB {
    return Some({ block_width: 4, block_height: 4, block_bytes: 16, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_ETC2_RGB8_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_ETC2_RGB8_UNORM_SRGB ||
    format_raw == @wgpu.TEXTURE_FORMAT_ETC2_RGB8_A1_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_ETC2_RGB8_A1_UNORM_SRGB {
    return Some({ block_width: 4, block_height: 4, block_bytes: 8, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_ASTC4X4_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_ASTC4X4_UNORM_SRGB {
    return Some({ block_width: 4, block_height: 4, block_bytes: 16, })
  }
  None
}

///|
fn texture_layout_for_level(
  info : TextureBlockInfo,
  width : Int,
  height : Int,
) -> (Int, Int, Int)? {
  let w = if width <= 0 { 1 } else { width }
  let h = if height <= 0 { 1 } else { height }
  let blocks_w = (w + info.block_width - 1) / info.block_width
  let blocks_h = (h + info.block_height - 1) / info.block_height
  if blocks_w <= 0 || blocks_h <= 0 {
    return None
  }
  let bytes_per_row = blocks_w * info.block_bytes
  if bytes_per_row <= 0 {
    return None
  }
  let total = bytes_per_row * blocks_h
  if total <= 0 {
    return None
  }
  Some((bytes_per_row, blocks_h, total))
}

///|
fn alloc_id(backend : RenderContext) -> Int {
  let id = backend.texture_resources.state.val.next_id
  backend.texture_resources.state.val.next_id = id + 1
  id
}

///|
fn texture_view_aspect_for_format(format : @wgpu.TextureFormat) -> UInt {
  let format_raw = format.to_u32()
  if format_raw == @wgpu.TEXTURE_FORMAT_DEPTH32_FLOAT {
    @wgpu.TEXTURE_ASPECT_DEPTH_ONLY
  } else {
    @wgpu.TEXTURE_ASPECT_ALL
  }
}

///|
fn f32_bits(x : Float) -> UInt {
  x.reinterpret_as_uint()
}

///|
pub extend RenderContextError with Debug::{to_repr}
