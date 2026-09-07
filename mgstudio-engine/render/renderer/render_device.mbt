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
// Bevy source: `bevy/crates/bevy_render/src/renderer/render_device.rs`.

///|
/// This GPU device is responsible for the creation of most rendering and
/// compute resources.
///
/// Bevy stores a `WgpuWrapper<wgpu::Device>` here. mgstudio uses the same
/// logical shape over `wgpu_mbt.Device`; the legacy integer device handle API
/// below is retained only as the host-runtime compatibility boundary.
pub struct RenderDevice {
  device : WgpuWrapper[@wgpu.Device]
}

///|
// Bevy source: `bevy/crates/bevy_render/src/renderer/mod.rs`.
pub let render_device_resource_key : @ecs.ResourceKey[RenderDevice] = @ecs.register_resource(
  debug_name="mgstudio_render::RenderDevice",
)

///|
pub impl @app.Resource for RenderDevice with fn resource() {
  render_device_resource_key
}

///|
pub fn RenderDevice::new(device : WgpuWrapper[@wgpu.Device]) -> RenderDevice {
  { device, }
}

///|
pub fn RenderDevice::from_wgpu(device : @wgpu.Device) -> RenderDevice {
  RenderDevice::new(WgpuWrapper::new(device))
}

///|
pub fn RenderDevice::clone_ref(self : RenderDevice) -> RenderDevice {
  RenderDevice::from_wgpu(self.wgpu_device().add_ref())
}

///|
pub fn RenderDevice::from_backend(backend : RenderContext) -> RenderDevice {
  RenderDevice::from_wgpu(backend.device)
}

///|
pub fn RenderDevice::wgpu_device(self : RenderDevice) -> @wgpu.Device {
  self.device.get()
}

///|
pub fn RenderDevice::read_only_binding_type_is_uniform(
  self : RenderDevice,
  required_storage_buffers : Int,
) -> Bool {
  if required_storage_buffers <= 0 {
    return false
  }
  self
  .wgpu_device()
  .get_supported_read_only_binding_type_u32(
    required_storage_buffers.reinterpret_as_uint(),
  ) ==
  @wgpu.BUFFER_BINDING_TYPE_UNIFORM
}

///|
pub fn RenderDevice::supports_indirect_first_instance(
  self : RenderDevice,
) -> Bool {
  self
  .wgpu_device()
  .supported_features_contains_u32(@wgpu.FEATURE_NAME_INDIRECT_FIRST_INSTANCE)
}

///|
pub fn RenderDevice::supports_mesh_gpu_culling(self : RenderDevice) -> Bool {
  let device = self.wgpu_device()
  let backend_type = device.info_backend_type_u32()
  if backend_type == @wgpu.BACKEND_TYPE_OPEN_GL ||
    backend_type == @wgpu.BACKEND_TYPE_OPEN_GLES {
    return false
  }
  device.limits_max_compute_workgroup_size_x_u32() > 0U &&
  self.supports_indirect_first_instance() &&
  device.limits_max_storage_textures_per_shader_stage_u32() >= 12U &&
  device.limits_max_compute_workgroup_storage_size_u32() > 0U
}

///|
pub fn RenderDevice::create_command_encoder(
  self : RenderDevice,
) -> @wgpu.CommandEncoder {
  self.wgpu_device().create_command_encoder()
}

///|
pub fn RenderDevice::create_shader_module_wgsl(
  self : RenderDevice,
  source : String,
) -> @wgpu.ShaderModule {
  self.wgpu_device().create_shader_module_wgsl(source)
}

///|
pub fn RenderDevice::create_sampler_linear_clamp(
  self : RenderDevice,
) -> @render_resource.Sampler {
  @render_resource.Sampler::from_wgpu(
    self.wgpu_device().create_sampler_linear_clamp(),
  )
}

///|
pub fn RenderDevice::poll(self : RenderDevice, wait? : Bool = false) -> Bool {
  self.wgpu_device().poll(wait~)
}

