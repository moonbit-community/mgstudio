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
/// Screenshot capture and readback utilities split from gpu.mbt for module boundary alignment.
priv struct PendingScreenshotCapture {
  id : Int
  width : Int
  height : Int
  format_raw : UInt
  texture : @wgpu.Texture
}

///|
priv struct PendingSurfaceScreenshotCapture {
  id : Int
  target_id : Int
}

///|
pub struct ScreenshotCaptureResult {
  id : Int
  width : Int
  height : Int
  pixels : Bytes
}

///|
pub struct ScreenshotTextureRef {
  id : Int
  width : Int
  height : Int
}

///|
pub struct PreparedScreenshotToScreenPipeline {
  format_raw : UInt
  pipeline : @render_resource.RenderPipeline
}

///|
pub fn PreparedScreenshotToScreenPipeline::new(
  format_raw : UInt,
  pipeline : @render_resource.RenderPipeline,
) -> PreparedScreenshotToScreenPipeline {
  { format_raw, pipeline, }
}

///|
fn prepared_screenshot_to_screen_pipeline_for_format(
  pipelines : Array[PreparedScreenshotToScreenPipeline],
  format_raw : UInt,
) -> @render_resource.RenderPipeline? {
  for entry in pipelines {
    if entry.format_raw == format_raw {
      return Some(entry.pipeline)
    }
  }
  None
}

///|
const PARITY_CAPTURE_OUTPUT_ENV : String = "MGSTUDIO_PARITY_CAPTURE_RGBA8_BLOB"

///|
const PARITY_CAPTURE_DELAY_ENV : String = "MGSTUDIO_PARITY_CAPTURE_DELAY_FRAMES"

///|
const PARITY_CAPTURE_DEFAULT_DELAY_FRAMES : Int = 120

///|
fn screenshot_debug_enabled() -> Bool {
  match @env.get_env_var("MGSTUDIO_SCREENSHOT_DEBUG") {
    Some(flag) => flag.trim().to_owned() == "1"
    _ => false
  }
}

///|
fn screenshot_debug_log(message : String) -> Unit {
  if screenshot_debug_enabled() {
    println("[screenshot] \{message}")
  }
}

///|
fn screenshot_env_trimmed(key : String) -> String? {
  match @env.get_env_var(key) {
    Some(raw) => {
      let trimmed = raw.trim().to_owned()
      if trimmed == "" {
        None
      } else {
        Some(trimmed)
      }
    }
    _ => None
  }
}

///|
fn parity_capture_delay_frames_from_env() -> Int {
  match screenshot_env_trimmed(PARITY_CAPTURE_DELAY_ENV) {
    Some(raw) => {
      let parsed = @string.parse_int(raw[:], base=10) catch {
        _ => PARITY_CAPTURE_DEFAULT_DELAY_FRAMES
      }
      if parsed < 0 {
        0
      } else {
        parsed
      }
    }
    _ => PARITY_CAPTURE_DEFAULT_DELAY_FRAMES
  }
}

///|
fn parity_capture_load_config(state : ScreenshotRuntimeState) -> Unit {
  if state.parity_capture_config_loaded {
    return
  }
  state.parity_capture_config_loaded = true
  state.parity_capture_delay_frames = parity_capture_delay_frames_from_env()
  state.parity_capture_blob_path = screenshot_env_trimmed(
    PARITY_CAPTURE_OUTPUT_ENV,
  )
  if state.parity_capture_blob_path is Some(path) {
    screenshot_debug_log(
      "parity capture enabled path=\{path}, delay_frames=\{state.parity_capture_delay_frames}",
    )
  }
}

///|
fn parity_capture_push_u32_le(out : Array[Byte], value : UInt) -> Unit {
  out.push((value & 0xFFU).to_byte())
  out.push(((value >> 8) & 0xFFU).to_byte())
  out.push(((value >> 16) & 0xFFU).to_byte())
  out.push(((value >> 24) & 0xFFU).to_byte())
}

///|
fn parity_capture_ensure_parent_dir(path : String) -> Unit {
  let path_value : @path.Path = path
  let parent = path_value.dirname().to_string()
  if parent == "" || parent == "." || parent == path {
    return
  }
  if @fs.path_exists(parent) {
    return
  }
  parity_capture_ensure_parent_dir(parent)
  @fs.create_dir(parent) catch {
    _ => ()
  }
}

