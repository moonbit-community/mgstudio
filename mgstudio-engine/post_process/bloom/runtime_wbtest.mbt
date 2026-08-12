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
test "bloom: source owner caches pipeline specializations" {
  let owner = BloomPipelineResources::BloomPipelineResources()
  let cache = @render_resource.PipelineCache::new()
  let first = owner.downsampling_pipeline_id(cache, true, true, true)
  let reused = owner.downsampling_pipeline_id(cache, true, true, true)
  let main = owner.downsampling_pipeline_id(cache, false, true, true)
  let energy = owner.upsampling_pipeline_id(
    cache,
    EnergyConserving,
    @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT,
  )
  let additive = owner.upsampling_pipeline_id(
    cache,
    Additive,
    @wgpu.TEXTURE_FORMAT_RGBA16_FLOAT,
  )
  inspect(first.id() == reused.id(), content="true")
  inspect(first.id() != main.id(), content="true")
  inspect(energy.id() != additive.id(), content="true")
  inspect(cache.queued_pipeline_count(), content="4")
}

///|
test "bloom: bind group layout matches Bevy source order" {
  let entries = bloom_bind_group_layout_descriptor().entries()
  inspect(entries.length(), content="3")
  match entries[0].kind() {
    TextureBinding(Float(true), D2, false) => ()
    _ => fail("expected source texture at binding 0")
  }
  match entries[1].kind() {
    SamplerBinding(Filtering) => ()
    _ => fail("expected filtering sampler at binding 1")
  }
  match entries[2].kind() {
    BufferBinding(Uniform, false, 48UL) => ()
    _ => fail("expected BloomUniforms at binding 2")
  }
}

///|
test "bloom: downsampling shader variants carry source defines" {
  let owner = BloomPipelineResources::BloomPipelineResources()
  let descriptor = owner.downsampling_descriptor(true, true, true)
  guard descriptor.fragment() is Some(fragment) else {
    fail("missing bloom fragment state")
  }
  inspect(fragment.entry_point() == Some("downsample_first"), content="true")
  let defs = fragment.shader_defs()
  inspect(defs.length(), content="3")
  match defs[0] {
    Flag("FIRST_DOWNSAMPLE") => ()
    _ => fail("missing FIRST_DOWNSAMPLE")
  }
  match defs[1] {
    Flag("USE_THRESHOLD") => ()
    _ => fail("missing USE_THRESHOLD")
  }
  match defs[2] {
    Flag("UNIFORM_SCALE") => ()
    _ => fail("missing UNIFORM_SCALE")
  }
}

///|
test "bloom: upsampling blend modes match Bevy constants" {
  let energy = bloom_blend_state(EnergyConserving)
  inspect(
    energy.color().src_factor() == @wgpu.BLEND_FACTOR_CONSTANT,
    content="true",
  )
  inspect(
    energy.color().dst_factor() == @wgpu.BLEND_FACTOR_ONE_MINUS_CONSTANT,
    content="true",
  )
  let additive = bloom_blend_state(Additive)
  inspect(
    additive.color().dst_factor() == @wgpu.BLEND_FACTOR_ONE,
    content="true",
  )
  inspect(
    additive.alpha().src_factor() == @wgpu.BLEND_FACTOR_ZERO &&
    additive.alpha().dst_factor() == @wgpu.BLEND_FACTOR_ONE,
    content="true",
  )
}

///|
test "bloom: uniform and mip planning match source sizes" {
  let settings = Bloom::Bloom()
  let bytes = bloom_uniform_bytes(settings, 1920, 1080, 0, 0, 1920, 1080)
  inspect(bytes.length(), content="48")
  inspect(bloom_mip_count(512), content="8")
  inspect(bloom_mip_count(4), content="1")
  inspect(bloom_blend_factor(settings, 0.0F, 7.0F) > 0.0F, content="true")
}
