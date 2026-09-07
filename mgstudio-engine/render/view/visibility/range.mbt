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
// Bevy source: `bevy/crates/bevy_render/src/view/visibility/range.rs`.

///|
pub const VISIBILITY_RANGES_STORAGE_BUFFER_COUNT : Int = 4

///|
pub const VISIBILITY_RANGE_UNIFORM_BUFFER_SIZE : Int = 64

///|
const RENDER_VISIBILITY_RANGE_PLUGIN_NAME : String = "mgstudio.render.view.visibility.range.RenderVisibilityRangePlugin"

///|
pub struct RenderVisibilityRangePlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn RenderVisibilityRangePlugin::RenderVisibilityRangePlugin() -> RenderVisibilityRangePlugin {
  RenderVisibilityRangePlugin::{ }
}

///|
pub fn render_visibility_range_plugin(
  app : @app.App[@ecs.World],
) -> @app.App[@ecs.World] {
  render_visibility_range_plugin_with(app, RenderVisibilityRangePlugin())
}

///|
pub fn render_visibility_range_plugin_with(
  app : @app.App[@ecs.World],
  plugin : RenderVisibilityRangePlugin,
) -> @app.App[@ecs.World] {
  ignore(plugin)
  @render.with_render_app(app, fn(sub_app : @app.SubApp[@ecs.World]) {
    let world = sub_app.world()
    ensure_render_visibility_ranges_resource(world)
    sub_app
    .add_systems(
      @render.render_extract_schedule_stage(),
      @app.system(extract_visibility_ranges_system),
    )
    .add_systems(
      @render.render_schedule_stage(),
      @app.system(write_render_visibility_ranges_system).in_set(
        @render.render_system_set_prepare_resources_flush,
      ),
    )
  })
}

///|
pub impl @app.Plugin for RenderVisibilityRangePlugin with fn name(_self) {
  RENDER_VISIBILITY_RANGE_PLUGIN_NAME
}

///|
pub impl @app.Plugin for RenderVisibilityRangePlugin with fn build(self, app) {
  render_visibility_range_plugin_with(app, self)
}

///|
pub(all) struct RenderVisibilityEntityInfo {
  buffer_index : Int
  is_abrupt : Bool
}

///|
pub struct RenderVisibilityRangesState {
  entity_count : Int
  range_count : Int
  buffer_dirty : Bool
  gpu_buffer : @wgpu.Buffer?
  gpu_capacity : UInt64
  gpu_binding_size : UInt64
}

///|
pub struct RenderVisibilityRanges {
  entities : @hashmap.HashMap[Int, RenderVisibilityEntityInfo]
  range_to_index : @hashmap.HashMap[String, Int]
  buffer : Array[@math.Vec4]
  state : Ref[RenderVisibilityRangesState]
}

///|
pub fn RenderVisibilityRanges::RenderVisibilityRanges() -> RenderVisibilityRanges {
  {
    entities: HashMap([]),
    range_to_index: HashMap([]),
    buffer: [],
    state: Ref({
      entity_count: 0,
      range_count: 0,
      buffer_dirty: true,
      gpu_buffer: None,
      gpu_capacity: 0UL,
      gpu_binding_size: 0UL,
    }),
  }
}

///|
fn RenderVisibilityRanges::release(self : RenderVisibilityRanges) -> Unit {
  let state = self.state.val
  if state.gpu_buffer is Some(buffer) {
    buffer.release()
  }
  self.state.val = {
    ..state,
    gpu_buffer: None,
    gpu_capacity: 0UL,
    gpu_binding_size: 0UL,
  }
}

///|
pub fn RenderVisibilityRanges::clear(self : RenderVisibilityRanges) -> Unit {
  self.entities.clear()
  self.range_to_index.clear()
  self.buffer.clear()
  self.state.val = {
    ..self.state.val,
    entity_count: 0,
    range_count: 0,
    buffer_dirty: true,
  }
}

///|
fn visibility_range_key(
  visibility_range : @root_visibility.VisibilityRange,
) -> String {
  let use_aabb = if visibility_range.use_aabb() { "1" } else { "0" }
  "\{visibility_range.start_margin_min()}|\{visibility_range.start_margin_max()}|\{visibility_range.end_margin_min()}|\{visibility_range.end_margin_max()}|\{use_aabb}"
}

