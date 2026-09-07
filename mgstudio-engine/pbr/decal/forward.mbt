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
/// Marker component aligned with Bevy's `ForwardDecal`.
pub struct ForwardDecal {} derive(ToJson, FromJson)

///|
const FORWARD_DECAL_PLUGIN_NAME : String = "mgstudio.pbr.decal.ForwardDecalPlugin"

///|
pub type ForwardDecalMaterialExt = @material.ForwardDecalMaterialExt

///|
pub struct ForwardDecalMaterial {
  base : @material.StandardMaterial
  extension : ForwardDecalMaterialExt
}

///|
pub fn ForwardDecalMaterial::ForwardDecalMaterial() -> ForwardDecalMaterial {
  { base: StandardMaterial(), extension: ForwardDecalMaterialExt(), }
}

///|
pub fn ForwardDecalMaterial::new(
  base : @material.StandardMaterial,
  extension : ForwardDecalMaterialExt,
) -> ForwardDecalMaterial {
  { base, extension, }
}

///|
pub fn ForwardDecalMaterial::base(
  self : ForwardDecalMaterial,
) -> @material.StandardMaterial {
  self.base
}

///|
pub fn ForwardDecalMaterial::extension(
  self : ForwardDecalMaterial,
) -> ForwardDecalMaterialExt {
  self.extension
}

///|
pub impl @asset.Asset for ForwardDecalMaterial with fn asset_debug_name() {
  "mgstudio_pbr::ForwardDecalMaterial"
}

///|
pub impl @asset.Asset for ForwardDecalMaterial with fn asset_as_image(_self) {
  None
}

///|
let forward_decal_material_asset_resource_keys : @asset.AssetResourceKeys[
  ForwardDecalMaterial,
] = @asset.register_asset_resource_keys(
  ForwardDecalMaterial::asset_debug_name(),
)

///|
pub impl @asset.Asset for ForwardDecalMaterial with fn asset_resource_keys() {
  forward_decal_material_asset_resource_keys
}

///|
fn forward_decal_material_world_or_abort() -> @ecs.World {
  match @app.current_world() {
    Some(world) => @render.render_source_world(world)
    None =>
      abort(
        "forward decal material asset helpers require an active app world; use the world-owned Assets<ForwardDecalMaterial> resource directly outside scheduled systems",
      )
  }
}

///|
fn forward_decal_material_assets_or_abort() -> @asset.Assets[
  ForwardDecalMaterial,
] {
  let world = forward_decal_material_world_or_abort()
  let key : @ecs.ResourceKey[@asset.Assets[ForwardDecalMaterial]] = @asset.assets_resource_key()
  match world.get_resource(key) {
    Some(assets) => assets
    None =>
      abort(
        "forward decal material asset resource is missing; ForwardDecalPlugin must initialize Assets<ForwardDecalMaterial> before use",
      )
  }
}

///|
fn forward_decal_material_assets_mut_or_abort() -> @ecs.ResourceMut[
  @asset.Assets[ForwardDecalMaterial],
] {
  let world = forward_decal_material_world_or_abort()
  let key : @ecs.ResourceKey[@asset.Assets[ForwardDecalMaterial]] = @asset.assets_resource_key()
  match world.get_resource_mut(key) {
    Some(assets) => assets
    None =>
      abort(
        "forward decal material asset resource is missing; ForwardDecalPlugin must initialize Assets<ForwardDecalMaterial> before use",
      )
  }
}

///|
pub fn forward_decal_material_add(
  material : ForwardDecalMaterial,
) -> @asset.Handle[ForwardDecalMaterial] {
  let assets = forward_decal_material_assets_mut_or_abort()
  assets.modify(fn(store) { store.add(material) })
}

///|
pub fn forward_decal_material_get(
  handle : @asset.Handle[ForwardDecalMaterial],
) -> ForwardDecalMaterial? {
  forward_decal_material_assets_or_abort().get(handle)
}

///|
pub fn forward_decal_mesh_material3d(
  handle : @asset.Handle[ForwardDecalMaterial],
) -> @material.MeshMaterial3d {
  @material.MeshMaterial3d::from_erased_material_id(ForwardDecal, handle.id())
}

