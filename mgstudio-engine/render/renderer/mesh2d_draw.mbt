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
const MESH2D_VERTEX_STRIDE_BYTES : UInt64 = 36UL

///|
const MESH2D_DEFAULT_VERTEX_SHADER_PATH : String = "sprite_render/mesh2d/mesh2d.wgsl"

///|
const MESH2D_COLOR_MATERIAL_SHADER_PATH : String = "sprite_render/mesh2d/color_material.wgsl"

///|
const MESH2D_WIREFRAME_SHADER_PATH : String = "sprite_render/mesh2d/wireframe2d.wgsl"

///|
const MESH2D_ALPHA_MODE_KIND_OPAQUE : Int = 0

///|
const MESH2D_ALPHA_MODE_KIND_BLEND : Int = 2

///|
const MESH2D_PER_OBJECT_BUFFER_BATCH_SIZE : Int = 128

///|
const MESH2D_PER_OBJECT_BUFFER_BATCH_SIZE_U64 : UInt64 = 128UL

///|
pub struct Mesh2dGpuResources {
  state : Ref[Mesh2dGpuResourcesState]
}

///|
struct Mesh2dGpuResourcesState {
  mut mesh_pipeline_layout : @wgpu.PipelineLayout?
  mut mesh2d_view_bgl : @wgpu.BindGroupLayout?
  mut mesh2d_mesh_bgl : @wgpu.BindGroupLayout?
  mut mesh2d_material_bgl : @wgpu.BindGroupLayout?
  mut mesh2d_view_buf : @wgpu.Buffer?
  mut mesh2d_globals_buf : @wgpu.Buffer?
  mut mesh2d_view_bg : @wgpu.BindGroup?
  mut mesh2d_instance_buf : @wgpu.Buffer?
  mut mesh2d_instance_bg : @wgpu.BindGroup?
  mut mesh2d_instance_capacity : UInt64
  mut mesh2d_instance_used : Int
  mut mesh2d_batch_active : Bool
  mut mesh2d_batch_mesh_id : Int
  mut mesh2d_batch_alpha_mode_kind : Int
  mut mesh2d_batch_wireframe : Bool
  mut mesh2d_batch_vertex_shader_path : String
  mut mesh2d_batch_fragment_shader_path : String
  mut mesh2d_batch_pipeline_cache_key : String
  mut mesh2d_batch_material_hash : UInt64
  mut mesh2d_batch_material_key : Array[HostMaterial2dBinding]
  mut mesh2d_batch_uniform_base_offset : Int
  mut mesh2d_batch_instance_count : UInt
  mut mesh2d_batch_pipeline : @wgpu.RenderPipeline?
  mut mesh2d_batch_material_bg : @wgpu.BindGroup?
  mesh2d_material_layout_cache : Array[Mesh2dMaterialLayoutCacheEntry]
  mesh2d_material_layout_cache_index : Map[UInt64, Array[Int]]
  mesh2d_material_bg_cache : Array[Mesh2dMaterialBindGroupCacheEntry]
  mesh2d_material_bg_cache_index : Map[UInt64, Array[Int]]
}

///|
fn Mesh2dGpuResources::new() -> Mesh2dGpuResources {
  {
    state: Ref({
      mesh_pipeline_layout: None,
      mesh2d_view_bgl: None,
      mesh2d_mesh_bgl: None,
      mesh2d_material_bgl: None,
      mesh2d_view_buf: None,
      mesh2d_globals_buf: None,
      mesh2d_view_bg: None,
      mesh2d_instance_buf: None,
      mesh2d_instance_bg: None,
      mesh2d_instance_capacity: 0UL,
      mesh2d_instance_used: 0,
      mesh2d_batch_active: false,
      mesh2d_batch_mesh_id: -1,
      mesh2d_batch_alpha_mode_kind: MESH2D_ALPHA_MODE_KIND_OPAQUE,
      mesh2d_batch_wireframe: false,
      mesh2d_batch_vertex_shader_path: "",
      mesh2d_batch_fragment_shader_path: "",
      mesh2d_batch_pipeline_cache_key: "",
      mesh2d_batch_material_hash: 0UL,
      mesh2d_batch_material_key: [],
      mesh2d_batch_uniform_base_offset: 0,
      mesh2d_batch_instance_count: 0U,
      mesh2d_batch_pipeline: None,
      mesh2d_batch_material_bg: None,
      mesh2d_material_layout_cache: [],
      mesh2d_material_layout_cache_index: Map([]),
      mesh2d_material_bg_cache: [],
      mesh2d_material_bg_cache_index: Map([]),
    }),
  }
}

///|
fn Mesh2dGpuResources::release(self : Mesh2dGpuResources) -> Unit {
  let state = self.state.val
  if state.mesh2d_instance_bg is Some(value) {
    value.release()
  }
  if state.mesh2d_view_bg is Some(value) {
    value.release()
  }
  for entry in state.mesh2d_material_bg_cache {
    entry.release()
  }
  for entry in state.mesh2d_material_layout_cache {
    entry.pipeline_layout.release()
    entry.bind_group_layout.release()
  }
  if state.mesh_pipeline_layout is Some(value) {
    value.release()
  }
  if state.mesh2d_view_bgl is Some(value) {
    value.release()
  }
  if state.mesh2d_mesh_bgl is Some(value) {
    value.release()
  }
  if state.mesh2d_material_bgl is Some(value) {
    value.release()
  }
  if state.mesh2d_view_buf is Some(value) {
    value.release()
  }
  if state.mesh2d_globals_buf is Some(value) {
    value.release()
  }
  if state.mesh2d_instance_buf is Some(value) {
    value.release()
  }
}

///|
let mesh2d_gpu_resources_resource_key : @ecs.ResourceKey[Mesh2dGpuResources] = @ecs.register_resource(
  debug_name="mgstudio_sprite_render::Mesh2dGpuResources",
  finalizer=fn(resources : Mesh2dGpuResources) { resources.release() },
)

///|
pub fn init_mesh2d_gpu_resources(world : @ecs.World) -> Unit {
  if world.get_resource(mesh2d_gpu_resources_resource_key) is None {
    world.insert_resource(
      mesh2d_gpu_resources_resource_key,
      Mesh2dGpuResources::new(),
    )
  }
}

///|
fn mesh2d_gpu_resources_for_world(world : @ecs.World) -> Mesh2dGpuResources? {
  world.get_resource(mesh2d_gpu_resources_resource_key)
}

///|
fn attach_mesh2d_gpu_resources(
  frame : GpuFrameState,
  resources : Mesh2dGpuResources,
) -> Unit {
  if frame.mesh2d_resources is None {
    resources.state.val.mesh2d_instance_used = 0
    mesh2d_reset_pending_batch(resources)
  }
  frame.mesh2d_resources = Some(resources)
}

///|
fn host_material2d_u32le_pack(xs : Array[UInt]) -> Bytes {
  let len = xs.length()
  Bytes::makei(len * 4, i => {
    let word = xs[i / 4]
    let shift = i % 4 * 8
    ((word >> shift) & 0xFFU).reinterpret_as_int().to_byte()
  })
}

///|
fn host_material2d_f32le_pack(xs : Array[Float]) -> Bytes {
  host_material2d_u32le_pack(xs.map(f32_bits))
}

///|
pub(all) enum HostMaterial2dBindingValue {
  Uniform(Bytes)
  Texture(
    Int,
    HostMaterial2dTextureSampleType,
    HostMaterial2dTextureViewDimension
  )
  Sampler(Int)
}

///|
pub(all) enum HostMaterial2dTextureSampleType {
  Float
  UInt
} derive(Eq, Debug)

///|
pub(all) enum HostMaterial2dTextureViewDimension {
  D2
  D2Array
} derive(Eq, Debug)

///|
pub(all) struct HostMaterial2dBinding {
  binding : UInt
  value : HostMaterial2dBindingValue
}

///|
pub fn HostMaterial2dBinding::uniform(
  binding : UInt,
  bytes : Bytes,
) -> HostMaterial2dBinding {
  { binding, value: Uniform(bytes), }
}

///|
pub fn HostMaterial2dBinding::texture(
  binding : UInt,
  texture_id : Int,
  sample_type? : HostMaterial2dTextureSampleType = Float,
  view_dimension? : HostMaterial2dTextureViewDimension = D2,
) -> HostMaterial2dBinding {
  { binding, value: Texture(texture_id, sample_type, view_dimension), }
}

///|
pub fn HostMaterial2dBinding::sampler(
  binding : UInt,
  texture_id : Int,
) -> HostMaterial2dBinding {
  { binding, value: Sampler(texture_id), }
}

///|
pub struct HostMaterial2dBindGroup {
  bindings : Array[HostMaterial2dBinding]
}

///|
pub fn HostMaterial2dBindGroup::new(
  bindings : Array[HostMaterial2dBinding],
) -> HostMaterial2dBindGroup {
  let normalized = bindings.copy()
  normalized.sort_by(fn(a, b) {
    if a.binding < b.binding {
      -1
    } else if a.binding > b.binding {
      1
    } else {
      0
    }
  })
  for i in 1..<normalized.length() {
    if normalized[i - 1].binding == normalized[i].binding {
      abort(
        "duplicate HostMaterial2d bind-group binding \{normalized[i].binding.to_string()}",
      )
    }
  }
  { bindings: normalized, }
}

///|
pub fn HostMaterial2dBindGroup::HostMaterial2dBindGroup() -> HostMaterial2dBindGroup {
  HostMaterial2dBindGroup::new([])
}

///|
fn host_material2d_wireframe_bind_group(
  color_r : Float,
  color_g : Float,
  color_b : Float,
  color_a : Float,
) -> HostMaterial2dBindGroup {
  HostMaterial2dBindGroup::new([
    HostMaterial2dBinding::uniform(
      0U,
      host_material2d_f32le_pack([color_r, color_g, color_b, color_a]),
    ),
  ])
}

///|
fn mesh2d_align_up(value : UInt64, alignment : UInt64) -> UInt64 {
  if alignment == 0UL {
    return value
  }
  let remainder = value % alignment
  if remainder == 0UL {
    value
  } else {
    value + alignment - remainder
  }
}

///|
fn mesh2d_vertex_attribute_descriptor(
  attribute : @mesh.MeshVertexAttribute,
  shader_location : Int,
) -> @mesh.VertexAttributeDescriptor {
  @mesh.VertexAttributeDescriptor::new(
    shader_location~,
    id=attribute.id(),
    name=attribute.name(),
  )
}

