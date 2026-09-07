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
// Bevy source: `bevy/crates/bevy_render/src/view/window/screenshot.rs`.

///|
const SCREENSHOT_SHADER_PATH : String = "render/view/window/screenshot.wgsl"

///|
struct ScreenshotToScreenPipelineEntry {
  format_raw : UInt
  pipeline_id : @render_resource.CachedRenderPipelineId
}

///|
pub struct ScreenshotToScreenPipeline {
  entries : Array[ScreenshotToScreenPipelineEntry]
}

///|
pub fn ScreenshotToScreenPipeline::ScreenshotToScreenPipeline() -> ScreenshotToScreenPipeline {
  { entries: [], }
}

///|
pub let screenshot_to_screen_pipeline_resource_key : @ecs.ResourceKey[
  ScreenshotToScreenPipeline,
] = @ecs.register_resource(
  debug_name="mgstudio_render::view::window::ScreenshotToScreenPipeline",
)

///|
pub impl @app.Resource for ScreenshotToScreenPipeline with fn resource() {
  screenshot_to_screen_pipeline_resource_key
}

///|
pub fn init_screenshot_to_screen_pipeline(world : @ecs.World) -> Unit {
  if world.resource(screenshot_to_screen_pipeline_resource_key).is_present() {
    return
  }
  world.insert_resource(
    screenshot_to_screen_pipeline_resource_key,
    ScreenshotToScreenPipeline(),
  )
}

///|
fn screenshot_to_screen_bind_group_layout_descriptor() -> @render_resource.BindGroupLayoutDescriptor {
  @render_resource.BindGroupLayoutDescriptor::new(
    "screenshot_to_screen_bind_group_layout",
    [
      @render_resource.BindGroupLayoutEntry::new(
        0,
        @wgpu.SHADER_STAGE_FRAGMENT.to_uint(),
        TextureBinding(Float(false), D2, false),
      ),
    ],
  )
}

///|
fn screenshot_to_screen_pipeline_descriptor(
  format_raw : UInt,
) -> @render_resource.RenderPipelineDescriptor {
  @render_resource.RenderPipelineDescriptor::RenderPipelineDescriptor()
  .with_label(Some("screenshot_to_screen"))
  .with_layout([screenshot_to_screen_bind_group_layout_descriptor()])
  .with_vertex(
    @render_resource.VertexState::new(
      Some(SCREENSHOT_SHADER_PATH),
      [],
      Some("vs_main"),
      [],
    ),
  )
  .with_primitive(
    @render_resource.PrimitiveState::PrimitiveState().with_cull_mode(None),
  )
  .with_multisample(@render_resource.MultisampleState::new(1U))
  .with_fragment(
    Some(
      @render_resource.FragmentState::new(
        Some(SCREENSHOT_SHADER_PATH),
        [],
        Some("fs_main"),
        [
          Some(
            @render_resource.ColorTargetState::new(
              format_raw,
              @wgpu.COLOR_WRITE_MASK_ALL,
            ),
          ),
        ],
      ),
    ),
  )
}

///|
fn ScreenshotToScreenPipeline::queue_for_format(
  self : ScreenshotToScreenPipeline,
  pipeline_cache : @render_resource.PipelineCache,
  format_raw : UInt,
) -> Unit {
  for entry in self.entries {
    if entry.format_raw == format_raw {
      return
    }
  }
  self.entries.push({
    format_raw,
    pipeline_id: pipeline_cache.queue_render_pipeline(
      screenshot_to_screen_pipeline_descriptor(format_raw),
    ),
  })
}

///|
pub fn prepare_screenshot_to_screen_pipelines(
  world : @ecs.World,
  pipeline_cache : @render_resource.PipelineCache,
  surface_format_raws : Array[UInt],
) -> Unit {
  init_screenshot_to_screen_pipeline(world)
  guard world.get_resource(screenshot_to_screen_pipeline_resource_key)
    is Some(pipelines) else {
    return
  }
  for format_raw in surface_format_raws {
    pipelines.queue_for_format(pipeline_cache, format_raw)
  }
}

///|
pub fn prepared_screenshot_to_screen_pipelines(
  world : @ecs.World,
  pipeline_cache : @render_resource.PipelineCache,
) -> Array[@renderer.PreparedScreenshotToScreenPipeline] {
  let prepared : Array[@renderer.PreparedScreenshotToScreenPipeline] = []
  guard world.get_resource(screenshot_to_screen_pipeline_resource_key)
    is Some(pipelines) else {
    return prepared
  }
  for entry in pipelines.entries {
    if pipeline_cache.get_render_pipeline(entry.pipeline_id) is Some(pipeline) {
      prepared.push(
        @renderer.PreparedScreenshotToScreenPipeline::new(
          entry.format_raw,
          pipeline,
        ),
      )
    }
  }
  prepared
}

///|
pub fn screenshot_capture_surface_request(world : @ecs.World) -> Int {
  @renderer.screenshot_capture_surface_request(world)
}

///|
pub fn screenshot_capture_surface_target_request(
  world : @ecs.World,
  target_id~ : Int,
) -> Int {
  @renderer.screenshot_capture_surface_target_request(world, target_id~)
}

///|
pub fn screenshot_capture_texture_request(
  world : @ecs.World,
  texture_id~ : Int,
) -> Int {
  @renderer.screenshot_capture_texture_request(world, texture_id~)
}

///|
pub fn screenshot_take_capture_result(
  world : @ecs.World,
  capture_id : Int,
) -> @renderer.ScreenshotCaptureResult? {
  @renderer.screenshot_take_capture_result(world, capture_id)
}

///|
pub fn screenshot_capture_texture_sync(
  world : @ecs.World,
  texture_id~ : Int,
) -> @renderer.ScreenshotCaptureResult? {
  @renderer.screenshot_capture_texture_sync(world, texture_id~)
}

///|
pub fn screenshot_parity_capture_completed(world : @ecs.World) -> Bool {
  @renderer.screenshot_parity_capture_completed(world)
}

///|
pub extend ScreenshotToScreenPipeline with @Milky2018/mgstudio/app.Resource::{
  resource,
}
