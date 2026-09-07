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

// Bevy-aligned render module anchor.

///|
// Bevy source:
// - `bevy/crates/bevy_pbr/src/render/morph.rs` (`MorphIndices`, `MorphUniforms`).
pub struct MorphIndices {
  mut current : Map[UInt64, UInt]
  mut prev : Map[UInt64, UInt]
  descriptor_indices : Map[UInt64, UInt]
  descriptor_free_list : Array[UInt]
  mut next_descriptor_index : UInt
  mut current_entities : Array[@core.Entity]
}

///|
pub fn MorphIndices::new() -> MorphIndices {
  {
    current: Map([]),
    prev: Map([]),
    descriptor_indices: Map([]),
    descriptor_free_list: [],
    next_descriptor_index: 0U,
    current_entities: [],
  }
}

///|
pub(all) struct GpuMorphDescriptor {
  current_weights_offset : UInt
  previous_weights_offset : UInt
  targets_offset : UInt
  vertex_count : UInt
  weight_count : UInt
}

///|
fn GpuMorphDescriptor::default() -> GpuMorphDescriptor {
  {
    current_weights_offset: 0U,
    previous_weights_offset: 0xFFFF_FFFFU,
    targets_offset: 0U,
    vertex_count: 0U,
    weight_count: 0U,
  }
}

///|
pub struct MorphUniforms {
  mut current_buffer : Array[Float]
  mut prev_buffer : Array[Float]
  mut current_gpu_buffer : @wgpu.Buffer?
  mut previous_gpu_buffer : @wgpu.Buffer?
  mut gpu_capacity : UInt64
  mut gpu_revision : Int
  descriptors : Array[GpuMorphDescriptor]
  mut descriptors_gpu_buffer : @wgpu.Buffer?
  mut descriptors_gpu_capacity : UInt64
}

///|
pub fn MorphUniforms::new() -> MorphUniforms {
  {
    current_buffer: [],
    prev_buffer: [],
    current_gpu_buffer: None,
    previous_gpu_buffer: None,
    gpu_capacity: 0UL,
    gpu_revision: 0,
    descriptors: [],
    descriptors_gpu_buffer: None,
    descriptors_gpu_capacity: 0UL,
  }
}

///|
pub let morph_indices_key : @ecs.ResourceKey[MorphIndices] = @ecs.register_resource(
  debug_name="mgstudio_pbr::MorphIndices",
)

///|
pub let morph_uniforms_key : @ecs.ResourceKey[MorphUniforms] = @ecs.register_resource(
  debug_name="mgstudio_pbr::MorphUniforms",
  finalizer=fn(uniforms : MorphUniforms) { uniforms.release() },
)

///|
pub impl @app.Resource for MorphIndices with fn resource() {
  morph_indices_key
}

///|
pub impl @app.Resource for MorphUniforms with fn resource() {
  morph_uniforms_key
}

///|
const MORPH_WEIGHT_GPU_STRIDE_BYTES : UInt64 = 256UL

///|
fn MorphUniforms::release(self : MorphUniforms) -> Unit {
  if self.current_gpu_buffer is Some(buffer) {
    buffer.release()
    self.current_gpu_buffer = None
  }
  if self.previous_gpu_buffer is Some(buffer) {
    buffer.release()
    self.previous_gpu_buffer = None
  }
  if self.descriptors_gpu_buffer is Some(buffer) {
    buffer.release()
    self.descriptors_gpu_buffer = None
  }
  self.gpu_capacity = 0UL
  self.descriptors_gpu_capacity = 0UL
}

///|
fn morph_weights_gpu_bytes(weights : Array[Float]) -> Bytes {
  let bytes : Array[Byte] = []
  for weight in weights {
    let word = weight.reinterpret_as_uint()
    bytes.push((word & 0xFFU).to_byte())
    bytes.push(((word >> 8) & 0xFFU).to_byte())
    bytes.push(((word >> 16) & 0xFFU).to_byte())
    bytes.push(((word >> 24) & 0xFFU).to_byte())
  }
  Bytes::from_array(bytes)
}

