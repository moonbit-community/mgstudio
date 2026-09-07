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
/// Surface configuration and per-frame lifecycle.
///
/// Split from gpu.mbt to keep backend subsystems cohesive and closer to Bevy's module layout.

///|
priv struct SurfaceBinding {
  surface_id : NativeGpuSurface
  window : Int
  handle : @window_pkg.RawHandleWrapper
  target_id : Int
  mut needs_initial_present : Bool
}

///|
priv struct FrameBinding {
  surface_id : NativeGpuSurface
  target_id : Int
  mut needs_present : Bool
}

///|
priv struct WindowSurfaceRuntimeState {
  surfaces : Array[SurfaceBinding]
  mut next_surface_id : Int
  mut frame_count : UInt
  mut frames : Array[FrameBinding]
  screenshot : ScreenshotRuntimeState
}

///|
fn window_surface_runtime_state_default() -> WindowSurfaceRuntimeState {
  {
    surfaces: [],
    next_surface_id: 1,
    frame_count: 0U,
    frames: [],
    screenshot: screenshot_runtime_state_default(),
  }
}

///|
priv struct WindowSurfaceRuntimeOwner {
  state : WindowSurfaceRuntimeState
}

///|
priv struct WindowSurfaceRuntimeRef {
  state : WindowSurfaceRuntimeState
}

///|
let window_surface_runtime_owner_resource_key : @ecs.ResourceKey[
  WindowSurfaceRuntimeOwner,
] = @ecs.register_resource(
  debug_name="mgstudio_render::renderer::WindowSurfaceRuntimeOwner",
)

///|
let window_surface_runtime_ref_resource_key : @ecs.ResourceKey[
  WindowSurfaceRuntimeRef,
] = @ecs.register_resource(
  debug_name="mgstudio_render::renderer::WindowSurfaceRuntimeRef",
)

///|
fn install_window_surface_runtime_resources(
  main_world : @ecs.World,
  render_world : @ecs.World,
) -> Unit {
  let state = window_surface_runtime_state_default()
  main_world.insert_resource(window_surface_runtime_ref_resource_key, { state, })
  render_world.insert_resource(window_surface_runtime_owner_resource_key, {
    state,
  })
}

///|
fn window_surface_runtime_state_for_world(
  world : @ecs.World,
) -> WindowSurfaceRuntimeState? {
  match world.get_resource(window_surface_runtime_owner_resource_key) {
    Some(owner) => Some(owner.state)
    None =>
      match world.get_resource(window_surface_runtime_ref_resource_key) {
        Some(reference) => Some(reference.state)
        None => None
      }
  }
}

///|
fn next_surface_id(state : WindowSurfaceRuntimeState) -> NativeGpuSurface {
  let id = state.next_surface_id
  state.next_surface_id = state.next_surface_id + 1
  id
}

///|
fn surface_target_id_from_surface_id(surface_id : NativeGpuSurface) -> Int {
  -surface_id
}

///|
fn find_surface_binding(
  state : WindowSurfaceRuntimeState,
  surface_id : NativeGpuSurface,
) -> SurfaceBinding? {
  for binding in state.surfaces {
    if binding.surface_id == surface_id {
      return Some(binding)
    }
  }
  None
}

///|
fn remove_surface_runtime_bindings(
  state : WindowSurfaceRuntimeState,
  surface_id : NativeGpuSurface,
) -> Unit {
  let next_surfaces : Array[SurfaceBinding] = []
  for binding in state.surfaces {
    if binding.surface_id != surface_id {
      next_surfaces.push(binding)
    }
  }
  state.surfaces.clear()
  for binding in next_surfaces {
    state.surfaces.push(binding)
  }
  let next_frames : Array[FrameBinding] = []
  for binding in state.frames {
    if binding.surface_id != surface_id {
      next_frames.push(binding)
    }
  }
  state.frames.clear()
  for binding in next_frames {
    state.frames.push(binding)
  }
}

///|
fn find_surface_binding_by_window(
  state : WindowSurfaceRuntimeState,
  window : Int,
) -> SurfaceBinding? {
  for binding in state.surfaces {
    if binding.window == window {
      return Some(binding)
    }
  }
  None
}

///|
fn find_surface_binding_by_target_id(
  state : WindowSurfaceRuntimeState,
  target_id : Int,
) -> SurfaceBinding? {
  for binding in state.surfaces {
    if binding.target_id == target_id {
      return Some(binding)
    }
  }
  None
}

///|
fn record_active_frame(
  state : WindowSurfaceRuntimeState,
  surface_id : NativeGpuSurface,
  target_id : Int,
) -> Unit {
  for binding in state.frames {
    if binding.surface_id == surface_id {
      return
    }
  }
  state.frames.push({ surface_id, target_id, needs_present: false, })
}

///|
fn mark_frame_needs_present_for_target(
  state : WindowSurfaceRuntimeState,
  target_id : Int,
) -> Unit {
  for binding in state.frames {
    if binding.target_id == target_id {
      binding.needs_present = true
    }
  }
}

