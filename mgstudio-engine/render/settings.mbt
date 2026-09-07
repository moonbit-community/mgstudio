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
// Bevy source: `bevy/crates/bevy_render/src/settings.rs`.

///|
pub(all) enum WgpuSettingsPriority {
  Compatibility
  Functionality
  WebGL2
} derive(Eq, Debug)

///|
pub fn WgpuSettingsPriority::default() -> WgpuSettingsPriority {
  Functionality
}

///|
pub struct WgpuSettings {
  device_label : String?
  backends : String?
  power_preference : String
  priority : WgpuSettingsPriority
  features_mask : UInt64
  disabled_features_mask : UInt64
  limits_profile : String
  constrained_limits_profile : String?
  force_fallback_adapter : Bool
  adapter_name : String?
} derive(Eq, Debug)

///|
pub fn WgpuSettings::WgpuSettings() -> WgpuSettings {
  {
    device_label: None,
    backends: Some("all"),
    power_preference: "high_performance",
    priority: Functionality,
    features_mask: 0UL,
    disabled_features_mask: 0UL,
    limits_profile: "default",
    constrained_limits_profile: None,
    force_fallback_adapter: false,
    adapter_name: None,
  }
}

///|
pub fn WgpuSettings::with_priority(
  self : WgpuSettings,
  priority : WgpuSettingsPriority,
) -> WgpuSettings {
  { ..self, priority, }
}

///|
pub fn WgpuSettings::with_backends(
  self : WgpuSettings,
  backends : String?,
) -> WgpuSettings {
  { ..self, backends, }
}

///|
pub fn WgpuSettings::with_power_preference(
  self : WgpuSettings,
  power_preference : String,
) -> WgpuSettings {
  { ..self, power_preference, }
}

///|
pub fn WgpuSettings::with_adapter_name(
  self : WgpuSettings,
  adapter_name : String?,
) -> WgpuSettings {
  { ..self, adapter_name, }
}

///|
pub fn WgpuSettings::with_force_fallback_adapter(
  self : WgpuSettings,
  force_fallback_adapter : Bool,
) -> WgpuSettings {
  { ..self, force_fallback_adapter, }
}

///|
pub struct RenderResources {
  backend : @renderer.RenderContext?
  device : @renderer.RenderDevice
  queue : @renderer.RenderQueue
  adapter_info : @renderer.RenderAdapterInfo
  render_adapter : @renderer.RenderAdapter
  instance : @renderer.RenderInstance
}

///|
pub fn RenderResources::new(
  device : @renderer.RenderDevice,
  queue : @renderer.RenderQueue,
  adapter_info : @renderer.RenderAdapterInfo,
  render_adapter : @renderer.RenderAdapter,
  instance : @renderer.RenderInstance,
) -> RenderResources {
  { backend: None, device, queue, adapter_info, render_adapter, instance, }
}

///|
pub fn RenderResources::from_backend(
  backend : @renderer.RenderContext,
) -> RenderResources {
  {
    backend: Some(backend),
    device: @renderer.RenderDevice::from_backend(backend).clone_ref(),
    queue: @renderer.RenderQueue::from_backend(backend).clone_ref(),
    adapter_info: @renderer.RenderAdapterInfo::from_backend(backend),
    render_adapter: @renderer.RenderAdapter::from_backend(backend).clone_ref(),
    instance: @renderer.RenderInstance::from_backend(backend).clone_ref(),
  }
}

///|
fn RenderResources::release(self : RenderResources) -> Unit {
  self.queue.wgpu_queue().release()
  self.device.wgpu_device().release()
  self.render_adapter.wgpu_adapter().release()
  self.instance.wgpu_instance().release()
  if self.backend is Some(backend) {
    @renderer.shutdown_render_context(backend)
  }
}

///|
pub fn RenderResources::device(
  self : RenderResources,
) -> @renderer.RenderDevice {
  self.device
}

///|
pub fn RenderResources::queue(self : RenderResources) -> @renderer.RenderQueue {
  self.queue
}

///|
pub fn RenderResources::adapter_info(
  self : RenderResources,
) -> @renderer.RenderAdapterInfo {
  self.adapter_info
}

///|
pub fn RenderResources::render_adapter(
  self : RenderResources,
) -> @renderer.RenderAdapter {
  self.render_adapter
}

