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
test "blit: RenderWorld owns specialization and common pipeline ids" {
  let lifecycle_world = @ecs.World::new()
  defer lifecycle_world.close()
  let app = @app.App::new(lifecycle_world)
    .add_plugins(@render.RenderPlugin::RenderPlugin())
    .add_plugins(BlitPlugin::BlitPlugin())
  let render_world = app.sub_app(RenderApp).world()
  let blit_pipeline = render_world.get_resource(ecs_key_blit_pipeline).unwrap()
  let pipeline_cache = @render_resource.PipelineCache::new()
  let linear_key = BlitPipelineKey::new(
    target_format=@wgpu.TEXTURE_FORMAT_RGBA8_UNORM,
  )
  let linear = blit_pipeline.pipeline_id(pipeline_cache, linear_key)
  let linear_again = blit_pipeline.pipeline_id(pipeline_cache, linear_key)
  let srgb = blit_pipeline.pipeline_id(
    pipeline_cache,
    BlitPipelineKey::new(
      target_format=@wgpu.TEXTURE_FORMAT_RGBA8_UNORM,
      source_space=Some(Srgb),
    ),
  )

  inspect(linear.id() == linear_again.id(), content="true")
  inspect(linear.id() != srgb.id(), content="true")
  inspect(pipeline_cache.queued_pipeline_count(), content="2")
}