///|
fn frame_binding_should_present(
  state : WindowSurfaceRuntimeState,
  binding : FrameBinding,
) -> Bool {
  let needs_initial_present = match
    find_surface_binding_by_target_id(state, binding.target_id) {
    Some(surface) => surface.needs_initial_present
    None => false
  }
  frame_binding_should_present_state(
    binding.needs_present,
    needs_initial_present,
  )
}

///|
fn frame_binding_should_present_state(
  needs_present : Bool,
  needs_initial_present : Bool,
) -> Bool {
  if needs_present {
    return true
  }
  needs_initial_present
}

///|
fn mark_surface_initial_present_done(
  state : WindowSurfaceRuntimeState,
  target_id : Int,
) -> Unit {
  match find_surface_binding_by_target_id(state, target_id) {
    Some(surface) => surface.needs_initial_present = false
    None => ()
  }
}

///|
fn surface_state_index_by_surface_id(
  backend : RenderContext,
  surface_id : Int,
) -> Int? {
  for i in 0..<backend.surface_resources.state.val.surfaces.length() {
    if backend.surface_resources.state.val.surfaces[i].surface_id == surface_id {
      return Some(i)
    }
  }
  None
}

///|
fn surface_state_index_by_target_id(
  backend : RenderContext,
  target_id : Int,
) -> Int? {
  for i in 0..<backend.surface_resources.state.val.surfaces.length() {
    if backend.surface_resources.state.val.surfaces[i].target_id == target_id {
      return Some(i)
    }
  }
  None
}

///|
fn default_surface_target_id(backend : RenderContext) -> Int? {
  if backend.surface_resources.state.val.surfaces.length() == 0 {
    None
  } else {
    Some(backend.surface_resources.state.val.surfaces[0].target_id)
  }
}

///|
fn active_surface_state_index(backend : RenderContext) -> Int? {
  for i in 0..<backend.surface_resources.state.val.surfaces.length() {
    if backend.surface_resources.state.val.surfaces[i].active {
      return Some(i)
    }
  }
  None
}

///|
fn RenderContext::active_surface_target_id(self : RenderContext) -> Int? {
  guard active_surface_state_index(self) is Some(index) else { return None }
  Some(self.surface_resources.state.val.surfaces[index].target_id)
}

///|
fn set_active_surface_state_index(
  backend : RenderContext,
  active_index : Int,
) -> Unit {
  for i in 0..<backend.surface_resources.state.val.surfaces.length() {
    backend.surface_resources.state.val.surfaces[i].active = i == active_index
  }
}

///|
fn surface_present_mode_primary(requested_kind : Int) -> UInt {
  match requested_kind {
    SURFACE_PRESENT_MODE_FIFO => @wgpu.PRESENT_MODE_FIFO
    SURFACE_PRESENT_MODE_FIFO_RELAXED => @wgpu.PRESENT_MODE_FIFO_RELAXED
    SURFACE_PRESENT_MODE_IMMEDIATE => @wgpu.PRESENT_MODE_IMMEDIATE
    SURFACE_PRESENT_MODE_MAILBOX => @wgpu.PRESENT_MODE_MAILBOX
    _ => @wgpu.PRESENT_MODE_FIFO
  }
}

///|
fn surface_present_mode_candidates(requested_kind : Int) -> Array[UInt] {
  let candidates : Array[UInt] = []
  match requested_kind {
    SURFACE_PRESENT_MODE_AUTO_VSYNC => {
      candidates.push(@wgpu.PRESENT_MODE_FIFO_RELAXED)
      candidates.push(@wgpu.PRESENT_MODE_FIFO)
    }
    SURFACE_PRESENT_MODE_AUTO_NO_VSYNC => {
      candidates.push(@wgpu.PRESENT_MODE_IMMEDIATE)
      candidates.push(@wgpu.PRESENT_MODE_MAILBOX)
      candidates.push(@wgpu.PRESENT_MODE_FIFO)
    }
    SURFACE_PRESENT_MODE_MAILBOX => {
      candidates.push(@wgpu.PRESENT_MODE_MAILBOX)
      candidates.push(@wgpu.PRESENT_MODE_IMMEDIATE)
      candidates.push(@wgpu.PRESENT_MODE_FIFO)
    }
    _ => {
      let requested = surface_present_mode_primary(requested_kind)
      candidates.push(requested)
      candidates.push(@wgpu.PRESENT_MODE_FIFO)
    }
  }
  candidates
}

///|
fn surface_present_mode_resolve(
  surface : @wgpu.Surface,
  adapter : @wgpu.Adapter,
  requested_kind : Int,
) -> UInt {
  let supported_modes = surface.capabilities_present_modes(adapter)
  let candidates = surface_present_mode_candidates(requested_kind)
  for candidate in candidates {
    for supported in supported_modes {
      if supported == candidate {
        return candidate
      }
    }
  }
  if supported_modes.length() > 0 {
    return supported_modes[0]
  }
  @wgpu.PRESENT_MODE_FIFO
}