///|
fn parity_capture_write_blob(
  path : String,
  capture : ScreenshotCaptureResult,
) -> Bool {
  if capture.width <= 0 || capture.height <= 0 {
    return false
  }
  if capture.pixels.length() != capture.width * capture.height * 4 {
    return false
  }
  let out : Array[Byte] = []
  parity_capture_push_u32_le(out, capture.width.reinterpret_as_uint())
  parity_capture_push_u32_le(out, capture.height.reinterpret_as_uint())
  for i in 0..<capture.pixels.length() {
    out.push(capture.pixels[i])
  }
  parity_capture_ensure_parent_dir(path)
  let mut write_ok = true
  @fs.write_bytes_to_file(path, Bytes::from_array(out)) catch {
    _ => write_ok = false
  }
  write_ok
}

///|
fn parity_capture_maybe_request_surface_capture(
  state : ScreenshotRuntimeState,
) -> Unit {
  parity_capture_load_config(state)
  guard state.parity_capture_blob_path is Some(_) else { return }
  if state.parity_capture_written || state.parity_capture_request_id > 0 {
    return
  }
  if state.parity_capture_seen_frames < state.parity_capture_delay_frames {
    state.parity_capture_seen_frames = state.parity_capture_seen_frames + 1
    return
  }
  let capture_id = next_screenshot_capture_id(state)
  state.pending_surface_screenshot_captures.push({
    id: capture_id,
    target_id: 0,
  })
  state.parity_capture_request_id = capture_id
  screenshot_debug_log(
    "request parity surface capture id=\{capture_id}, delay_frames=\{state.parity_capture_delay_frames}",
  )
}

///|
fn parity_capture_try_write_completed_capture(
  state : ScreenshotRuntimeState,
  capture : ScreenshotCaptureResult,
) -> Unit {
  if state.parity_capture_request_id <= 0 ||
    capture.id != state.parity_capture_request_id {
    return
  }
  state.parity_capture_request_id = 0
  guard state.parity_capture_blob_path is Some(path) else { return }
  if parity_capture_write_blob(path, capture) {
    state.parity_capture_written = true
    screenshot_debug_log(
      "wrote parity capture blob id=\{capture.id}, size=\{capture.width}x\{capture.height}, path=\{path}",
    )
  } else {
    screenshot_debug_log(
      "failed parity capture blob id=\{capture.id}, path=\{path}",
    )
  }
}

///|
fn prepare_surface_capture_frame(
  state : ScreenshotRuntimeState,
  backend : RenderContext,
) -> Unit {
  if state.surface_capture_active {
    return
  }
  if state.active_surface_screenshot_capture_ids.length() > 0 {
    state.surface_capture_active = true
    return
  }
  parity_capture_maybe_request_surface_capture(state)
  if state.pending_surface_screenshot_captures.length() == 0 {
    return
  }
  guard backend.active_surface_state() is Some(surface) else { return }
  guard surface.surface_format is Some(_) else { return }
  if surface.configured_width <= 0 || surface.configured_height <= 0 {
    return
  }
  let captures_for_target : Array[Int] = []
  let remaining_captures : Array[PendingSurfaceScreenshotCapture] = []
  for pending_capture in state.pending_surface_screenshot_captures {
    if screenshot_surface_capture_targets_match(
        pending_capture.target_id,
        surface.target_id,
      ) {
      captures_for_target.push(pending_capture.id)
    } else {
      remaining_captures.push(pending_capture)
    }
  }
  if captures_for_target.length() == 0 {
    return
  }
  state.active_surface_screenshot_capture_ids = captures_for_target
  state.pending_surface_screenshot_captures = remaining_captures
  state.active_surface_screenshot_capture_target_id = surface.target_id
  state.surface_capture_active = true
  screenshot_prepare_intermediate_surface_target(backend)
  screenshot_debug_log(
    "activate surface capture target=\{surface.target_id}, ids=\{captures_for_target.length()}",
  )
}