///|
fn mesh2d_default_mesh_vertex_buffer_layout() -> @mesh.MeshVertexBufferLayout {
  @mesh.MeshVertexBufferLayout::new(
    attribute_ids=[
      @mesh.MeshVertexAttribute::position().id(),
      @mesh.MeshVertexAttribute::uv_0().id(),
      @mesh.MeshVertexAttribute::color().id(),
    ],
    layout=@mesh.VertexBufferLayout::new(
      array_stride=MESH2D_VERTEX_STRIDE_BYTES.to_int(),
      step_mode=Vertex,
      attributes=[
        @mesh.VertexAttribute::new(
          offset=0,
          format=Float32x3,
          shader_location=0,
        ),
        @mesh.VertexAttribute::new(
          offset=12,
          format=Float32x2,
          shader_location=2,
        ),
        @mesh.VertexAttribute::new(
          offset=20,
          format=Float32x4,
          shader_location=4,
        ),
      ],
    ),
  )
}

///|
fn mesh2d_material_vertex_attribute_descriptors(
  layout : @mesh.MeshVertexBufferLayout,
) -> Array[@mesh.VertexAttributeDescriptor] {
  let descriptors : Array[@mesh.VertexAttributeDescriptor] = []
  if layout.contains(@mesh.MeshVertexAttribute::position().id()) {
    descriptors.push(
      mesh2d_vertex_attribute_descriptor(
        @mesh.MeshVertexAttribute::position(),
        0,
      ),
    )
  }
  if layout.contains(@mesh.MeshVertexAttribute::normal().id()) {
    descriptors.push(
      mesh2d_vertex_attribute_descriptor(@mesh.MeshVertexAttribute::normal(), 1),
    )
  }
  if layout.contains(@mesh.MeshVertexAttribute::uv_0().id()) {
    descriptors.push(
      mesh2d_vertex_attribute_descriptor(@mesh.MeshVertexAttribute::uv_0(), 2),
    )
  }
  if layout.contains(@mesh.MeshVertexAttribute::tangent().id()) {
    descriptors.push(
      mesh2d_vertex_attribute_descriptor(
        @mesh.MeshVertexAttribute::tangent(),
        3,
      ),
    )
  }
  if layout.contains(@mesh.MeshVertexAttribute::color().id()) {
    descriptors.push(
      mesh2d_vertex_attribute_descriptor(@mesh.MeshVertexAttribute::color(), 4),
    )
  }
  descriptors
}

///|
fn mesh2d_material_vertex_buffer_layout(
  layout : @mesh.MeshVertexBufferLayout,
) -> @mesh.VertexBufferLayout? {
  Some(layout.get_layout(mesh2d_material_vertex_attribute_descriptors(layout))) catch {
    _ => None
  }
}

///|
test "mesh2d material vertex layout follows Bevy attribute descriptors" {
  let mesh_layout = @mesh.MeshVertexBufferLayout::new(
    attribute_ids=[
      @mesh.MeshVertexAttribute::position().id(),
      @mesh.MeshVertexAttribute::uv_0().id(),
    ],
    layout=@mesh.VertexBufferLayout::new(array_stride=20, step_mode=Vertex, attributes=[
      @mesh.VertexAttribute::new(offset=0, format=Float32x3, shader_location=0),
      @mesh.VertexAttribute::new(offset=12, format=Float32x2, shader_location=1),
    ]),
  )
  let vertex_layout = mesh2d_material_vertex_buffer_layout(mesh_layout).unwrap()
  debug_inspect(vertex_layout.array_stride, content="20")
  debug_inspect(vertex_layout.attributes.length(), content="2")
  debug_inspect(vertex_layout.attributes[0].shader_location, content="0")
  debug_inspect(vertex_layout.attributes[1].shader_location, content="2")
}

///|
test "mesh2d material vertex layout enables colors only when present" {
  let mesh_layout = mesh2d_default_mesh_vertex_buffer_layout()
  let vertex_layout = mesh2d_material_vertex_buffer_layout(mesh_layout).unwrap()
  debug_inspect(vertex_layout.attributes.length(), content="3")
  debug_inspect(vertex_layout.attributes[2].shader_location, content="4")
}

///|
test "mesh2d material bind group cache separates layout from data" {
  let base = HostMaterial2dBindGroup::new([
    HostMaterial2dBinding::uniform(0U, host_material2d_f32le_pack([1.0F])),
    HostMaterial2dBinding::texture(1U, 7),
    HostMaterial2dBinding::sampler(2U, 7),
  ])
  let different_uniform = HostMaterial2dBindGroup::new([
    HostMaterial2dBinding::uniform(0U, host_material2d_f32le_pack([2.0F])),
    HostMaterial2dBinding::texture(1U, 7),
    HostMaterial2dBinding::sampler(2U, 7),
  ])
  let different_layout = HostMaterial2dBindGroup::new([
    HostMaterial2dBinding::uniform(0U, host_material2d_f32le_pack([1.0F])),
    HostMaterial2dBinding::texture(1U, 7, sample_type=UInt),
    HostMaterial2dBinding::sampler(2U, 7),
  ])
  debug_inspect(
    host_material2d_bind_group_layout_key(base) ==
    host_material2d_bind_group_layout_key(different_uniform),
    content="true",
  )
  debug_inspect(
    host_material2d_bind_group_hash(base) ==
    host_material2d_bind_group_hash(different_uniform),
    content="false",
  )
  debug_inspect(
    host_material2d_bind_group_layout_key(base) ==
    host_material2d_bind_group_layout_key(different_layout),
    content="false",
  )
}

///|
fn ensure_mesh2d_instance_uniform_binding(
  mesh2d_resources : Mesh2dGpuResources,
  backend : RenderContext,
  required_size : UInt64,
) -> (@wgpu.Buffer, @wgpu.BindGroup)? {
  guard mesh2d_resources.state.val.mesh2d_mesh_bgl is Some(bgl) else {
    return None
  }
  if mesh2d_resources.state.val.mesh2d_instance_buf is Some(uniform_buf) &&
    mesh2d_resources.state.val.mesh2d_instance_bg is Some(uniform_bg) &&
    mesh2d_resources.state.val.mesh2d_instance_capacity >= required_size {
    return Some((uniform_buf, uniform_bg))
  }
  let mut next_capacity = if mesh2d_resources.state.val.mesh2d_instance_capacity >
    0UL {
    mesh2d_resources.state.val.mesh2d_instance_capacity
  } else {
    mesh2d_align_up(
      MESH2D_UNIFORM_DYNAMIC_STRIDE_BYTES * 1024UL,
      MESH2D_UNIFORM_DYNAMIC_STRIDE_BYTES,
    )
  }
  while next_capacity < required_size {
    next_capacity = next_capacity * 2UL
  }
  let usage = bu(@wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST)
  let uniform_buf = backend.device.create_buffer(size=next_capacity, usage~)
  let builder = @wgpu.BindGroupBuilder::new(max_entries=1UL)
  let ok = builder.add_buffer(
    0U,
    uniform_buf,
    size=MESH2D_UNIFORM_STRIDE_BYTES * MESH2D_PER_OBJECT_BUFFER_BATCH_SIZE_U64,
  )
  if !ok {
    builder.free()
    return None
  }
  let uniform_bg = builder.finish(
    backend.device,
    bgl,
    label="mgstudio_mesh2d_instance_uniform_bg",
  )
  mesh2d_resources.state.val.mesh2d_instance_buf = Some(uniform_buf)
  mesh2d_resources.state.val.mesh2d_instance_bg = Some(uniform_bg)
  mesh2d_resources.state.val.mesh2d_instance_capacity = next_capacity
  Some((uniform_buf, uniform_bg))
}

///|
fn mesh2d_vertex_shader_path_or_default(path : String?) -> String {
  match path {
    Some(value) => value
    None => MESH2D_DEFAULT_VERTEX_SHADER_PATH
  }
}

///|
fn mesh2d_fragment_shader_path_or_default(path : String?) -> String {
  match path {
    Some(value) => value
    None => MESH2D_COLOR_MATERIAL_SHADER_PATH
  }
}

///|
fn host_material2d_binding_layout_kind_key(
  value : HostMaterial2dBindingValue,
) -> Int {
  match value {
    Uniform(_) => 1
    Texture(_, Float, D2) => 2
    Texture(_, Float, D2Array) => 4
    Texture(_, UInt, D2) => 5
    Texture(_, UInt, D2Array) => 6
    Sampler(_) => 3
  }
}

///|
fn host_material2d_layout_signature(
  bind_group : HostMaterial2dBindGroup,
) -> Array[(UInt, Int)] {
  let signature : Array[(UInt, Int)] = []
  for binding in bind_group.bindings {
    signature.push(
      (binding.binding, host_material2d_binding_layout_kind_key(binding.value)),
    )
  }
  signature
}

///|
fn host_material2d_layout_signature_eq(
  lhs : Array[(UInt, Int)],
  rhs : Array[(UInt, Int)],
) -> Bool {
  if lhs.length() != rhs.length() {
    return false
  }
  for i in 0..<lhs.length() {
    if lhs[i] != rhs[i] {
      return false
    }
  }
  true
}

///|
fn host_material2d_layout_signature_key(
  signature : Array[(UInt, Int)],
) -> String {
  let mut data = ""
  for i in 0..<signature.length() {
    let binding = signature[i]
    if i > 0 {
      data = "\{data};"
    }
    data = "\{data}\{binding.0.to_string()}:\{binding.1.to_string()}"
  }
  data
}

///|
fn host_material2d_bind_group_layout_key(
  bind_group : HostMaterial2dBindGroup,
) -> String {
  host_material2d_layout_signature_key(
    host_material2d_layout_signature(bind_group),
  )
}

///|
fn mesh2d_cache_hash_mix(hash : UInt64, word : UInt64) -> UInt64 {
  hash * 11400714819323198485UL + word + 0x9E3779B97F4A7C15UL
}

///|
fn host_material2d_layout_signature_hash(
  signature : Array[(UInt, Int)],
) -> UInt64 {
  let mut hash = 1469598103934665603UL
  for entry in signature {
    let (binding, kind) = entry
    hash = mesh2d_cache_hash_mix(hash, binding.to_uint64())
    hash = mesh2d_cache_hash_mix(hash, kind.reinterpret_as_uint().to_uint64())
  }
  hash
}