///|
fn surface_alpha_mode_resolve(requested_kind : Int) -> UInt {
  match requested_kind {
    SURFACE_COMPOSITE_ALPHA_MODE_OPAQUE => @wgpu.COMPOSITE_ALPHA_MODE_OPAQUE
    SURFACE_COMPOSITE_ALPHA_MODE_PRE_MULTIPLIED =>
      @wgpu.COMPOSITE_ALPHA_MODE_PREMULTIPLIED
    SURFACE_COMPOSITE_ALPHA_MODE_POST_MULTIPLIED =>
      @wgpu.COMPOSITE_ALPHA_MODE_UNPREMULTIPLIED
    SURFACE_COMPOSITE_ALPHA_MODE_INHERIT => @wgpu.COMPOSITE_ALPHA_MODE_INHERIT
    _ => @wgpu.COMPOSITE_ALPHA_MODE_AUTO
  }
}

///|
fn surface_desired_maximum_frame_latency_resolve(requested : Int) -> UInt {
  if requested >= 1 {
    requested.reinterpret_as_uint()
  } else {
    @wgpu.SURFACE_DEFAULT_DESIRED_MAXIMUM_FRAME_LATENCY
  }
}

///|
fn surface_preferred_format(
  surface : @wgpu.Surface,
  adapter : @wgpu.Adapter,
) -> @wgpu.TextureFormat {
  let formats = surface.capabilities_formats(adapter)
  if formats.length() == 0 {
    return @wgpu.TextureFormat::from_u32(@wgpu.TEXTURE_FORMAT_BGRA8_UNORM)
  }
  let mut preferred = formats[0]
  for available in formats {
    let format_raw = available.to_u32()
    if format_raw == @wgpu.TEXTURE_FORMAT_RGBA8_UNORM_SRGB ||
      format_raw == @wgpu.TEXTURE_FORMAT_BGRA8_UNORM_SRGB {
      preferred = available
      break
    }
  }
  preferred
}

///|
fn activate_surface_frame_for_target_with_state(
  backend : RenderContext,
  runtime_state : WindowSurfaceRuntimeState,
  target_id : Int,
) -> Bool {
  let desired_target_id = if target_id < 0 {
    target_id
  } else {
    match backend.active_surface_target_id() {
      Some(value) => value
      None =>
        match default_surface_target_id(backend) {
          Some(value) => value
          None => return false
        }
    }
  }
  guard desired_target_id < 0 else { return false }

  guard surface_state_index_by_target_id(backend, desired_target_id)
    is Some(index) else {
    return false
  }
  set_active_surface_state_index(backend, index)
  if backend.surface_resources.state.val.surfaces[index].frame is None {
    let surface_id = backend.surface_resources.state.val.surfaces[index].surface_id
    if backend.begin_frame_binding(
        surface_id,
        runtime_state.frame_count,
        runtime_state.screenshot,
      ) {
      record_active_frame(runtime_state, surface_id, desired_target_id)
    }
  }
  guard backend.surface_resources.state.val.surfaces[index].frame is Some(_) else {
    return false
  }
  true
}

///|
fn activate_existing_surface_frame_for_target(
  backend : RenderContext,
  target_id : Int,
) -> Bool {
  let desired_target_id = if target_id < 0 {
    target_id
  } else {
    match backend.active_surface_target_id() {
      Some(value) => value
      None => return false
    }
  }
  guard surface_state_index_by_target_id(backend, desired_target_id)
    is Some(index) else {
    return false
  }
  set_active_surface_state_index(backend, index)
  backend.surface_resources.state.val.surfaces[index].frame is Some(_)
}

///|
fn activate_surface_frame_for_target_in_world(
  world : @ecs.World,
  backend : RenderContext,
  target_id : Int,
) -> Bool {
  guard window_surface_runtime_state_for_world(world) is Some(runtime_state) else {
    return false
  }
  activate_surface_frame_for_target_with_state(
    backend, runtime_state, target_id,
  )
}

///|
fn activate_active_surface_frame_for_world(
  world : @ecs.World,
  backend : RenderContext,
) -> Bool {
  guard backend.active_surface_target_id() is Some(target_id) else {
    return false
  }
  activate_surface_frame_for_target_in_world(world, backend, target_id)
}

///|
fn render_context_for_active_frame_in_world(
  world : @ecs.World,
) -> RenderContext? {
  guard render_context_for_world(world) is Some(backend) else { return None }
  activate_active_surface_frame_for_world(world, backend) |> ignore
  Some(backend)
}

///|
fn set_active_surface_cleared_state(
  backend : RenderContext,
  cleared : Bool,
) -> Unit {
  guard active_surface_state_index(backend) is Some(index) else { return }
  backend.surface_resources.state.val.surfaces[index].cleared_this_frame = cleared
}

///|
fn surface_target_exists(backend : RenderContext, target_id : Int) -> Bool {
  surface_state_index_by_target_id(backend, target_id) is Some(_)
}

///|
fn surface_target_format(
  backend : RenderContext,
  target_id : Int,
) -> @wgpu.TextureFormat? {
  guard surface_state_index_by_target_id(backend, target_id) is Some(index) else {
    return None
  }
  backend.surface_resources.state.val.surfaces[index].surface_format
}

///|
fn RenderContext::active_frame(self : RenderContext) -> GpuFrameState? {
  guard active_surface_state_index(self) is Some(index) else { return None }
  self.surface_resources.state.val.surfaces[index].frame
}

