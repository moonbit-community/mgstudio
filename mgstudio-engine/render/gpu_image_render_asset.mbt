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
// Bevy source: `bevy/crates/bevy_render/src/texture/gpu_image.rs` and
// `bevy/crates/bevy_render/src/render_asset.rs`.

///|
let gpu_image_render_asset_resource_keys : RenderAssetResourceKeys[
  @render_texture.GpuImage,
] = register_render_asset_resource_keys("mgstudio_render::GpuImage")

///|
priv struct GpuImagePreparationState {
  revisions : @hashmap.HashMap[Int, Int]
  render_only_ids : @hashset.HashSet[Int]
}

///|
let gpu_image_preparation_state_resource_key : @ecs.ResourceKey[
  GpuImagePreparationState,
] = @ecs.register_resource(
  debug_name="mgstudio_render::GpuImagePreparationState",
)

///|
pub impl RenderAssetResource for @render_texture.GpuImage with fn render_asset_resource_debug_name() {
  "mgstudio_render::GpuImage"
}

///|
pub impl RenderAssetResource for @render_texture.GpuImage with fn render_asset_resource_keys() {
  gpu_image_render_asset_resource_keys
}

///|
fn gpu_image_lookup(
  render_assets : RenderAssets[@render_texture.GpuImage],
) -> @renderer.GpuImageLookup {
  @renderer.GpuImageLookup::new(fn(texture_id) {
    guard render_assets.get(texture_id) is Some(gpu_image) else { return None }
    match (gpu_image.texture(), gpu_image.view(), gpu_image.sampler()) {
      (Some(texture), Some(view), Some(sampler)) =>
        Some(
          @renderer.borrowed_gpu_texture_info(
            id=texture_id,
            width=gpu_image.width(),
            height=gpu_image.height(),
            mip_level_count=gpu_image.mip_level_count(),
            base_mip_level=gpu_image.base_mip_level(),
            format=gpu_image.view_format(),
            texture~,
            view~,
            sampler~,
          ),
        )
      _ => None
    }
  })
}

///|
pub fn ensure_gpu_image_render_assets_resource(world : @ecs.World) -> Unit {
  let key : @ecs.ResourceKey[RenderAssets[@render_texture.GpuImage]] = RenderAssets::resource()
  if world.get_resource(key) is None {
    world.insert_resource(key, RenderAssets::new())
  }
  if world.get_resource(key) is Some(render_assets) {
    @renderer.install_gpu_image_lookup_for_world(
      world,
      gpu_image_lookup(render_assets),
    )
  }
  if world.get_resource(gpu_image_preparation_state_resource_key) is None {
    world.insert_resource(gpu_image_preparation_state_resource_key, {
      revisions: HashMap([]),
      render_only_ids: HashSet([]),
    })
  }
}

///|
pub fn prepare_gpu_image_render_assets_system(world : @ecs.World) -> Unit {
  ensure_gpu_image_render_assets_resource(world)
  let source_world = render_source_world(world)
  let images_key : @ecs.ResourceKey[@asset.Assets[@asset.Image]] = @asset.assets_resource_key()
  guard source_world.get_resource(images_key) is Some(images) else { return }
  guard world.get_resource(gpu_image_preparation_state_resource_key)
    is Some(state) else {
    return
  }
  let active_ids : @hashset.HashSet[Int] = HashSet([])
  for id in state.render_only_ids {
    active_ids.add(id)
  }
  let remove_from_main_world : Array[@asset.Handle[@asset.Image]] = []
  let asset_server = source_world.get_resource(@asset.AssetServer::resource())
  for entry in images.iter() {
    let handle = entry.0
    let id = handle.id()
    active_ids.add(id)
    let revision = images.revision(handle)
    if state.revisions.get(id) == Some(revision) {
      continue
    }
    prepare_gpu_image_render_asset(world, handle.asset_id())
    let render_assets_key : @ecs.ResourceKey[
      RenderAssets[@render_texture.GpuImage],
    ] = RenderAssets::resource()
    if world
      .get_resource(render_assets_key)
      .map(fn(render_assets) { render_assets.contains(id) })
      .unwrap_or(false) {
      state.revisions.set(id, revision)
      if asset_server
        .map(fn(server) {
          !server
          .image_render_asset_usages(handle)
          .contains(@asset.RenderAssetUsages::main_world())
        })
        .unwrap_or(false) {
        state.render_only_ids.add(id)
        remove_from_main_world.push(handle)
      }
    }
  }
  if remove_from_main_world.length() > 0 {
    if source_world.get_resource_mut(images_key) is Some(images_ref) {
      ignore(
        images_ref.modify(fn(source_images) {
          for handle in remove_from_main_world {
            ignore(source_images.remove(handle))
          }
          source_images
        }),
      )
    }
  }
  let render_assets_key : @ecs.ResourceKey[
    RenderAssets[@render_texture.GpuImage],
  ] = RenderAssets::resource()
  guard world.get_resource(render_assets_key) is Some(render_assets) else {
    return
  }
  for entry in render_assets.to_array() {
    let id = entry.0
    if active_ids.contains(id) {
      continue
    }
    if render_assets.remove(id) is Some(gpu_image) {
      gpu_image.release_owned()
    }
    state.revisions.remove(id)
    state.render_only_ids.remove(id)
  }
}