///|
pub struct ForwardDecalPlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn ForwardDecalPlugin::ForwardDecalPlugin() -> ForwardDecalPlugin {
  ForwardDecalPlugin::{ }
}

///|
priv struct ForwardDecalMesh {
  mesh : @asset.Handle[@mesh.Mesh]
}

///|
fn ForwardDecalMesh::new(mesh : @asset.Handle[@mesh.Mesh]) -> ForwardDecalMesh {
  { mesh, }
}

///|
let forward_decal_mesh_resource_key : @ecs.ResourceKey[ForwardDecalMesh] = @ecs.register_resource(
  debug_name="mgstudio_pbr::ForwardDecalMesh",
)

///|
impl @app.Resource for ForwardDecalMesh with fn resource() {
  forward_decal_mesh_resource_key
}

///|
fn default_forward_decal_mesh3d() -> @mesh.Mesh3d {
  @mesh.Mesh3d::new(@asset.Handle::new(-1))
}

///|
fn build_forward_decal_mesh() -> @mesh.Mesh3dGeometry {
  let mesh = @mesh_primitives.RectangleMeshBuilder::new(1.0F, 1.0F)
    .build()
    .rotated_by(
      @math.Quat::from_rotation_arc(
        @math.Vec3::new(0.0F, 0.0F, 1.0F),
        @math.Vec3::new(0.0F, 1.0F, 0.0F),
      ),
    )
  match mesh.generate_tangents() {
    Some(err) => {
      ignore(err)
      abort("failed to generate forward decal mesh tangents")
    }
    None => ()
  }
  mesh
}

///|
fn ensure_forward_decal_required_components_registered() -> Unit {
  ignore(
    @ecs.component_metadata_builder(ecs_key_forward_decal).require_with_if_missing(
      @mesh.ecs_key_mesh3d, default_forward_decal_mesh3d,
    ),
  )
}

///|
fn forward_decal_set_mesh(
  world : @ecs.DeferredWorld,
  context : @ecs.HookContext,
) -> Unit {
  guard world
    .resource((@app.Resource::resource() : @ecs.ResourceKey[ForwardDecalMesh]))
    .get()
    is Some(forward_decal_mesh) else {
    return
  }
  let entity = context.entity()
  if world.contains_by_key(entity, @mesh.ecs_key_mesh3d) {
    let existing_mesh3d = world.get_by_key(entity, @mesh.ecs_key_mesh3d) catch {
      _ => None
    }
    match existing_mesh3d {
      Some(mesh3d) =>
        if mesh3d.mesh().id() < 0 {
          world.set_by_key(
            entity,
            @mesh.ecs_key_mesh3d,
            @mesh.Mesh3d::new(forward_decal_mesh.mesh),
          ) catch {
            _ => ()
          }
        }
      None => ()
    }
  } else {
    world.set_by_key(
      entity,
      @mesh.ecs_key_mesh3d,
      @mesh.Mesh3d::new(forward_decal_mesh.mesh),
    ) catch {
      _ => ()
    }
  }
}

///|
pub impl @app.Plugin for ForwardDecalPlugin with fn name(_self) {
  FORWARD_DECAL_PLUGIN_NAME
}

///|
pub impl @app.Plugin for ForwardDecalPlugin with fn build(self, app) {
  register_embedded_wgsl_sources()
  let app = @asset.init_asset(app, fn() {
    ForwardDecalMaterial::ForwardDecalMaterial()
  })
  let mesh_assets_key : @ecs.ResourceKey[@asset.Assets[@mesh.Mesh]] = @asset.assets_resource_key()
  let app = if app.contains_resource(mesh_assets_key) {
    app
  } else {
    @asset.init_asset(app, fn() {
      @mesh.Mesh::from_3d_geometry(@mesh.Mesh3dGeometry::new([], [], None))
    })
  }
  let decal_mesh = match app.world().get_resource_mut(mesh_assets_key) {
    Some(mesh_assets) =>
      mesh_assets.modify(fn(assets) {
        assets |> @mesh.add(build_forward_decal_mesh())
      })
    None =>
      abort(
        "ForwardDecalPlugin requires Assets<Mesh>; add MeshPlugin before ForwardDecalPlugin",
      )
  }
  app
  .world()
  .insert_resource(
    (@app.Resource::resource() : @ecs.ResourceKey[ForwardDecalMesh]),
    ForwardDecalMesh::new(decal_mesh),
  )
  ensure_forward_decal_required_components_registered()
  let hook_builder = app
    .world()
    .register_component_hooks_for_key(ecs_key_forward_decal)
  ignore(
    hook_builder.on_add(forward_decal_set_mesh) catch {
      err => {
        ignore(err)
        abort("failed to register forward decal add hook")
      }
    },
  )
  ignore(self)
  app
}