///|
fn host_material2d_bind_group_hash(
  bind_group : HostMaterial2dBindGroup,
) -> UInt64 {
  let mut hash = 1469598103934665603UL
  for binding in bind_group.bindings {
    hash = mesh2d_cache_hash_mix(hash, binding.binding.to_uint64())
    match binding.value {
      Uniform(bytes) => {
        hash = mesh2d_cache_hash_mix(hash, 1UL)
        hash = mesh2d_cache_hash_mix(hash, bytes.length().to_uint64())
        for byte in bytes {
          hash = mesh2d_cache_hash_mix(hash, byte.to_uint64())
        }
      }
      Texture(texture_id, sample_type, view_dimension) => {
        hash = mesh2d_cache_hash_mix(hash, 2UL)
        hash = mesh2d_cache_hash_mix(
          hash,
          texture_id.reinterpret_as_uint().to_uint64(),
        )
        hash = mesh2d_cache_hash_mix(
          hash,
          host_material2d_texture_sample_type_key(sample_type),
        )
        hash = mesh2d_cache_hash_mix(
          hash,
          host_material2d_texture_view_dimension_key(view_dimension),
        )
      }
      Sampler(texture_id) => {
        hash = mesh2d_cache_hash_mix(hash, 3UL)
        hash = mesh2d_cache_hash_mix(
          hash,
          texture_id.reinterpret_as_uint().to_uint64(),
        )
      }
    }
  }
  hash
}

///|
fn host_material2d_texture_sample_type_key(
  sample_type : HostMaterial2dTextureSampleType,
) -> UInt64 {
  match sample_type {
    Float => 1UL
    UInt => 2UL
  }
}

///|
fn host_material2d_texture_view_dimension_key(
  view_dimension : HostMaterial2dTextureViewDimension,
) -> UInt64 {
  match view_dimension {
    D2 => 1UL
    D2Array => 2UL
  }
}

///|
fn bytes_eq(lhs : Bytes, rhs : Bytes) -> Bool {
  if lhs.length() != rhs.length() {
    return false
  }
  for i in 0..<lhs.length() {
    if lhs[i] != rhs[i] {
      return false
    }
  }
  true
}

///|
fn host_material2d_binding_value_eq(
  lhs : HostMaterial2dBindingValue,
  rhs : HostMaterial2dBindingValue,
) -> Bool {
  match (lhs, rhs) {
    (Uniform(lhs), Uniform(rhs)) => bytes_eq(lhs, rhs)
    (
      Texture(lhs, lhs_sample, lhs_dimension),
      Texture(rhs, rhs_sample, rhs_dimension),
    ) =>
      lhs == rhs && lhs_sample == rhs_sample && lhs_dimension == rhs_dimension
    (Sampler(lhs), Sampler(rhs)) => lhs == rhs
    _ => false
  }
}

///|
fn host_material2d_bind_group_key_eq(
  cached : Array[HostMaterial2dBinding],
  bind_group : HostMaterial2dBindGroup,
) -> Bool {
  if cached.length() != bind_group.bindings.length() {
    return false
  }
  for i in 0..<cached.length() {
    let lhs = cached[i]
    let rhs = bind_group.bindings[i]
    if lhs.binding != rhs.binding ||
      !host_material2d_binding_value_eq(lhs.value, rhs.value) {
      return false
    }
  }
  true
}

///|
fn host_material2d_bind_group_cache_key(
  bind_group : HostMaterial2dBindGroup,
) -> Array[HostMaterial2dBinding] {
  let cloned : Array[HostMaterial2dBinding] = []
  for binding in bind_group.bindings {
    let cloned_value = match binding.value {
      Uniform(bytes) => Uniform(bytes)
      Texture(texture_id, sample_type, view_dimension) =>
        Texture(texture_id, sample_type, view_dimension)
      Sampler(texture_id) => Sampler(texture_id)
    }
    cloned.push({ binding: binding.binding, value: cloned_value, })
  }
  cloned
}

///|
fn host_material2d_cached_uniform_bytes(
  bindings : Array[HostMaterial2dBinding],
  binding_index : UInt,
) -> Bytes? {
  for binding in bindings {
    if binding.binding != binding_index {
      continue
    }
    match binding.value {
      Uniform(bytes) => return Some(bytes)
      _ => return None
    }
  }
  None
}

///|
fn host_material2d_default_layout_signature() -> Array[(UInt, Int)] {
  [(0U, 1), (1U, 2), (2U, 3)]
}

///|
fn host_material2d_layout_signature_with_immediates(
  bind_group : HostMaterial2dBindGroup,
  immediate_size : UInt,
) -> Array[(UInt, Int)] {
  let signature = host_material2d_layout_signature(bind_group)
  if immediate_size > 0U {
    signature.push((0xffffffffU, immediate_size.reinterpret_as_int()))
  }
  signature
}

///|
fn ensure_mesh2d_resources(
  mesh2d_resources : Mesh2dGpuResources,
  backend : RenderContext,
) -> Unit raise RenderContextError {
  if mesh2d_resources.state.val.mesh_pipeline_layout is None {
    let view_stage = ss(@wgpu.SHADER_STAGE_VERTEX | @wgpu.SHADER_STAGE_FRAGMENT)
    let fragment_stage = ss(@wgpu.SHADER_STAGE_FRAGMENT)
    let view_builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=4UL)
    let view_ok = view_builder.add_buffer(
        0U,
        view_stage,
        @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
        has_dynamic_offset=true,
      ) &&
      view_builder.add_buffer(1U, view_stage, @wgpu.BUFFER_BINDING_TYPE_UNIFORM) &&
      view_builder.add_texture(
        2U,
        fragment_stage,
        @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT,
        @wgpu.TEXTURE_VIEW_DIMENSION_3D,
      ) &&
      view_builder.add_sampler(
        3U,
        fragment_stage,
        @wgpu.SAMPLER_BINDING_TYPE_FILTERING,
      )
    if !view_ok {
      view_builder.free()
      fatal("wgpu: failed to build mesh2d view bind group layout")
    }
    let bgl_view = view_builder.finish(
      backend.device,
      label="mgstudio_mesh2d_view_bind_group_layout",
    )
    let mesh_builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=1UL)
    let mesh_ok = mesh_builder.add_buffer(
      0U,
      view_stage,
      @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
      has_dynamic_offset=true,
    )
    if !mesh_ok {
      mesh_builder.free()
      fatal("wgpu: failed to build mesh2d bind group layout")
    }
    let bgl_mesh = mesh_builder.finish(
      backend.device,
      label="mgstudio_mesh2d_mesh_bind_group_layout",
    )
    let material_builder = @wgpu.BindGroupLayoutBuilder::new(max_entries=3UL)
    let material_ok = material_builder.add_buffer(
        0U,
        fragment_stage,
        @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
      ) &&
      material_builder.add_texture(
        1U,
        fragment_stage,
        @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT,
        @wgpu.TEXTURE_VIEW_DIMENSION_2D,
      ) &&
      material_builder.add_sampler(
        2U,
        fragment_stage,
        @wgpu.SAMPLER_BINDING_TYPE_FILTERING,
      )
    if !material_ok {
      material_builder.free()
      fatal("wgpu: failed to build mesh2d material bind group layout")
    }
    let bgl_material = material_builder.finish(
      backend.device,
      label="mgstudio_mesh2d_material_bind_group_layout",
    )
    let pipeline_layout = create_pipeline_layout_3(
      backend.device,
      bgl_view,
      bgl_mesh,
      bgl_material,
    )
    pipeline_layout.set_label("mgstudio_mesh2d_pipeline_layout")
    let view_buf = backend.device.create_buffer(
      size=MESH2D_VIEW_BUFFER_SIZE,
      usage=bu(@wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST),
    )
    let globals_buf = backend.device.create_buffer(
      size=MESH2D_GLOBALS_BUFFER_SIZE,
      usage=bu(@wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST),
    )
    let lut_texture = backend.device.create_texture_u32(
      1U,
      1U,
      1U,
      @wgpu.TextureUsage::from_u64(
        @wgpu.TEXTURE_USAGE_TEXTURE_BINDING | @wgpu.TEXTURE_USAGE_COPY_DST,
      ),
      @wgpu.TextureDimension::from_u32(@wgpu.TEXTURE_DIMENSION_3D),
      tf(@wgpu.TEXTURE_FORMAT_RGBA8_UNORM),
    )
    let lut_view = lut_texture.create_view_u32(
      tf(@wgpu.TEXTURE_FORMAT_RGBA8_UNORM),
      @wgpu.TEXTURE_VIEW_DIMENSION_3D,
      @wgpu.TEXTURE_ASPECT_ALL,
      0U,
      1U,
      0U,
      1U,
    )
    let lut_sampler = backend.device.create_sampler_linear_clamp()
    let view_bg_builder = @wgpu.BindGroupBuilder::new(max_entries=4UL)
    let view_bg_ok = view_bg_builder.add_buffer(
        0U,
        view_buf,
        size=MESH2D_VIEW_BUFFER_SIZE,
      ) &&
      view_bg_builder.add_buffer(1U, globals_buf) &&
      view_bg_builder.add_texture_view(2U, lut_view) &&
      view_bg_builder.add_sampler(3U, lut_sampler)
    if !view_bg_ok {
      view_bg_builder.free()
      fatal("wgpu: failed to build mesh2d view bind group")
    }
    let view_bg = view_bg_builder.finish(
      backend.device,
      bgl_view,
      label="mgstudio_mesh2d_view_bind_group",
    )
    mesh2d_resources.state.val.mesh2d_view_bgl = Some(bgl_view)
    mesh2d_resources.state.val.mesh2d_mesh_bgl = Some(bgl_mesh)
    mesh2d_resources.state.val.mesh2d_material_bgl = Some(bgl_material)
    mesh2d_resources.state.val.mesh_pipeline_layout = Some(pipeline_layout)
    mesh2d_resources.state.val.mesh2d_view_buf = Some(view_buf)
    mesh2d_resources.state.val.mesh2d_globals_buf = Some(globals_buf)
    mesh2d_resources.state.val.mesh2d_view_bg = Some(view_bg)
    lut_view.release()
    lut_texture.release()
    lut_sampler.release()
    mesh2d_resources.state.val.mesh2d_instance_buf = None
    mesh2d_resources.state.val.mesh2d_instance_bg = None
    mesh2d_resources.state.val.mesh2d_instance_capacity = 0UL
    mesh2d_resources.state.val.mesh2d_instance_used = 0
    mesh2d_reset_pending_batch(mesh2d_resources)
    mesh2d_resources.state.val.mesh2d_material_layout_cache.clear()
    mesh2d_resources.state.val.mesh2d_material_layout_cache_index.clear()
    mesh2d_resources.state.val.mesh2d_material_bg_cache.clear()
    mesh2d_resources.state.val.mesh2d_material_bg_cache_index.clear()
    if ensure_mesh2d_instance_uniform_binding(
        mesh2d_resources,
        backend,
        MESH2D_UNIFORM_DYNAMIC_STRIDE_BYTES,
      )
      is None {
      fatal("wgpu: failed to initialize mesh2d uniform bind group")
    }
  }
}