///|
pub fn RenderVisibilityRanges::insert(
  self : RenderVisibilityRanges,
  entity_id : Int,
  visibility_range : @root_visibility.VisibilityRange,
) -> Unit {
  let state = self.state.val
  let mut entity_count = state.entity_count
  let mut range_count = state.range_count
  if self.entities.get(entity_id) is None {
    entity_count = entity_count + 1
  }
  let range_key = visibility_range_key(visibility_range)
  let buffer_index = match self.range_to_index.get(range_key) {
    Some(index) => index
    None => {
      let next_index = self.buffer.length()
      self.buffer.push(
        @math.Vec4::new(
          visibility_range.start_margin_min(),
          visibility_range.start_margin_max(),
          visibility_range.end_margin_min(),
          visibility_range.end_margin_max(),
        ),
      )
      self.range_to_index.set(range_key, next_index)
      range_count = range_count + 1
      next_index
    }
  }
  self.entities.set(entity_id, {
    buffer_index,
    is_abrupt: visibility_range.is_abrupt(),
  })
  self.state.val = { ..state, entity_count, range_count, buffer_dirty: true, }
}

///|
pub fn RenderVisibilityRanges::mark_flushed(
  self : RenderVisibilityRanges,
) -> Unit {
  self.state.val = { ..self.state.val, buffer_dirty: false, }
}

///|
pub fn RenderVisibilityRanges::entity_count(
  self : RenderVisibilityRanges,
) -> Int {
  self.state.val.entity_count
}

///|
pub fn RenderVisibilityRanges::range_count(
  self : RenderVisibilityRanges,
) -> Int {
  self.state.val.range_count
}

///|
pub fn RenderVisibilityRanges::buffer_dirty(
  self : RenderVisibilityRanges,
) -> Bool {
  self.state.val.buffer_dirty
}

///|
pub fn RenderVisibilityRanges::lod_index_for_entity(
  self : RenderVisibilityRanges,
  entity_id : Int,
) -> Int? {
  self.entities.get(entity_id).map(fn(info) { info.buffer_index })
}

///|
pub fn RenderVisibilityRanges::entity_has_crossfading_visibility_ranges(
  self : RenderVisibilityRanges,
  entity_id : Int,
) -> Bool {
  match self.entities.get(entity_id) {
    Some(info) => !info.is_abrupt
    None => false
  }
}

///|
pub fn RenderVisibilityRanges::buffer(
  self : RenderVisibilityRanges,
) -> Array[@math.Vec4] {
  self.buffer
}

///|
fn ensure_render_visibility_ranges_resource(world : @ecs.World) -> Unit {
  if world.get_resource(ecs_key_render_visibility_ranges) is None {
    world.insert_resource(
      ecs_key_render_visibility_ranges,
      RenderVisibilityRanges(),
    )
  }
}

///|
fn extract_visibility_ranges_system(render_world : @ecs.World) -> Unit {
  ensure_render_visibility_ranges_resource(render_world)
  let main_world = @render.render_source_world(render_world)
  let system_ticks = @app.current_system_ticks()
  let changed_ranges = main_world.changed_components(
    @root_visibility.ecs_key_visibility_range, system_ticks,
  )
  let removed_ranges = main_world.removed_components(
    @root_visibility.ecs_key_visibility_range, system_ticks,
  )
  let ranges = match
    render_world.get_resource_mut(ecs_key_render_visibility_ranges) {
    Some(value) => value
    None =>
      abort(
        "render visibility range: missing RenderVisibilityRanges resource in render world",
      )
  }
  if changed_ranges.is_empty() && removed_ranges.is_empty() {
    return
  }
  let query : @ecs.Query[@ecs.Read[@root_visibility.VisibilityRange], @ecs.All] = @ecs.query(
    main_world,
  )
  let next_ranges : Array[(Int, @root_visibility.VisibilityRange)] = []
  try! query.view(fn(entity, visibility_range) {
    next_ranges.push((entity.id, visibility_range.value()))
  })
  let value = ranges.peek()
  value.clear()
  for entry in next_ranges {
    value.insert(entry.0, entry.1)
  }
  ranges.set_changed()
}