///|
pub struct ForwardDecalMaterialExtUniform {
  inv_depth_fade_factor : Float
}

///|
pub fn ForwardDecalMaterialExtUniform::ForwardDecalMaterialExtUniform() -> ForwardDecalMaterialExtUniform {
  { inv_depth_fade_factor: 1.0F / 8.0F, }
}

///|
pub fn pbr_forward_decal_material_ext_uniform(
  depth_fade_factor : Float,
) -> ForwardDecalMaterialExtUniform {
  let safe = if depth_fade_factor < 0.001F { 0.001F } else { depth_fade_factor }
  { inv_depth_fade_factor: 1.0F / safe, }
}

///|
pub struct ForwardDecalPipelineKey {
  alpha_blend : Bool
  depth_compare_always : Bool
}

///|
pub fn ForwardDecalPipelineKey::ForwardDecalPipelineKey() -> ForwardDecalPipelineKey {
  { alpha_blend: true, depth_compare_always: true, }
}

///|
pub fn pbr_forward_decal_shader_defs(
  _key : ForwardDecalPipelineKey,
) -> Array[String] {
  ["FORWARD_DECAL"]
}

///|
pub fn pbr_forward_decal_specialized_label(base : String) -> String {
  "forward_decal_\{base}"
}

///|
#warnings("-unnecessary_annotation")
pub fn ForwardDecal::ForwardDecal() -> ForwardDecal {
  ForwardDecal::{ }
}

///|
pub let ecs_key_forward_decal : @ecs.ComponentKey[ForwardDecal] = @ecs.register_component(
  debug_name="render3d.forward_decal",
)

///|
pub impl @ecs.Component for ForwardDecal with fn component() {
  ecs_key_forward_decal
}

///|
test "pbr decal forward: plugin mesh carries generated tangents" {
  let mesh = build_forward_decal_mesh()
  let mut has_tangent_attribute = false
  for attribute in mesh.attributes() {
    if attribute.attribute().id() == @mesh.MeshVertexAttribute::tangent().id() {
      has_tangent_attribute = true
    }
  }
  debug_inspect(mesh.has_tangents(), content="true")
  debug_inspect(has_tangent_attribute, content="true")
}

///|
test "pbr decal forward: material handle maps to forward decal family" {
  let mesh_material = forward_decal_mesh_material3d(@asset.Handle::new(17))
  debug_inspect(mesh_material.material_family is ForwardDecal, content="true")
  debug_inspect(mesh_material.material.id(), content="17")
}

///|
test "pbr decal forward: component hook assigns plugin decal mesh" {
  let lifecycle_world_386_0 = @ecs.World::new()
  defer lifecycle_world_386_0.close()
  let app = @app.App::new(lifecycle_world_386_0).add_plugins(
    ForwardDecalPlugin::ForwardDecalPlugin(),
  )
  let world = app.world()
  let decal_mesh = world
    .get_resource(
      (@app.Resource::resource() : @ecs.ResourceKey[ForwardDecalMesh]),
    )
    .unwrap()
  let entity = world.spawn_empty()
  try! world.set_by_key(entity, ecs_key_forward_decal, ForwardDecal())
  guard world.get_by_key(entity, @mesh.ecs_key_mesh3d) is Some(mesh3d) else {
    abort("ForwardDecal on_add hook must insert Mesh3d")
  }
  debug_inspect(mesh3d.mesh().id(), content=decal_mesh.mesh.id().to_string())
}

///|
pub extend ForwardDecal with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend ForwardDecal with @json.FromJson::{from_json}

///|
pub extend ForwardDecal with ToJson::{to_json}

///|
pub extend ForwardDecalMaterial with @Milky2018/mgstudio/asset.Asset::{
  asset_as_image,
  asset_resource_keys,
  asset_debug_name,
}

///|
pub extend ForwardDecalPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}
