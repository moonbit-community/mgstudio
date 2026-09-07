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
pub const CLUSTERED_DECAL_IMAGES_PER_DECAL : Int = 4

///|
const CLUSTERED_DECAL_PLUGIN_NAME : String = "mgstudio.pbr.decal.ClusteredDecalPlugin"

///|
pub type ClusteredDecal = @light.ClusteredDecal

///|
pub struct RenderClusteredDecal {
  local_from_world : @math.Affine3
  base_color_texture_index : Int
  normal_map_texture_index : Int
  metallic_roughness_texture_index : Int
  emissive_texture_index : Int
  world_position : @math.Vec3
  bounding_sphere_radius : Float
  tag : UInt
  pad_a : UInt
  pad_b : UInt
  pad_c : UInt
}

///|
pub fn RenderClusteredDecal::new(
  local_from_world : @math.Affine3,
  base_color_texture_index : Int,
  normal_map_texture_index : Int,
  metallic_roughness_texture_index : Int,
  emissive_texture_index : Int,
  tag : UInt,
  world_position? : @math.Vec3 = @math.Vec3::zero(),
  bounding_sphere_radius? : Float = 0.0F,
) -> RenderClusteredDecal {
  {
    local_from_world,
    base_color_texture_index,
    normal_map_texture_index,
    metallic_roughness_texture_index,
    emissive_texture_index,
    world_position,
    bounding_sphere_radius,
    tag,
    pad_a: 0U,
    pad_b: 0U,
    pad_c: 0U,
  }
}

///|
pub fn RenderClusteredDecal::RenderClusteredDecal() -> RenderClusteredDecal {
  RenderClusteredDecal::new(@math.Affine3::identity(), -1, -1, -1, -1, 0U)
}

///|
pub struct RenderClusteredDecals {
  binding_index_to_textures : Array[Int]
  texture_to_binding_index : Map[Int, Int]
  decals : Array[RenderClusteredDecal]
  entity_to_decal_index : Map[UInt64, Int]
}

///|
pub fn RenderClusteredDecals::RenderClusteredDecals() -> RenderClusteredDecals {
  {
    binding_index_to_textures: [],
    texture_to_binding_index: Map([]),
    decals: [],
    entity_to_decal_index: Map([]),
  }
}

///|
pub fn RenderClusteredDecals::clear(self : RenderClusteredDecals) -> Unit {
  self.binding_index_to_textures.clear()
  self.texture_to_binding_index.clear()
  self.decals.clear()
  self.entity_to_decal_index.clear()
}

///|
pub fn RenderClusteredDecals::get_or_insert_texture(
  self : RenderClusteredDecals,
  texture_id : Int,
) -> Int {
  match self.texture_to_binding_index.get(texture_id) {
    Some(index) => index
    None => {
      let index = self.binding_index_to_textures.length()
      self.binding_index_to_textures.push(texture_id)
      self.texture_to_binding_index.set(texture_id, index)
      index
    }
  }
}

///|
pub fn RenderClusteredDecals::insert_decal(
  self : RenderClusteredDecals,
  entity : @core.Entity,
  decal : ClusteredDecal,
) -> Int {
  self.insert_decal_with_local_from_world(
    entity,
    decal,
    @math.Affine3::identity(),
  )
}

///|
pub fn RenderClusteredDecals::insert_decal_with_local_from_world(
  self : RenderClusteredDecals,
  entity : @core.Entity,
  decal : ClusteredDecal,
  local_from_world : @math.Affine3,
  world_position? : @math.Vec3 = @math.Vec3::zero(),
  bounding_sphere_radius? : Float = 0.0F,
) -> Int {
  let base_color_texture_index = match decal.base_color_texture_id() {
    Some(texture_id) => self.get_or_insert_texture(texture_id)
    None => -1
  }
  let normal_map_texture_index = match decal.normal_map_texture_id() {
    Some(texture_id) => self.get_or_insert_texture(texture_id)
    None => -1
  }
  let metallic_roughness_texture_index = match
    decal.metallic_roughness_texture_id() {
    Some(texture_id) => self.get_or_insert_texture(texture_id)
    None => -1
  }
  let emissive_texture_index = match decal.emissive_texture_id() {
    Some(texture_id) => self.get_or_insert_texture(texture_id)
    None => -1
  }
  let decal_index = self.decals.length()
  self.decals.push(
    RenderClusteredDecal::new(
      local_from_world,
      base_color_texture_index,
      normal_map_texture_index,
      metallic_roughness_texture_index,
      emissive_texture_index,
      decal.tag,
      world_position~,
      bounding_sphere_radius~,
    ),
  )
  self.entity_to_decal_index.set(entity.to_bits(), decal_index)
  decal_index
}