///|
pub fn RenderResources::instance(
  self : RenderResources,
) -> @renderer.RenderInstance {
  self.instance
}

///|
// Bevy source: `bevy/crates/bevy_render/src/lib.rs` (`FutureRenderResources`).
priv struct FutureRenderResources {
  mut resources : RenderResources?
}

///|
fn FutureRenderResources::take(
  self : FutureRenderResources,
) -> RenderResources? {
  let resources = self.resources
  self.resources = None
  resources
}

///|
fn FutureRenderResources::is_some(self : FutureRenderResources) -> Bool {
  self.resources is Some(_)
}

///|
fn FutureRenderResources::release(self : FutureRenderResources) -> Unit {
  if self.resources is Some(resources) {
    resources.release()
    self.resources = None
  }
}

///|
let future_render_resources_resource_key : @ecs.ResourceKey[
  FutureRenderResources,
] = @ecs.register_resource(
  debug_name="mgstudio_render::FutureRenderResources",
  finalizer=fn(resources : FutureRenderResources) { resources.release() },
)

///|
fn insert_future_render_resources(
  render_creation : RenderCreation,
  main_world : @ecs.World,
) -> Bool {
  let future_resources : FutureRenderResources = { resources: None, }
  if render_creation.create_render(future_resources) {
    main_world.insert_resource(
      future_render_resources_resource_key, future_resources,
    )
    true
  } else {
    false
  }
}

///|
fn future_render_resources_ready(main_world : @ecs.World) -> Bool {
  match main_world.get_resource(future_render_resources_resource_key) {
    Some(resources) => resources.is_some()
    None => true
  }
}

///|
fn take_future_render_resources(main_world : @ecs.World) -> RenderResources? {
  match main_world.get_resource_mut(future_render_resources_resource_key) {
    Some(future_resources) => {
      let resources = future_resources.modify(fn(value) { value.take() })
      if resources is Some(_) {
        main_world.drop_resource(future_render_resources_resource_key) |> ignore
      }
      resources
    }
    None => None
  }
}

///|
pub let render_device_resource_key : @ecs.ResourceKey[@renderer.RenderDevice] = @renderer.render_device_resource_key

///|
pub let render_queue_resource_key : @ecs.ResourceKey[@renderer.RenderQueue] = @renderer.render_queue_resource_key

///|
pub let render_adapter_info_resource_key : @ecs.ResourceKey[
  @renderer.RenderAdapterInfo,
] = @ecs.register_resource(debug_name="mgstudio_render::RenderAdapterInfo")

///|
pub let render_adapter_resource_key : @ecs.ResourceKey[@renderer.RenderAdapter] = @ecs.register_resource(
  debug_name="mgstudio_render::RenderAdapter",
)

///|
pub let render_instance_resource_key : @ecs.ResourceKey[
  @renderer.RenderInstance,
] = @ecs.register_resource(debug_name="mgstudio_render::RenderInstance")

///|
// MoonBit has no Rust-style `Arc`/`Drop`. This private resource owns the native
// references exposed through the public Bevy-shaped render resources in one
// World. It is inserted before those resources so LIFO World cleanup releases
// feature resources first and the core handles last.
priv struct RenderResourceOwnership {
  device : @renderer.RenderDevice
  queue : @renderer.RenderQueue
  render_adapter : @renderer.RenderAdapter
  instance : @renderer.RenderInstance?
  mut released : Bool
}

///|
fn RenderResourceOwnership::new(
  device : @renderer.RenderDevice,
  queue : @renderer.RenderQueue,
  render_adapter : @renderer.RenderAdapter,
  instance : @renderer.RenderInstance?,
) -> RenderResourceOwnership {
  { device, queue, render_adapter, instance, released: false, }
}

///|
fn RenderResourceOwnership::release(self : RenderResourceOwnership) -> Unit {
  if self.released {
    return
  }
  self.released = true
  self.queue.wgpu_queue().release()
  self.device.wgpu_device().release()
  self.render_adapter.wgpu_adapter().release()
  if self.instance is Some(instance) {
    instance.wgpu_instance().release()
  }
}

