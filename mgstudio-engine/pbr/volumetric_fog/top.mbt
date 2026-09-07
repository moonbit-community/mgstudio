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
// Bevy source: `bevy/crates/bevy_pbr/src/volumetric_fog/mod.rs`.

///|
const VOLUMETRIC_FOG_PLUGIN_NAME : String = "mgstudio.pbr.volumetric_fog.VolumetricFogPlugin"

///|
let volumetric_fog_render_set_node : @app.SystemSet = @app.system_set(
  "mgstudio.pbr.volumetric_fog.node",
)

///|
pub type VolumetricFog = @light.VolumetricFog

///|
pub type FogVolume = @light.FogVolume

///|
pub struct VolumetricFogPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn VolumetricFogPlugin::VolumetricFogPlugin() -> VolumetricFogPlugin {
  VolumetricFogPlugin::{ }
}

///|
pub impl @app.Plugin for VolumetricFogPlugin with fn name(_self) {
  VOLUMETRIC_FOG_PLUGIN_NAME
}

///|
pub impl @app.Plugin for VolumetricFogPlugin with fn build(self, app) {
  register_embedded_wgsl_sources()
  volumetric_fog_plugin_install_with(app, self)
}

///|
pub struct FogAssets {
  priv plane_mesh : @asset.Handle[@mesh.Mesh]
  priv cube_mesh : @asset.Handle[@mesh.Mesh]
}

///|
fn FogAssets::new(
  plane_mesh : @asset.Handle[@mesh.Mesh],
  cube_mesh : @asset.Handle[@mesh.Mesh],
) -> FogAssets {
  { plane_mesh, cube_mesh, }
}

///|
pub fn FogAssets::plane_mesh(self : FogAssets) -> @asset.Handle[@mesh.Mesh] {
  self.plane_mesh
}

///|
pub fn FogAssets::cube_mesh(self : FogAssets) -> @asset.Handle[@mesh.Mesh] {
  self.cube_mesh
}

///|
let ecs_key_fog_assets : @ecs.ResourceKey[FogAssets] = @ecs.register_resource(
  debug_name="mgstudio_pbr::FogAssets",
)

///|
pub impl @app.Resource for FogAssets with fn resource() {
  ecs_key_fog_assets
}

///|
fn volumetric_fog_plugin_install_with(
  app : @app.App[@ecs.World],
  plugin : VolumetricFogPlugin,
) -> @app.App[@ecs.World] {
  ignore(plugin)
  let fog_assets = volumetric_fog_create_fog_assets(app.world())
  let mut next = app
  let fog_volume_sync : @render.SyncComponentPlugin[
    FogVolume,
    VolumetricFogPlugin,
  ] = SyncComponentPlugin()
  next = @render.sync_component_plugin_with(next, fog_volume_sync)
  let volumetric_fog_sync : @render.SyncComponentPlugin[
    VolumetricFog,
    VolumetricFogPlugin,
  ] = SyncComponentPlugin()
  next = @render.sync_component_plugin_with(next, volumetric_fog_sync)
  @render.try_with_render_app(next, fn(render_app) {
    volumetric_fog_configure_render_sub_app(render_app, fog_assets)
  })
}

///|
fn volumetric_fog_configure_render_sub_app(
  render_app : @app.SubApp[@ecs.World],
  fog_assets : FogAssets,
) -> @app.SubApp[@ecs.World] {
  let graph_stage = @render.RenderGraph::schedule()
  render_app.world().insert_resource(ecs_key_fog_assets, fog_assets)
  render_app
  .world()
  .insert_resource(VolumetricFogPipeline::resource(), VolumetricFogPipeline())
  render_app
  .world()
  .insert_resource(
    VolumetricFogUniformBuffer::resource(),
    VolumetricFogUniformBuffer(),
  )
  render_app
  .configure_sets(
    graph_stage,
    volumetric_fog_render_set_node,
    after=[@core_pipeline.core3d_system_set_main_pass()],
    before=[@core_pipeline.core3d_system_set_early_post_process()],
  )
  .add_systems(
    @render.render_extract_schedule_stage(),
    @app.system(extract_volumetric_fog).named(
      "mgstudio_pbr::volumetric_fog::extract_volumetric_fog",
    ),
  )
}

///|
fn volumetric_fog_mesh_assets_mut_or_abort(
  world : @ecs.World,
) -> @ecs.ResourceMut[@asset.Assets[@mesh.Mesh]] {
  let key : @ecs.ResourceKey[@asset.Assets[@mesh.Mesh]] = @asset.assets_resource_key()
  match world.get_resource_mut(key) {
    Some(assets) => assets
    None =>
      abort(
        "VolumetricFogPlugin requires Assets<Mesh>; add MeshPlugin before VolumetricFogPlugin",
      )
  }
}

///|
fn volumetric_fog_create_fog_assets(world : @ecs.World) -> FogAssets {
  let meshes = volumetric_fog_mesh_assets_mut_or_abort(world)
  meshes.modify(fn(mesh_assets) {
    let plane_mesh = mesh_assets.add(
      @mesh_primitives_dim3.Meshable::mesh(
        @math.Plane3d::new(
          @math.Vec3::new(0.0F, 0.0F, 1.0F),
          @math.Vec2::new(1.0F, 1.0F),
        ),
      ).to_mesh(),
    )
    let cube_mesh = mesh_assets.add(
      @mesh_primitives_dim3.Meshable::mesh(@math.Cuboid::new(1.0F, 1.0F, 1.0F)).to_mesh(),
    )
    FogAssets::new(plane_mesh, cube_mesh)
  })
}

///|
pub extend FogAssets with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend VolumetricFogPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}
