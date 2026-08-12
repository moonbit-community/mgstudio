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
test "custom post process 3d: source owner caches specialized pipelines" {
  let owner = CustomPostProcess3dPipeline::CustomPostProcess3dPipeline()
  let cache = @render_resource.PipelineCache::new()
  let first = owner.pipeline_id(
    cache,
    "shaders/custom.wgsl",
    "fragment_main",
    @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT,
  )
  let reused = owner.pipeline_id(
    cache,
    "shaders/custom.wgsl",
    "fragment_main",
    @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT,
  )
  let other_format = owner.pipeline_id(
    cache,
    "shaders/custom.wgsl",
    "fragment_main",
    @wgpu.TEXTURE_FORMAT_BGRA8_UNORM_SRGB,
  )
  inspect(first.id() == reused.id(), content="true")
  inspect(first.id() != other_format.id(), content="true")
  inspect(cache.queued_pipeline_count(), content="2")
  cache.process_queue()
  let descriptor = cache.get_render_pipeline_descriptor(first) catch {
    _ => abort("missing custom post-process pipeline descriptor")
  }
  inspect(descriptor.layout().length(), content="1")
  inspect(descriptor.layout()[0].entries().length(), content="3")
}

///|
test "custom post process 3d: per-view uniform bytes preserve settings" {
  let bytes = custom_post_process3d_uniform_bytes(
    CustomPostProcess3d::new("shaders/custom.wgsl")
    .with_enabled(true)
    .with_uniform(1.0F, 2.0F, 3.0F, 4.0F),
  )
  inspect(bytes.length(), content="16")
  inspect(bytes[2] == (128).to_byte(), content="true")
  inspect(bytes[3] == (63).to_byte(), content="true")
  inspect(bytes[6] == (0).to_byte(), content="true")
  inspect(bytes[7] == (64).to_byte(), content="true")
}