///|
fn RenderContext::active_surface_state(
  self : RenderContext,
) -> GpuSurfaceState? {
  guard active_surface_state_index(self) is Some(index) else { return None }
  Some(self.surface_resources.state.val.surfaces[index])
}

///|
fn RenderContext::active_surface_is_cleared(self : RenderContext) -> Bool {
  match self.active_surface_state() {
    Some(surface) => surface.cleared_this_frame
    None => false
  }
}

///|
fn RenderContext::active_pass_state(self : RenderContext) -> GpuPassState? {
  match self.active_frame() {
    Some(frame) => frame.pass_state
    None => None
  }
}

///|
fn RenderContext::set_active_pass_state(
  self : RenderContext,
  pass_state : GpuPassState?,
) -> Unit {
  guard self.active_frame() is Some(frame) else { return }
  frame.pass_state = pass_state
}

///|
fn surface_target_size(backend : RenderContext, target_id : Int) -> (Int, Int)? {
  guard surface_state_index_by_target_id(backend, target_id) is Some(index) else {
    return None
  }
  let state = backend.surface_resources.state.val.surfaces[index]
  Some((state.configured_width, state.configured_height))
}

///|
pub(all) enum SurfaceAcquireResult {
  SurfaceAcquired(@wgpu.SurfaceTexture, @wgpu.Texture)
  SurfaceOutdated
  SurfaceOccluded
  SurfaceAcquireFailed(UInt)
}

///|
fn surface_texture_status_is_success(status : UInt) -> Bool {
  status == @wgpu.SURFACE_GET_CURRENT_TEXTURE_STATUS_SUCCESS_OPTIMAL ||
  status == @wgpu.SURFACE_GET_CURRENT_TEXTURE_STATUS_SUCCESS_SUBOPTIMAL
}

///|
fn surface_texture_status_name(status : UInt) -> String {
  if status == @wgpu.SURFACE_GET_CURRENT_TEXTURE_STATUS_SUCCESS_OPTIMAL {
    "SuccessOptimal"
  } else if status ==
    @wgpu.SURFACE_GET_CURRENT_TEXTURE_STATUS_SUCCESS_SUBOPTIMAL {
    "SuccessSuboptimal"
  } else if status == @wgpu.SURFACE_GET_CURRENT_TEXTURE_STATUS_TIMEOUT {
    "Timeout"
  } else if status == @wgpu.SURFACE_GET_CURRENT_TEXTURE_STATUS_OUTDATED {
    "Outdated"
  } else if status == @wgpu.SURFACE_GET_CURRENT_TEXTURE_STATUS_LOST {
    "Lost"
  } else if status == @wgpu.SURFACE_GET_CURRENT_TEXTURE_STATUS_OCCLUDED {
    "Occluded"
  } else if status == @wgpu.SURFACE_GET_CURRENT_TEXTURE_STATUS_DEVICE_LOST {
    "DeviceLost"
  } else if status == @wgpu.SURFACE_GET_CURRENT_TEXTURE_STATUS_ERROR {
    "Error"
  } else {
    "Unknown"
  }
}

///|
fn RenderContext::configure_surface_state_resolved(
  self : RenderContext,
  index : Int,
  width : Int,
  height : Int,
  present_mode_u32 : UInt,
  alpha_mode_u32 : UInt,
  desired_maximum_frame_latency_u32 : UInt,
) -> Unit {
  let state = self.surface_resources.state.val.surfaces[index]
  let w = if width <= 0 { 1U } else { width.reinterpret_as_uint() }
  let h = if height <= 0 { 1U } else { height.reinterpret_as_uint() }
  // Surface textures cannot be used as sampled textures (`texture_binding`).
  // Requesting RESOURCE usage triggers a wgpu-native validation error.
  let usage_bits = @wgpu.TEXTURE_USAGE_RENDER_ATTACHMENT |
    @wgpu.TEXTURE_USAGE_COPY_SRC
  let usage = @wgpu.TextureUsage::from_u64(usage_bits)
  let format = match state.surface_format {
    Some(surface_format) => surface_format
    None => surface_preferred_format(state.surface, self.adapter)
  }
  let configured = state.surface.configure_u32(
    self.adapter,
    self.device,
    w,
    h,
    usage,
    format,
    present_mode_u32,
    alpha_mode_u32,
    desired_maximum_frame_latency=desired_maximum_frame_latency_u32,
  )
  let configured_format = if configured {
    format
  } else {
    state.surface.configure_default(
      self.adapter,
      self.device,
      w,
      h,
      usage,
      desired_maximum_frame_latency=desired_maximum_frame_latency_u32,
    )
  }
  self.surface_resources.state.val.surfaces[index].configured_width = width
  self.surface_resources.state.val.surfaces[index].configured_height = height
  self.surface_resources.state.val.surfaces[index].configured_present_mode = present_mode_u32
  self.surface_resources.state.val.surfaces[index].configured_alpha_mode = alpha_mode_u32
  self.surface_resources.state.val.surfaces[index].configured_desired_maximum_frame_latency
  = desired_maximum_frame_latency_u32
  self.surface_resources.state.val.surfaces[index].surface_format = Some(
    configured_format,
  )
  if active_surface_state_index(self) is None {
    set_active_surface_state_index(self, index)
  }
}