///|
let render_resource_ownership_resource_key : @ecs.ResourceKey[
  RenderResourceOwnership,
] = @ecs.register_resource(
  debug_name="mgstudio_render::RenderResourceOwnership",
  finalizer=fn(ownership : RenderResourceOwnership) { ownership.release() },
)

///|
pub let pipeline_cache_resource_key : @ecs.ResourceKey[
  @render_resource.PipelineCache,
] = @ecs.register_resource(debug_name="mgstudio_render::PipelineCache", finalizer=fn(
  cache : @render_resource.PipelineCache,
) {
  cache.release()
})

///|
pub let pending_command_buffers_resource_key : @ecs.ResourceKey[
  @renderer.PendingCommandBuffers,
] = @ecs.register_resource(
  debug_name="mgstudio_render::PendingCommandBuffers",
  finalizer=fn(pending : @renderer.PendingCommandBuffers) { pending.cancel() },
)

///|
pub struct CurrentView {
  entity : @core.Entity
} derive(Eq, Debug)

///|
pub fn CurrentView::new(entity : @core.Entity) -> CurrentView {
  { entity, }
}

///|
pub fn CurrentView::entity(self : CurrentView) -> @core.Entity {
  self.entity
}

///|
pub let current_view_resource_key : @ecs.ResourceKey[CurrentView] = @ecs.register_resource(
  debug_name="mgstudio_render::CurrentView",
)

///|
pub fn init_pending_command_buffers_resource(world : @ecs.World) -> Unit {
  world.insert_resource(
    pending_command_buffers_resource_key,
    PendingCommandBuffers(),
  )
}

///|
pub fn flush_pending_command_buffers(world : @ecs.World) -> Unit {
  let pending = match world.get_resource(pending_command_buffers_resource_key) {
    Some(value) => value
    None => return
  }
  let queue = match world.get_resource(render_queue_resource_key) {
    Some(value) => value
    None => return
  }
  let render_device = world.get_resource(render_device_resource_key)
  let render_instance = world.get_resource(render_instance_resource_key)
  pending.submit(queue, render_device~, render_instance~)
}

///|
pub fn prepare_active_frame_submissions(world : @ecs.World) -> Unit {
  let pending = match world.get_resource(pending_command_buffers_resource_key) {
    Some(value) => value
    None => return
  }
  let screenshot_to_screen_pipelines = match
    world.get_resource(pipeline_cache_resource_key) {
    Some(cache) =>
      @render_view_window.prepared_screenshot_to_screen_pipelines(world, cache)
    None => []
  }
  @renderer.prepare_active_frame_submissions_for_world(
    world, pending, screenshot_to_screen_pipelines,
  )
}

///|
pub fn present_active_frames(world : @ecs.World) -> Unit {
  @renderer.present_active_frames_for_world(world)
}

///|
pub fn prepare_window_surfaces(world : @ecs.World) -> Unit {
  if world.get_resource(@render_view_window.extracted_windows_resource_key)
    is Some(windows) &&
    world.get_resource(@render_view_window.window_surfaces_resource_key)
    is Some(surfaces) {
    @render_view_window.create_surfaces(world, windows, surfaces)
  }
  if world.get_resource(pipeline_cache_resource_key) is Some(cache) {
    @render_view_window.prepare_screenshot_to_screen_pipelines(
      world,
      cache,
      @renderer.configured_surface_format_raws_for_world(world),
    )
  }
  @renderer.prepare_initial_surface_frames_for_world(world)
}

///|
fn process_pipeline_queue_system(world : @ecs.World) -> Unit {
  guard world.get_resource(pipeline_cache_resource_key) is Some(cache) else {
    return
  }
  cache.process_queue()
}

///|
fn pipeline_cache_shader_defs(
  values : Array[@render_resource.ShaderDefVal],
) -> Array[@shader.ShaderDefVal] {
  let result : Array[@shader.ShaderDefVal] = []
  for value in values {
    result.push(
      match value {
        Flag(name) => Bool(name, true)
        Bool(name, enabled) => Bool(name, enabled)
        Int(name, number) => Int(name, number)
        UInt(name, number) => UInt(name, number)
        String(name, text) => String(name, text)
      },
    )
  }
  result
}