///|
fn mesh2d_material_layout_from_cache(
  mesh2d_resources : Mesh2dGpuResources,
  layout_key : Array[(UInt, Int)],
) -> (@wgpu.BindGroupLayout, @wgpu.PipelineLayout)? {
  if host_material2d_layout_signature_eq(
      layout_key,
      host_material2d_default_layout_signature(),
    ) {
    guard mesh2d_resources.state.val.mesh2d_material_bgl is Some(material_bgl) else {
      return None
    }
    guard mesh2d_resources.state.val.mesh_pipeline_layout
      is Some(pipeline_layout) else {
      return None
    }
    return Some((material_bgl, pipeline_layout))
  }
  let signature_hash = host_material2d_layout_signature_hash(layout_key)
  match
    mesh2d_resources.state.val.mesh2d_material_layout_cache_index.get(
      signature_hash,
    ) {
    Some(indices) =>
      for index in indices {
        if index < 0 ||
          index >=
          mesh2d_resources.state.val.mesh2d_material_layout_cache.length() {
          continue
        }
        let entry = mesh2d_resources.state.val.mesh2d_material_layout_cache[index]
        if host_material2d_layout_signature_eq(entry.key, layout_key) {
          return Some((entry.bind_group_layout, entry.pipeline_layout))
        }
      }
    None => ()
  }
  None
}

///|
fn mesh2d_material_layout_cache_insert_index(
  mesh2d_resources : Mesh2dGpuResources,
  layout_signature : Array[(UInt, Int)],
  cache_index : Int,
) -> Unit {
  let signature_hash = host_material2d_layout_signature_hash(layout_signature)
  match
    mesh2d_resources.state.val.mesh2d_material_layout_cache_index.get(
      signature_hash,
    ) {
    Some(indices) => {
      indices.push(cache_index)
      mesh2d_resources.state.val.mesh2d_material_layout_cache_index.set(
        signature_hash, indices,
      )
    }
    None =>
      mesh2d_resources.state.val.mesh2d_material_layout_cache_index.set(
        signature_hash,
        [cache_index],
      )
  }
}

///|
fn mesh2d_material_layout_for_bind_group(
  mesh2d_resources : Mesh2dGpuResources,
  backend : RenderContext,
  bind_group : HostMaterial2dBindGroup,
  immediate_size? : UInt = 0U,
) -> (@wgpu.BindGroupLayout, @wgpu.PipelineLayout)? {
  let layout_signature = host_material2d_layout_signature_with_immediates(
    bind_group, immediate_size,
  )
  let layout_key_string = host_material2d_layout_signature_key(layout_signature)
  if mesh2d_material_layout_from_cache(mesh2d_resources, layout_signature)
    is Some(layout_info) {
    return Some(layout_info)
  }
  guard mesh2d_resources.state.val.mesh2d_view_bgl is Some(view_bgl) else {
    return None
  }
  guard mesh2d_resources.state.val.mesh2d_mesh_bgl is Some(mesh_bgl) else {
    return None
  }
  let fragment_stage = ss(@wgpu.SHADER_STAGE_FRAGMENT)
  let builder = @wgpu.BindGroupLayoutBuilder::new(
    max_entries=bind_group.bindings.length().to_uint64(),
  )
  let mut ok = true
  for binding in bind_group.bindings {
    let binding_index = binding.binding
    match binding.value {
      Uniform(bytes) =>
        ok = ok &&
          builder.add_buffer(
            binding_index,
            fragment_stage,
            @wgpu.BUFFER_BINDING_TYPE_UNIFORM,
            min_binding_size=bytes.length().to_uint64(),
          )
      Texture(_, sample_type, view_dimension) =>
        ok = ok &&
          builder.add_texture(
            binding_index,
            fragment_stage,
            host_material2d_texture_sample_type_to_wgpu(sample_type),
            host_material2d_texture_view_dimension_to_wgpu(view_dimension),
          )
      Sampler(_) =>
        ok = ok &&
          builder.add_sampler(
            binding_index,
            fragment_stage,
            @wgpu.SAMPLER_BINDING_TYPE_FILTERING,
          )
    }
  }
  if !ok {
    builder.free()
    return None
  }
  let material_bgl = if bind_group.bindings.length() == 0 {
    builder.free()
    backend.device.create_bind_group_layout_empty()
  } else {
    builder.finish(
      backend.device,
      label="mgstudio_mesh2d_material_bind_group_layout_\{layout_key_string}",
    )
  }
  let pipeline_layout = if immediate_size > 0U {
    backend.device.create_pipeline_layout_with_immediates(
      [view_bgl, mesh_bgl, material_bgl],
      [(fragment_stage, 0U, immediate_size)],
    )
  } else {
    create_pipeline_layout_3(backend.device, view_bgl, mesh_bgl, material_bgl)
  }
  pipeline_layout.set_label(
    "mgstudio_mesh2d_pipeline_layout_\{layout_key_string}",
  )
  mesh2d_resources.state.val.mesh2d_material_layout_cache.push({
    key: layout_signature,
    bind_group_layout: material_bgl,
    pipeline_layout,
  })
  mesh2d_material_layout_cache_insert_index(
    mesh2d_resources,
    layout_signature,
    mesh2d_resources.state.val.mesh2d_material_layout_cache.length() - 1,
  )
  Some((material_bgl, pipeline_layout))
}

///|
pub fn mesh2d_material_pipeline_bind_group_layouts(
  world : @ecs.World,
  bind_group : HostMaterial2dBindGroup,
) -> Array[@wgpu.BindGroupLayout]? {
  guard render_context_for_world(world) is Some(backend) else { return None }
  guard mesh2d_gpu_resources_for_world(world) is Some(resources) else {
    return None
  }
  ensure_mesh2d_resources(resources, backend) catch {
    _ => return None
  }
  guard resources.state.val.mesh2d_view_bgl is Some(view_layout) else {
    return None
  }
  guard resources.state.val.mesh2d_mesh_bgl is Some(mesh_layout) else {
    return None
  }
  guard mesh2d_material_layout_for_bind_group(resources, backend, bind_group)
    is Some((material_layout, _)) else {
    return None
  }
  Some([view_layout, mesh_layout, material_layout])
}

///|
pub fn mesh2d_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  guard render_context_for_world(world) is Some(backend) else { return None }
  guard mesh2d_gpu_resources_for_world(world) is Some(resources) else {
    return None
  }
  ensure_mesh2d_resources(resources, backend) catch {
    _ => return None
  }
  guard resources.state.val.mesh2d_view_bgl is Some(view_layout) else {
    return None
  }
  guard resources.state.val.mesh2d_mesh_bgl is Some(mesh_layout) else {
    return None
  }
  Some([view_layout, mesh_layout])
}

///|
pub fn mesh2d_wireframe_pipeline_bind_group_layouts(
  world : @ecs.World,
) -> Array[@wgpu.BindGroupLayout]? {
  guard render_context_for_world(world) is Some(backend) else { return None }
  guard mesh2d_gpu_resources_for_world(world) is Some(resources) else {
    return None
  }
  ensure_mesh2d_resources(resources, backend) catch {
    _ => return None
  }
  guard resources.state.val.mesh2d_view_bgl is Some(view_layout) else {
    return None
  }
  guard resources.state.val.mesh2d_mesh_bgl is Some(mesh_layout) else {
    return None
  }
  let bind_group = host_material2d_wireframe_bind_group(1.0F, 1.0F, 1.0F, 1.0F)
  guard mesh2d_material_layout_for_bind_group(
      resources,
      backend,
      bind_group,
      immediate_size=16U,
    )
    is Some((material_layout, _)) else {
    return None
  }
  Some([view_layout, mesh_layout, material_layout])
}

///|
fn mesh2d_view_uniform_bytes(pass_state : GpuPassState) -> Bytes {
  let safe_width = if pass_state.width_logical <= 0.0F {
    1.0F
  } else {
    pass_state.width_logical
  }
  let safe_height = if pass_state.height_logical <= 0.0F {
    1.0F
  } else {
    pass_state.height_logical
  }
  let safe_camera_scale = if pass_state.camera_scale == 0.0F {
    1.0F
  } else {
    pass_state.camera_scale
  }
  let cam_cos = cosf(pass_state.camera_rot)
  let cam_sin = sinf(pass_state.camera_rot)
  let ndc_scale_x = 2.0F / safe_width / safe_camera_scale
  let ndc_scale_y = 2.0F / safe_height / safe_camera_scale
  let clip_x_axis_x = cam_cos * ndc_scale_x
  let clip_x_axis_y = cam_sin * ndc_scale_y
  let clip_y_axis_x = -cam_sin * ndc_scale_x
  let clip_y_axis_y = cam_cos * ndc_scale_y
  let clip_w_axis_x = (
      -pass_state.camera_x * cam_cos + pass_state.camera_y * cam_sin
    ) *
    ndc_scale_x
  let clip_w_axis_y = (
      -pass_state.camera_x * cam_sin - pass_state.camera_y * cam_cos
    ) *
    ndc_scale_y
  let floats : Array[Float] = [
    clip_x_axis_x, clip_x_axis_y, 0.0F, 0.0F, clip_y_axis_x, clip_y_axis_y, 0.0F,
    0.0F, 0.0F, 0.0F, 1.0F, 0.0F, clip_w_axis_x, clip_w_axis_y, 0.0F, 1.0F,
  ]
  let target_float_count = (MESH2D_VIEW_BUFFER_SIZE / 4UL).to_int()
  for _ in floats.length()..<target_float_count {
    floats.push(0.0F)
  }
  f32le_pack(floats)
}

///|
fn mesh2d_globals_uniform_bytes() -> Bytes {
  Bytes::makei(MESH2D_GLOBALS_BUFFER_SIZE.to_int(), _ => (0).to_byte())
}

///|
fn mesh2d_sync_view_uniforms_for_current_pass(
  mesh2d_resources : Mesh2dGpuResources,
  backend : RenderContext,
) -> Unit raise RenderContextError {
  guard backend.active_pass_state() is Some(pass_state) else { return }
  ensure_mesh2d_resources(mesh2d_resources, backend)
  guard mesh2d_resources.state.val.mesh2d_view_buf is Some(view_buf) &&
    mesh2d_resources.state.val.mesh2d_globals_buf is Some(globals_buf) else {
    return
  }
  backend.queue.write_buffer(
    view_buf,
    0UL,
    mesh2d_view_uniform_bytes(pass_state),
  )
  backend.queue.write_buffer(globals_buf, 0UL, mesh2d_globals_uniform_bytes())
}