///|
fn morph_descriptor_push_u32_le(out : Array[Byte], word : UInt) -> Unit {
  out.push((word & 0xFFU).to_byte())
  out.push(((word >> 8) & 0xFFU).to_byte())
  out.push(((word >> 16) & 0xFFU).to_byte())
  out.push(((word >> 24) & 0xFFU).to_byte())
}

///|
fn MorphUniforms::descriptors_gpu_bytes(self : MorphUniforms) -> Bytes {
  let bytes : Array[Byte] = []
  for descriptor in self.descriptors {
    morph_descriptor_push_u32_le(bytes, descriptor.current_weights_offset)
    morph_descriptor_push_u32_le(bytes, descriptor.previous_weights_offset)
    morph_descriptor_push_u32_le(bytes, descriptor.targets_offset)
    morph_descriptor_push_u32_le(bytes, descriptor.vertex_count)
    morph_descriptor_push_u32_le(bytes, descriptor.weight_count)
  }
  Bytes::from_array(bytes)
}

///|
fn MorphUniforms::write_descriptors_gpu_buffer(
  self : MorphUniforms,
  device : @wgpu.Device,
  queue : @wgpu.Queue,
) -> Unit {
  if self.descriptors.is_empty() {
    self.descriptors.push(GpuMorphDescriptor::default())
  }
  let bytes = self.descriptors_gpu_bytes()
  let required_size = bytes.length().to_uint64()
  let buffer = match self.descriptors_gpu_buffer {
    Some(existing) if self.descriptors_gpu_capacity >= required_size => existing
    Some(existing) => {
      existing.release()
      let next = device.create_buffer(
        size=required_size,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_STORAGE | @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      )
      next.set_label("morph descriptors")
      self.descriptors_gpu_capacity = required_size
      self.gpu_revision += 1
      next
    }
    None => {
      let next = device.create_buffer(
        size=required_size,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_STORAGE | @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      )
      next.set_label("morph descriptors")
      self.descriptors_gpu_capacity = required_size
      self.gpu_revision += 1
      next
    }
  }
  queue.write_buffer(buffer, 0UL, bytes)
  self.descriptors_gpu_buffer = Some(buffer)
}

///|
fn MorphUniforms::ensure_gpu_buffers(
  self : MorphUniforms,
  device : @wgpu.Device,
  queue : @wgpu.Queue,
  required_size : UInt64,
) -> Unit {
  if self.gpu_capacity >= required_size &&
    self.current_gpu_buffer is Some(_) &&
    self.previous_gpu_buffer is Some(_) {
    return
  }
  let mut next_capacity = if self.gpu_capacity >= MORPH_WEIGHT_GPU_STRIDE_BYTES {
    self.gpu_capacity
  } else {
    MORPH_WEIGHT_GPU_STRIDE_BYTES
  }
  while next_capacity < required_size {
    next_capacity = next_capacity + next_capacity / 2UL
    let remainder = next_capacity % MORPH_WEIGHT_GPU_STRIDE_BYTES
    if remainder != 0UL {
      next_capacity = next_capacity +
        (MORPH_WEIGHT_GPU_STRIDE_BYTES - remainder)
    }
  }
  let usage = @wgpu.BufferUsage::from_u64(
    @wgpu.BUFFER_USAGE_STORAGE | @wgpu.BUFFER_USAGE_COPY_DST,
  )
  let current_buffer = device.create_buffer(size=next_capacity, usage~)
  current_buffer.set_label("morph current weights")
  let previous_buffer = device.create_buffer(size=next_capacity, usage~)
  previous_buffer.set_label("morph previous weights")
  let default_bytes = morph_weights_gpu_bytes(Array::make(64, 0.0F))
  queue.write_buffer(current_buffer, 0UL, default_bytes)
  queue.write_buffer(previous_buffer, 0UL, default_bytes)
  if self.current_gpu_buffer is Some(buffer) {
    buffer.release()
  }
  if self.previous_gpu_buffer is Some(buffer) {
    buffer.release()
  }
  self.current_gpu_buffer = Some(current_buffer)
  self.previous_gpu_buffer = Some(previous_buffer)
  self.gpu_capacity = next_capacity
  self.gpu_revision += 1
}