///|
fn pipeline_cache_compile_shader(
  source_world : @ecs.World,
  path : String?,
  handle : @asset.Handle[@shader.Shader]?,
  shader_defs : Array[@render_resource.ShaderDefVal],
) -> String raise @renderer.RenderContextError {
  guard path is Some(shader_path) else {
    raise ShaderNotReady("pipeline shader path is not configured")
  }
  let defs = pipeline_cache_shader_defs(shader_defs)
  let compiled = match handle {
    Some(shader_handle) =>
      @shader.shader_runtime_compile_handle(
        source_world, shader_handle, shader_path, defs,
      ) catch {
        err => raise ShaderNotReady(err.message())
      }
    None =>
      @shader.shader_runtime_compile_source(source_world, shader_path, defs) catch {
        err => raise ShaderNotReady(err.message())
      }
  }
  match compiled {
    Some(source) => source
    None =>
      raise ShaderNotReady("pipeline shader is not loaded: \{shader_path}")
  }
}

///|
fn register_pipeline_cache_render_pipeline_descriptors(
  world : @ecs.World,
) -> Unit {
  guard world.get_resource(pipeline_cache_resource_key) is Some(cache) else {
    return
  }
  guard world.get_resource(render_device_resource_key) is Some(render_device) else {
    return
  }
  guard world.get_resource(render_instance_resource_key)
    is Some(render_instance) else {
    return
  }
  let source_world = render_source_world(world)
  guard source_world.get_resource(@asset.AssetServer::resource()) is Some(_) else {
    return
  }
  let pipelines = cache.pipelines()
  for pipeline_id in cache.waiting_pipelines() {
    let index = pipeline_id.to_int()
    if index < 0 || index >= pipelines.length() {
      continue
    }
    let cached_pipeline = pipelines[index]
    if !cached_pipeline.state().is_creating() {
      continue
    }
    match cached_pipeline.descriptor() {
      RenderPipelineDescriptor(descriptor) =>
        try {
          let vertex = descriptor.vertex()
          let vertex_shader_source = pipeline_cache_compile_shader(
            source_world,
            vertex.shader(),
            vertex.shader_handle(),
            vertex.shader_defs(),
          )
          let fragment_shader_source = match descriptor.fragment() {
            Some(fragment) =>
              Some(
                pipeline_cache_compile_shader(
                  source_world,
                  fragment.shader(),
                  fragment.shader_handle(),
                  fragment.shader_defs(),
                ),
              )
            None => None
          }
          let cached_id = @render_resource.CachedRenderPipelineId::new(
            pipeline_id,
          )
          let pipeline = @renderer.materialize_pipeline_cache_render_pipeline_descriptor(
            render_device, render_instance, vertex_shader_source, fragment_shader_source,
            descriptor,
          )
          cache.mark_render_pipeline_ready(cached_id, pipeline) catch {
            _ => ()
          }
        } catch {
          ShaderNotReady(message) =>
            cache.mark_pipeline_retryable_error(pipeline_id, message) catch {
              _ => ()
            }
          err => {
            // Bevy logs pipeline compilation failures
            // (`bevy_render/src/render_resource/pipeline_cache.rs`); without
            // this every mesh using the pipeline silently vanishes (ISS-482).
            @app.log_error(
              "failed to create render pipeline \{pipeline_id}: \{Repr(err)}",
            )
            cache.mark_pipeline_error(pipeline_id, Repr(err).to_string()) catch {
              _ => ()
            }
          }
        }
      ComputePipelineDescriptor(descriptor) =>
        try {
          let shader_source = pipeline_cache_compile_shader(
            source_world,
            descriptor.shader(),
            None,
            descriptor.shader_defs(),
          )
          let cached_id = @render_resource.CachedComputePipelineId::new(
            pipeline_id,
          )
          let pipeline = @renderer.materialize_pipeline_cache_compute_pipeline_descriptor(
            render_device, shader_source, descriptor,
          )
          cache.mark_compute_pipeline_ready(cached_id, pipeline) catch {
            _ => ()
          }
        } catch {
          ShaderNotReady(message) =>
            cache.mark_pipeline_retryable_error(pipeline_id, message) catch {
              _ => ()
            }
          err => {
            @app.log_error(
              "failed to create compute pipeline \{pipeline_id}: \{Repr(err)}",
            )
            cache.mark_pipeline_error(pipeline_id, Repr(err).to_string()) catch {
              _ => ()
            }
          }
        }
    }
  }
}