///|
pub fn RenderDevice::supported_features_count_u64(
  self : RenderDevice,
) -> UInt64 {
  self.wgpu_device().supported_features_count_u64()
}

///|
pub fn RenderDevice::supported_feature_u32_at(
  self : RenderDevice,
  index : UInt64,
) -> UInt {
  self.wgpu_device().supported_feature_u32_at(index)
}

///|
pub fn RenderDevice::supports_rust_features_u64(
  self : RenderDevice,
  features : UInt64,
) -> Bool {
  self.wgpu_device().supports_rust_features_u64(features)
}

///|
pub fn RenderDevice::supported_rust_features_u64(self : RenderDevice) -> UInt64 {
  self.wgpu_device().supported_rust_features_u64()
}

///|
pub fn RenderDevice::limits_max_bind_groups_u32(self : RenderDevice) -> UInt {
  self.wgpu_device().limits_max_bind_groups_u32()
}

///|
pub fn RenderDevice::limits_max_immediate_size_u32(self : RenderDevice) -> UInt {
  self.wgpu_device().limits_max_immediate_size_u32()
}

///|
pub fn RenderDevice::limits_max_texture_array_layers_u32(
  self : RenderDevice,
) -> UInt {
  self.wgpu_device().limits_max_texture_array_layers_u32()
}

///|
pub fn RenderDevice::limits_max_storage_buffers_per_shader_stage_u32(
  self : RenderDevice,
) -> UInt {
  self.wgpu_device().limits_max_storage_buffers_per_shader_stage_u32()
}

///|
pub fn RenderDevice::limits_max_samplers_per_shader_stage_u32(
  self : RenderDevice,
) -> UInt {
  self.wgpu_device().limits_max_samplers_per_shader_stage_u32()
}

///|
pub fn RenderDevice::compressed_image_formats_mask(self : RenderDevice) -> Int {
  let device = self.wgpu_device()
  let mut mask = @asset.COMPRESSED_IMAGE_FORMAT_NONE
  if device.supported_features_contains_u32(
      @wgpu.FEATURE_NAME_TEXTURE_COMPRESSION_ASTC,
    ) {
    mask = mask | @asset.COMPRESSED_IMAGE_FORMAT_ASTC_LDR
  }
  if device.supported_features_contains_u32(
      @wgpu.FEATURE_NAME_TEXTURE_COMPRESSION_BC,
    ) {
    mask = mask | @asset.COMPRESSED_IMAGE_FORMAT_BC
  }
  if device.supported_features_contains_u32(
      @wgpu.FEATURE_NAME_TEXTURE_COMPRESSION_ETC2,
    ) {
    mask = mask | @asset.COMPRESSED_IMAGE_FORMAT_ETC2
  }
  mask
}

///|
pub fn RenderDevice::limits_max_binding_array_sampler_elements_per_shader_stage_u32(
  self : RenderDevice,
) -> UInt {
  self
  .wgpu_device()
  .limits_max_binding_array_sampler_elements_per_shader_stage_u32()
}

///|
pub fn RenderDevice::has_feature_native_texture_binding_array(
  self : RenderDevice,
) -> Bool {
  self.wgpu_device().has_feature_native_texture_binding_array()
}

///|
pub fn RenderDevice::has_feature_native_buffer_binding_array(
  self : RenderDevice,
) -> Bool {
  self.wgpu_device().has_feature_native_buffer_binding_array()
}

///|
pub fn RenderDevice::has_feature_native_storage_resource_binding_array(
  self : RenderDevice,
) -> Bool {
  self.wgpu_device().has_feature_native_storage_resource_binding_array()
}

///|
pub fn RenderDevice::has_feature_native_sampled_texture_and_storage_buffer_array_non_uniform_indexing(
  self : RenderDevice,
) -> Bool {
  self
  .wgpu_device()
  .has_feature_native_sampled_texture_and_storage_buffer_array_non_uniform_indexing()
}