///|
pub fn MorphUniforms::prepare_gpu_buffers(
  self : MorphUniforms,
  render_device : @render_gpu.RenderDevice,
  render_queue : @render_gpu.RenderQueue,
) -> Unit {
  if self.current_buffer.is_empty() {
    return
  }
  let raw_size = self.current_buffer.length().to_uint64() * 4UL
  let remainder = raw_size % MORPH_WEIGHT_GPU_STRIDE_BYTES
  let required_size = if remainder == 0UL {
    raw_size
  } else {
    raw_size + (MORPH_WEIGHT_GPU_STRIDE_BYTES - remainder)
  }
  let device = render_device.wgpu_device()
  let queue = render_queue.wgpu_queue()
  self.ensure_gpu_buffers(device, queue, required_size)
  guard self.current_gpu_buffer is Some(current_buffer) else { return }
  guard self.previous_gpu_buffer is Some(previous_buffer) else { return }
  self.current_gpu_buffer = Some(previous_buffer)
  self.previous_gpu_buffer = Some(current_buffer)
  queue.write_buffer(
    previous_buffer,
    0UL,
    morph_weights_gpu_bytes(self.current_buffer),
  )
  self.gpu_revision += 1
  self.write_descriptors_gpu_buffer(device, queue)
}

///|
pub fn MorphUniforms::gpu_binding(
  self : MorphUniforms,
  targets : Array[@render_gpu.GpuMorphTargetBinding],
  descriptor_indices_by_weight_offset : Map[Int, UInt],
) -> @render_gpu.GpuMorphBinding? {
  guard self.current_gpu_buffer is Some(current_buffer) else { return None }
  guard self.previous_gpu_buffer is Some(previous_buffer) else { return None }
  guard self.descriptors_gpu_buffer is Some(descriptors_buffer) else {
    return None
  }
  Some(
    @render_gpu.new_gpu_morph_binding(
      current_buffer,
      previous_buffer,
      self.gpu_capacity,
      descriptors_buffer,
      self.descriptors_gpu_capacity,
      targets,
      descriptor_indices_by_weight_offset,
      self.gpu_revision,
    ),
  )
}

///|
pub fn ensure_morph_resources(world : @ecs.World) -> Unit {
  if world.get_resource(MorphIndices::resource()) is None {
    world.insert_resource(MorphIndices::resource(), MorphIndices::new())
  }
  if world.get_resource(MorphUniforms::resource()) is None {
    world.insert_resource(MorphUniforms::resource(), MorphUniforms::new())
  }
}

///|
pub fn morph_indices_mut_or_abort(
  world : @ecs.World,
) -> @ecs.ResourceMut[MorphIndices] {
  ensure_morph_resources(world)
  match world.get_resource_mut(MorphIndices::resource()) {
    Some(state) => state
    None => abort("Missing MorphIndices resource in render world")
  }
}

///|
pub fn morph_uniforms_mut_or_abort(
  world : @ecs.World,
) -> @ecs.ResourceMut[MorphUniforms] {
  ensure_morph_resources(world)
  match world.get_resource_mut(MorphUniforms::resource()) {
    Some(state) => state
    None => abort("Missing MorphUniforms resource in render world")
  }
}

///|
pub fn morph_indices_swap_and_reset(morph_indices_value : MorphIndices) -> Unit {
  morph_indices_value.prev = morph_indices_value.current
  morph_indices_value.current = Map([])
  morph_indices_value.current_entities = []
}

///|
fn morph_indices_entity_key(entity : @core.Entity) -> UInt64 {
  let hi = entity.id.reinterpret_as_uint().to_uint64()
  let lo = entity.generation.reinterpret_as_uint().to_uint64() & 0xFFFF_FFFFUL
  (hi << 32) | lo
}

///|
pub fn MorphIndices::morph_descriptor_index(
  self : MorphIndices,
  entity : @core.Entity,
) -> UInt? {
  self.descriptor_indices.get(morph_indices_entity_key(entity))
}

