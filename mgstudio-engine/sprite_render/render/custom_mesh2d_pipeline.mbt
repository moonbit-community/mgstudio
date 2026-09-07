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
pub struct CustomMesh2dPipelineDescriptor {
  shader_path : String
  phase : Int
  specialized_pipeline_ids : @hashmap.HashMap[
    String,
    @render_resource.CachedRenderPipelineId,
  ]
}

///|
pub fn CustomMesh2dPipelineDescriptor::new(
  shader_path : String,
  phase? : Int = 1,
) -> CustomMesh2dPipelineDescriptor {
  { shader_path, phase, specialized_pipeline_ids: HashMap([]), }
}

///|
pub fn CustomMesh2dPipelineDescriptor::shader_path(
  self : CustomMesh2dPipelineDescriptor,
) -> String {
  self.shader_path
}

///|
pub fn CustomMesh2dPipelineDescriptor::phase(
  self : CustomMesh2dPipelineDescriptor,
) -> Int {
  self.phase
}

///|
priv struct CustomMesh2dPipelineRegistrationEntry {
  type_name : String
  extract_slots_fn : (@ecs.World, CustomMesh2dPipelineSlots) -> Unit
}

///|
struct CustomMesh2dPipelineRegistrations {
  entries : Array[CustomMesh2dPipelineRegistrationEntry]
}

///|
pub fn CustomMesh2dPipelineRegistrations::new() -> CustomMesh2dPipelineRegistrations {
  { entries: [], }
}

///|
pub impl @app.Resource for CustomMesh2dPipelineRegistrations with fn resource() {
  custom_mesh2d_pipeline_registrations_key
}

///|
let custom_mesh2d_pipeline_registrations_key : @ecs.ResourceKey[
  CustomMesh2dPipelineRegistrations,
] = @ecs.register_resource(
  debug_name="mgstudio_sprite_render::CustomMesh2dPipelineRegistrations",
)

///|
fn CustomMesh2dPipelineRegistrations::register(
  self : CustomMesh2dPipelineRegistrations,
  entry : CustomMesh2dPipelineRegistrationEntry,
) -> Unit {
  for i in 0..<self.entries.length() {
    if self.entries[i].type_name == entry.type_name {
      self.entries[i] = entry
      return
    }
  }
  self.entries.push(entry)
}

///|
fn custom_mesh2d_pipeline_registrations_or_empty(
  world : @ecs.World,
) -> CustomMesh2dPipelineRegistrations {
  if world.get_resource(CustomMesh2dPipelineRegistrations::resource())
    is Some(registrations) {
    registrations
  } else {
    CustomMesh2dPipelineRegistrations::new()
  }
}

///|
pub fn CustomMesh2dPipelineRegistrations::contains_type_name(
  self : CustomMesh2dPipelineRegistrations,
  type_name : String,
) -> Bool {
  self.entries.any(fn(entry) { entry.type_name == type_name })
}

///|
pub fn CustomMesh2dPipelineRegistrations::entry_count(
  self : CustomMesh2dPipelineRegistrations,
) -> Int {
  self.entries.length()
}

///|
pub struct CustomMesh2dPipelineSlots {
  slots : @hashmap.HashMap[(Int, Int), CustomMesh2dPipelineDescriptor]
}

///|
pub fn CustomMesh2dPipelineSlots::new() -> CustomMesh2dPipelineSlots {
  { slots: HashMap([]), }
}

///|
fn custom_mesh2d_pipeline_entity_key(entity : @core.Entity) -> (Int, Int) {
  (entity.id, entity.generation)
}

///|
pub fn CustomMesh2dPipelineSlots::clear(
  self : CustomMesh2dPipelineSlots,
) -> Unit {
  self.slots.clear()
}

///|
pub fn CustomMesh2dPipelineSlots::set(
  self : CustomMesh2dPipelineSlots,
  entity : @core.Entity,
  descriptor : CustomMesh2dPipelineDescriptor,
) -> Unit {
  self.slots.set(custom_mesh2d_pipeline_entity_key(entity), descriptor)
}

