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
test "effect stack: source owner caches pipelines by target format" {
  let owner = PostProcessingPipeline::PostProcessingPipeline()
  let cache = @render_resource.PipelineCache::new()
  let first = owner.pipeline_id(cache, @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT)
  let reused = owner.pipeline_id(cache, @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT)
  let other = owner.pipeline_id(cache, @wgpu.TEXTURE_FORMAT_BGRA8_UNORM_SRGB)
  inspect(first.id() == reused.id(), content="true")
  inspect(first.id() != other.id(), content="true")
  inspect(cache.queued_pipeline_count(), content="2")
}

///|
test "effect stack: bind group layout matches Bevy binding order" {
  let entries = effect_stack_bind_group_layout_descriptor().entries()
  inspect(entries.length(), content="6")
  for index in 0..<entries.length() {
    inspect(entries[index].binding(), content=index.to_string())
  }
  match entries[0].kind() {
    TextureBinding(Float(true), D2, false) => ()
    _ => fail("expected source texture at binding 0")
  }
  match entries[1].kind() {
    SamplerBinding(Filtering) => ()
    _ => fail("expected common filtering sampler at binding 1")
  }
  match entries[2].kind() {
    TextureBinding(Float(true), D2, false) => ()
    _ => fail("expected chromatic aberration LUT at binding 2")
  }
  match entries[3].kind() {
    BufferBinding(Uniform, false, 16UL) => ()
    _ => fail("expected chromatic aberration uniform at binding 3")
  }
  match entries[4].kind() {
    BufferBinding(Uniform, false, 48UL) => ()
    _ => fail("expected vignette uniform at binding 4")
  }
  match entries[5].kind() {
    BufferBinding(Uniform, false, 32UL) => ()
    _ => fail("expected lens distortion uniform at binding 5")
  }
}

///|
test "effect stack: uniform payloads preserve Bevy shader sizes" {
  let chromatic = effect_stack_chromatic_uniform_bytes(
    Some(ChromaticAberration::ChromaticAberration()),
  )
  let vignette = effect_stack_vignette_uniform_bytes(Some(Vignette::Vignette()))
  let lens_distortion = effect_stack_lens_distortion_default_uniform_bytes()
  inspect(chromatic.length(), content="16")
  inspect(chromatic[4] == (8).to_byte(), content="true")
  inspect(vignette.length(), content="48")
  inspect(lens_distortion.length(), content="32")
}

///|
test "effect stack: chromatic builders preserve a custom LUT" {
  let lut = @asset.Handle::new(7)
  let settings = ChromaticAberration::ChromaticAberration()
    .with_color_lut(Some(lut))
    .with_intensity(0.1F)
    .with_max_samples(12)
  inspect(
    settings.color_lut is Some(handle) && handle.id() == lut.id(),
    content="true",
  )
}