///|
fn mesh2d_instance_uniform_bytes(
  x : Float,
  y : Float,
  rotation : Float,
  scale_x : Float,
  scale_y : Float,
  flags : UInt,
  tag : UInt,
) -> Bytes {
  let cosr = cosf(rotation)
  let sinr = sinf(rotation)
  let safe_scale_x = if scale_x == 0.0F { 1.0F } else { scale_x }
  let safe_scale_y = if scale_y == 0.0F { 1.0F } else { scale_y }
  let world_x_axis_x = scale_x * cosr
  let world_x_axis_y = scale_x * sinr
  let world_y_axis_x = -scale_y * sinr
  let world_y_axis_y = scale_y * cosr
  let inverse_transpose_x_axis_x = cosr / safe_scale_x
  let inverse_transpose_x_axis_y = sinr / safe_scale_x
  let inverse_transpose_y_axis_x = -sinr / safe_scale_y
  let inverse_transpose_y_axis_y = cosr / safe_scale_y
  // Matches bevy_math::Affine3Ext::to_transpose + inverse_transpose_3x3 packing.
  let words : Array[UInt] = [
    f32_bits(world_x_axis_x),
    f32_bits(world_y_axis_x),
    f32_bits(0.0F),
    f32_bits(x),
    f32_bits(world_x_axis_y),
    f32_bits(world_y_axis_y),
    f32_bits(0.0F),
    f32_bits(y),
    f32_bits(0.0F),
    f32_bits(0.0F),
    f32_bits(1.0F),
    f32_bits(0.0F),
    f32_bits(inverse_transpose_x_axis_x),
    f32_bits(inverse_transpose_x_axis_y),
    f32_bits(0.0F),
    f32_bits(inverse_transpose_y_axis_x),
    f32_bits(inverse_transpose_y_axis_y),
    f32_bits(0.0F),
    f32_bits(0.0F),
    f32_bits(0.0F),
    f32_bits(1.0F),
    flags,
    tag,
    0U,
  ]
  u32le_pack(words)
}

///|
fn resolve_mesh2d_material_texture(
  backend : RenderContext,
  id : Int,
) -> GpuTextureInfo raise RenderContextError {
  if id < 0 {
    return ensure_default_texture(backend)
  }
  match find_render_asset_texture(backend, id) {
    Some(texture) => texture
    None =>
      match find_texture(backend, id) {
        Some(texture) => texture
        None => ensure_default_texture(backend)
      }
  }
}

///|
fn host_material2d_texture_sample_type_to_wgpu(
  sample_type : HostMaterial2dTextureSampleType,
) -> UInt {
  match sample_type {
    Float => @wgpu.TEXTURE_SAMPLE_TYPE_FLOAT
    UInt => @wgpu.TEXTURE_SAMPLE_TYPE_UINT
  }
}

///|
fn host_material2d_texture_view_dimension_to_wgpu(
  view_dimension : HostMaterial2dTextureViewDimension,
) -> UInt {
  match view_dimension {
    D2 => @wgpu.TEXTURE_VIEW_DIMENSION_2D
    D2Array => @wgpu.TEXTURE_VIEW_DIMENSION_2D_ARRAY
  }
}

///|
fn mesh2d_material_texture_view_for_binding(
  texture : GpuTextureInfo,
  view_dimension : HostMaterial2dTextureViewDimension,
) -> @wgpu.TextureView {
  match view_dimension {
    D2 =>
      match texture.sample_view {
        Some(sampled) =>
          if texture.format == tf(@wgpu.TEXTURE_FORMAT_RGBA8_UNORM) ||
            texture.format == tf(@wgpu.TEXTURE_FORMAT_RGBA8_UNORM_SRGB) {
            texture.view
          } else {
            sampled
          }
        None => texture.view
      }
    D2Array =>
      match texture.sample_view {
        Some(sampled) => sampled
        None => texture.view
      }
  }
}

///|
fn mesh2d_material_bind_group_cache_insert_index(
  mesh2d_resources : Mesh2dGpuResources,
  bind_group_hash : UInt64,
  cache_index : Int,
) -> Unit {
  match
    mesh2d_resources.state.val.mesh2d_material_bg_cache_index.get(
      bind_group_hash,
    ) {
    Some(indices) => {
      indices.push(cache_index)
      mesh2d_resources.state.val.mesh2d_material_bg_cache_index.set(
        bind_group_hash, indices,
      )
    }
    None =>
      mesh2d_resources.state.val.mesh2d_material_bg_cache_index.set(
        bind_group_hash,
        [cache_index],
      )
  }
}

///|
fn mesh2d_material_bind_group_for_draw(
  mesh2d_resources : Mesh2dGpuResources,
  backend : RenderContext,
  bind_group : HostMaterial2dBindGroup,
) -> (@wgpu.BindGroupLayout, @wgpu.BindGroup)? raise RenderContextError {
  guard mesh2d_material_layout_for_bind_group(
      mesh2d_resources, backend, bind_group,
    )
    is Some((material_bgl, _)) else {
    return None
  }
  let cache_key = host_material2d_bind_group_cache_key(bind_group)
  let bind_group_hash = host_material2d_bind_group_hash(bind_group)
  match
    mesh2d_resources.state.val.mesh2d_material_bg_cache_index.get(
      bind_group_hash,
    ) {
    Some(indices) =>
      for index in indices {
        if index < 0 ||
          index >= mesh2d_resources.state.val.mesh2d_material_bg_cache.length() {
          continue
        }
        let entry = mesh2d_resources.state.val.mesh2d_material_bg_cache[index]
        if host_material2d_bind_group_key_eq(entry.key, bind_group) {
          for uniform_buffer in entry.uniform_buffers {
            uniform_buffer |> ignore
          }
          return Some((material_bgl, entry.bind_group))
        }
      }
    None => ()
  }
  let uniform_buffers : Array[@wgpu.Buffer] = []
  let builder = @wgpu.BindGroupBuilder::new(
    max_entries=bind_group.bindings.length().to_uint64(),
  )
  let mut ok = true
  for binding in bind_group.bindings {
    match binding.value {
      Uniform(bytes) => {
        let uniform_buffer = backend.device.create_buffer_init(
          usage=bu(@wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST),
          bytes,
        )
        uniform_buffers.push(uniform_buffer)
        ok = ok &&
          builder.add_buffer(
            binding.binding,
            uniform_buffer,
            size=bytes.length().to_uint64(),
          )
      }
      Texture(texture_id, _sample_type, view_dimension) => {
        let texture = resolve_mesh2d_material_texture(backend, texture_id)
        ok = ok &&
          builder.add_texture_view(
            binding.binding,
            mesh2d_material_texture_view_for_binding(texture, view_dimension),
          )
      }
      Sampler(texture_id) => {
        let texture = resolve_mesh2d_material_texture(backend, texture_id)
        ok = ok && builder.add_sampler(binding.binding, texture.sampler)
      }
    }
  }
  if !ok {
    builder.free()
    return None
  }
  let bind_group = builder.finish(
    backend.device,
    material_bgl,
    label="mgstudio_mesh2d_material_bg",
  )
  mesh2d_resources.state.val.mesh2d_material_bg_cache.push({
    key: cache_key,
    bind_group,
    uniform_buffers,
  })
  mesh2d_material_bind_group_cache_insert_index(
    mesh2d_resources,
    bind_group_hash,
    mesh2d_resources.state.val.mesh2d_material_bg_cache.length() - 1,
  )
  Some((material_bgl, bind_group))
}

///|
fn mesh2d_reset_pending_batch(mesh2d_resources : Mesh2dGpuResources) -> Unit {
  mesh2d_resources.state.val.mesh2d_batch_active = false
  mesh2d_resources.state.val.mesh2d_batch_mesh_id = -1
  mesh2d_resources.state.val.mesh2d_batch_alpha_mode_kind = MESH2D_ALPHA_MODE_KIND_OPAQUE
  mesh2d_resources.state.val.mesh2d_batch_wireframe = false
  mesh2d_resources.state.val.mesh2d_batch_vertex_shader_path = ""
  mesh2d_resources.state.val.mesh2d_batch_fragment_shader_path = ""
  mesh2d_resources.state.val.mesh2d_batch_pipeline_cache_key = ""
  mesh2d_resources.state.val.mesh2d_batch_material_hash = 0UL
  mesh2d_resources.state.val.mesh2d_batch_material_key.clear()
  mesh2d_resources.state.val.mesh2d_batch_uniform_base_offset = 0
  mesh2d_resources.state.val.mesh2d_batch_instance_count = 0U
  mesh2d_resources.state.val.mesh2d_batch_pipeline = None
  mesh2d_resources.state.val.mesh2d_batch_material_bg = None
}

///|
fn mesh2d_pending_batch_matches(
  mesh2d_resources : Mesh2dGpuResources,
  mesh_id : Int,
  alpha_mode_kind : Int,
  material_bind_group : HostMaterial2dBindGroup,
  material_bind_group_hash : UInt64,
  wireframe : Bool,
  vertex_shader_path : String,
  fragment_shader_path : String,
  pipeline_cache_key : String,
) -> Bool {
  mesh2d_resources.state.val.mesh2d_batch_active &&
  mesh2d_resources.state.val.mesh2d_batch_mesh_id == mesh_id &&
  mesh2d_resources.state.val.mesh2d_batch_alpha_mode_kind == alpha_mode_kind &&
  mesh2d_resources.state.val.mesh2d_batch_wireframe == wireframe &&
  mesh2d_resources.state.val.mesh2d_batch_vertex_shader_path ==
  vertex_shader_path &&
  mesh2d_resources.state.val.mesh2d_batch_fragment_shader_path ==
  fragment_shader_path &&
  mesh2d_resources.state.val.mesh2d_batch_pipeline_cache_key ==
  pipeline_cache_key &&
  mesh2d_resources.state.val.mesh2d_batch_material_hash ==
  material_bind_group_hash &&
  host_material2d_bind_group_key_eq(
    mesh2d_resources.state.val.mesh2d_batch_material_key,
    material_bind_group,
  )
}