///|
pub fn CustomMesh2dPipelineSlots::get(
  self : CustomMesh2dPipelineSlots,
  entity : @core.Entity,
) -> CustomMesh2dPipelineDescriptor? {
  self.slots.get(custom_mesh2d_pipeline_entity_key(entity))
}

///|
pub fn CustomMesh2dPipelineSlots::contains(
  self : CustomMesh2dPipelineSlots,
  entity : @core.Entity,
) -> Bool {
  self.slots.contains(custom_mesh2d_pipeline_entity_key(entity))
}

///|
pub impl @app.Resource for CustomMesh2dPipelineSlots with fn resource() {
  custom_mesh2d_pipeline_slots_key
}

///|
let custom_mesh2d_pipeline_slots_key : @ecs.ResourceKey[
  CustomMesh2dPipelineSlots,
] = @ecs.register_resource(
  debug_name="mgstudio_sprite_render::CustomMesh2dPipelineSlots",
)

///|
fn ensure_custom_mesh2d_pipeline_slots_resource_in_world(
  world : @ecs.World,
) -> Unit {
  if world.get_resource(CustomMesh2dPipelineSlots::resource()) is None {
    world.insert_resource(
      CustomMesh2dPipelineSlots::resource(),
      CustomMesh2dPipelineSlots::new(),
    )
  }
}

///|
fn ensure_custom_mesh2d_pipeline_registrations_resource_in_world(
  world : @ecs.World,
) -> Unit {
  if world.get_resource(CustomMesh2dPipelineRegistrations::resource()) is None {
    world.insert_resource(
      CustomMesh2dPipelineRegistrations::resource(),
      CustomMesh2dPipelineRegistrations::new(),
    )
  }
}

///|
pub fn[T] register_custom_mesh2d_pipeline_world(
  world : @ecs.World,
  type_name~ : String,
  component_key~ : @ecs.ComponentKey[T],
  descriptor~ : CustomMesh2dPipelineDescriptor,
) -> Unit {
  ensure_custom_mesh2d_pipeline_registrations_resource_in_world(world)
  ensure_custom_mesh2d_pipeline_slots_resource_in_world(world)
  let extract_slots = fn(
    source_world : @ecs.World,
    slots : CustomMesh2dPipelineSlots,
  ) -> Unit {
    source_world.for_each_component(component_key, fn(entity, _component) {
      slots.set(entity, descriptor)
    })
  }
  if world.get_resource_mut(CustomMesh2dPipelineRegistrations::resource())
    is Some(registrations) {
    registrations.modify(fn(value) {
      value.register({ type_name, extract_slots_fn: extract_slots, })
    })
  }
}

///|
pub fn custom_mesh2d_pipeline_slots_or_empty(
  world : @ecs.World,
) -> CustomMesh2dPipelineSlots {
  match world.get_resource(CustomMesh2dPipelineSlots::resource()) {
    Some(slots) => slots
    None => CustomMesh2dPipelineSlots::new()
  }
}

///|
pub fn extract_custom_mesh2d_pipeline_slots_world(world : @ecs.World) -> Unit {
  let source_world = @renderer.render_source_world(world)
  extract_custom_mesh2d_pipeline_slots_from_source(source_world, world)
}

///|
pub fn extract_custom_mesh2d_pipeline_slots_from_source(
  source_world : @ecs.World,
  world : @ecs.World,
) -> Unit {
  ensure_custom_mesh2d_pipeline_slots_resource_in_world(world)
  let registrations = custom_mesh2d_pipeline_registrations_or_empty(world)
  match world.get_resource_mut(CustomMesh2dPipelineSlots::resource()) {
    Some(slots_ref) =>
      slots_ref.modify(fn(slots) {
        slots.clear()
        for entry in registrations.entries {
          (entry.extract_slots_fn)(source_world, slots)
        }
      })
    None => ()
  }
}