///|
fn RenderContext::reconfigure_surface_state_with_existing_config(
  self : RenderContext,
  index : Int,
) -> Unit {
  let state = self.surface_resources.state.val.surfaces[index]
  if state.configured_width <= 0 || state.configured_height <= 0 {
    return
  }
  self.configure_surface_state_resolved(
    index,
    state.configured_width,
    state.configured_height,
    state.configured_present_mode,
    state.configured_alpha_mode,
    state.configured_desired_maximum_frame_latency,
  )
}

///|
fn RenderContext::acquire_surface_texture_once(
  self : RenderContext,
  index : Int,
) -> SurfaceAcquireResult {
  let st = self.surface_resources.state.val.surfaces[index].surface.get_current_texture()
  let status = st.status()
  if surface_texture_status_is_success(status) {
    let tex = st.take_texture_or_raise() catch {
      err => {
        st.release()
        debug("[renderer] begin_frame: \{err.message()}")
        return SurfaceAcquireFailed(status)
      }
    }
    return SurfaceAcquired(st, tex)
  }
  st.release()
  if status == @wgpu.SURFACE_GET_CURRENT_TEXTURE_STATUS_OUTDATED {
    SurfaceOutdated
  } else if status == @wgpu.SURFACE_GET_CURRENT_TEXTURE_STATUS_OCCLUDED {
    SurfaceOccluded
  } else {
    debug(
      "[renderer] begin_frame: wgpuSurfaceGetCurrentTexture failed (status=\{surface_texture_status_name(status)}, u32=\{status.to_string()})",
    )
    SurfaceAcquireFailed(status)
  }
}

///|
pub fn RenderContext::set_active_surface_target(
  self : RenderContext,
  target_id : Int,
) -> Unit {
  if target_id >= 0 {
    return
  }
  if !surface_target_exists(self, target_id) {
    return
  }
  guard surface_state_index_by_target_id(self, target_id) is Some(index) else {
    return
  }
  set_active_surface_state_index(self, index)
}

///|
pub fn RenderContext::create_surface_binding(
  self : RenderContext,
  surface_id : Int,
  target_id : Int,
  handle : @window_pkg.RawHandleWrapper,
) -> Unit {
  if surface_state_index_by_surface_id(self, surface_id) is Some(_) {
    return
  }
  let surface = self.instance.create_surface_from_window(handle) catch {
    err => abort("wgpu: failed to create window surface: \{err.message()}")
  }
  self.surface_resources.state.val.surfaces.push({
    surface_id,
    target_id,
    active: false,
    surface,
    surface_format: None,
    configured_width: 0,
    configured_height: 0,
    configured_present_mode: @wgpu.PRESENT_MODE_UNDEFINED,
    configured_alpha_mode: @wgpu.COMPOSITE_ALPHA_MODE_AUTO,
    configured_desired_maximum_frame_latency: @wgpu.SURFACE_DEFAULT_DESIRED_MAXIMUM_FRAME_LATENCY,
    msaa_texture: None,
    msaa_view: None,
    msaa_width: 0,
    msaa_height: 0,
    msaa_sample_count: 1,
    msaa_format: None,
    depth_attachments: Map([]),
    frame: None,
    cleared_this_frame: false,
  })
  if active_surface_state_index(self) is None {
    set_active_surface_state_index(
      self,
      self.surface_resources.state.val.surfaces.length() - 1,
    )
  }
}

///|
pub fn RenderContext::create_surface(
  self : RenderContext,
  handle : @window_pkg.RawHandleWrapper,
) -> Unit {
  self.create_surface_binding(1, -1, handle)
}

///|
fn RenderContext::release_surface_binding(
  self : RenderContext,
  surface_id : Int,
) -> Unit {
  guard surface_state_index_by_surface_id(self, surface_id) is Some(index) else {
    return
  }
  let was_active = self.surface_resources.state.val.surfaces[index].active
  self.release_frame_binding(surface_id)
  let removed = self.surface_resources.state.val.surfaces.remove(index)
  removed.release()
  if was_active && self.surface_resources.state.val.surfaces.length() > 0 {
    set_active_surface_state_index(self, 0)
  }
}

///|
fn RenderContext::configure_surface_binding(
  self : RenderContext,
  runtime_state : WindowSurfaceRuntimeState,
  surface_id : Int,
  width : Int,
  height : Int,
  present_mode_kind : Int,
  composite_alpha_mode_kind : Int,
  desired_maximum_frame_latency : Int,
) -> Unit {
  guard surface_state_index_by_surface_id(self, surface_id) is Some(index) else {
    return
  }
  let state = self.surface_resources.state.val.surfaces[index]
  let window_handle = match find_surface_binding(runtime_state, surface_id) {
    Some(binding) => binding.handle.window_handle()
    None => abort("wgpu: missing window handle for surface \{surface_id}")
  }
  state.surface.sync_macos_window_handle(window_handle) catch {
    err =>
      abort(
        "wgpu: failed to synchronize macOS window surface: \{err.message()}",
      )
  }
  let present_mode_u32 = surface_present_mode_resolve(
    state.surface,
    self.adapter,
    present_mode_kind,
  )
  let alpha_mode_u32 = surface_alpha_mode_resolve(composite_alpha_mode_kind)
  let desired_maximum_frame_latency_u32 = surface_desired_maximum_frame_latency_resolve(
    desired_maximum_frame_latency,
  )
  if width == state.configured_width &&
    height == state.configured_height &&
    present_mode_u32 == state.configured_present_mode &&
    alpha_mode_u32 == state.configured_alpha_mode &&
    desired_maximum_frame_latency_u32 ==
    state.configured_desired_maximum_frame_latency {
    return
  }
  self.configure_surface_state_resolved(
    index, width, height, present_mode_u32, alpha_mode_u32, desired_maximum_frame_latency_u32,
  )
}

