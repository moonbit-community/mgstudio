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
const CONTACT_SHADOWS_PLUGIN_NAME : String = "mgstudio.pbr.ContactShadowsPlugin"

///|
/// Camera contact shadow settings aligned with Bevy's `ContactShadows`.
pub struct ContactShadows {
  linear_steps : Int
  thickness : Float
  length : Float
} derive(ToJson, FromJson)

///|
pub fn ContactShadows::ContactShadows() -> ContactShadows {
  { linear_steps: 16, thickness: 0.1F, length: 0.3F, }
}

///|
pub fn ContactShadows::new(
  linear_steps : Int,
  thickness : Float,
  length : Float,
) -> ContactShadows {
  {
    linear_steps: if linear_steps <= 0 {
      1
    } else {
      linear_steps
    },
    thickness: if thickness < 0.0F {
      0.0F
    } else {
      thickness
    },
    length: if length < 0.0F {
      0.0F
    } else {
      length
    },
  }
}

///|
pub fn ContactShadows::with_linear_steps(
  self : ContactShadows,
  linear_steps : Int,
) -> ContactShadows {
  ContactShadows::new(linear_steps, self.thickness, self.length)
}

///|
pub fn ContactShadows::with_thickness(
  self : ContactShadows,
  thickness : Float,
) -> ContactShadows {
  ContactShadows::new(self.linear_steps, thickness, self.length)
}

///|
pub fn ContactShadows::with_length(
  self : ContactShadows,
  length : Float,
) -> ContactShadows {
  ContactShadows::new(self.linear_steps, self.thickness, length)
}

///|
pub struct ContactShadowsUniform {
  linear_steps : UInt
  thickness : Float
  length : Float
} derive(ToJson, FromJson)

///|
pub fn ContactShadowsUniform::ContactShadowsUniform() -> ContactShadowsUniform {
  { linear_steps: 0U, thickness: 0.0F, length: 0.0F, }
}

///|
pub fn ContactShadowsUniform::from_settings(
  settings : ContactShadows,
) -> ContactShadowsUniform {
  {
    linear_steps: if settings.linear_steps <= 0 {
      0U
    } else {
      settings.linear_steps.reinterpret_as_uint()
    },
    thickness: if settings.thickness < 0.0F {
      0.0F
    } else {
      settings.thickness
    },
    length: if settings.length < 0.0F {
      0.0F
    } else {
      settings.length
    },
  }
}

///|
pub fn ContactShadowsUniform::disabled() -> ContactShadowsUniform {
  ContactShadowsUniform()
}

///|
pub fn ContactShadowsUniform::linear_steps(
  self : ContactShadowsUniform,
) -> UInt {
  self.linear_steps
}

///|
pub fn ContactShadowsUniform::thickness(self : ContactShadowsUniform) -> Float {
  self.thickness
}

///|
pub fn ContactShadowsUniform::length(self : ContactShadowsUniform) -> Float {
  self.length
}

///|
pub struct ViewContactShadowsUniformOffset {
  offset : UInt
} derive(ToJson, FromJson)

///|
pub let ecs_key_view_contact_shadows_uniform_offset : @ecs.ComponentKey[
  ViewContactShadowsUniformOffset,
] = @ecs.register_component(
  debug_name="render3d.view_contact_shadows_uniform_offset",
)

///|
pub fn ViewContactShadowsUniformOffset::new(
  offset : UInt,
) -> ViewContactShadowsUniformOffset {
  { offset, }
}

///|
pub fn ViewContactShadowsUniformOffset::offset(
  self : ViewContactShadowsUniformOffset,
) -> UInt {
  self.offset
}

///|
pub impl @ecs.Component for ViewContactShadowsUniformOffset with fn component() {
  ecs_key_view_contact_shadows_uniform_offset
}

///|
pub struct ContactShadowsBuffer {
  uniforms : Array[ContactShadowsUniform]
  mut alignment : Int
  mut gpu_buffer : @wgpu.Buffer?
  mut gpu_capacity : UInt64
}

///|
let contact_shadows_buffer_resource_key : @ecs.ResourceKey[ContactShadowsBuffer] = @ecs.register_resource(
  debug_name="render3d.contact_shadows_buffer",
  finalizer=fn(buffer : ContactShadowsBuffer) { buffer.release() },
)

///|
pub impl @app.Resource for ContactShadowsBuffer with fn resource() {
  contact_shadows_buffer_resource_key
}

///|
pub fn ContactShadowsBuffer::ContactShadowsBuffer() -> ContactShadowsBuffer {
  { uniforms: [], alignment: 256, gpu_buffer: None, gpu_capacity: 0UL, }
}

///|
fn ContactShadowsBuffer::release(self : ContactShadowsBuffer) -> Unit {
  if self.gpu_buffer is Some(buffer) {
    buffer.release()
    self.gpu_buffer = None
  }
  self.gpu_capacity = 0UL
}

///|
fn contact_shadows_aligned_size(size : Int, alignment : Int) -> Int {
  if alignment <= 1 {
    return size
  }
  (size + alignment - 1) / alignment * alignment
}