///|
pub fn release_gpu_image_render_assets_resource(world : @ecs.World) -> Unit {
  let render_assets_key : @ecs.ResourceKey[
    RenderAssets[@render_texture.GpuImage],
  ] = RenderAssets::resource()
  if world.get_resource(render_assets_key) is Some(render_assets) {
    for entry in render_assets.to_array() {
      entry.1.release_owned()
    }
    render_assets.clear()
  }
  if world.get_resource(gpu_image_preparation_state_resource_key) is Some(state) {
    state.revisions.clear()
    state.render_only_ids.clear()
  }
}

///|
pub fn prepare_gpu_image_render_asset(
  world : @ecs.World,
  image_asset_id : @asset.AssetId[@asset.Image],
) -> Unit {
  ensure_gpu_image_render_assets_resource(world)
  let source_world = render_source_world(world)
  let images_key : @ecs.ResourceKey[@asset.Assets[@asset.Image]] = @asset.assets_resource_key()
  guard source_world.get_resource(images_key) is Some(images) else { return }
  guard images.get(@asset.Handle::from_asset_id(image_asset_id)) is Some(image) else {
    return
  }
  guard world.get_resource(render_device_resource_key) is Some(render_device) else {
    return
  }
  guard world.get_resource(render_queue_resource_key) is Some(render_queue) else {
    return
  }
  guard prepare_gpu_image_from_image(
      image_asset_id.index(),
      image,
      render_device,
      render_queue,
    )
    is Some(gpu_image) else {
    return
  }
  let key : @ecs.ResourceKey[RenderAssets[@render_texture.GpuImage]] = RenderAssets::resource()
  ignore(
    world
    .resource(key)
    .update(fn(render_assets) {
      if render_assets.remove(image_asset_id.index()) is Some(previous) {
        previous.release_owned()
      }
      render_assets.insert(image_asset_id.index(), gpu_image)
      render_assets
    }),
  )
}

///|
priv struct GpuImageTextureBlockInfo {
  block_width : Int
  block_height : Int
  block_bytes : Int
}