///|
pub fn RenderClusteredDecals::get_decal_index(
  self : RenderClusteredDecals,
  entity : @core.Entity,
) -> Int? {
  self.entity_to_decal_index.get(entity.to_bits())
}

///|
pub fn RenderClusteredDecals::entity_decal_indices(
  self : RenderClusteredDecals,
) -> Array[(@core.Entity, Int)] {
  let pairs : Array[(@core.Entity, Int)] = []
  self.entity_to_decal_index.each(fn(bits, index) {
    pairs.push((@core.Entity::from_bits(bits), index))
  })
  pairs
}

///|
pub fn RenderClusteredDecals::len(self : RenderClusteredDecals) -> Int {
  self.decals.length()
}

///|
pub let ecs_key_clustered_decal : @ecs.ComponentKey[ClusteredDecal] = @light.ecs_key_clustered_decal

///|
pub let ecs_key_render_clustered_decals : @ecs.ResourceKey[
  RenderClusteredDecals,
] = @ecs.register_resource(debug_name="render3d.clustered_decals")

///|
pub impl @app.Resource for RenderClusteredDecals with fn resource() {
  ecs_key_render_clustered_decals
}

///|
pub struct RenderViewClusteredDecalBindGroupEntries {
  decals : Array[RenderClusteredDecal]
  texture_ids : Array[Int]
  sampler_texture_id : Int
}

///|
pub enum ClusteredDecalBindGroupLayoutEntryType {
  StorageBufferReadOnly
  Texture2dBindingArray(Int)
  SamplerFiltering
}

///|
pub struct ClusteredDecalBindGroupLayoutEntry {
  binding : Int
  name : String
  entry_type : ClusteredDecalBindGroupLayoutEntryType
}

///|
pub fn clustered_decal_bind_group_layout_entries(
  max_view_decals : Int,
  decals_supported? : Bool = true,
) -> Array[ClusteredDecalBindGroupLayoutEntry]? {
  if !decals_supported {
    return None
  }
  Some([
    { binding: 0, name: "decals", entry_type: StorageBufferReadOnly, },
    {
      binding: 1,
      name: "decal_textures",
      entry_type: Texture2dBindingArray(max_view_decals),
    },
    { binding: 2, name: "decal_sampler", entry_type: SamplerFiltering, },
  ])
}

///|
pub struct DecalsBuffer {
  decals : Array[RenderClusteredDecal]
  mut gpu_buffer : @wgpu.Buffer?
  mut gpu_capacity : UInt64
  mut gpu_revision : Int
}

///|
pub fn DecalsBuffer::DecalsBuffer() -> DecalsBuffer {
  { decals: [], gpu_buffer: None, gpu_capacity: 0UL, gpu_revision: 0, }
}

///|
fn DecalsBuffer::release(self : DecalsBuffer) -> Unit {
  if self.gpu_buffer is Some(buffer) {
    buffer.release()
    self.gpu_buffer = None
  }
  self.gpu_capacity = 0UL
}

///|
pub fn DecalsBuffer::clear(self : DecalsBuffer) -> Unit {
  self.decals.clear()
}

///|
pub fn DecalsBuffer::push(
  self : DecalsBuffer,
  decal : RenderClusteredDecal,
) -> Unit {
  self.decals.push(decal)
}

///|
pub fn DecalsBuffer::is_empty(self : DecalsBuffer) -> Bool {
  self.decals.length() == 0
}

///|
fn render_clustered_decal_push_f32(words : Array[UInt], value : Float) -> Unit {
  words.push(value.reinterpret_as_uint())
}

///|
fn render_clustered_decal_push_i32(words : Array[UInt], value : Int) -> Unit {
  words.push(value.reinterpret_as_uint())
}

///|
fn render_clustered_decal_push_u32(words : Array[UInt], value : UInt) -> Unit {
  words.push(value)
}