///|
fn render_visibility_ranges_write(
  ranges : RenderVisibilityRanges,
  read_only_binding_type_uniform : Bool,
  device : @wgpu.Device,
  queue : @wgpu.Queue,
) -> Unit {
  if !ranges.buffer_dirty() {
    return
  }
  if visibility_ranges_should_use_uniform_buffer(
      ranges.range_count(),
      read_only_binding_type_uniform,
    ) {
    while ranges.buffer.length() > VISIBILITY_RANGE_UNIFORM_BUFFER_SIZE {
      ranges.buffer.pop() |> ignore
    }
    while ranges.buffer.length() < VISIBILITY_RANGE_UNIFORM_BUFFER_SIZE {
      ranges.buffer.push(@math.Vec4::new(0.0F, 0.0F, 0.0F, 0.0F))
    }
  } else if ranges.buffer.is_empty() {
    ranges.buffer.push(@math.Vec4::new(0.0F, 0.0F, 0.0F, 0.0F))
  }
  let bytes : Array[Byte] = []
  for range in ranges.buffer {
    for value in [range.x, range.y, range.z, range.w] {
      let bits = value.reinterpret_as_uint()
      bytes.push((bits & 0xFFU).to_byte())
      bytes.push(((bits >> 8) & 0xFFU).to_byte())
      bytes.push(((bits >> 16) & 0xFFU).to_byte())
      bytes.push(((bits >> 24) & 0xFFU).to_byte())
    }
  }
  let upload = Bytes::from_array(bytes)
  let required_size = if upload.length() == 0 {
    16UL
  } else {
    upload.length().to_uint64()
  }
  let state = ranges.state.val
  let gpu_buffer = match state.gpu_buffer {
    Some(existing) if state.gpu_capacity >= required_size => existing
    Some(existing) => {
      existing.release()
      let next = device.create_buffer(
        size=required_size,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_UNIFORM |
          @wgpu.BUFFER_USAGE_STORAGE |
          @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      )
      next.set_label("visibility ranges")
      next
    }
    None => {
      let next = device.create_buffer(
        size=required_size,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_UNIFORM |
          @wgpu.BUFFER_USAGE_STORAGE |
          @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      )
      next.set_label("visibility ranges")
      next
    }
  }
  queue.write_buffer(gpu_buffer, 0UL, upload)
  ranges.state.val = {
    ..state,
    buffer_dirty: false,
    gpu_buffer: Some(gpu_buffer),
    gpu_capacity: if state.gpu_capacity >= required_size {
      state.gpu_capacity
    } else {
      required_size
    },
    gpu_binding_size: required_size,
  }
}

///|
fn write_render_visibility_ranges_system(render_world : @ecs.World) -> Unit {
  let ranges = match
    render_world.get_resource_mut(ecs_key_render_visibility_ranges) {
    Some(v) => v
    None =>
      abort(
        "render visibility range: missing RenderVisibilityRanges resource in render world",
      )
  }
  let read_only_binding_type_uniform = match
    render_world.get_resource(@render.render_device_resource_key) {
    Some(render_device) =>
      render_device.read_only_binding_type_is_uniform(
        VISIBILITY_RANGES_STORAGE_BUFFER_COUNT,
      )
    None => false
  }
  guard render_world.get_resource(@render.render_device_resource_key)
    is Some(render_device) else {
    return
  }
  guard render_world.get_resource(@render.render_queue_resource_key)
    is Some(render_queue) else {
    return
  }
  render_visibility_ranges_write(
    ranges.peek(),
    read_only_binding_type_uniform,
    render_device.wgpu_device(),
    render_queue.wgpu_queue(),
  )
  ranges.set_changed()
}

///|
pub fn RenderVisibilityRanges::gpu_binding(
  self : RenderVisibilityRanges,
) -> @render.GpuVisibilityRangesBinding? {
  let state = self.state.val
  guard state.gpu_buffer is Some(buffer) else { return None }
  if state.gpu_binding_size == 0UL {
    return None
  }
  Some(
    @render.new_gpu_visibility_ranges_binding(buffer, state.gpu_binding_size),
  )
}

///|
pub fn visibility_ranges_should_use_uniform_buffer(
  range_count : Int,
  read_only_binding_type_uniform : Bool,
) -> Bool {
  read_only_binding_type_uniform &&
  range_count <= VISIBILITY_RANGE_UNIFORM_BUFFER_SIZE
}

///|
pub fn visibility_range_new(
  start_margin_min : Float,
  start_margin_max : Float,
  end_margin_min : Float,
  end_margin_max : Float,
  use_aabb : Bool,
) -> @root_visibility.VisibilityRange {
  @root_visibility.VisibilityRange::new(
    start_margin_min, start_margin_max, end_margin_min, end_margin_max, use_aabb,
  )
}

///|
pub fn visibility_range_always_visible() -> @root_visibility.VisibilityRange {
  @root_visibility.VisibilityRange::always_visible()
}

///|
pub fn visibility_range_invisible() -> @root_visibility.VisibilityRange {
  @root_visibility.VisibilityRange::invisible()
}

///|
pub let ecs_key_render_visibility_ranges : @ecs.ResourceKey[
  RenderVisibilityRanges,
] = @ecs.register_resource(
  debug_name="render.view.visibility.render_visibility_ranges",
  finalizer=fn(ranges : RenderVisibilityRanges) { ranges.release() },
)

///|
pub impl @app.Resource for RenderVisibilityRanges with fn resource() {
  ecs_key_render_visibility_ranges
}

///|
pub extend RenderVisibilityRangePlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend RenderVisibilityRanges with @Milky2018/mgstudio/app.Resource::{
  resource,
}
