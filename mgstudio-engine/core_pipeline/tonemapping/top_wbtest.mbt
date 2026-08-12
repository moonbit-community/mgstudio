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
test "tonemapping: RenderWorld owns specialization and common pipeline ids" {
  let lifecycle_world = @ecs.World::new()
  defer lifecycle_world.close()
  let app = @app.App::new(lifecycle_world)
    .add_plugins(@asset.AssetPlugin::AssetPlugin())
    .add_plugins(@render.RenderPlugin::RenderPlugin())
    .add_plugins(TonemappingPlugin::TonemappingPlugin())
  let render_world = app.sub_app(RenderApp).world()
  let tonemapping_pipeline = render_world
    .get_resource(ecs_key_tonemapping_pipeline)
    .unwrap()
  let pipeline_cache = @render_resource.PipelineCache::new()
  let agx_key = TonemappingPipelineKey::new(
    target_format=@wgpu.TEXTURE_FORMAT_RGBA16_FLOAT,
    tonemapping=AgX,
  )
  let agx = tonemapping_pipeline.pipeline_id(pipeline_cache, agx_key)
  let agx_again = tonemapping_pipeline.pipeline_id(pipeline_cache, agx_key)
  let neutral = tonemapping_pipeline.pipeline_id(
    pipeline_cache,
    TonemappingPipelineKey::new(
      target_format=@wgpu.TEXTURE_FORMAT_RGBA16_FLOAT,
      tonemapping=PbrNeutral,
    ),
  )
  let surface = tonemapping_pipeline.pipeline_id(
    pipeline_cache,
    TonemappingPipelineKey::new(
      target_format=@wgpu.TEXTURE_FORMAT_BGRA8_UNORM_SRGB,
      tonemapping=AgX,
    ),
  )

  inspect(agx.id() == agx_again.id(), content="true")
  inspect(agx.id() != neutral.id(), content="true")
  inspect(agx.id() != surface.id(), content="true")
  inspect(pipeline_cache.queued_pipeline_count(), content="3")
}

///|
test "tonemapping: specialization shader defs match Bevy key flags" {
  let defs = tonemapping_pipeline_key_shader_defs(
    TonemappingPipelineKey::new(
      target_format=@wgpu.TEXTURE_FORMAT_RGBA16_FLOAT,
      deband_dither=Enabled,
      tonemapping=TonyMcMapface,
      flags=TonemappingPipelineKeyFlags::new(
        hue_rotate=true,
        white_balance=true,
        sectional_color_grading=true,
      ),
    ),
  )
  inspect(defs.length(), content="7")
  for
    expected in [
      "TONEMAPPING_LUT_TEXTURE_BINDING_INDEX=3", "TONEMAPPING_LUT_SAMPLER_BINDING_INDEX=4",
      "DEBAND_DITHER", "HUE_ROTATE", "WHITE_BALANCE", "SECTIONAL_COLOR_GRADING",
      "TONEMAP_METHOD_TONY_MC_MAPFACE",
    ] {
    inspect(defs.contains(expected), content="true")
  }
}