///|
pub fn RenderDevice::supports_read_only_storage_buffer_binding(
  self : RenderDevice,
  required_storage_buffers_per_shader_stage : UInt,
) -> Bool {
  self
  .wgpu_device()
  .supports_read_only_storage_buffer_binding(
    required_storage_buffers_per_shader_stage,
  )
}

///|
pub fn RenderDevice::get_supported_read_only_binding_type_u32(
  self : RenderDevice,
  required_storage_buffers_per_shader_stage : UInt,
) -> UInt {
  self
  .wgpu_device()
  .get_supported_read_only_binding_type_u32(
    required_storage_buffers_per_shader_stage,
  )
}

///|
pub fn RenderDevice::queue(self : RenderDevice) -> RenderQueue {
  RenderQueue::from_wgpu(self.wgpu_device().queue())
}

///|
/// This queue is used to enqueue tasks for the GPU to execute asynchronously.
/// Mirrors Bevy's `RenderQueue(pub Arc<WgpuWrapper<Queue>>)` at the package
/// boundary; MoonBit native does not need the extra `Arc` layer.
pub struct RenderQueue {
  queue : WgpuWrapper[@wgpu.Queue]
}

///|
// Bevy source: `bevy/crates/bevy_render/src/renderer/mod.rs`.
pub let render_queue_resource_key : @ecs.ResourceKey[RenderQueue] = @ecs.register_resource(
  debug_name="mgstudio_render::RenderQueue",
)

///|
pub impl @app.Resource for RenderQueue with fn resource() {
  render_queue_resource_key
}

///|
pub fn RenderQueue::new(queue : WgpuWrapper[@wgpu.Queue]) -> RenderQueue {
  { queue, }
}

///|
pub fn RenderQueue::from_wgpu(queue : @wgpu.Queue) -> RenderQueue {
  RenderQueue::new(WgpuWrapper::new(queue))
}

///|
pub fn RenderQueue::clone_ref(self : RenderQueue) -> RenderQueue {
  RenderQueue::from_wgpu(self.wgpu_queue().add_ref())
}

///|
pub fn RenderQueue::from_backend(backend : RenderContext) -> RenderQueue {
  RenderQueue::from_wgpu(backend.queue)
}

///|
pub fn RenderQueue::wgpu_queue(self : RenderQueue) -> @wgpu.Queue {
  self.queue.get()
}

///|
pub fn RenderQueue::submit(
  self : RenderQueue,
  buffers : Array[@wgpu.CommandBuffer],
) -> Unit {
  self.wgpu_queue().submit(buffers)
}

///|
pub fn RenderQueue::submit_for_index(
  self : RenderQueue,
  buffers : Array[@wgpu.CommandBuffer],
) -> UInt64 {
  self.wgpu_queue().submit_for_index(buffers)
}

///|
pub fn RenderQueue::get_timestamp_period(self : RenderQueue) -> Float {
  self.wgpu_queue().get_timestamp_period()
}

///|
/// The handle to the physical device being used for rendering.
pub struct RenderAdapter {
  adapter : WgpuWrapper[@wgpu.Adapter]
}

///|
pub fn RenderAdapter::new(
  adapter : WgpuWrapper[@wgpu.Adapter],
) -> RenderAdapter {
  { adapter, }
}

///|
pub fn RenderAdapter::from_wgpu(adapter : @wgpu.Adapter) -> RenderAdapter {
  RenderAdapter::new(WgpuWrapper::new(adapter))
}

///|
pub fn RenderAdapter::clone_ref(self : RenderAdapter) -> RenderAdapter {
  RenderAdapter::from_wgpu(self.wgpu_adapter().add_ref())
}

///|
pub fn RenderAdapter::from_backend(backend : RenderContext) -> RenderAdapter {
  RenderAdapter::from_wgpu(backend.adapter)
}

///|
pub fn RenderAdapter::wgpu_adapter(self : RenderAdapter) -> @wgpu.Adapter {
  self.adapter.get()
}