///|
fn render_clustered_decal_push_affine3(
  words : Array[UInt],
  affine : @math.Affine3,
) -> Unit {
  render_clustered_decal_push_f32(words, affine.matrix3.x_axis.x)
  render_clustered_decal_push_f32(words, affine.matrix3.x_axis.y)
  render_clustered_decal_push_f32(words, affine.matrix3.x_axis.z)
  render_clustered_decal_push_f32(words, 0.0F)
  render_clustered_decal_push_f32(words, affine.matrix3.y_axis.x)
  render_clustered_decal_push_f32(words, affine.matrix3.y_axis.y)
  render_clustered_decal_push_f32(words, affine.matrix3.y_axis.z)
  render_clustered_decal_push_f32(words, 0.0F)
  render_clustered_decal_push_f32(words, affine.matrix3.z_axis.x)
  render_clustered_decal_push_f32(words, affine.matrix3.z_axis.y)
  render_clustered_decal_push_f32(words, affine.matrix3.z_axis.z)
  render_clustered_decal_push_f32(words, 0.0F)
  render_clustered_decal_push_f32(words, affine.translation.x)
  render_clustered_decal_push_f32(words, affine.translation.y)
  render_clustered_decal_push_f32(words, affine.translation.z)
  render_clustered_decal_push_f32(words, 1.0F)
}

///|
fn render_clustered_decal_push_gpu_words(
  words : Array[UInt],
  decal : RenderClusteredDecal,
) -> Unit {
  render_clustered_decal_push_affine3(words, decal.local_from_world)
  render_clustered_decal_push_i32(words, decal.base_color_texture_index)
  render_clustered_decal_push_i32(words, decal.normal_map_texture_index)
  render_clustered_decal_push_i32(words, decal.metallic_roughness_texture_index)
  render_clustered_decal_push_i32(words, decal.emissive_texture_index)
  render_clustered_decal_push_f32(words, decal.world_position.x)
  render_clustered_decal_push_f32(words, decal.world_position.y)
  render_clustered_decal_push_f32(words, decal.world_position.z)
  render_clustered_decal_push_f32(words, decal.bounding_sphere_radius)
  render_clustered_decal_push_u32(words, decal.tag)
  render_clustered_decal_push_u32(words, decal.pad_a)
  render_clustered_decal_push_u32(words, decal.pad_b)
  render_clustered_decal_push_u32(words, decal.pad_c)
}

///|
pub fn DecalsBuffer::gpu_words(self : DecalsBuffer) -> Array[UInt] {
  let words : Array[UInt] = []
  if self.decals.length() == 0 {
    render_clustered_decal_push_gpu_words(words, RenderClusteredDecal())
    return words
  }
  for decal in self.decals {
    render_clustered_decal_push_gpu_words(words, decal)
  }
  words
}

///|
fn decals_buffer_non_zero_u64(value : UInt64) -> UInt64 {
  if value == 0UL {
    4UL
  } else {
    value
  }
}

///|
fn decals_buffer_u32le_pack(words : Array[UInt]) -> Bytes {
  Bytes::makei(words.length() * 4, i => {
    let word = words[i / 4]
    let shift = i % 4 * 8
    ((word >> shift) & 0xFFU).reinterpret_as_int().to_byte()
  })
}

///|
pub fn DecalsBuffer::write_buffer(
  self : DecalsBuffer,
  device : @wgpu.Device,
  queue : @wgpu.Queue,
) -> Unit {
  let bytes = decals_buffer_u32le_pack(self.gpu_words())
  let required_size = decals_buffer_non_zero_u64(bytes.length().to_uint64())
  let buffer = match self.gpu_buffer {
    Some(existing) if self.gpu_capacity >= required_size => existing
    Some(existing) => {
      existing.release()
      let next = device.create_buffer(
        size=required_size,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_STORAGE | @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      )
      next.set_label("clustered decals buffer")
      self.gpu_capacity = required_size
      next
    }
    None => {
      let next = device.create_buffer(
        size=required_size,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_STORAGE | @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      )
      next.set_label("clustered decals buffer")
      self.gpu_capacity = required_size
      next
    }
  }
  queue.write_buffer(buffer, 0UL, bytes)
  self.gpu_buffer = Some(buffer)
  self.gpu_revision = self.gpu_revision + 1
}