///|
fn screenshot_prepare_intermediate_surface_target(
  backend : RenderContext,
) -> Unit {
  guard backend.active_frame() is Some(frame) else { return }
  guard backend.active_surface_state() is Some(surface) else { return }
  guard surface.surface_format is Some(surface_format) else { return }
  let width = if surface.configured_width <= 0 {
    1
  } else {
    surface.configured_width
  }
  let height = if surface.configured_height <= 0 {
    1
  } else {
    surface.configured_height
  }
  let usage_bits = @wgpu.TEXTURE_USAGE_RENDER_ATTACHMENT |
    @wgpu.TEXTURE_USAGE_COPY_SRC |
    @wgpu.TEXTURE_USAGE_TEXTURE_BINDING
  let texture = backend.device.create_texture_u32(
    width.reinterpret_as_uint(),
    height.reinterpret_as_uint(),
    1U,
    @wgpu.TextureUsage::from_u64(usage_bits),
    @wgpu.TextureDimension::from_u32(@wgpu.TEXTURE_DIMENSION_2D),
    surface_format,
    mip_level_count=1U,
  )
  let view = texture.create_view()
  view.set_label("mgstudio_screenshot_capture_view")
  frame.present_view = Some(frame.surface_view)
  frame.surface_view = view
  frame.screenshot_capture_texture = Some(texture)
  frame.screenshot_capture_format_raw = surface_format.raw
}

///|
priv struct ScreenshotRuntimeState {
  mut surface_capture_active : Bool
  mut next_screenshot_capture_id : Int
  mut pending_screenshot_captures : Array[PendingScreenshotCapture]
  mut pending_surface_screenshot_captures : Array[
    PendingSurfaceScreenshotCapture,
  ]
  mut active_surface_screenshot_capture_ids : Array[Int]
  mut active_surface_screenshot_capture_target_id : Int
  completed_screenshot_captures : Array[ScreenshotCaptureResult]
  mut parity_capture_config_loaded : Bool
  mut parity_capture_blob_path : String?
  mut parity_capture_delay_frames : Int
  mut parity_capture_seen_frames : Int
  mut parity_capture_request_id : Int
  mut parity_capture_written : Bool
}

///|
fn screenshot_runtime_state_default() -> ScreenshotRuntimeState {
  {
    surface_capture_active: false,
    next_screenshot_capture_id: 1,
    pending_screenshot_captures: [],
    pending_surface_screenshot_captures: [],
    active_surface_screenshot_capture_ids: [],
    active_surface_screenshot_capture_target_id: 0,
    completed_screenshot_captures: [],
    parity_capture_config_loaded: false,
    parity_capture_blob_path: None,
    parity_capture_delay_frames: 0,
    parity_capture_seen_frames: 0,
    parity_capture_request_id: 0,
    parity_capture_written: false,
  }
}

///|
fn screenshot_runtime_state_for_world(
  world : @ecs.World,
) -> ScreenshotRuntimeState? {
  match window_surface_runtime_state_for_world(world) {
    Some(state) => Some(state.screenshot)
    None => None
  }
}

///|
fn next_screenshot_capture_id(state : ScreenshotRuntimeState) -> Int {
  let id = state.next_screenshot_capture_id
  state.next_screenshot_capture_id = state.next_screenshot_capture_id + 1
  id
}