///|
fn RenderContext::begin_frame_binding(
  self : RenderContext,
  surface_id : Int,
  frame_count : UInt,
  screenshot_state : ScreenshotRuntimeState,
) -> Bool {
  guard surface_state_index_by_surface_id(self, surface_id) is Some(index) else {
    return false
  }
  let target_id = self.surface_resources.state.val.surfaces[index].target_id
  self.set_active_surface_target(target_id)
  self.surface_resources.state.val.surfaces[index].cleared_this_frame = false

  let acquired = match self.acquire_surface_texture_once(index) {
    SurfaceAcquired(st, tex) => Some((st, tex))
    SurfaceOutdated => {
      self.reconfigure_surface_state_with_existing_config(index)
      match self.acquire_surface_texture_once(index) {
        SurfaceAcquired(st, tex) => Some((st, tex))
        SurfaceOccluded => None
        SurfaceOutdated => {
          debug(
            "[renderer] begin_frame: could not get swap chain texture after configuring. Cause: Outdated",
          )
          None
        }
        SurfaceAcquireFailed(status) => {
          debug(
            "[renderer] begin_frame: could not get swap chain texture after configuring. Cause: \{surface_texture_status_name(status)}",
          )
          None
        }
      }
    }
    SurfaceOccluded => None
    SurfaceAcquireFailed(_) => None
  }
  guard acquired is Some((st, tex)) else { return false }
  let view = tex.create_view()
  view.set_label("mgstudio_surface_view")
  let encoder = self.device.create_command_encoder()
  self.surface_resources.state.val.surfaces[index].frame = Some({
    surface_tex: st,
    surface_texture: tex,
    surface_view: view,
    present_view: None,
    screenshot_capture_texture: None,
    screenshot_capture_format_raw: 0U,
    encoder,
    pass: None,
    pass_state: None,
    frame_count,
    prepass_attachments_used: Map([]),
    mesh3d: gpu_frame_mesh3d_state_default(),
    sprite_resources: None,
    sprite_flush_count: 0,
    ui_resources: None,
    mesh2d_resources: None,
    mesh3d_resources: None,
    motion_vector_resources: None,
    transient_buffers: [],
    transient_bind_groups: [],
    transient_texture_views: [],
  })
  prepare_surface_capture_frame(screenshot_state, self)
  true
}

///|
fn RenderContext::prepare_initial_surface_frames(
  self : RenderContext,
  runtime_state : WindowSurfaceRuntimeState,
) -> Unit {
  for binding in runtime_state.surfaces {
    if !binding.needs_initial_present {
      continue
    }
    guard surface_state_index_by_surface_id(self, binding.surface_id)
      is Some(index) else {
      continue
    }
    let surface_state = self.surface_resources.state.val.surfaces[index]
    if surface_state.configured_width <= 0 ||
      surface_state.configured_height <= 0 {
      continue
    }
    if self.begin_frame_binding(
        binding.surface_id,
        runtime_state.frame_count,
        runtime_state.screenshot,
      ) {
      record_active_frame(runtime_state, binding.surface_id, binding.target_id)
    }
  }
}

///|
fn RenderContext::prepare_frame_submission_binding(
  self : RenderContext,
  runtime_state : WindowSurfaceRuntimeState,
  surface_id : Int,
  pending_command_buffers : PendingCommandBuffers,
  screenshot_to_screen_pipelines : Array[PreparedScreenshotToScreenPipeline],
) -> Unit raise RenderContextError {
  guard surface_state_index_by_surface_id(self, surface_id) is Some(index) else {
    return
  }
  let target_id = self.surface_resources.state.val.surfaces[index].target_id
  if !activate_surface_frame_for_target_with_state(
      self, runtime_state, target_id,
    ) {
    return
  }
  guard self.active_frame() is Some(frame) else { return }
  if frame.pass is Some(pass) {
    flush_mesh2d_batches(self)
    flush_ui_shadow_batches(self)
    flush_ui_slice_batches(self)
    flush_ui_batches(self)
    flush_sprite_batches(self)
    render_pass_timing_end_active_pass(self)
    pass.end()
    pass.release()
    frame.pass = None
    frame.pass_state = None
  }
  let command_encoding_trace_start_us = @app.timeline_trace_begin_span(
    RenderQueue,
    "renderer.command_encoding",
  )
  screenshot_encode_active_surface_captures(
    runtime_state.screenshot,
    self,
    frame,
    pending_command_buffers,
    screenshot_to_screen_pipelines,
  )
  screenshot_present_surface_capture(runtime_state.screenshot, self)
  screenshot_encode_pending_texture_captures(
    runtime_state.screenshot,
    self,
    pending_command_buffers,
  )
  let cmd = frame.encoder.finish()
  pending_command_buffers.push_one(cmd)
  @app.timeline_trace_end_span(
    RenderQueue,
    "renderer.command_encoding",
    command_encoding_trace_start_us,
  )
}