///|
pub fn DecalsBuffer::buffer(self : DecalsBuffer) -> @wgpu.Buffer? {
  self.gpu_buffer
}

///|
pub fn DecalsBuffer::gpu_capacity(self : DecalsBuffer) -> UInt64 {
  self.gpu_capacity
}

///|
pub fn prepare_clustered_decals_gpu_binding(
  world : @ecs.World,
) -> @render.GpuClusteredDecalsBinding? {
  guard world.get_resource(@render.RenderDevice::resource())
    is Some(render_device) else {
    return None
  }
  guard world.get_resource(@render.RenderQueue::resource())
    is Some(render_queue) else {
    return None
  }
  let decals_buffer = render3d_decals_buffer_ref_or_init(world).peek()
  let render_decals = render3d_render_clustered_decals_ref_or_init(world).peek()
  decals_buffer.write_buffer(
    render_device.wgpu_device(),
    render_queue.wgpu_queue(),
  )
  guard decals_buffer.gpu_buffer is Some(buffer) else { return None }
  Some(
    @render.new_gpu_clustered_decals_binding(
      buffer,
      render_decals.texture_ids(),
      decals_buffer.gpu_revision,
    ),
  )
}

///|
pub fn RenderClusteredDecals::texture_ids(
  self : RenderClusteredDecals,
) -> Array[Int] {
  self.binding_index_to_textures.copy()
}

///|
let ecs_key_decals_buffer : @ecs.ResourceKey[DecalsBuffer] = @ecs.register_resource(
  debug_name="render3d.decals_buffer",
  finalizer=fn(buffer : DecalsBuffer) { buffer.release() },
)

///|
pub impl @app.Resource for DecalsBuffer with fn resource() {
  ecs_key_decals_buffer
}

///|
pub fn clustered_decal_max_view_decals(
  partially_bound_binding_array? : Bool = true,
) -> Int {
  if partially_bound_binding_array {
    1024
  } else {
    8
  }
}

///|
pub fn RenderViewClusteredDecalBindGroupEntries::get(
  render_decals : RenderClusteredDecals,
  decals_buffer : DecalsBuffer,
  fallback_texture_id : Int,
  partially_bound_binding_array? : Bool = true,
  decals_supported? : Bool = true,
) -> RenderViewClusteredDecalBindGroupEntries? {
  if !decals_supported {
    return None
  }
  let texture_ids = render_decals.binding_index_to_textures.copy()
  if !partially_bound_binding_array {
    let max_view_decals = clustered_decal_max_view_decals(
      partially_bound_binding_array~,
    )
    while texture_ids.length() < max_view_decals {
      texture_ids.push(fallback_texture_id)
    }
  } else if texture_ids.length() == 0 {
    texture_ids.push(fallback_texture_id)
  }
  let sampler_texture_id = if render_decals.binding_index_to_textures.length() ==
    0 {
    fallback_texture_id
  } else {
    render_decals.binding_index_to_textures[0]
  }
  Some({ decals: decals_buffer.decals.copy(), texture_ids, sampler_texture_id, })
}

///|
pub fn render3d_upload_decals(
  render_decals : RenderClusteredDecals,
  decals_buffer : DecalsBuffer,
) -> Unit {
  decals_buffer.clear()
  for decal in render_decals.decals {
    decals_buffer.push(decal)
  }
  if decals_buffer.is_empty() {
    decals_buffer.push(RenderClusteredDecal())
  }
}

///|
fn render3d_upload_decals_system(world : @ecs.World) -> Unit {
  let render_decals_ref = render3d_render_clustered_decals_ref_or_init(world)
  let decals_buffer_ref = render3d_decals_buffer_ref_or_init(world)
  let render_decals = render_decals_ref.peek()
  decals_buffer_ref.modify(fn(decals_buffer) {
    render3d_upload_decals(render_decals, decals_buffer)
  })
}

///|
pub fn render3d_decals_buffer_ref(
  world : @ecs.World,
) -> @ecs.ResourceMut[DecalsBuffer]? {
  world.get_resource_mut(ecs_key_decals_buffer)
}