///|
fn custom_mesh2d_pipeline_phase_for_draw(
  slots : CustomMesh2dPipelineSlots,
  mesh : ExtractedMesh2d,
) -> Int? {
  if mesh.payload.mesh_id <= 0 {
    return None
  }
  match slots.get(mesh.entity.main_entity) {
    Some(descriptor) => Some(descriptor.phase)
    None => None
  }
}

///|
fn draw_custom_mesh2d_pipeline_item(
  world : @ecs.World,
  slots : CustomMesh2dPipelineSlots,
  mesh : ExtractedMesh2d,
) -> Unit {
  guard slots.get(mesh.entity.main_entity) is Some(descriptor) else { return }
  guard @renderer.mesh_info(world, mesh.payload.mesh_id) is Some(mesh_info) else {
    return
  }
  guard @renderer.mesh2d_vertex_layout(world, mesh_id=mesh.payload.mesh_id)
    is Some(mesh_vertex_layout) else {
    return
  }
  guard custom_mesh2d_vertex_buffer_layout(mesh_vertex_layout)
    is Some(vertex_buffer_layout) else {
    return
  }
  guard @renderer.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return
  }
  guard tracked_pass.color_format_raw() is Some(target_format) else { return }
  guard @renderer.mesh2d_pipeline_bind_group_layouts(world)
    is Some(native_layout) else {
    return
  }
  guard world.get_resource(@renderer.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return
  }
  let with_depth = tracked_pass.has_depth()
  let cache_key = "\{descriptor.shader_path}:\{target_format.to_string()}:\{with_depth.to_string()}:\{mesh_info.primitive_topology().to_string()}:\{custom_mesh2d_vertex_layout_cache_key(vertex_buffer_layout)}"
  let pipeline_id = match descriptor.specialized_pipeline_ids.get(cache_key) {
    Some(id) => id
    None => {
      let shader_defs = custom_mesh2d_shader_defs(mesh_vertex_layout)
      let base = @renderer.RenderPipelineDescriptor::RenderPipelineDescriptor()
        .with_label(Some("custom_mesh2d_pipeline"))
        .with_native_layout(native_layout)
        .with_vertex(
          @renderer.VertexState::new(
            Some(descriptor.shader_path),
            shader_defs.copy(),
            Some("vertex"),
            [vertex_buffer_layout],
          ),
        )
        .with_fragment(
          Some(
            @renderer.FragmentState::new(
              Some(descriptor.shader_path),
              shader_defs,
              Some("fragment"),
              [
                Some(
                  @render_resource.ColorTargetState::new(
                    target_format,
                    @wgpu.COLOR_WRITE_MASK_ALL,
                    blend=Some(@render_resource.BlendState::alpha_blending()),
                  ),
                ),
              ],
            ),
          ),
        )
        .with_primitive(
          @renderer.PrimitiveState::PrimitiveState()
          .with_topology(mesh_info.primitive_topology())
          .with_strip_index_format(custom_mesh2d_strip_index_format(mesh_info))
          .with_cull_mode(Some(@wgpu.CULL_MODE_BACK)),
        )
      let pipeline_descriptor = if with_depth {
        base.with_depth_stencil(
          Some(
            @render_resource.DepthStencilState::new(
              @wgpu.TEXTURE_FORMAT_DEPTH32_FLOAT,
              false,
              @wgpu.COMPARE_FUNCTION_GREATER_EQUAL,
            ),
          ),
        )
      } else {
        base
      }
      let id = pipeline_cache.queue_render_pipeline(pipeline_descriptor)
      descriptor.specialized_pipeline_ids.set(cache_key, id)
      id
    }
  }
  let transform = mesh.payload.transform
  @renderer.draw_mesh2d_pipeline(
    world,
    mesh_id=mesh.payload.mesh_id,
    x=transform.translation.x,
    y=transform.translation.y,
    rotation=transform.rotation_z(),
    scale_x=transform.scale.x,
    scale_y=transform.scale.y,
    pipeline_id=pipeline_id.id(),
  )
}