///|
fn flush_mesh2d_batches(backend : RenderContext) -> Unit {
  guard backend.active_frame() is Some(frame) else { return }
  guard frame.mesh2d_resources is Some(mesh2d_resources) else { return }
  if !mesh2d_resources.state.val.mesh2d_batch_active {
    return
  }
  if mesh2d_resources.state.val.mesh2d_batch_instance_count == 0U {
    mesh2d_reset_pending_batch(mesh2d_resources)
    return
  }
  guard frame.pass is Some(pass) else {
    mesh2d_reset_pending_batch(mesh2d_resources)
    return
  }
  guard mesh2d_resources.state.val.mesh2d_batch_pipeline is Some(pipeline) else {
    mesh2d_reset_pending_batch(mesh2d_resources)
    return
  }
  guard mesh2d_resources.state.val.mesh2d_batch_material_bg is Some(material_bg) else {
    mesh2d_reset_pending_batch(mesh2d_resources)
    return
  }
  guard mesh2d_resources.state.val.mesh2d_view_bg is Some(view_bg) else {
    mesh2d_reset_pending_batch(mesh2d_resources)
    return
  }
  guard mesh2d_resources.state.val.mesh2d_instance_bg
    is Some(instance_uniform_bg) else {
    mesh2d_reset_pending_batch(mesh2d_resources)
    return
  }
  guard find_mesh(backend, mesh2d_resources.state.val.mesh2d_batch_mesh_id)
    is Some(mesh) else {
    mesh2d_reset_pending_batch(mesh2d_resources)
    return
  }
  if mesh.mesh_vertex_layout is None {
    mesh2d_reset_pending_batch(mesh2d_resources)
    return
  }
  let uniform_dynamic_offset = mesh2d_resources.state.val.mesh2d_batch_uniform_base_offset.reinterpret_as_uint()
  pass.set_pipeline(pipeline)
  pass.set_bind_group(0U, view_bg, [0U])
  pass.set_bind_group(1U, instance_uniform_bg, [uniform_dynamic_offset])
  pass.set_bind_group(2U, material_bg, [])
  if mesh2d_resources.state.val.mesh2d_batch_wireframe {
    if host_material2d_cached_uniform_bytes(
        mesh2d_resources.state.val.mesh2d_batch_material_key,
        0U,
      )
      is Some(immediate_bytes) {
      pass.set_immediates(ss(@wgpu.SHADER_STAGE_FRAGMENT), 0U, immediate_bytes)
    }
  }
  pass.set_vertex_buffer(0U, mesh.vertex_buf, 0UL, mesh.vertex_buf.size())
  render_diagnostics_record_mesh2d_executed_draw(backend)
  if mesh.index_count > 0U {
    gpu_mesh_bind_index_buffer(pass, mesh)
    pass.draw_indexed(
      mesh.index_count,
      mesh2d_resources.state.val.mesh2d_batch_instance_count,
      mesh.index_start,
      mesh.vertex_start.reinterpret_as_int(),
      0U,
    )
  } else {
    pass.draw(
      mesh.vertex_count,
      mesh2d_resources.state.val.mesh2d_batch_instance_count,
      mesh.vertex_start,
      0U,
    )
  }
  mesh2d_reset_pending_batch(mesh2d_resources)
}

///|
pub fn RenderContext::create_mesh_rectangle(
  self : RenderContext,
  width : Float,
  height : Float,
) -> Int {
  let id = alloc_id(self)
  let hw = width * 0.5F
  let hh = height * 0.5F
  let vertices_xyuvrgba : Array[Float] = [
    -hw,
    -hh,
    0.0F,
    0.0F,
    1.0F,
    1.0F,
    1.0F,
    1.0F,
    hw,
    -hh,
    1.0F,
    0.0F,
    1.0F,
    1.0F,
    1.0F,
    1.0F,
    hw,
    hh,
    1.0F,
    1.0F,
    1.0F,
    1.0F,
    1.0F,
    1.0F,
    -hw,
    hh,
    0.0F,
    1.0F,
    1.0F,
    1.0F,
    1.0F,
    1.0F,
  ]
  let vertices = mesh2d_interleaved_xyzuv_from_xyuvrgba(vertices_xyuvrgba)
  let indices_u16 : Array[Int] = [0, 1, 2, 0, 2, 3]
  let vb_usage = bu(@wgpu.BUFFER_USAGE_VERTEX | @wgpu.BUFFER_USAGE_COPY_DST)
  let vb_bytes = f32le_pack(vertices)
  let vb = self.device.create_buffer_init(usage=vb_usage, vb_bytes)
  let ib_usage = bu(@wgpu.BUFFER_USAGE_INDEX | @wgpu.BUFFER_USAGE_COPY_DST)
  let ib_bytes = u16le_pack(indices_u16)
  let ib = self.device.create_buffer_init(usage=ib_usage, ib_bytes)
  let mesh_vertex_layout = mesh2d_default_mesh_vertex_buffer_layout()
  let info = GpuMeshInfo::{
    id,
    index_count: 6U,
    vertex_count: 4U,
    index_start: 0U,
    vertex_start: 0U,
    index_slab_id: -1,
    vertex_slab_id: -1,
    primitive_topology: @wgpu.PRIMITIVE_TOPOLOGY_TRIANGLE_LIST,
    vertex_stride_bytes: MESH2D_VERTEX_STRIDE_BYTES,
    mesh_vertex_layout: Some(mesh_vertex_layout),
    vertex_layout: Some(mesh_vertex_layout.layout()),
    index_stride_bytes: 2UL,
    uses_u32_indices: false,
    vertex_buf: vb,
    index_buf: ib,
  }
  self.mesh_resources.state.val.meshes.push(info)
  id
}

///|
pub fn RenderContext::create_mesh_capsule(
  self : RenderContext,
  radius : Float,
  half_length : Float,
  segments : Int,
) -> Int {
  let id = alloc_id(self)
  // Simple triangulated capsule: rectangle body + two semicircle fans.
  let segs = if segments < 4 { 4 } else { segments }
  let verts_xy : Array[Float] = []
  let inds : Array[Int] = []

  // Base rectangle vertices (4).
  let hw = half_length
  let hh = radius
  let base0 = 0
  verts_xy.push(-hw)
  verts_xy.push(-hh)
  verts_xy.push(hw)
  verts_xy.push(-hh)
  verts_xy.push(hw)
  verts_xy.push(hh)
  verts_xy.push(-hw)
  verts_xy.push(hh)
  inds.push(base0 + 0)
  inds.push(base0 + 1)
  inds.push(base0 + 2)
  inds.push(base0 + 0)
  inds.push(base0 + 2)
  inds.push(base0 + 3)

  // Left semicircle.
  let center_l = verts_xy.length() / 2
  verts_xy.push(-hw)
  verts_xy.push(0.0F)
  for i in 0..<(segs + 1) {
    let t = Float::from_double(i.to_double()) /
      Float::from_double(segs.to_double())
    let ang = PI * (t + 0.5F) // from 90deg to 270deg
    verts_xy.push(-hw + cosf(ang) * radius)
    verts_xy.push(sinf(ang) * radius)
  }
  for i in 0..<segs {
    inds.push(center_l)
    inds.push(center_l + 1 + i)
    inds.push(center_l + 1 + i + 1)
  }

  // Right semicircle.
  let center_r = verts_xy.length() / 2
  verts_xy.push(hw)
  verts_xy.push(0.0F)
  for i in 0..<(segs + 1) {
    let t = Float::from_double(i.to_double()) /
      Float::from_double(segs.to_double())
    let ang = PI * (t - 0.5F) // from -90deg to 90deg
    verts_xy.push(hw + cosf(ang) * radius)
    verts_xy.push(sinf(ang) * radius)
  }
  for i in 0..<segs {
    inds.push(center_r)
    inds.push(center_r + 1 + i)
    inds.push(center_r + 1 + i + 1)
  }
  let verts_xyuvrgba = mesh_interleaved_xyuvrgba_from_xy(verts_xy)
  let verts = mesh2d_interleaved_xyzuv_from_xyuvrgba(verts_xyuvrgba)
  let vb_usage = bu(@wgpu.BUFFER_USAGE_VERTEX | @wgpu.BUFFER_USAGE_COPY_DST)
  let vb = self.device.create_buffer_init(usage=vb_usage, f32le_pack(verts))
  let ib_usage = bu(@wgpu.BUFFER_USAGE_INDEX | @wgpu.BUFFER_USAGE_COPY_DST)
  let ib = self.device.create_buffer_init(usage=ib_usage, u16le_pack(inds))
  let mesh_vertex_layout = mesh2d_default_mesh_vertex_buffer_layout()
  let info = GpuMeshInfo::{
    id,
    index_count: inds.length().reinterpret_as_uint(),
    vertex_count: (verts.length() / 9).reinterpret_as_uint(),
    index_start: 0U,
    vertex_start: 0U,
    index_slab_id: -1,
    vertex_slab_id: -1,
    primitive_topology: @wgpu.PRIMITIVE_TOPOLOGY_TRIANGLE_LIST,
    vertex_stride_bytes: MESH2D_VERTEX_STRIDE_BYTES,
    mesh_vertex_layout: Some(mesh_vertex_layout),
    vertex_layout: Some(mesh_vertex_layout.layout()),
    index_stride_bytes: 2UL,
    uses_u32_indices: false,
    vertex_buf: vb,
    index_buf: ib,
  }
  self.mesh_resources.state.val.meshes.push(info)
  id
}

///|
pub fn RenderContext::create_mesh_triangles_xy(
  self : RenderContext,
  vertices_xy : Array[Float],
) -> Int {
  let vertices = mesh_interleaved_xyuvrgba_from_xy(vertices_xy)
  self.create_mesh_triangles_xyuvrgba(vertices)
}

///|
fn mesh_interleaved_xyuvrgba_from_xy(
  vertices_xy : Array[Float],
) -> Array[Float] {
  let vcount = vertices_xy.length() / 2
  if vcount <= 0 {
    return []
  }
  let mut min_x = vertices_xy[0]
  let mut max_x = vertices_xy[0]
  let mut min_y = vertices_xy[1]
  let mut max_y = vertices_xy[1]
  for i in 0..<vcount {
    let x = vertices_xy[i * 2]
    let y = vertices_xy[i * 2 + 1]
    if x < min_x {
      min_x = x
    }
    if x > max_x {
      max_x = x
    }
    if y < min_y {
      min_y = y
    }
    if y > max_y {
      max_y = y
    }
  }
  let width = if max_x - min_x == 0.0F { 1.0F } else { max_x - min_x }
  let height = if max_y - min_y == 0.0F { 1.0F } else { max_y - min_y }
  let out : Array[Float] = []
  for i in 0..<vcount {
    let x = vertices_xy[i * 2]
    let y = vertices_xy[i * 2 + 1]
    out.push(x)
    out.push(y)
    out.push((x - min_x) / width)
    out.push((y - min_y) / height)
    out.push(1.0F)
    out.push(1.0F)
    out.push(1.0F)
    out.push(1.0F)
  }
  out
}

///|
fn mesh2d_interleaved_xyzuv_from_xyuvrgba(
  vertices_xyuvrgba : Array[Float],
) -> Array[Float] {
  let vcount = vertices_xyuvrgba.length() / 8
  let out : Array[Float] = []
  for i in 0..<vcount {
    let base = i * 8
    out.push(vertices_xyuvrgba[base])
    out.push(vertices_xyuvrgba[base + 1])
    out.push(0.0F)
    out.push(vertices_xyuvrgba[base + 2])
    out.push(vertices_xyuvrgba[base + 3])
    out.push(vertices_xyuvrgba[base + 4])
    out.push(vertices_xyuvrgba[base + 5])
    out.push(vertices_xyuvrgba[base + 6])
    out.push(vertices_xyuvrgba[base + 7])
  }
  out
}