///|
pub fn render3d_decals_buffer_ref_or_init(
  world : @ecs.World,
) -> @ecs.ResourceMut[DecalsBuffer] {
  if render3d_decals_buffer_ref(world) is None {
    world.insert_resource(ecs_key_decals_buffer, DecalsBuffer())
  }
  match render3d_decals_buffer_ref(world) {
    Some(decals_buffer) => decals_buffer
    None => abort("missing decals buffer after lazy initialization")
  }
}

///|
pub struct ClusteredDecalPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn ClusteredDecalPlugin::ClusteredDecalPlugin() -> ClusteredDecalPlugin {
  ClusteredDecalPlugin::{ }
}

///|
pub impl @app.Plugin for ClusteredDecalPlugin with fn name(_self) {
  CLUSTERED_DECAL_PLUGIN_NAME
}

///|
fn clustered_decal_cubemap_layout_tag(layout : @light.CubemapLayout3d) -> UInt {
  match layout {
    CrossVertical => 0U
    CrossHorizontal => 1U
    LineVertical => 2U
    LineHorizontal => 3U
    Equirectangular => 4U
    Faces => 5U
  }
}

///|
fn clustered_decal_is_view_visible(
  world : @ecs.World,
  entity : @core.Entity,
) -> Bool {
  match (try! world.get_by_key(entity, @visibility.ecs_key_view_visibility)) {
    Some(view_visibility) => view_visibility.is_visible()
    None => true
  }
}

///|
fn clustered_decal_local_from_world(
  world : @ecs.World,
  entity : @core.Entity,
) -> @math.Affine3 {
  match (try! world.get_by_key(entity, @transform.ecs_key_global_transform)) {
    Some(global_transform) => global_transform.affine().inverse()
    None =>
      match (try! world.get_by_key(entity, @transform.ecs_key_transform)) {
        Some(transform) =>
          @transform.GlobalTransform::from_transform(transform)
          .affine()
          .inverse()
        None => @math.Affine3::identity()
      }
  }
}

///|
fn clustered_decal_world_transform(
  world : @ecs.World,
  entity : @core.Entity,
) -> @transform.Transform {
  match (try! world.get_by_key(entity, @transform.ecs_key_global_transform)) {
    Some(global_transform) => global_transform.compute_transform()
    None =>
      match (try! world.get_by_key(entity, @transform.ecs_key_transform)) {
        Some(transform) => transform
        None => Transform()
      }
  }
}

///|
fn clustered_decal_insert_render_decal(
  world : @ecs.World,
  render_decals : RenderClusteredDecals,
  entity : @core.Entity,
  decal : ClusteredDecal,
) -> Unit {
  let transform = clustered_decal_world_transform(world, entity)
  ignore(
    render_decals.insert_decal_with_local_from_world(
      entity,
      decal,
      clustered_decal_local_from_world(world, entity),
      world_position=transform.translation,
      bounding_sphere_radius=transform.scale.length(),
    ),
  )
}

///|
fn clustered_decal_extract_scene_decals(
  source_world : @ecs.World,
  render_decals : RenderClusteredDecals,
) -> Unit {
  source_world.for_each_component(ecs_key_clustered_decal, fn(entity, decal) {
    if !clustered_decal_is_view_visible(source_world, entity) {
      return
    }
    clustered_decal_insert_render_decal(
      source_world, render_decals, entity, decal,
    )
  })
}

///|
fn clustered_decal_extract_spot_light_textures(
  source_world : @ecs.World,
  render_decals : RenderClusteredDecals,
) -> Unit {
  source_world.for_each_component(@light.ecs_key_spot_light_texture, fn(
    entity,
    texture,
  ) {
    if !clustered_decal_is_view_visible(source_world, entity) {
      return
    }
    clustered_decal_insert_render_decal(
      source_world,
      render_decals,
      entity,
      @light.ClusteredDecal::ClusteredDecal().with_base_color_texture(
        texture.image,
      ),
    )
  })
}

///|
fn clustered_decal_extract_point_light_textures(
  source_world : @ecs.World,
  render_decals : RenderClusteredDecals,
) -> Unit {
  source_world.for_each_component(@light.ecs_key_point_light_texture, fn(
    entity,
    texture,
  ) {
    if !clustered_decal_is_view_visible(source_world, entity) {
      return
    }
    clustered_decal_insert_render_decal(
      source_world,
      render_decals,
      entity,
      @light.ClusteredDecal::ClusteredDecal()
      .with_base_color_texture(texture.image)
      .with_tag(clustered_decal_cubemap_layout_tag(texture.cubemap_layout)),
    )
  })
}