///|
pub fn ContactShadowsBuffer::set_alignment(
  self : ContactShadowsBuffer,
  alignment : UInt,
) -> Unit {
  self.alignment = if alignment == 0U {
    1
  } else {
    alignment.reinterpret_as_int()
  }
}

///|
pub fn ContactShadowsBuffer::stride(self : ContactShadowsBuffer) -> Int {
  contact_shadows_aligned_size(16, self.alignment)
}

///|
pub fn ContactShadowsBuffer::clear(self : ContactShadowsBuffer) -> Unit {
  self.uniforms.clear()
}

///|
pub fn ContactShadowsBuffer::push(
  self : ContactShadowsBuffer,
  uniform : ContactShadowsUniform,
) -> UInt {
  let offset = (self.uniforms.length() * self.stride()).reinterpret_as_uint()
  self.uniforms.push(uniform)
  offset
}

///|
pub fn ContactShadowsBuffer::len(self : ContactShadowsBuffer) -> Int {
  self.uniforms.length()
}

///|
pub fn ContactShadowsBuffer::uniform_at(
  self : ContactShadowsBuffer,
  offset : UInt,
) -> ContactShadowsUniform? {
  let byte_offset = offset.reinterpret_as_int()
  let stride = self.stride()
  if byte_offset < 0 || byte_offset % stride != 0 {
    return None
  }
  let index = byte_offset / stride
  if index < 0 || index >= self.uniforms.length() {
    None
  } else {
    Some(self.uniforms[index])
  }
}

///|
fn contact_shadows_push_u32_le(out : Array[Byte], value : UInt) -> Unit {
  out.push((value & 0xFFU).to_byte())
  out.push(((value >> 8) & 0xFFU).to_byte())
  out.push(((value >> 16) & 0xFFU).to_byte())
  out.push(((value >> 24) & 0xFFU).to_byte())
}

///|
fn ContactShadowsBuffer::gpu_bytes(self : ContactShadowsBuffer) -> Bytes {
  let bytes : Array[Byte] = []
  let stride = self.stride()
  for uniform in self.uniforms {
    contact_shadows_push_u32_le(bytes, uniform.linear_steps)
    contact_shadows_push_u32_le(bytes, uniform.thickness.reinterpret_as_uint())
    contact_shadows_push_u32_le(bytes, uniform.length.reinterpret_as_uint())
    contact_shadows_push_u32_le(bytes, 0U)
    for _ in 16..<stride {
      bytes.push(0)
    }
  }
  Bytes::from_array(bytes)
}

///|
pub fn ContactShadowsBuffer::write_buffer(
  self : ContactShadowsBuffer,
  device : @wgpu.Device,
  queue : @wgpu.Queue,
) -> Unit {
  let bytes = self.gpu_bytes()
  let required_size = if bytes.length() == 0 {
    16UL
  } else {
    bytes.length().to_uint64()
  }
  let buffer = match self.gpu_buffer {
    Some(existing) if self.gpu_capacity >= required_size => existing
    Some(existing) => {
      existing.release()
      let next = device.create_buffer(
        size=required_size,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      )
      next.set_label("contact shadows uniforms")
      self.gpu_capacity = required_size
      next
    }
    None => {
      let next = device.create_buffer(
        size=required_size,
        usage=@wgpu.BufferUsage::from_u64(
          @wgpu.BUFFER_USAGE_UNIFORM | @wgpu.BUFFER_USAGE_COPY_DST,
        ),
      )
      next.set_label("contact shadows uniforms")
      self.gpu_capacity = required_size
      next
    }
  }
  if bytes.length() > 0 {
    queue.write_buffer(buffer, 0UL, bytes)
  }
  self.gpu_buffer = Some(buffer)
}

///|
pub fn contact_shadows_gpu_binding_for_view(
  world : @ecs.World,
  view_entity : @core.Entity,
) -> @render.GpuContactShadowsBinding? {
  guard (try! world.get_by_key(
      view_entity,
      ViewContactShadowsUniformOffset::component(),
    ))
    is Some(offset) else {
    return None
  }
  guard world.get_resource(ContactShadowsBuffer::resource()) is Some(buffer) else {
    return None
  }
  guard buffer.gpu_buffer is Some(gpu_buffer) else { return None }
  Some(@render.new_gpu_contact_shadows_binding(gpu_buffer, offset.offset()))
}

///|
pub struct ContactShadowsPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn ContactShadowsPlugin::ContactShadowsPlugin() -> ContactShadowsPlugin {
  ContactShadowsPlugin::{ }
}

///|
pub impl @app.Plugin for ContactShadowsPlugin with fn name(_self) {
  CONTACT_SHADOWS_PLUGIN_NAME
}

///|
fn render3d_prepare_contact_shadows_system_in_render_app(
  world : @ecs.World,
) -> Unit {
  render3d_prepare_contact_shadows_system(world)
}

///|
pub impl @app.Plugin for ContactShadowsPlugin with fn build(self, app) {
  contact_shadows_plugin_install_with(app, self)
}