///|
pub fn RenderResources::unpack_into(
  self : RenderResources,
  main_world : @ecs.World,
  render_world : @ecs.World,
) -> Unit {
  if self.backend is Some(backend) {
    @renderer.install_render_context_resources(
      main_world, render_world, backend,
    )
  }
  let main_device = self.device.clone_ref()
  let main_queue = self.queue.clone_ref()
  let main_render_adapter = self.render_adapter.clone_ref()
  main_world.insert_resource(
    render_resource_ownership_resource_key,
    RenderResourceOwnership::new(
      main_device,
      main_queue,
      main_render_adapter,
      None,
    ),
  )
  main_world.insert_resource(render_device_resource_key, main_device)
  main_world.insert_resource(
    @asset.CompressedImageFormats::resource(),
    @asset.CompressedImageFormats::new(
      main_device.compressed_image_formats_mask(),
    ),
  )
  main_world.insert_resource(render_queue_resource_key, main_queue)
  main_world.insert_resource(
    render_adapter_info_resource_key,
    self.adapter_info,
  )
  main_world.insert_resource(render_adapter_resource_key, main_render_adapter)

  render_world.insert_resource(
    render_resource_ownership_resource_key,
    RenderResourceOwnership::new(
      self.device,
      self.queue,
      self.render_adapter,
      Some(self.instance),
    ),
  )
  render_world.insert_resource(render_instance_resource_key, self.instance)
  render_world.insert_resource(
    pipeline_cache_resource_key,
    @render_resource.PipelineCache::new(),
  )
  render_world.insert_resource(render_device_resource_key, self.device)
  render_world.insert_resource(
    @asset.CompressedImageFormats::resource(),
    @asset.CompressedImageFormats::new(
      self.device.compressed_image_formats_mask(),
    ),
  )
  render_world.insert_resource(render_queue_resource_key, self.queue)
  render_world.insert_resource(render_adapter_resource_key, self.render_adapter)
  render_world.insert_resource(
    render_adapter_info_resource_key,
    self.adapter_info,
  )
}

///|
pub(all) enum RenderCreation {
  Manual(RenderResources)
  Automatic(WgpuSettings)
}

///|
pub fn RenderCreation::manual(
  device : @renderer.RenderDevice,
  queue : @renderer.RenderQueue,
  adapter_info : @renderer.RenderAdapterInfo,
  render_adapter : @renderer.RenderAdapter,
  instance : @renderer.RenderInstance,
) -> RenderCreation {
  Manual(
    RenderResources::new(device, queue, adapter_info, render_adapter, instance),
  )
}

///|
pub fn RenderCreation::manual_resources(
  resources : RenderResources,
) -> RenderCreation {
  Manual(resources)
}

///|
pub fn RenderCreation::automatic(settings : WgpuSettings) -> RenderCreation {
  Automatic(settings)
}

///|
// Bevy source: `bevy/crates/bevy_render/src/settings.rs`
// (`RenderCreation::create_render`). Native renderer creation is synchronous,
// but resources still pass through FutureRenderResources so plugin startup and
// recovery use the same lifecycle boundary.
fn RenderCreation::create_render(
  self : RenderCreation,
  future_resources : FutureRenderResources,
) -> Bool {
  match self {
    Manual(resources) => future_resources.resources = Some(resources)
    Automatic(settings) => {
      guard settings.backends is Some(_) else { return false }
      guard @renderer.initialize_renderer() is Some(resources) else {
        return false
      }
      let (backend, device, queue, adapter_info, render_adapter, instance) = resources
      future_resources.resources = Some({
        backend: Some(backend),
        device,
        queue,
        adapter_info,
        render_adapter,
        instance,
      })
    }
  }
  true
}

///|
pub fn RenderCreation::default() -> RenderCreation {
  Automatic(WgpuSettings())
}

///|
pub extend CurrentView with Debug::{to_repr}

///|
pub extend CurrentView with Eq::{not_equal, equal}

///|
pub extend WgpuSettings with Debug::{to_repr}

///|
pub extend WgpuSettings with Eq::{not_equal, equal}

///|
pub extend WgpuSettingsPriority with Debug::{to_repr}

///|
pub extend WgpuSettingsPriority with Eq::{not_equal, equal}