///|
fn screenshot_capture_bytes_per_pixel(format_raw : UInt) -> Int? {
  if format_raw == @wgpu.TEXTURE_FORMAT_RGBA8_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_RGBA8_UNORM_SRGB ||
    format_raw == @wgpu.TEXTURE_FORMAT_BGRA8_UNORM ||
    format_raw == @wgpu.TEXTURE_FORMAT_BGRA8_UNORM_SRGB {
    return Some(4)
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT {
    return Some(8)
  }
  None
}

///|
fn screenshot_capture_row_bytes(width : Int, bytes_per_pixel : Int) -> Int {
  let unpadded = width * bytes_per_pixel
  let remainder = unpadded % 256
  if remainder == 0 {
    unpadded
  } else {
    unpadded + (256 - remainder)
  }
}

///|
fn screenshot_pow2(exponent : Int) -> Float {
  let mut value = 1.0F
  if exponent >= 0 {
    for _ in 0..<exponent {
      value = value * 2.0F
    }
  } else {
    for _ in 0..<(0 - exponent) {
      value = value * 0.5F
    }
  }
  value
}

///|
fn screenshot_half_to_float(bits : UInt) -> Float {
  let sign = (bits & 0x8000U) != 0U
  let exponent = ((bits >> 10) & 0x1FU).reinterpret_as_int()
  let mantissa = (bits & 0x03FFU).reinterpret_as_int()
  let magnitude = if exponent == 0 {
    if mantissa == 0 {
      0.0F
    } else {
      Float::from_int(mantissa) / 1024.0F * screenshot_pow2(-14)
    }
  } else if exponent == 31 {
    65504.0F
  } else {
    (1.0F + Float::from_int(mantissa) / 1024.0F) *
    screenshot_pow2(exponent - 15)
  }
  if sign {
    0.0F - magnitude
  } else {
    magnitude
  }
}

///|
fn screenshot_float_to_unorm_byte(value : Float) -> Byte {
  let mapped = if @env.get_env_var("MGSTUDIO_DEBUG_SCREENSHOT_HDR_REINHARD")
    is Some(_) {
    if value <= 0.0F {
      0.0F
    } else {
      value / (1.0F + value)
    }
  } else {
    value
  }
  let clamped = if mapped <= 0.0F {
    0.0F
  } else if mapped >= 1.0F {
    1.0F
  } else {
    mapped
  }
  (clamped * 255.0F + 0.5F).to_double().to_int().to_byte()
}

///|
fn screenshot_read_u16_le(bytes : Bytes, offset : Int) -> UInt {
  let lo = bytes[offset].to_int() & 0xFF
  let hi = bytes[offset + 1].to_int() & 0xFF
  (lo | (hi << 8)).reinterpret_as_uint()
}

///|
fn screenshot_capture_pixels_rgba8(
  format_raw : UInt,
  width : Int,
  height : Int,
  bytes : Bytes,
) -> Bytes? {
  guard screenshot_capture_bytes_per_pixel(format_raw) is Some(bytes_per_pixel) else {
    return None
  }
  let compact_len = width * height * bytes_per_pixel
  let row_bytes = screenshot_capture_row_bytes(width, bytes_per_pixel)
  let expected_len = row_bytes * height
  if bytes.length() != compact_len && bytes.length() != expected_len {
    return None
  }
  if bytes.length() == compact_len &&
    (
      format_raw == @wgpu.TEXTURE_FORMAT_RGBA8_UNORM ||
      format_raw == @wgpu.TEXTURE_FORMAT_RGBA8_UNORM_SRGB
    ) {
    return Some(bytes)
  }
  if format_raw == @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT {
    let out : Array[Byte] = []
    for y in 0..<height {
      let row_start = y * row_bytes
      for x in 0..<width {
        let base = row_start + x * 8
        out.push(
          screenshot_float_to_unorm_byte(
            screenshot_half_to_float(screenshot_read_u16_le(bytes, base)),
          ),
        )
        out.push(
          screenshot_float_to_unorm_byte(
            screenshot_half_to_float(screenshot_read_u16_le(bytes, base + 2)),
          ),
        )
        out.push(
          screenshot_float_to_unorm_byte(
            screenshot_half_to_float(screenshot_read_u16_le(bytes, base + 4)),
          ),
        )
        out.push(
          screenshot_float_to_unorm_byte(
            screenshot_half_to_float(screenshot_read_u16_le(bytes, base + 6)),
          ),
        )
      }
    }
    return Some(Bytes::from_array(out))
  }
  if format_raw != @wgpu.TEXTURE_FORMAT_BGRA8_UNORM &&
    format_raw != @wgpu.TEXTURE_FORMAT_BGRA8_UNORM_SRGB &&
    format_raw != @wgpu.TEXTURE_FORMAT_RGBA8_UNORM &&
    format_raw != @wgpu.TEXTURE_FORMAT_RGBA8_UNORM_SRGB {
    return None
  }
  let out : Array[Byte] = []
  for y in 0..<height {
    let row_start = y * row_bytes
    for x in 0..<width {
      let base = row_start + x * 4
      if format_raw == @wgpu.TEXTURE_FORMAT_BGRA8_UNORM ||
        format_raw == @wgpu.TEXTURE_FORMAT_BGRA8_UNORM_SRGB {
        out.push(bytes[base + 2])
        out.push(bytes[base + 1])
        out.push(bytes[base])
        out.push(bytes[base + 3])
      } else {
        out.push(bytes[base])
        out.push(bytes[base + 1])
        out.push(bytes[base + 2])
        out.push(bytes[base + 3])
      }
    }
  }
  Some(Bytes::from_array(out))
}

///|
fn screenshot_enqueue_texture_capture(
  state : ScreenshotRuntimeState,
  backend : RenderContext,
  texture : @wgpu.Texture,
  width : Int,
  height : Int,
  format_raw : UInt,
) -> Int {
  guard screenshot_capture_bytes_per_pixel(format_raw) is Some(_) else {
    return 0
  }
  guard backend.active_frame() is Some(_) else { return 0 }
  let capture_id = next_screenshot_capture_id(state)
  state.pending_screenshot_captures.push({
    id: capture_id,
    width,
    height,
    format_raw,
    texture,
  })
  capture_id
}

///|
fn screenshot_read_texture_sync(
  backend : RenderContext,
  texture : @wgpu.Texture,
  width : Int,
  height : Int,
  format_raw : UInt,
) -> ScreenshotCaptureResult? {
  guard screenshot_capture_bytes_per_pixel(format_raw) is Some(bytes_per_pixel) else {
    return None
  }
  let layer = match
    @env.get_env_var("MGSTUDIO_DEBUG_SCREENSHOT_TEXTURE_LAYER") {
    Some(value) => {
      let parsed = @string.parse_int(value.trim(), base=10) catch { _ => 0 }
      if parsed < 0 {
        0
      } else {
        parsed
      }
    }
    None => 0
  }
  let byte_len = (screenshot_capture_row_bytes(width, bytes_per_pixel) * height).to_uint64()
  let usage = @wgpu.BufferUsage::from_u64(
    @wgpu.BUFFER_USAGE_MAP_READ | @wgpu.BUFFER_USAGE_COPY_DST,
  )
  let buffer = backend.device.create_buffer(size=byte_len, usage~)
  let encoder = backend.device.create_command_encoder()
  let tex_info = @wgpu_c.texel_copy_texture_info_new(
    texture.raw,
    0U,
    0U,
    0U,
    layer.reinterpret_as_uint(),
  )
  let row_bytes = screenshot_capture_row_bytes(width, bytes_per_pixel)
  let buffer_info = @wgpu_c.texel_copy_buffer_info_new(
    buffer.raw,
    0UL,
    row_bytes.reinterpret_as_uint(),
    height.reinterpret_as_uint(),
  )
  let extent = @wgpu_c.extent3d_new(
    width.reinterpret_as_uint(),
    height.reinterpret_as_uint(),
    1U,
  )
  encoder.copy_texture_to_buffer(tex_info, buffer_info, extent)
  @wgpu_c.extent3d_free(extent)
  @wgpu_c.texel_copy_buffer_info_free(buffer_info)
  @wgpu_c.texel_copy_texture_info_free(tex_info)
  let cmd = encoder.finish()
  backend.queue.submit_one(cmd)
  let bytes = buffer.readback(backend.instance, 0UL, byte_len)
  guard screenshot_capture_pixels_rgba8(format_raw, width, height, bytes)
    is Some(pixels) else {
    buffer.release()
    cmd.release()
    encoder.release()
    return None
  }
  buffer.release()
  cmd.release()
  encoder.release()
  Some({ id: 0, width, height, pixels, })
}

///|
fn screenshot_enqueue_copy_to_buffer(
  state : ScreenshotRuntimeState,
  backend : RenderContext,
  pending_command_buffers : PendingCommandBuffers,
  capture_id : Int,
  texture : @wgpu.Texture,
  width : Int,
  height : Int,
  format_raw : UInt,
) -> Unit {
  guard screenshot_capture_bytes_per_pixel(format_raw) is Some(bytes_per_pixel) else {
    return
  }
  let byte_len = (screenshot_capture_row_bytes(width, bytes_per_pixel) * height).to_uint64()
  let usage = @wgpu.BufferUsage::from_u64(
    @wgpu.BUFFER_USAGE_MAP_READ | @wgpu.BUFFER_USAGE_COPY_DST,
  )
  let buffer = backend.device.create_buffer(size=byte_len, usage~)
  let encoder = backend.device.create_command_encoder()
  encoder.copy_texture_to_buffer_bytes_per_pixel(
    texture,
    buffer,
    width.reinterpret_as_uint(),
    height.reinterpret_as_uint(),
    bytes_per_pixel.reinterpret_as_uint(),
  )
  pending_command_buffers.push_encoder_map_read(
    encoder,
    buffer,
    0UL,
    byte_len,
    fn(status, bytes, completed_buffer) {
      completed_buffer.release()
      if status != @wgpu.MAP_ASYNC_STATUS_SUCCESS {
        screenshot_debug_log(
          "drop capture id=\{capture_id}: map failed status=\{status.reinterpret_as_int()}",
        )
        return
      }
      if screenshot_capture_pixels_rgba8(format_raw, width, height, bytes)
        is Some(pixels) {
        let completed = ScreenshotCaptureResult::{
          id: capture_id,
          width,
          height,
          pixels,
        }
        state.completed_screenshot_captures.push(completed)
        parity_capture_try_write_completed_capture(state, completed)
        screenshot_debug_log(
          "complete capture id=\{capture_id}, size=\{width}x\{height}",
        )
      } else {
        screenshot_debug_log(
          "drop capture id=\{capture_id}: decode failed format=\{format_raw.reinterpret_as_int()}, byte_len=\{bytes.length()}",
        )
      }
    },
  )
}

///|
fn screenshot_blit_intermediate_to_surface(
  backend : RenderContext,
  frame : GpuFrameState,
  pipelines : Array[PreparedScreenshotToScreenPipeline],
) -> Unit {
  guard frame.present_view is Some(present_view) else { return }
  guard prepared_screenshot_to_screen_pipeline_for_format(
      pipelines,
      frame.screenshot_capture_format_raw,
    )
    is Some(pipeline) else {
    return
  }
  let layout = pipeline.get_bind_group_layout(0U).into_inner()
  let builder = @wgpu.BindGroupBuilder::new(max_entries=1UL)
  if builder.add_texture_view(0U, frame.surface_view) {
    let bind_group = builder.finish(
      backend.device,
      layout,
      label="mgstudio_screenshot_to_screen_bind_group",
    )
    let pass = frame.encoder.begin_render_pass_color_load(present_view)
    pass.set_pipeline(pipeline.into_inner())
    pass.set_bind_group(0U, bind_group, [])
    pass.draw(3U, 1U, 0U, 0U)
    pass.end()
    pass.release()
    bind_group.release()
  } else {
    builder.free()
  }
  layout.release()
}

///|
fn screenshot_encode_pending_texture_captures(
  state : ScreenshotRuntimeState,
  backend : RenderContext,
  pending_command_buffers : PendingCommandBuffers,
) -> Unit {
  let pending = state.pending_screenshot_captures
  state.pending_screenshot_captures = []
  for capture in pending {
    screenshot_enqueue_copy_to_buffer(
      state,
      backend,
      pending_command_buffers,
      capture.id,
      capture.texture,
      capture.width,
      capture.height,
      capture.format_raw,
    )
  }
}

///|
fn screenshot_encode_active_surface_captures(
  state : ScreenshotRuntimeState,
  backend : RenderContext,
  frame : GpuFrameState,
  pending_command_buffers : PendingCommandBuffers,
  screenshot_to_screen_pipelines : Array[PreparedScreenshotToScreenPipeline],
) -> Unit {
  if !state.surface_capture_active {
    return
  }
  guard backend.active_surface_state() is Some(surface) else { return }
  if state.active_surface_screenshot_capture_target_id != surface.target_id {
    return
  }
  guard surface.surface_format is Some(surface_format) else { return }
  let width = if surface.configured_width <= 0 {
    1
  } else {
    surface.configured_width
  }
  let height = if surface.configured_height <= 0 {
    1
  } else {
    surface.configured_height
  }
  guard screenshot_capture_bytes_per_pixel(surface_format.raw) is Some(_) else {
    screenshot_debug_log(
      "skip surface capture: unsupported format=\{surface_format.raw.reinterpret_as_int()}",
    )
    return
  }
  let active_capture_ids = state.active_surface_screenshot_capture_ids
  state.active_surface_screenshot_capture_ids = []
  let capture_texture = match frame.screenshot_capture_texture {
    Some(texture) => texture
    None => frame.surface_texture
  }
  let capture_format_raw = if frame.screenshot_capture_texture is Some(_) {
    frame.screenshot_capture_format_raw
  } else {
    surface_format.raw
  }
  for capture_id in active_capture_ids {
    screenshot_debug_log(
      "enqueue surface capture id=\{capture_id}, size=\{width}x\{height}, format=\{capture_format_raw.reinterpret_as_int()}",
    )
    screenshot_enqueue_copy_to_buffer(
      state, backend, pending_command_buffers, capture_id, capture_texture, width,
      height, capture_format_raw,
    )
  }
  if frame.screenshot_capture_texture is Some(_) {
    screenshot_blit_intermediate_to_surface(
      backend, frame, screenshot_to_screen_pipelines,
    )
  }
}

///|
fn screenshot_present_surface_capture(
  state : ScreenshotRuntimeState,
  backend : RenderContext,
) -> Unit {
  if !state.surface_capture_active {
    return
  }
  guard backend.active_surface_target_id() is Some(active_target_id) else {
    return
  }
  if state.active_surface_screenshot_capture_target_id != active_target_id {
    return
  }
  state.surface_capture_active = false
  state.active_surface_screenshot_capture_ids.clear()
  state.active_surface_screenshot_capture_target_id = 0
}

///|
pub fn screenshot_capture_surface_request(world : @ecs.World) -> Int {
  guard screenshot_runtime_state_for_world(world) is Some(state) else {
    return 0
  }
  guard render_context_for_world(world) is Some(_) else { return 0 }
  let capture_id = next_screenshot_capture_id(state)
  state.pending_surface_screenshot_captures.push({
    id: capture_id,
    target_id: 0,
  })
  screenshot_debug_log("request surface capture id=\{capture_id}, target=0")
  capture_id
}

///|
fn screenshot_surface_target_id_is_valid(target_id : Int) -> Bool {
  target_id != 0
}

///|
fn screenshot_surface_capture_targets_match(
  request_target_id : Int,
  surface_target_id : Int,
) -> Bool {
  request_target_id == 0 || request_target_id == surface_target_id
}

///|
pub fn screenshot_capture_surface_target_request(
  world : @ecs.World,
  target_id~ : Int,
) -> Int {
  guard screenshot_runtime_state_for_world(world) is Some(state) else {
    return 0
  }
  guard screenshot_surface_target_id_is_valid(target_id) else { return 0 }
  guard render_context_for_world(world) is Some(_) else { return 0 }
  let capture_id = next_screenshot_capture_id(state)
  state.pending_surface_screenshot_captures.push({ id: capture_id, target_id, })
  screenshot_debug_log(
    "request surface capture id=\{capture_id}, target=\{target_id}",
  )
  capture_id
}

///|
pub fn screenshot_capture_texture_request(
  world : @ecs.World,
  texture_id~ : Int,
) -> Int {
  guard render_context_for_world(world) is Some(backend) else { return 0 }
  guard screenshot_runtime_state_for_world(world) is Some(state) else {
    return 0
  }
  guard find_texture(backend, texture_id) is Some(texture) else { return 0 }
  screenshot_enqueue_texture_capture(
    state,
    backend,
    texture.texture,
    texture.width,
    texture.height,
    texture.format.to_u32(),
  )
}

///|
pub fn screenshot_take_capture_result(
  world : @ecs.World,
  capture_id : Int,
) -> ScreenshotCaptureResult? {
  guard screenshot_runtime_state_for_world(world) is Some(state) else {
    return None
  }
  for i in 0..<state.completed_screenshot_captures.length() {
    let capture = state.completed_screenshot_captures[i]
    if capture.id == capture_id {
      state.completed_screenshot_captures.remove(i) |> ignore
      screenshot_debug_log("take capture id=\{capture_id}: hit")
      return Some(capture)
    }
  }
  screenshot_debug_log("take capture id=\{capture_id}: miss")
  None
}

///|
pub fn screenshot_capture_texture_sync(
  world : @ecs.World,
  texture_id~ : Int,
) -> ScreenshotCaptureResult? {
  guard render_context_for_world(world) is Some(backend) else { return None }
  guard find_texture(backend, texture_id) is Some(texture) else { return None }
  screenshot_read_texture_sync(
    backend,
    texture.texture,
    texture.width,
    texture.height,
    texture.format.to_u32(),
  )
}

///|
pub fn screenshot_parity_capture_completed(world : @ecs.World) -> Bool {
  guard screenshot_runtime_state_for_world(world) is Some(state) else {
    return false
  }
  parity_capture_load_config(state)
  state.parity_capture_blob_path is Some(_) && state.parity_capture_written
}

///|
pub fn screenshot_resource_id_upper_bound(world : @ecs.World) -> Int {
  guard render_context_for_world(world) is Some(backend) else { return 0 }
  backend.texture_resources.state.val.next_id - 1
}

///|
pub fn screenshot_texture_refs(
  world : @ecs.World,
) -> Array[ScreenshotTextureRef] {
  guard render_context_for_world(world) is Some(backend) else { return [] }
  let refs : Array[ScreenshotTextureRef] = []
  for texture in backend.texture_resources.state.val.textures {
    refs.push({ id: texture.id, width: texture.width, height: texture.height, })
  }
  refs
}