///|
fn RenderContext::present_frame_binding(
  self : RenderContext,
  runtime_state : WindowSurfaceRuntimeState,
  surface_id : Int,
) -> Unit {
  guard surface_state_index_by_surface_id(self, surface_id) is Some(index) else {
    return
  }
  let target_id = self.surface_resources.state.val.surfaces[index].target_id
  if !activate_surface_frame_for_target_with_state(
      self, runtime_state, target_id,
    ) {
    return
  }
  guard self.active_frame() is Some(frame) else { return }
  let present_wait_trace_start_us = @app.timeline_trace_begin_span(
    RenderQueue,
    "renderer.present_wait",
  )
  self.surface_resources.state.val.surfaces[index].surface.present() |> ignore
  self.instance.process_events()
  @app.timeline_trace_end_span(
    RenderQueue,
    "renderer.present_wait",
    present_wait_trace_start_us,
  )
  for bind_group in frame.transient_bind_groups {
    bind_group.release()
  }
  frame.transient_bind_groups.clear()
  for buffer in frame.transient_buffers {
    buffer.release()
  }
  frame.transient_buffers.clear()
  for view in frame.transient_texture_views {
    view.release()
  }
  frame.transient_texture_views.clear()
  frame.encoder.release()
  if frame.present_view is Some(present_view) {
    present_view.release()
  }
  frame.surface_view.release()
  if frame.screenshot_capture_texture is Some(capture_texture) {
    capture_texture.release()
  }
  frame.surface_texture.release()
  frame.surface_tex.release()
  self.surface_resources.state.val.surfaces[index].frame = None
  self.surface_resources.state.val.surfaces[index].cleared_this_frame = false
  render_diagnostics_end_frame(self)
}

///|
fn RenderContext::release_frame_binding(
  self : RenderContext,
  surface_id : Int,
) -> Unit {
  guard surface_state_index_by_surface_id(self, surface_id) is Some(index) else {
    return
  }
  guard self.surface_resources.state.val.surfaces[index].frame is Some(frame) else {
    return
  }
  for bind_group in frame.transient_bind_groups {
    bind_group.release()
  }
  frame.transient_bind_groups.clear()
  for buffer in frame.transient_buffers {
    buffer.release()
  }
  frame.transient_buffers.clear()
  for view in frame.transient_texture_views {
    view.release()
  }
  frame.transient_texture_views.clear()
  frame.encoder.release()
  if frame.present_view is Some(present_view) {
    present_view.release()
  }
  frame.surface_view.release()
  if frame.screenshot_capture_texture is Some(capture_texture) {
    capture_texture.release()
  }
  frame.surface_texture.release()
  frame.surface_tex.release()
  self.surface_resources.state.val.surfaces[index].frame = None
  self.surface_resources.state.val.surfaces[index].cleared_this_frame = false
}

///|
fn RenderContext::prepare_active_frame_submissions(
  self : RenderContext,
  runtime_state : WindowSurfaceRuntimeState,
  pending_command_buffers : PendingCommandBuffers,
  screenshot_to_screen_pipelines : Array[PreparedScreenshotToScreenPipeline],
) -> Unit raise RenderContextError {
  for binding in runtime_state.frames {
    self.prepare_frame_submission_binding(
      runtime_state,
      binding.surface_id,
      pending_command_buffers,
      screenshot_to_screen_pipelines,
    )
  }
}

///|
pub fn configured_surface_format_raws_for_world(
  world : @ecs.World,
) -> Array[UInt] {
  let formats : Array[UInt] = []
  guard render_context_for_world(world) is Some(backend) else { return formats }
  for surface in backend.surface_resources.state.val.surfaces {
    guard surface.surface_format is Some(format) else { continue }
    let mut found = false
    for existing in formats {
      if existing == format.raw {
        found = true
        break
      }
    }
    if !found {
      formats.push(format.raw)
    }
  }
  formats
}

///|
fn RenderContext::present_active_frames(
  self : RenderContext,
  runtime_state : WindowSurfaceRuntimeState,
) -> Unit {
  let frames = runtime_state.frames
  runtime_state.frames = []
  for binding in frames {
    if frame_binding_should_present(runtime_state, binding) {
      self.present_frame_binding(runtime_state, binding.surface_id)
      mark_surface_initial_present_done(runtime_state, binding.target_id)
    } else {
      self.release_frame_binding(binding.surface_id)
    }
  }
}

///|
pub fn create_surface_for_world(
  world : @ecs.World,
  handle : @window_pkg.RawHandleWrapper,
) -> NativeGpuSurface {
  guard window_surface_runtime_state_for_world(world) is Some(state) else {
    return 0
  }
  let surface_id = next_surface_id(state)
  let target_id = surface_target_id_from_surface_id(surface_id)
  state.surfaces.push({
    surface_id,
    window: handle.window(),
    handle,
    target_id,
    needs_initial_present: true,
  })
  if render_context_for_world(world) is Some(backend) {
    backend.create_surface_binding(surface_id, target_id, handle)
  }
  surface_id
}