///|
pub fn RenderAdapter::supported_rust_features_u64(
  self : RenderAdapter,
) -> UInt64 {
  self.wgpu_adapter().supported_rust_features_u64()
}

///|
pub fn RenderAdapter::supports_rust_features_u64(
  self : RenderAdapter,
  features : UInt64,
) -> Bool {
  self.wgpu_adapter().supports_rust_features_u64(features)
}

///|
/// The GPU instance used to initialize renderer resources and window surfaces.
pub struct RenderInstance {
  instance : WgpuWrapper[@wgpu.Instance]
}

///|
pub fn RenderInstance::new(
  instance : WgpuWrapper[@wgpu.Instance],
) -> RenderInstance {
  { instance, }
}

///|
pub fn RenderInstance::from_wgpu(instance : @wgpu.Instance) -> RenderInstance {
  RenderInstance::new(WgpuWrapper::new(instance))
}

///|
pub fn RenderInstance::clone_ref(self : RenderInstance) -> RenderInstance {
  RenderInstance::from_wgpu(self.wgpu_instance().add_ref())
}

///|
pub fn RenderInstance::from_backend(backend : RenderContext) -> RenderInstance {
  RenderInstance::from_wgpu(backend.instance)
}

///|
pub fn RenderInstance::wgpu_instance(self : RenderInstance) -> @wgpu.Instance {
  self.instance.get()
}

///|
pub struct RenderAdapterInfo {
  name : String
  vendor : String
  device : String
  device_id : UInt
  vendor_id : UInt
  device_type : UInt
  backend : UInt
}

///|
pub fn RenderAdapterInfo::from_adapter(
  adapter : RenderAdapter,
) -> RenderAdapterInfo {
  let raw = adapter.wgpu_adapter()
  {
    name: raw.info_description(),
    vendor: raw.info_vendor(),
    device: raw.info_device(),
    device_id: raw.info_device_id_u32(),
    vendor_id: raw.info_vendor_id_u32(),
    device_type: raw.info_adapter_type_u32(),
    backend: raw.info_backend_type_u32(),
  }
}

///|
pub fn RenderAdapterInfo::from_backend(
  backend : RenderContext,
) -> RenderAdapterInfo {
  RenderAdapterInfo::from_adapter(RenderAdapter::from_backend(backend))
}

///|
pub fn RenderAdapterInfo::name(self : RenderAdapterInfo) -> String {
  self.name
}

///|
pub fn RenderAdapterInfo::vendor(self : RenderAdapterInfo) -> String {
  self.vendor
}

///|
pub fn RenderAdapterInfo::device(self : RenderAdapterInfo) -> String {
  self.device
}

///|
pub fn RenderAdapterInfo::device_id(self : RenderAdapterInfo) -> UInt {
  self.device_id
}

///|
pub fn RenderAdapterInfo::vendor_id(self : RenderAdapterInfo) -> UInt {
  self.vendor_id
}

///|
pub fn RenderAdapterInfo::device_type(self : RenderAdapterInfo) -> UInt {
  self.device_type
}

///|
pub fn RenderAdapterInfo::backend(self : RenderAdapterInfo) -> UInt {
  self.backend
}

///|
pub fn RenderAdapterInfo::adreno_model(self : RenderAdapterInfo) -> Int? {
  render_adapter_info_adreno_model_from_name(self.name)
}

///|
fn render_adapter_info_adreno_model_from_name(name : String) -> Int? {
  let prefix = "Adreno (TM) "
  guard name.length() >= prefix.length() else { return None }
  guard name[0:prefix.length()].to_owned() == prefix else { return None }
  let mut value = 0
  let mut found_digit = false
  for index in prefix.length()..<name.length() {
    let code = name.code_unit_at(index).to_int()
    if code < 48 || code > 57 {
      break
    }
    found_digit = true
    value = value * 10 + (code - 48)
  }
  if found_digit {
    Some(value)
  } else {
    None
  }
}

///|
pub extend RenderDevice with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend RenderQueue with @Milky2018/mgstudio/app.Resource::{resource}