///|
pub fn MorphIndices::track_current_entity(
  self : MorphIndices,
  entity : @core.Entity,
) -> UInt {
  let key = morph_indices_entity_key(entity)
  self.current_entities.push(entity)
  match self.descriptor_indices.get(key) {
    Some(index) => index
    None => {
      let index = match self.descriptor_free_list.pop() {
        Some(free_index) => free_index
        None => {
          let next = self.next_descriptor_index
          self.next_descriptor_index += 1U
          next
        }
      }
      self.descriptor_indices.set(key, index)
      index
    }
  }
}

///|
pub fn MorphIndices::sweep_descriptor_indices(self : MorphIndices) -> Unit {
  let live : @hashset.HashSet[UInt64] = HashSet([])
  for entity in self.current_entities {
    live.add(morph_indices_entity_key(entity))
  }
  let stale : Array[UInt64] = []
  for entry in self.descriptor_indices.iter() {
    let (key, _) = entry
    if !live.contains(key) {
      stale.push(key)
    }
  }
  for key in stale {
    let index = self.descriptor_indices.get(key)
    self.descriptor_indices.remove(key)
    if index is Some(index) {
      self.descriptor_free_list.push(index)
    }
  }
}

///|
pub fn MorphIndices::current_entities(
  self : MorphIndices,
) -> Array[@core.Entity] {
  self.current_entities
}

///|
pub fn MorphIndices::descriptor_index_for_key(
  self : MorphIndices,
  key : UInt64,
) -> UInt? {
  self.descriptor_indices.get(key)
}

///|
pub fn MorphIndices::descriptor_indices_by_weight_offset(
  self : MorphIndices,
) -> Map[Int, UInt] {
  let result : Map[Int, UInt] = Map([])
  for entry in self.current.iter() {
    let (entity_key, weight_offset) = entry
    if self.descriptor_indices.get(entity_key) is Some(descriptor_index) {
      result.set(weight_offset.reinterpret_as_int(), descriptor_index)
    }
  }
  result
}

///|
pub fn MorphUniforms::set_descriptor(
  self : MorphUniforms,
  index : UInt,
  descriptor : GpuMorphDescriptor,
) -> Unit {
  let i = index.reinterpret_as_int()
  while self.descriptors.length() <= i {
    self.descriptors.push(GpuMorphDescriptor::default())
  }
  self.descriptors[i] = descriptor
}

///|
pub fn morph_uniforms_swap_and_reset(
  morph_uniforms_value : MorphUniforms,
) -> Unit {
  morph_uniforms_value.prev_buffer = morph_uniforms_value.current_buffer
  morph_uniforms_value.current_buffer = []
}

///|
pub struct Render3dMorphState {
  weights : Array[Float]
  normalized : Bool
}

///|
pub fn Render3dMorphState::Render3dMorphState() -> Render3dMorphState {
  { weights: [], normalized: true, }
}

///|
pub fn render3d_morph_state(weights : Array[Float]) -> Render3dMorphState {
  let normalized_weights = render3d_normalize_morph_weights(weights)
  { normalized: true, weights: normalized_weights, }
}

///|
pub fn render3d_morph_weights_all_zero(weights : Array[Float]) -> Bool {
  for weight in weights {
    if weight != 0.0F {
      return false
    }
  }
  true
}

///|
pub fn render3d_normalize_morph_weights(weights : Array[Float]) -> Array[Float] {
  let normalized : Array[Float] = []
  let mut sum = 0.0F
  for weight in weights {
    let safe = if weight < 0.0F { 0.0F } else { weight }
    normalized.push(safe)
    sum = sum + safe
  }
  if sum <= 0.0F {
    return normalized
  }
  for index in 0..<normalized.length() {
    normalized[index] = normalized[index] / sum
  }
  normalized
}

///|
pub fn render3d_morph_non_zero_weight_count(weights : Array[Float]) -> Int {
  let mut count = 0
  for weight in weights {
    if weight != 0.0F {
      count = count + 1
    }
  }
  count
}

///|
pub fn Render3dMorphState::weights(self : Render3dMorphState) -> Array[Float] {
  self.weights
}

///|
pub extend MorphIndices with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend MorphUniforms with @Milky2018/mgstudio/app.Resource::{resource}