///|
pub fn release_surface_for_world(
  world : @ecs.World,
  surface : NativeGpuSurface,
) -> Unit {
  if surface <= 0 {
    return
  }
  if render_context_for_world(world) is Some(backend) {
    backend.release_surface_binding(surface)
  }
  if window_surface_runtime_state_for_world(world) is Some(state) {
    remove_surface_runtime_bindings(state, surface)
  }
}

///|
fn surface_target_id_for_world_state(
  state : WindowSurfaceRuntimeState,
  surface : NativeGpuSurface,
) -> Int {
  match find_surface_binding(state, surface) {
    Some(binding) => binding.target_id
    None => 0
  }
}

///|
pub fn surface_target_id_for_world(
  world : @ecs.World,
  surface : NativeGpuSurface,
) -> Int {
  match window_surface_runtime_state_for_world(world) {
    Some(state) => surface_target_id_for_world_state(state, surface)
    None => 0
  }
}

///|
pub fn surface_target_id_for_window(world : @ecs.World, window : Int) -> Int {
  guard window_surface_runtime_state_for_world(world) is Some(state) else {
    return 0
  }
  match find_surface_binding_by_window(state, window) {
    Some(binding) => binding.target_id
    None => 0
  }
}

///|
pub fn set_active_surface_target_for_world(
  world : @ecs.World,
  target_id : Int,
) -> Unit {
  if render_context_for_world(world) is Some(backend) {
    backend.set_active_surface_target(target_id)
  }
}

///|
pub fn configure_surface_for_world(
  world : @ecs.World,
  surface~ : NativeGpuSurface,
  width~ : Int,
  height~ : Int,
  present_mode_kind? : Int = SURFACE_PRESENT_MODE_AUTO_VSYNC,
  composite_alpha_mode_kind? : Int = SURFACE_COMPOSITE_ALPHA_MODE_AUTO,
  desired_maximum_frame_latency? : Int = SURFACE_DEFAULT_DESIRED_MAXIMUM_FRAME_LATENCY,
) -> Unit {
  if surface <= 0 {
    return
  }
  guard window_surface_runtime_state_for_world(world) is Some(runtime_state) else {
    return
  }
  if render_context_for_world(world) is Some(backend) {
    backend.configure_surface_binding(
      runtime_state, surface, width, height, present_mode_kind, composite_alpha_mode_kind,
      desired_maximum_frame_latency,
    )
  }
}

///|
pub fn begin_frame_for_world(
  world : @ecs.World,
  surface : NativeGpuSurface,
) -> Bool {
  if surface <= 0 {
    return false
  }
  guard window_surface_runtime_state_for_world(world) is Some(runtime_state) else {
    return false
  }
  prepare_render_frame_for_world(world)
  if render_context_for_world(world) is Some(backend) {
    guard backend.begin_frame_binding(
      surface,
      runtime_state.frame_count,
      runtime_state.screenshot,
    ) else {
      return false
    }
    record_active_frame(
      runtime_state,
      surface,
      surface_target_id_from_surface_id(surface),
    )
    return true
  }
  false
}

///|
fn prepare_render_frame_for_world(world : @ecs.World) -> Unit {
  if render_context_for_world(world) is Some(backend) {
    render_diagnostics_begin_frame(backend)
  }
  guard window_surface_runtime_state_for_world(world) is Some(runtime_state) else {
    return
  }
  if runtime_state.frame_count == 4294967295U {
    runtime_state.frame_count = 0U
  } else {
    runtime_state.frame_count = runtime_state.frame_count + 1U
  }
}

///|
pub fn prepare_initial_surface_frames_for_world(world : @ecs.World) -> Unit {
  // Bevy's `prepare_windows` starts the logical render frame before the render
  // graph runs. Host surface acquisition can remain lazy after the initial
  // present, but frame-local GPU allocators must still reset at this boundary.
  guard window_surface_runtime_state_for_world(world) is Some(runtime_state) else {
    return
  }
  prepare_render_frame_for_world(world)
  if render_context_for_world(world) is Some(backend) {
    backend.prepare_initial_surface_frames(runtime_state)
  }
}

///|
pub fn prepare_active_frame_submissions_for_world(
  world : @ecs.World,
  pending_command_buffers : PendingCommandBuffers,
  screenshot_to_screen_pipelines : Array[PreparedScreenshotToScreenPipeline],
) -> Unit {
  guard window_surface_runtime_state_for_world(world) is Some(runtime_state) else {
    return
  }
  if render_context_for_world(world) is Some(backend) {
    backend.prepare_active_frame_submissions(
      runtime_state, pending_command_buffers, screenshot_to_screen_pipelines,
    ) catch {
      err => debug_runtime_error("prepare_active_frame_submissions", err)
    }
  }
}

///|
pub fn present_active_frames_for_world(world : @ecs.World) -> Unit {
  guard window_surface_runtime_state_for_world(world) is Some(runtime_state) else {
    return
  }
  if render_context_for_world(world) is Some(backend) {
    backend.present_active_frames(runtime_state)
  }
}
