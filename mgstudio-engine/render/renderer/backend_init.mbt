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
pub fn RenderContext::new() -> RenderContext raise RenderContextError {
  let instance = @wgpu.Instance::create() catch {
    err => fatal("wgpu: Instance::create failed: \{err.message()}")
  }
  render_context_new_from_instance(instance, fail_stage=0)
}

///|
fn render_context_new_from_instance(
  instance : @wgpu.Instance,
  fail_stage~ : Int,
) -> RenderContext raise RenderContextError {
  let instance_owned = @ref.new(true)
  defer (if instance_owned.val { instance.release() })
  let adapter = instance.request_adapter_sync() catch {
    err =>
      fatal("wgpu: Instance::request_adapter_sync failed: \{err.message()}")
  }
  let adapter_owned = @ref.new(true)
  defer (if adapter_owned.val { adapter.release() })
  if fail_stage == 1 {
    fatal("wgpu: forced backend initialization failure after adapter")
  }
  let required_features : Array[UInt] = []
  if adapter.supported_features_contains_u32(
      @wgpu.FEATURE_NAME_TEXTURE_COMPRESSION_ASTC,
    ) {
    required_features.push(@wgpu.FEATURE_NAME_TEXTURE_COMPRESSION_ASTC)
  }
  if adapter.supported_features_contains_u32(
      @wgpu.FEATURE_NAME_TEXTURE_COMPRESSION_BC,
    ) {
    required_features.push(@wgpu.FEATURE_NAME_TEXTURE_COMPRESSION_BC)
  }
  if adapter.supported_features_contains_u32(
      @wgpu.FEATURE_NAME_TEXTURE_COMPRESSION_ETC2,
    ) {
    required_features.push(@wgpu.FEATURE_NAME_TEXTURE_COMPRESSION_ETC2)
  }
  if adapter.supports_known_rust_features_u64(@wgpu.FEATURES_DEPTH_CLIP_CONTROL) {
    required_features.push(@wgpu.FEATURE_NAME_DEPTH_CLIP_CONTROL)
  }
  if adapter.supports_known_rust_features_u64(@wgpu.FEATURES_SUBGROUP) {
    required_features.push(@wgpu.NATIVE_FEATURE_SUBGROUP)
  }
  if adapter.has_feature_native_subgroup_barrier() {
    required_features.push(@wgpu.NATIVE_FEATURE_SUBGROUP_BARRIER)
  }
  if adapter.has_feature_native_texture_adapter_specific_format_features() {
    required_features.push(
      @wgpu.NATIVE_FEATURE_TEXTURE_ADAPTER_SPECIFIC_FORMAT_FEATURES,
    )
  }
  if adapter.has_feature_native_u32(@wgpu.NATIVE_FEATURE_TEXTURE_BINDING_ARRAY) {
    required_features.push(@wgpu.NATIVE_FEATURE_TEXTURE_BINDING_ARRAY)
  }
  if adapter.has_feature_native_u32(@wgpu.NATIVE_FEATURE_BUFFER_BINDING_ARRAY) {
    required_features.push(@wgpu.NATIVE_FEATURE_BUFFER_BINDING_ARRAY)
  }
  if adapter.has_feature_native_u32(
      @wgpu.NATIVE_FEATURE_STORAGE_RESOURCE_BINDING_ARRAY,
    ) {
    required_features.push(@wgpu.NATIVE_FEATURE_STORAGE_RESOURCE_BINDING_ARRAY)
  }
  if adapter.has_feature_native_u32(
      @wgpu.NATIVE_FEATURE_SAMPLED_TEXTURE_AND_STORAGE_BUFFER_ARRAY_NON_UNIFORM_INDEXING,
    ) {
    required_features.push(
      @wgpu.NATIVE_FEATURE_SAMPLED_TEXTURE_AND_STORAGE_BUFFER_ARRAY_NON_UNIFORM_INDEXING,
    )
  }
  if adapter.supported_features_contains_u32(
      @wgpu.FEATURE_NAME_INDIRECT_FIRST_INSTANCE,
    ) {
    required_features.push(@wgpu.FEATURE_NAME_INDIRECT_FIRST_INSTANCE)
  }
  if adapter.supported_features_contains_u32(
      @wgpu.FEATURE_NAME_RG11_B10_UFLOAT_RENDERABLE,
    ) {
    required_features.push(@wgpu.FEATURE_NAME_RG11_B10_UFLOAT_RENDERABLE)
  }
  if adapter.supported_features_contains_u32(
      @wgpu.FEATURE_NAME_FLOAT32_FILTERABLE,
    ) {
    required_features.push(@wgpu.FEATURE_NAME_FLOAT32_FILTERABLE)
  }
  if adapter.has_feature_native_polygon_mode_line() {
    required_features.push(@wgpu.NATIVE_FEATURE_POLYGON_MODE_LINE)
  }
  if adapter.has_feature_native_vertex_writable_storage() {
    required_features.push(@wgpu.NATIVE_FEATURE_VERTEX_WRITABLE_STORAGE)
  }
  let adapter_max_immediate_size_u32 = adapter.limits_max_immediate_size_u32()
  let request_immediates = adapter.has_feature_native_immediates() &&
    adapter_max_immediate_size_u32 >= 4U
  if request_immediates {
    required_features.push(@wgpu.NATIVE_FEATURE_IMMEDIATES)
  }
  let required_max_immediate_size_u32 = if request_immediates {
    adapter_max_immediate_size_u32
  } else {
    0U
  }
  let adapter_max_sampled_textures_per_shader_stage_u32 = adapter.limits_max_sampled_textures_per_shader_stage_u32()
  let adapter_max_samplers_per_shader_stage_u32 = adapter.limits_max_samplers_per_shader_stage_u32()
  let adapter_max_binding_array_elements_per_shader_stage_u32 = adapter.limits_max_binding_array_elements_per_shader_stage_u32()
  let adapter_max_binding_array_sampler_elements_per_shader_stage_u32 = adapter.limits_max_binding_array_sampler_elements_per_shader_stage_u32()
  let device = adapter.request_device_sync_with_features_and_limits(
    instance,
    required_features,
    max_sampled_textures_per_shader_stage_u32=adapter_max_sampled_textures_per_shader_stage_u32,
    max_samplers_per_shader_stage_u32=adapter_max_samplers_per_shader_stage_u32,
    max_binding_array_elements_per_shader_stage_u32=adapter_max_binding_array_elements_per_shader_stage_u32,
    max_binding_array_sampler_elements_per_shader_stage_u32=adapter_max_binding_array_sampler_elements_per_shader_stage_u32,
    max_immediate_size_u32=required_max_immediate_size_u32,
  ) catch {
    err => fatal("wgpu: Adapter::request_device_sync failed: \{err.message()}")
  }
  let device_owned = @ref.new(true)
  defer (if device_owned.val { device.release() })
  if fail_stage == 2 {
    fatal("wgpu: forced backend initialization failure after device")
  }
  if @env.get_env_var("MGSTUDIO_WGPU_UNCAPTURED_ERROR_STDERR") is Some(flag) &&
    flag == "1" {
    @wgpu.set_uncaptured_error_stderr_enabled(true)
  }
  let queue = device.queue()
  let queue_owned = @ref.new(true)
  defer (if queue_owned.val { queue.release() })
  if fail_stage == 3 {
    fatal("wgpu: forced backend initialization failure after queue")
  }
  let backend = RenderContext::{
    shutdown_complete: false,
    instance,
    adapter,
    device,
    queue,
    diagnostics: render_diagnostics_runtime_state_default(),
    gpu_image_lookup: None,
    texture_resources: TextureGpuResources::new(),
    mesh_resources: @render_mesh.MeshGpuResources::new(),
    surface_resources: SurfaceGpuResources::new(),
  }
  queue_owned.val = false
  device_owned.val = false
  adapter_owned.val = false
  instance_owned.val = false
  backend
}