///|
fn clustered_decal_extract_directional_light_textures(
  source_world : @ecs.World,
  render_decals : RenderClusteredDecals,
) -> Unit {
  source_world.for_each_component(@light.ecs_key_directional_light_texture, fn(
    entity,
    texture,
  ) {
    if !clustered_decal_is_view_visible(source_world, entity) {
      return
    }
    clustered_decal_insert_render_decal(
      source_world,
      render_decals,
      entity,
      @light.ClusteredDecal::ClusteredDecal()
      .with_base_color_texture(texture.image)
      .with_tag(if texture.tiled { 1U } else { 0U }),
    )
  })
}

///|
pub fn render3d_extract_clustered_decals_system(world : @ecs.World) -> Unit {
  let source_world = @render.render_source_world(world)
  let render_decals_ref = render3d_render_clustered_decals_ref_or_init(world)
  render_decals_ref.modify(fn(render_decals) {
    render_decals.clear()
    clustered_decal_extract_scene_decals(source_world, render_decals)
    clustered_decal_extract_spot_light_textures(source_world, render_decals)
    clustered_decal_extract_point_light_textures(source_world, render_decals)
    clustered_decal_extract_directional_light_textures(
      source_world, render_decals,
    )
  })
}

///|
fn render3d_extract_clustered_decals_system_in_render_app(
  world : @ecs.World,
) -> Unit {
  render3d_extract_clustered_decals_system(world)
}

///|
pub fn render3d_render_clustered_decals_ref(
  world : @ecs.World,
) -> @ecs.ResourceMut[RenderClusteredDecals]? {
  world.get_resource_mut(ecs_key_render_clustered_decals)
}

///|
pub fn render3d_render_clustered_decals_ref_or_init(
  world : @ecs.World,
) -> @ecs.ResourceMut[RenderClusteredDecals] {
  if render3d_render_clustered_decals_ref(world) is None {
    world.insert_resource(
      ecs_key_render_clustered_decals,
      RenderClusteredDecals(),
    )
  }
  match render3d_render_clustered_decals_ref(world) {
    Some(render_decals) => render_decals
    None =>
      abort(
        "render clustered decals resource is missing after lazy initialization",
      )
  }
}

///|
pub impl @app.Plugin for ClusteredDecalPlugin with fn build(self, app) {
  let sync_component : @render.SyncComponentPlugin[
    ClusteredDecal,
    ClusteredDecalPlugin,
  ] = SyncComponentPlugin()
  let next = @render.sync_component_plugin_with(app, sync_component)
  register_embedded_wgsl_sources()
  clustered_decal_plugin_install_with(next, self)
}

///|
pub fn clustered_decal_plugin_install(
  app : @app.App[@ecs.World],
) -> @app.App[@ecs.World] {
  clustered_decal_plugin_install_with(app, ClusteredDecalPlugin())
}

///|
pub fn clustered_decal_plugin_install_with(
  app : @app.App[@ecs.World],
  _plugin : ClusteredDecalPlugin,
) -> @app.App[@ecs.World] {
  @render.with_render_app(app, fn(sub_app : @app.SubApp[@ecs.World]) {
    let world = sub_app.world()
    if world.get_resource(ecs_key_render_clustered_decals) is None {
      world.insert_resource(
        ecs_key_render_clustered_decals,
        RenderClusteredDecals(),
      )
    }
    if world.get_resource(ecs_key_decals_buffer) is None {
      world.insert_resource(ecs_key_decals_buffer, DecalsBuffer())
    }
    sub_app
    .add_systems(
      @render.render_extract_schedule_stage(),
      @app.system(render3d_extract_clustered_decals_system_in_render_app),
    )
    .add_systems(
      @render.render_schedule_stage(),
      @app.system(render3d_upload_decals_system).in_set(
        @render.render_system_set_prepare_resources,
      ),
    )
  })
}

///|
pub extend ClusteredDecalPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend DecalsBuffer with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend RenderClusteredDecals with @Milky2018/mgstudio/app.Resource::{
  resource,
}