///|
pub fn contact_shadows_plugin_install(
  app : @app.App[@ecs.World],
) -> @app.App[@ecs.World] {
  contact_shadows_plugin_install_with(app, ContactShadowsPlugin())
}

///|
pub fn contact_shadows_plugin_install_with(
  app : @app.App[@ecs.World],
  _plugin : ContactShadowsPlugin,
) -> @app.App[@ecs.World] {
  let extract_plugin : @render.ExtractComponentPlugin[ContactShadows, Unit] = ExtractComponentPlugin()
  let next = @render.extract_component_plugin_with(app, extract_plugin)
  @render.with_render_app(next, fn(sub_app : @app.SubApp[@ecs.World]) {
    let world = sub_app.world()
    if world.get_resource(ContactShadowsBuffer::resource()) is None {
      world.insert_resource(
        ContactShadowsBuffer::resource(),
        ContactShadowsBuffer(),
      )
    }
    sub_app.add_systems(
      @render.render_schedule_stage(),
      @app.system(render3d_prepare_contact_shadows_system_in_render_app).in_set(
        @render.render_system_set_prepare_resources,
      ),
    )
  })
}

///|
pub fn render3d_contact_shadows_buffer_mut(
  world : @ecs.World,
) -> @ecs.ResourceMut[ContactShadowsBuffer]? {
  match world.get_resource_mut(ContactShadowsBuffer::resource()) {
    Some(buffer) => Some(buffer)
    None => None
  }
}

///|
pub fn render3d_contact_shadows_buffer_mut_or_init(
  world : @ecs.World,
) -> @ecs.ResourceMut[ContactShadowsBuffer] {
  if render3d_contact_shadows_buffer_mut(world) is None {
    world.insert_resource(
      ContactShadowsBuffer::resource(),
      ContactShadowsBuffer(),
    )
  }
  match render3d_contact_shadows_buffer_mut(world) {
    Some(buffer) => buffer
    None =>
      abort(
        "contact shadows buffer resource is missing after lazy initialization",
      )
  }
}

///|
pub fn render3d_prepare_contact_shadows_settings(
  world : @ecs.World,
  view_entities : Array[@core.Entity],
  buffer : ContactShadowsBuffer,
) -> Array[(@core.Entity, ViewContactShadowsUniformOffset)] {
  buffer.clear()
  let offsets = []
  for entity in view_entities {
    if !world.is_alive(entity) {
      continue
    }
    let maybe_settings = try! world.get_by_key(entity, ecs_key_contact_shadows)
    let uniform = match maybe_settings {
      Some(settings) => ContactShadowsUniform::from_settings(settings)
      None => ContactShadowsUniform::disabled()
    }
    let offset = buffer.push(uniform)
    offsets.push((entity, ViewContactShadowsUniformOffset::new(offset)))
  }
  offsets
}

///|
pub fn render3d_apply_view_contact_shadows_uniform_offsets(
  world : @ecs.World,
  offsets : Array[(@core.Entity, ViewContactShadowsUniformOffset)],
) -> Unit {
  for entry in offsets {
    let entity = entry.0
    let offset = entry.1
    if !world.is_alive(entity) {
      continue
    }
    world.set_by_key(
      entity, ecs_key_view_contact_shadows_uniform_offset, offset,
    ) catch {
      _ => ()
    }
  }
}

///|
pub fn render3d_prepare_contact_shadows_system(world : @ecs.World) -> Unit {
  guard world.get_resource(@render.RenderDevice::resource())
    is Some(render_device) else {
    return
  }
  guard world.get_resource(@render.RenderQueue::resource())
    is Some(render_queue) else {
    return
  }
  let sorted_cameras = @render.sorted_cameras_or_default(world)
  let buffer = render3d_contact_shadows_buffer_mut_or_init(world)
  let offsets = buffer.modify(fn(value) {
    value.set_alignment(
      render_device
      .wgpu_device()
      .limits_min_uniform_buffer_offset_alignment_u32(),
    )
    let offsets = render3d_prepare_contact_shadows_settings(
      world,
      sorted_cameras.camera_entities(),
      value,
    )
    value.write_buffer(render_device.wgpu_device(), render_queue.wgpu_queue())
    offsets
  })
  render3d_apply_view_contact_shadows_uniform_offsets(world, offsets)
}

///|
pub extend ContactShadows with @json.FromJson::{from_json}

///|
pub extend ContactShadows with ToJson::{to_json}

///|
pub extend ContactShadowsBuffer with @Milky2018/mgstudio/app.Resource::{
  resource,
}

///|
pub extend ContactShadowsPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend ContactShadowsUniform with @json.FromJson::{from_json}

///|
pub extend ContactShadowsUniform with ToJson::{to_json}

///|
pub extend ViewContactShadowsUniformOffset with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend ViewContactShadowsUniformOffset with @json.FromJson::{from_json}

///|
pub extend ViewContactShadowsUniformOffset with ToJson::{to_json}