///|
pub fn RenderContext::create_mesh_triangles_xyuvrgba(
  self : RenderContext,
  vertices : Array[Float],
) -> Int {
  let vcount = vertices.length() / 8
  if vcount <= 0 {
    return 0
  }
  let usable_vcount = vcount - vcount % 3
  if usable_vcount <= 0 || usable_vcount > 65535 {
    return 0
  }
  let indices_u16 : Array[Int] = []
  for i in 0..<usable_vcount {
    indices_u16.push(i)
  }
  let id = alloc_id(self)
  let trimmed_vertices = if usable_vcount == vcount {
    vertices
  } else {
    let out : Array[Float] = []
    for i in 0..<(usable_vcount * 8) {
      out.push(vertices[i])
    }
    out
  }
  let vb_usage = bu(@wgpu.BUFFER_USAGE_VERTEX | @wgpu.BUFFER_USAGE_COPY_DST)
  let mesh2d_vertices = mesh2d_interleaved_xyzuv_from_xyuvrgba(trimmed_vertices)
  let vb = self.device.create_buffer_init(
    usage=vb_usage,
    f32le_pack(mesh2d_vertices),
  )
  let ib_usage = bu(@wgpu.BUFFER_USAGE_INDEX | @wgpu.BUFFER_USAGE_COPY_DST)
  let ib = self.device.create_buffer_init(
    usage=ib_usage,
    u16le_pack(indices_u16),
  )
  let mesh_vertex_layout = mesh2d_default_mesh_vertex_buffer_layout()
  let info = GpuMeshInfo::{
    id,
    index_count: indices_u16.length().reinterpret_as_uint(),
    vertex_count: usable_vcount.reinterpret_as_uint(),
    index_start: 0U,
    vertex_start: 0U,
    index_slab_id: -1,
    vertex_slab_id: -1,
    primitive_topology: @wgpu.PRIMITIVE_TOPOLOGY_TRIANGLE_LIST,
    vertex_stride_bytes: MESH2D_VERTEX_STRIDE_BYTES,
    mesh_vertex_layout: Some(mesh_vertex_layout),
    vertex_layout: Some(mesh_vertex_layout.layout()),
    index_stride_bytes: 2UL,
    uses_u32_indices: false,
    vertex_buf: vb,
    index_buf: ib,
  }
  self.mesh_resources.state.val.meshes.push(info)
  id
}

///|
fn mesh2d_prefix_bytes(bytes : Bytes, byte_len : Int) -> Bytes {
  if byte_len >= bytes.length() {
    bytes
  } else {
    Bytes::makei(byte_len, i => bytes[i])
  }
}

///|
pub fn RenderContext::create_mesh2d_vertex_buffer(
  self : RenderContext,
  vertex_bytes : Bytes,
  vertex_count : Int,
  indices : Array[Int],
  primitive_topology_kind : Int,
  mesh_vertex_layout : @mesh.MeshVertexBufferLayout,
) -> Int {
  let vertex_layout = mesh_vertex_layout.layout()
  if vertex_layout.array_stride <= 0 || vertex_count <= 0 {
    return 0
  }
  let primitive_topology = mesh3d_topology_from_kind(primitive_topology_kind)
  let vertex_count_from_bytes = vertex_bytes.length() /
    vertex_layout.array_stride
  let clamped_vertex_count = vertex_count.min(vertex_count_from_bytes)
  if clamped_vertex_count <= 0 {
    return 0
  }
  let indexed = indices.length() > 0
  let usable_vertex_count = if indexed {
    clamped_vertex_count
  } else {
    mesh3d_usable_non_indexed_vertex_count(
      clamped_vertex_count, primitive_topology,
    )
  }
  if usable_vertex_count <= 0 {
    return 0
  }
  if indexed &&
    !mesh3d_indices_valid(indices, usable_vertex_count, primitive_topology) {
    return 0
  }
  let id = alloc_id(self)
  let vb_usage = bu(@wgpu.BUFFER_USAGE_VERTEX | @wgpu.BUFFER_USAGE_COPY_DST)
  let vb = self.device.create_buffer_init(
    usage=vb_usage,
    mesh2d_prefix_bytes(
      vertex_bytes,
      usable_vertex_count * vertex_layout.array_stride,
    ),
  )
  let uses_u32_indices = indexed && mesh3d_indices_use_u32(indices)
  let index_stride_bytes = if uses_u32_indices { 4UL } else { 2UL }
  let ib = if indexed {
    let ib_usage = bu(@wgpu.BUFFER_USAGE_INDEX | @wgpu.BUFFER_USAGE_COPY_DST)
    self.device.create_buffer_init(
      usage=ib_usage,
      mesh3d_index_bytes(indices, uses_u32_indices),
    )
  } else {
    self.create_mesh3d_empty_index_buffer()
  }
  let info = GpuMeshInfo::{
    id,
    index_count: if indexed {
      indices.length().reinterpret_as_uint()
    } else {
      0U
    },
    vertex_count: usable_vertex_count.reinterpret_as_uint(),
    index_start: 0U,
    vertex_start: 0U,
    index_slab_id: -1,
    vertex_slab_id: -1,
    primitive_topology,
    vertex_stride_bytes: vertex_layout.array_stride.to_uint64(),
    mesh_vertex_layout: Some(mesh_vertex_layout),
    vertex_layout: Some(vertex_layout),
    index_stride_bytes,
    uses_u32_indices,
    vertex_buf: vb,
    index_buf: ib,
  }
  self.mesh_resources.state.val.meshes.push(info)
  id
}

///|
fn RenderContext::draw_mesh_material_with_options(
  self : RenderContext,
  mesh2d_resources : Mesh2dGpuResources,
  mesh_id : Int,
  x : Float,
  y : Float,
  rotation : Float,
  scale_x : Float,
  scale_y : Float,
  alpha_mode_kind : Int,
  material_bind_group : HostMaterial2dBindGroup,
  vertex_shader_path? : String? = None,
  fragment_shader_path? : String? = None,
  wireframe? : Bool = false,
  render_pipeline~ : @wgpu.RenderPipeline?,
  pipeline_id~ : UInt64,
) -> Unit raise RenderContextError {
  guard self.active_frame() is Some(frame) else {
    render_diagnostics_record_mesh2d_drop_no_frame(self)
    return
  }
  attach_mesh2d_gpu_resources(frame, mesh2d_resources)
  guard frame.pass is Some(_) else {
    render_diagnostics_record_mesh2d_drop_no_pass(self)
    return
  }
  guard self.active_pass_state() is Some(_) else {
    render_diagnostics_record_mesh2d_drop_no_pass_state(self)
    return
  }
  flush_ui_shadow_batches(self)
  flush_ui_slice_batches(self)
  flush_ui_batches(self)
  flush_sprite_batches(self)
  guard find_mesh(self, mesh_id) is Some(mesh) else {
    render_diagnostics_record_mesh2d_drop_missing_mesh(self)
    return
  }
  guard mesh.mesh_vertex_layout is Some(mesh_vertex_layout) else {
    render_diagnostics_record_mesh2d_drop_bad_stride(self)
    return
  }
  guard mesh2d_material_vertex_buffer_layout(mesh_vertex_layout) is Some(_) else {
    render_diagnostics_record_mesh2d_drop_bad_stride(self)
    return
  }
  ensure_mesh2d_resources(mesh2d_resources, self)
  mesh2d_sync_view_uniforms_for_current_pass(mesh2d_resources, self)
  let resolved_vertex_shader_path = mesh2d_vertex_shader_path_or_default(
    vertex_shader_path,
  )
  let resolved_fragment_shader_path = mesh2d_fragment_shader_path_or_default(
    fragment_shader_path,
  )
  let pipeline_cache_key = "pipeline-cache:\{pipeline_id.to_string()}"
  guard render_pipeline is Some(pipeline) else {
    render_diagnostics_record_mesh2d_drop_no_pipeline(self)
    return
  }
  guard mesh2d_material_bind_group_for_draw(
      mesh2d_resources, self, material_bind_group,
    )
    is Some((_, material_bg)) else {
    render_diagnostics_record_mesh2d_drop_no_uniform_buf(self)
    return
  }
  let material_bind_group_hash = host_material2d_bind_group_hash(
    material_bind_group,
  )
  if mesh2d_resources.state.val.mesh2d_batch_active &&
    mesh2d_resources.state.val.mesh2d_batch_instance_count.reinterpret_as_int() >=
    MESH2D_PER_OBJECT_BUFFER_BATCH_SIZE {
    flush_mesh2d_batches(self)
  }
  if !mesh2d_pending_batch_matches(
      mesh2d_resources, mesh_id, alpha_mode_kind, material_bind_group, material_bind_group_hash,
      wireframe, resolved_vertex_shader_path, resolved_fragment_shader_path, pipeline_cache_key,
    ) {
    flush_mesh2d_batches(self)
    mesh2d_resources.state.val.mesh2d_batch_active = true
    mesh2d_resources.state.val.mesh2d_batch_mesh_id = mesh_id
    mesh2d_resources.state.val.mesh2d_batch_alpha_mode_kind = alpha_mode_kind
    mesh2d_resources.state.val.mesh2d_batch_wireframe = wireframe
    mesh2d_resources.state.val.mesh2d_batch_vertex_shader_path = resolved_vertex_shader_path
    mesh2d_resources.state.val.mesh2d_batch_fragment_shader_path = resolved_fragment_shader_path
    mesh2d_resources.state.val.mesh2d_batch_pipeline_cache_key = pipeline_cache_key
    mesh2d_resources.state.val.mesh2d_batch_material_hash = material_bind_group_hash
    mesh2d_resources.state.val.mesh2d_batch_material_key = host_material2d_bind_group_cache_key(
      material_bind_group,
    )
    mesh2d_resources.state.val.mesh2d_batch_instance_count = 0U
    mesh2d_resources.state.val.mesh2d_batch_pipeline = Some(pipeline)
    mesh2d_resources.state.val.mesh2d_batch_material_bg = Some(material_bg)
    mesh2d_resources.state.val.mesh2d_batch_uniform_base_offset = mesh2d_align_up(
      mesh2d_resources.state.val.mesh2d_instance_used.to_uint64(),
      MESH2D_UNIFORM_DYNAMIC_STRIDE_BYTES,
    ).to_int()
  }
  let uniform_write_offset = mesh2d_resources.state.val.mesh2d_batch_uniform_base_offset +
    mesh2d_resources.state.val.mesh2d_batch_instance_count.reinterpret_as_int() *
    MESH2D_UNIFORM_STRIDE_BYTES.to_int()
  let next_instance_used = uniform_write_offset +
    MESH2D_UNIFORM_STRIDE_BYTES.to_int()
  let required_binding_end = mesh2d_resources.state.val.mesh2d_batch_uniform_base_offset.to_uint64() +
    MESH2D_UNIFORM_STRIDE_BYTES * MESH2D_PER_OBJECT_BUFFER_BATCH_SIZE_U64
  if next_instance_used < 0 {
    render_diagnostics_record_mesh2d_drop_no_uniform_buf(self)
    mesh2d_reset_pending_batch(mesh2d_resources)
    return
  }
  let required_capacity = {
    let next_used_u64 = next_instance_used.to_uint64()
    if next_used_u64 > required_binding_end {
      next_used_u64
    } else {
      required_binding_end
    }
  }
  guard ensure_mesh2d_instance_uniform_binding(
      mesh2d_resources, self, required_capacity,
    )
    is Some((instance_uniform_buf, _)) else {
    render_diagnostics_record_mesh2d_drop_no_uniform_buf(self)
    mesh2d_reset_pending_batch(mesh2d_resources)
    return
  }
  if next_instance_used > mesh2d_resources.state.val.mesh2d_instance_used {
    mesh2d_resources.state.val.mesh2d_instance_used = next_instance_used
  }
  self.queue.write_buffer(
    instance_uniform_buf,
    uniform_write_offset.to_uint64(),
    mesh2d_instance_uniform_bytes(x, y, rotation, scale_x, scale_y, 0U, 0U),
  )
  mesh2d_resources.state.val.mesh2d_batch_instance_count = mesh2d_resources.state.val.mesh2d_batch_instance_count +
    1U
}