///|
fn gpu_image_texture_block_info(format_raw : UInt) -> GpuImageTextureBlockInfo? {
  if format_raw == @wgpu.TEXTURE_FORMAT_R8_UNORM {
    return Some({ block_width: 1, block_height: 1, block_bytes: 1, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_RGBA8_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_RGBA8_UNORM_SRGB ||
    format_raw == @wgpu.TEXTURE_FORMAT_BGRA8_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_BGRA8_UNORM_SRGB ||
    format_raw == @wgpu.TEXTURE_FORMAT_RGB9_E5_UFLOAT ||
    format_raw == @wgpu.TEXTURE_FORMAT_RG11_B10_UFLOAT ||
    format_raw == @wgpu.TEXTURE_FORMAT_R32_FLOAT ||
    format_raw == @wgpu.TEXTURE_FORMAT_RG16_FLOAT {
    return Some({ block_width: 1, block_height: 1, block_bytes: 4, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_RGBA16_UINT ||
    format_raw == @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT {
    return Some({ block_width: 1, block_height: 1, block_bytes: 8, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_RGBA32_FLOAT {
    return Some({ block_width: 1, block_height: 1, block_bytes: 16, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_BC7_RGBA_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_BC7_RGBA_UNORM_SRGB ||
    format_raw == @wgpu.TEXTURE_FORMAT_ETC2_RGBA8_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_ETC2_RGBA8_UNORM_SRGB ||
    format_raw == @wgpu.TEXTURE_FORMAT_ASTC4X4_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_ASTC4X4_UNORM_SRGB {
    return Some({ block_width: 4, block_height: 4, block_bytes: 16, })
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_ETC2_RGB8_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_ETC2_RGB8_UNORM_SRGB ||
    format_raw == @wgpu.TEXTURE_FORMAT_ETC2_RGB8_A1_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_ETC2_RGB8_A1_UNORM_SRGB {
    return Some({ block_width: 4, block_height: 4, block_bytes: 8, })
  }
  None
}

///|
fn gpu_image_texture_layout(
  info : GpuImageTextureBlockInfo,
  width : Int,
  height : Int,
) -> (Int, Int, Int)? {
  let safe_width = if width <= 0 { 1 } else { width }
  let safe_height = if height <= 0 { 1 } else { height }
  let blocks_w = (safe_width + info.block_width - 1) / info.block_width
  let blocks_h = (safe_height + info.block_height - 1) / info.block_height
  let bytes_per_row = blocks_w * info.block_bytes
  let bytes_per_image = bytes_per_row * blocks_h
  if bytes_per_row <= 0 || bytes_per_image <= 0 {
    None
  } else {
    Some((bytes_per_row, blocks_h, bytes_per_image))
  }
}

///|
fn gpu_image_mip_dim(size : Int, level : Int) -> Int {
  let shifted = size >> level
  if shifted <= 0 {
    1
  } else {
    shifted
  }
}

///|
fn gpu_image_array_layout_layers(image : @asset.Image) -> Int {
  match image.array_layout() {
    Some(layout) =>
      @image.image_array_layout_layers(image.height(), layout).unwrap_or(1)
    None => 1
  }
}

///|
fn gpu_image_dimensions(image : @asset.Image) -> (Int, Int, Int) {
  if image.texture_dimension_raw() == @wgpu.TEXTURE_DIMENSION_3D {
    return (image.width(), image.height(), image.depth_or_array_layers())
  }
  let layout_layers = gpu_image_array_layout_layers(image)
  let layers = if image.depth_or_array_layers() > 1 {
    image.depth_or_array_layers()
  } else {
    layout_layers
  }
  let height = if layout_layers > 1 {
    image.height() / layout_layers
  } else {
    image.height()
  }
  (image.width(), height, layers)
}

///|
fn gpu_image_mip_levels(
  image : @asset.Image,
  block_info : GpuImageTextureBlockInfo,
  width : Int,
  height : Int,
  depth_or_array_layers : Int,
) -> Array[Bytes] {
  match image.mip_data() {
    Some(levels) => levels
    None => {
      let levels : Array[Bytes] = []
      let data = image.data()
      let mut offset = 0
      for level in 0..<image.mip_level_count() {
        let mip_width = gpu_image_mip_dim(width, level)
        let mip_height = gpu_image_mip_dim(height, level)
        let mip_depth = if image.texture_dimension_raw() ==
          @wgpu.TEXTURE_DIMENSION_3D {
          gpu_image_mip_dim(depth_or_array_layers, level)
        } else {
          depth_or_array_layers
        }
        guard gpu_image_texture_layout(block_info, mip_width, mip_height)
          is Some((_, _, bytes_per_image)) else {
          return []
        }
        let byte_len = bytes_per_image * mip_depth
        levels.push(
          Bytes::makei(byte_len, i => {
            match data.get(offset + i) {
              Some(byte) => byte
              None => (0).to_byte()
            }
          }),
        )
        offset = offset + byte_len
      }
      levels
    }
  }
}

///|
fn gpu_image_usage_bits_to_wgpu(usage_bits : Int) -> UInt64 {
  let usage = usage_bits.reinterpret_as_uint()
  let mut bits = 0UL
  if (usage & @asset.IMAGE_USAGE_TEXTURE_BINDING.reinterpret_as_uint()) != 0U {
    bits = bits | @wgpu.TEXTURE_USAGE_TEXTURE_BINDING
  }
  if (usage & @asset.IMAGE_USAGE_COPY_DST.reinterpret_as_uint()) != 0U {
    bits = bits | @wgpu.TEXTURE_USAGE_COPY_DST
  }
  if (usage & @asset.IMAGE_USAGE_COPY_SRC.reinterpret_as_uint()) != 0U {
    bits = bits | @wgpu.TEXTURE_USAGE_COPY_SRC
  }
  if (usage & @asset.IMAGE_USAGE_RENDER_ATTACHMENT.reinterpret_as_uint()) != 0U {
    bits = bits | @wgpu.TEXTURE_USAGE_RENDER_ATTACHMENT
  }
  if (usage & @asset.IMAGE_USAGE_STORAGE_BINDING.reinterpret_as_uint()) != 0U {
    bits = bits | @wgpu.TEXTURE_USAGE_STORAGE_BINDING
  }
  if bits == 0UL {
    @wgpu.TEXTURE_USAGE_TEXTURE_BINDING | @wgpu.TEXTURE_USAGE_COPY_DST
  } else {
    bits
  }
}

///|
fn gpu_image_sampler_address(raw : Int) -> UInt {
  match raw {
    0 => @wgpu.ADDRESS_MODE_CLAMP_TO_EDGE
    1 => @wgpu.ADDRESS_MODE_REPEAT
    2 => @wgpu.ADDRESS_MODE_MIRROR_REPEAT
    _ => abort("Unsupported ImageSampler address mode")
  }
}

///|
fn gpu_image_sampler_filter(raw : Int) -> UInt {
  match raw {
    0 => @wgpu.FILTER_MODE_NEAREST
    1 => @wgpu.FILTER_MODE_LINEAR
    _ => abort("Unsupported ImageSampler filter mode")
  }
}

///|
fn gpu_image_sampler_mipmap_filter(raw : Int) -> UInt {
  match raw {
    0 => @wgpu.MIPMAP_FILTER_MODE_NEAREST
    1 => @wgpu.MIPMAP_FILTER_MODE_LINEAR
    _ => abort("Unsupported ImageSampler mipmap filter mode")
  }
}

///|
fn gpu_image_sampler_compare(raw : Int) -> UInt {
  match raw {
    -1 => @wgpu.COMPARE_FUNCTION_UNDEFINED
    0 => @wgpu.COMPARE_FUNCTION_NEVER
    1 => @wgpu.COMPARE_FUNCTION_LESS
    2 => @wgpu.COMPARE_FUNCTION_EQUAL
    3 => @wgpu.COMPARE_FUNCTION_LESS_EQUAL
    4 => @wgpu.COMPARE_FUNCTION_GREATER
    5 => @wgpu.COMPARE_FUNCTION_NOT_EQUAL
    6 => @wgpu.COMPARE_FUNCTION_GREATER_EQUAL
    7 => @wgpu.COMPARE_FUNCTION_ALWAYS
    _ => abort("Unsupported ImageSampler compare function")
  }
}

///|
fn gpu_image_create_sampler(
  device : @wgpu.Device,
  image : @asset.Image,
) -> @wgpu.Sampler {
  let args = @image.image_sampler_runtime_args(image.sampler, false)
  if args.10 != -1 {
    abort("ImageSampler border colors are not supported by wgpu_mbt")
  }
  device.create_sampler_u32(
    gpu_image_sampler_address(args.0),
    gpu_image_sampler_address(args.1),
    gpu_image_sampler_address(args.2),
    gpu_image_sampler_filter(args.3),
    gpu_image_sampler_filter(args.4),
    gpu_image_sampler_mipmap_filter(args.5),
    lod_min_clamp_f32=args.6,
    lod_max_clamp_f32=args.7,
    compare_u32=gpu_image_sampler_compare(args.8),
    max_anisotropy_u32=(if args.9 <= 0 { 1 } else { args.9 }).reinterpret_as_uint(),
  )
}

///|
fn gpu_image_view_dimension(
  image : @asset.Image,
  depth_or_array_layers : Int,
) -> UInt {
  match image.texture_view_dimension() {
    Some(D1) => @wgpu.TEXTURE_VIEW_DIMENSION_1D
    Some(D2) => @wgpu.TEXTURE_VIEW_DIMENSION_2D
    Some(D2Array) => @wgpu.TEXTURE_VIEW_DIMENSION_2D_ARRAY
    Some(Cube) => @wgpu.TEXTURE_VIEW_DIMENSION_CUBE
    Some(CubeArray) => @wgpu.TEXTURE_VIEW_DIMENSION_CUBE_ARRAY
    Some(D3) => @wgpu.TEXTURE_VIEW_DIMENSION_3D
    None =>
      if image.texture_dimension_raw() == @wgpu.TEXTURE_DIMENSION_3D {
        @wgpu.TEXTURE_VIEW_DIMENSION_3D
      } else if depth_or_array_layers > 1 {
        @wgpu.TEXTURE_VIEW_DIMENSION_2D_ARRAY
      } else {
        @wgpu.TEXTURE_VIEW_DIMENSION_2D
      }
  }
}

///|
fn gpu_image_view_array_layer_count(
  view_dimension_raw : UInt,
  depth_or_array_layers : Int,
) -> Int {
  if view_dimension_raw == @wgpu.TEXTURE_VIEW_DIMENSION_3D {
    1
  } else {
    depth_or_array_layers
  }
}

///|
fn prepare_gpu_image_from_image(
  asset_id : Int,
  image : @asset.Image,
  render_device : RenderDevice,
  render_queue : RenderQueue,
) -> @render_texture.GpuImage? {
  let format_raw = image.texture_format_raw()
  guard gpu_image_texture_block_info(format_raw) is Some(block_info) else {
    return None
  }
  let (width, height, depth_or_array_layers) = gpu_image_dimensions(image)
  let mip_levels = gpu_image_mip_levels(
    image, block_info, width, height, depth_or_array_layers,
  )
  let mip_level_count = image.mip_level_count()
  if mip_levels.length() != mip_level_count {
    return None
  }
  let usage_bits = gpu_image_usage_bits_to_wgpu(image.texture_usage_bits()) |
    @wgpu.TEXTURE_USAGE_COPY_DST
  let format = @wgpu.TextureFormat::from_u32(format_raw)
  let device = render_device.wgpu_device()
  let texture = device.create_texture_u32(
    width.reinterpret_as_uint(),
    height.reinterpret_as_uint(),
    depth_or_array_layers.reinterpret_as_uint(),
    @wgpu.TextureUsage::from_u64(usage_bits),
    @wgpu.TextureDimension::from_u32(image.texture_dimension_raw()),
    format,
    mip_level_count=mip_level_count.reinterpret_as_uint(),
  )
  if image.texture_descriptor_label() is Some(label) {
    texture.set_label(label)
  }
  for level in 0..<mip_level_count {
    let level_data = mip_levels[level]
    if level_data.length() == 0 {
      continue
    }
    let mip_width = gpu_image_mip_dim(width, level)
    let mip_height = gpu_image_mip_dim(height, level)
    let mip_depth = if image.texture_dimension_raw() ==
      @wgpu.TEXTURE_DIMENSION_3D {
      gpu_image_mip_dim(depth_or_array_layers, level)
    } else {
      depth_or_array_layers
    }
    guard gpu_image_texture_layout(block_info, mip_width, mip_height)
      is Some((bytes_per_row, rows_per_image, bytes_per_image)) else {
      texture.release()
      return None
    }
    let expected_bytes = bytes_per_image * mip_depth
    if level_data.length() < expected_bytes {
      texture.release()
      return None
    }
    let texture_copy = @wgpu_c.texel_copy_texture_info_new(
      texture.raw_handle(),
      level.reinterpret_as_uint(),
      0U,
      0U,
      0U,
    )
    defer @wgpu_c.texel_copy_texture_info_free(texture_copy)
    let data_layout = @wgpu_c.texel_copy_buffer_layout_new(
      0UL,
      bytes_per_row.reinterpret_as_uint(),
      rows_per_image.reinterpret_as_uint(),
    )
    defer @wgpu_c.texel_copy_buffer_layout_free(data_layout)
    let extent = @wgpu_c.extent3d_new(
      mip_width.reinterpret_as_uint(),
      mip_height.reinterpret_as_uint(),
      mip_depth.reinterpret_as_uint(),
    )
    defer @wgpu_c.extent3d_free(extent)
    render_queue
    .wgpu_queue()
    .write_texture_ptr(
      texture_copy,
      level_data,
      data_layout,
      extent,
      data_size=expected_bytes.to_uint64(),
    )
  }
  let view_format = match image.view_format() {
    Some(format) => @image.texture_format(format)
    None => format
  }
  let view_dimension_raw = gpu_image_view_dimension(
    image, depth_or_array_layers,
  )
  let view_array_layer_count = gpu_image_view_array_layer_count(
    view_dimension_raw, depth_or_array_layers,
  )
  let view = texture.create_view_u32(
    view_format,
    view_dimension_raw,
    @wgpu.TEXTURE_ASPECT_ALL,
    0U,
    view_array_layer_count.reinterpret_as_uint(),
    0U,
    mip_level_count.reinterpret_as_uint(),
  )
  let sampler = gpu_image_create_sampler(device, image)
  Some({
    texture_id: asset_id,
    texture_descriptor: @render_texture.TextureCacheDescriptor::new(
      label=image.texture_descriptor_label(),
      width~,
      height~,
      depth_or_array_layers~,
      mip_level_count~,
      dimension_raw=image.texture_dimension_raw(),
      format_raw~,
      usage_bits~,
    ),
    texture_view_descriptor: Some({
      format: Some(view_format),
      dimension_raw: view_dimension_raw,
      base_array_layer: 0,
      array_layer_count: view_array_layer_count,
      base_mip_level: 0,
      mip_level_count,
    }),
    had_data: image.pixel_byte_len() > 0,
    texture: Some(texture),
    view: Some(view),
    sampler: Some(sampler),
  })
}