///|
fn custom_mesh2d_vertex_attribute_descriptor(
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
fn custom_mesh2d_vertex_buffer_layout(
  layout : @mesh.MeshVertexBufferLayout,
) -> @mesh.VertexBufferLayout? {
  let attributes : Array[@mesh.VertexAttributeDescriptor] = []
  let known = [
    (@mesh.MeshVertexAttribute::position(), 0),
    (@mesh.MeshVertexAttribute::normal(), 1),
    (@mesh.MeshVertexAttribute::uv_0(), 2),
    (@mesh.MeshVertexAttribute::tangent(), 3),
    (@mesh.MeshVertexAttribute::color(), 4),
  ]
  for entry in known {
    if layout.contains(entry.0.id()) {
      attributes.push(
        custom_mesh2d_vertex_attribute_descriptor(entry.0, entry.1),
      )
    }
  }
  Some(layout.get_layout(attributes)) catch {
    _ => None
  }
}

///|
fn custom_mesh2d_shader_defs(
  layout : @mesh.MeshVertexBufferLayout,
) -> Array[@renderer.ShaderDefVal] {
  let defs : Array[@renderer.ShaderDefVal] = [
    UInt("PER_OBJECT_BUFFER_BATCH_SIZE", 128U),
  ]
  let known = [
    (@mesh.MeshVertexAttribute::position(), "VERTEX_POSITIONS"),
    (@mesh.MeshVertexAttribute::normal(), "VERTEX_NORMALS"),
    (@mesh.MeshVertexAttribute::uv_0(), "VERTEX_UVS"),
    (@mesh.MeshVertexAttribute::tangent(), "VERTEX_TANGENTS"),
    (@mesh.MeshVertexAttribute::color(), "VERTEX_COLORS"),
  ]
  for entry in known {
    if layout.contains(entry.0.id()) {
      defs.push(Flag(entry.1))
    }
  }
  defs
}

///|
fn custom_mesh2d_vertex_layout_cache_key(
  layout : @mesh.VertexBufferLayout,
) -> String {
  let mut key = "\{layout.array_stride.to_string()}:\{Repr(layout.step_mode).to_string()}"
  for attribute in layout.attributes {
    key = key +
      "|\{attribute.offset.to_string()}:\{Repr(attribute.format).to_string()}:\{attribute.shader_location.to_string()}"
  }
  key
}

///|
fn custom_mesh2d_strip_index_format(
  mesh_info : @renderer.HostGpuMeshInfo,
) -> UInt? {
  let topology = mesh_info.primitive_topology()
  if topology != @wgpu.PRIMITIVE_TOPOLOGY_LINE_STRIP &&
    topology != @wgpu.PRIMITIVE_TOPOLOGY_TRIANGLE_STRIP {
    return None
  }
  if mesh_info.index_count() <= 0 {
    None
  } else if mesh_info.uses_u32_indices() {
    Some(@wgpu.INDEX_FORMAT_UINT32)
  } else {
    Some(@wgpu.INDEX_FORMAT_UINT16)
  }
}

///|
priv struct Wireframe2dPipeline {
  specialized_pipeline_ids : @hashmap.HashMap[
    String,
    @render_resource.CachedRenderPipelineId,
  ]
}

///|
fn Wireframe2dPipeline::new() -> Wireframe2dPipeline {
  { specialized_pipeline_ids: HashMap([]), }
}

///|
let wireframe2d_pipeline_resource_key : @ecs.ResourceKey[Wireframe2dPipeline] = @ecs.register_resource(
  debug_name="mgstudio_sprite_render::Wireframe2dPipeline",
)

///|
fn init_wireframe2d_pipeline(world : @ecs.World) -> Unit {
  if world.get_resource(wireframe2d_pipeline_resource_key) is None {
    world.insert_resource(
      wireframe2d_pipeline_resource_key,
      Wireframe2dPipeline::new(),
    )
  }
}

///|
fn wireframe2d_pipeline_id(
  world : @ecs.World,
  mesh_id : Int,
  blend : Bool,
) -> @render_resource.CachedRenderPipelineId? {
  guard world.get_resource(wireframe2d_pipeline_resource_key)
    is Some(wireframe_pipeline) else {
    return None
  }
  guard world.get_resource(@renderer.pipeline_cache_resource_key)
    is Some(pipeline_cache) else {
    return None
  }
  guard @renderer.mesh_info(world, mesh_id) is Some(mesh_info) else {
    return None
  }
  guard @renderer.mesh2d_vertex_layout(world, mesh_id~)
    is Some(mesh_vertex_layout) else {
    return None
  }
  guard custom_mesh2d_vertex_buffer_layout(mesh_vertex_layout)
    is Some(vertex_buffer_layout) else {
    return None
  }
  guard @renderer.active_tracked_render_pass(world) is Some(tracked_pass) else {
    return None
  }
  guard tracked_pass.color_format_raw() is Some(target_format) else {
    return None
  }
  guard @renderer.mesh2d_wireframe_pipeline_bind_group_layouts(world)
    is Some(native_layout) else {
    return None
  }
  let with_depth = tracked_pass.has_depth()
  let cache_key = "\{target_format.to_string()}:\{with_depth.to_string()}:\{blend.to_string()}:\{mesh_info.primitive_topology().to_string()}:\{custom_mesh2d_vertex_layout_cache_key(vertex_buffer_layout)}"
  match wireframe_pipeline.specialized_pipeline_ids.get(cache_key) {
    Some(id) => Some(id)
    None => {
      let shader_defs = custom_mesh2d_shader_defs(mesh_vertex_layout)
      let base = @renderer.RenderPipelineDescriptor::RenderPipelineDescriptor()
        .with_label(Some("wireframe2d_pipeline"))
        .with_native_layout(native_layout)
        .with_immediate_size(16U)
        .with_vertex(
          @renderer.VertexState::new(
            Some(MESH2D_SHADER_PATH),
            shader_defs.copy(),
            Some("vertex"),
            [vertex_buffer_layout],
          ),
        )
        .with_fragment(
          Some(
            @renderer.FragmentState::new(
              Some(MESH2D_WIREFRAME_SHADER_PATH),
              shader_defs,
              Some("fragment"),
              [
                Some(
                  @render_resource.ColorTargetState::new(
                    target_format,
                    @wgpu.COLOR_WRITE_MASK_ALL,
                    blend=if blend {
                      Some(@render_resource.BlendState::alpha_blending())
                    } else {
                      None
                    },
                  ),
                ),
              ],
            ),
          ),
        )
        .with_primitive(
          @renderer.PrimitiveState::PrimitiveState()
          .with_topology(mesh_info.primitive_topology())
          .with_strip_index_format(custom_mesh2d_strip_index_format(mesh_info))
          .with_cull_mode(Some(@wgpu.CULL_MODE_NONE))
          .with_polygon_mode(Some(@wgpu.POLYGON_MODE_LINE)),
        )
      let descriptor = if with_depth {
        base.with_depth_stencil(
          Some(
            @render_resource.DepthStencilState::new(
              @wgpu.TEXTURE_FORMAT_DEPTH32_FLOAT,
              !blend,
              @wgpu.COMPARE_FUNCTION_GREATER_EQUAL,
            ),
          ),
        )
      } else {
        base
      }
      let id = pipeline_cache.queue_render_pipeline(descriptor)
      wireframe_pipeline.specialized_pipeline_ids.set(cache_key, id)
      Some(id)
    }
  }
}

///|
pub extend CustomMesh2dPipelineRegistrations with @Milky2018/mgstudio/app.Resource::{
  resource,
}

///|
pub extend CustomMesh2dPipelineSlots with @Milky2018/mgstudio/app.Resource::{
  resource,
}