///|
pub fn RenderContext::draw_mesh_material(
  self : RenderContext,
  mesh2d_resources : Mesh2dGpuResources,
  mesh_id : Int,
  x : Float,
  y : Float,
  rotation : Float,
  scale_x : Float,
  scale_y : Float,
  alpha_mode_kind : Int,
  material_bind_group : HostMaterial2dBindGroup,
  vertex_shader_path? : String? = None,
  fragment_shader_path? : String? = None,
  render_pipeline~ : @wgpu.RenderPipeline?,
  pipeline_id~ : UInt64,
) -> Unit raise RenderContextError {
  self.draw_mesh_material_with_options(
    mesh2d_resources,
    mesh_id,
    x,
    y,
    rotation,
    scale_x,
    scale_y,
    alpha_mode_kind,
    material_bind_group,
    vertex_shader_path~,
    fragment_shader_path~,
    wireframe=false,
    render_pipeline~,
    pipeline_id~,
  )
}

///|
pub fn RenderContext::draw_mesh2d_pipeline(
  self : RenderContext,
  mesh2d_resources : Mesh2dGpuResources,
  mesh_id : Int,
  x : Float,
  y : Float,
  rotation : Float,
  scale_x : Float,
  scale_y : Float,
  render_pipeline~ : @wgpu.RenderPipeline?,
) -> Unit raise RenderContextError {
  guard self.active_frame() is Some(frame) else {
    render_diagnostics_record_mesh2d_drop_no_frame(self)
    return
  }
  attach_mesh2d_gpu_resources(frame, mesh2d_resources)
  guard frame.pass is Some(pass) else {
    render_diagnostics_record_mesh2d_drop_no_pass(self)
    return
  }
  guard self.active_pass_state() is Some(_) else {
    render_diagnostics_record_mesh2d_drop_no_pass_state(self)
    return
  }
  flush_ui_shadow_batches(self)
  flush_ui_slice_batches(self)
  flush_ui_batches(self)
  flush_sprite_batches(self)
  flush_mesh2d_batches(self)
  guard find_mesh(self, mesh_id) is Some(mesh) else {
    render_diagnostics_record_mesh2d_drop_missing_mesh(self)
    return
  }
  guard mesh.vertex_layout is Some(_) else {
    render_diagnostics_record_mesh2d_drop_bad_stride(self)
    return
  }
  ensure_mesh2d_resources(mesh2d_resources, self)
  mesh2d_sync_view_uniforms_for_current_pass(mesh2d_resources, self)
  guard render_pipeline is Some(pipeline) else {
    render_diagnostics_record_mesh2d_drop_no_pipeline(self)
    return
  }
  guard mesh2d_resources.state.val.mesh2d_view_bg is Some(view_bg) else {
    render_diagnostics_record_mesh2d_drop_no_uniform_buf(self)
    return
  }
  let uniform_base_offset = mesh2d_align_up(
    mesh2d_resources.state.val.mesh2d_instance_used.to_uint64(),
    MESH2D_UNIFORM_DYNAMIC_STRIDE_BYTES,
  ).to_int()
  let next_instance_used = uniform_base_offset +
    MESH2D_UNIFORM_STRIDE_BYTES.to_int()
  if next_instance_used < 0 {
    render_diagnostics_record_mesh2d_drop_no_uniform_buf(self)
    return
  }
  guard ensure_mesh2d_instance_uniform_binding(
      mesh2d_resources,
      self,
      next_instance_used.to_uint64(),
    )
    is Some((instance_uniform_buf, instance_uniform_bg)) else {
    render_diagnostics_record_mesh2d_drop_no_uniform_buf(self)
    return
  }
  if next_instance_used > mesh2d_resources.state.val.mesh2d_instance_used {
    mesh2d_resources.state.val.mesh2d_instance_used = next_instance_used
  }
  self.queue.write_buffer(
    instance_uniform_buf,
    uniform_base_offset.to_uint64(),
    mesh2d_instance_uniform_bytes(x, y, rotation, scale_x, scale_y, 0U, 0U),
  )
  pass.set_pipeline(pipeline)
  pass.set_bind_group(0U, view_bg, [0U])
  pass.set_bind_group(1U, instance_uniform_bg, [
    uniform_base_offset.reinterpret_as_uint(),
  ])
  pass.set_vertex_buffer(0U, mesh.vertex_buf, 0UL, mesh.vertex_buf.size())
  render_diagnostics_record_mesh2d_executed_draw(self)
  if mesh.index_count == 0U {
    pass.draw(mesh.vertex_count, 1U, mesh.vertex_start, 0U)
  } else {
    gpu_mesh_bind_index_buffer(pass, mesh)
    pass.draw_indexed(
      mesh.index_count,
      1U,
      mesh.index_start,
      mesh.vertex_start.reinterpret_as_int(),
      0U,
    )
  }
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
  render_pipeline : @wgpu.RenderPipeline?,
) -> Unit {
  guard render_context_for_world(world) is Some(backend) else { return }
  render_diagnostics_record_mesh2d_draw(backend, mesh_id)
  guard mesh2d_gpu_resources_for_world(world) is Some(mesh2d_resources) else {
    return
  }
  let alpha_mode_kind = if color_a < 1.0F {
    MESH2D_ALPHA_MODE_KIND_BLEND
  } else {
    MESH2D_ALPHA_MODE_KIND_OPAQUE
  }
  let material_bind_group = host_material2d_wireframe_bind_group(
    color_r, color_g, color_b, color_a,
  )
  backend.draw_mesh_material_with_options(
    mesh2d_resources,
    mesh_id,
    x,
    y,
    rotation,
    scale_x,
    scale_y,
    alpha_mode_kind,
    material_bind_group,
    vertex_shader_path=None,
    fragment_shader_path=Some(MESH2D_WIREFRAME_SHADER_PATH),
    wireframe=true,
    render_pipeline~,
    pipeline_id=0UL,
  ) catch {
    err => debug_runtime_error("draw_mesh_wireframe", err)
  }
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
  material_bind_group~ : HostMaterial2dBindGroup,
  vertex_shader_path? : String? = None,
  fragment_shader_path? : String? = None,
  render_pipeline~ : @wgpu.RenderPipeline?,
  pipeline_id~ : UInt64,
) -> Unit {
  guard render_context_for_world(world) is Some(backend) else { return }
  render_diagnostics_record_mesh2d_draw(backend, mesh_id)
  guard mesh2d_gpu_resources_for_world(world) is Some(mesh2d_resources) else {
    return
  }
  backend.draw_mesh_material(
    mesh2d_resources,
    mesh_id,
    x,
    y,
    rotation,
    scale_x,
    scale_y,
    alpha_mode_kind,
    material_bind_group,
    vertex_shader_path~,
    fragment_shader_path~,
    render_pipeline~,
    pipeline_id~,
  ) catch {
    err => debug_runtime_error("draw_mesh_material", err)
  }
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
  render_pipeline : @wgpu.RenderPipeline?,
) -> Unit {
  guard render_context_for_world(world) is Some(backend) else { return }
  render_diagnostics_record_mesh2d_draw(backend, mesh_id)
  guard mesh2d_gpu_resources_for_world(world) is Some(mesh2d_resources) else {
    return
  }
  backend.draw_mesh2d_pipeline(
    mesh2d_resources,
    mesh_id,
    x,
    y,
    rotation,
    scale_x,
    scale_y,
    render_pipeline~,
  ) catch {
    err => debug_runtime_error("draw_mesh2d_pipeline", err)
  }
}

///|
pub fn draw_gizmo_line(
  world : @ecs.World,
  render_pipeline~ : @wgpu.RenderPipeline?,
  pipeline_id~ : UInt64,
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
  let line_width_value = if line_width < 1.0F { 1.0F } else { line_width }
  style_kind |> ignore
  gap_scale |> ignore
  line_scale |> ignore
  let dx = end_x - start_x
  let dy = end_y - start_y
  let length = Float::sqrt(dx * dx + dy * dy)
  if length <= 0.0F {
    return
  }
  let center_x = (start_x + end_x) * 0.5F
  let center_y = (start_y + end_y) * 0.5F
  let rotation = atan2f(dy, dx)
  let color_r = (start_r + end_r) * 0.5F
  let color_g = (start_g + end_g) * 0.5F
  let color_b = (start_b + end_b) * 0.5F
  let color_a = (start_a + end_a) * 0.5F
  draw_sprite(
    world,
    render_pipeline~,
    pipeline_id~,
    texture_id=-1,
    x=center_x,
    y=center_y,
    rotation~,
    scale_x=length,
    scale_y=line_width_value,
    color_r~,
    color_g~,
    color_b~,
    color_a~,
  )
}

///|

///|
pub extend HostMaterial2dTextureSampleType with Debug::{to_repr}

///|
pub extend HostMaterial2dTextureSampleType with Eq::{not_equal, equal}

///|
pub extend HostMaterial2dTextureViewDimension with Debug::{to_repr}

///|
pub extend HostMaterial2dTextureViewDimension with Eq::{not_equal, equal}
