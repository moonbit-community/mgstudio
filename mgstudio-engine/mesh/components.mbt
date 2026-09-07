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
// Bevy source: `bevy/crates/bevy_mesh/src/components.rs`.
// Runtime owner split out of `mesh/skinning.mbt`.

///|
pub struct Mesh2d {
  mesh : @asset.Handle[Mesh]
}

///|
pub fn Mesh2d::new(mesh : @asset.Handle[Mesh]) -> Mesh2d {
  { mesh, }
}

///|
pub fn Mesh2d::mesh(self : Mesh2d) -> @asset.Handle[Mesh] {
  self.mesh
}

///|
pub impl ToJson for Mesh2d with fn to_json(self) {
  self.mesh.id() |> ToJson::to_json
}

///|
pub impl @json.FromJson for Mesh2d with fn from_json(json, path) {
  let mesh_id : Int = @json.from_json(json, path~)
  Mesh2d::new(@asset.Handle::new(mesh_id))
}

///|
pub struct Mesh3d {
  mesh : @asset.Handle[Mesh]
}

///|
pub fn Mesh3d::new(mesh : @asset.Handle[Mesh]) -> Mesh3d {
  { mesh, }
}

///|
pub fn Mesh3d::mesh(self : Mesh3d) -> @asset.Handle[Mesh] {
  self.mesh
}

///|
pub impl ToJson for Mesh3d with fn to_json(self) {
  self.mesh.id() |> ToJson::to_json
}

///|
pub impl @json.FromJson for Mesh3d with fn from_json(json, path) {
  let mesh_id : Int = @json.from_json(json, path~)
  Mesh3d::new(@asset.Handle::new(mesh_id))
}

///|
pub struct MeshTag {
  value : UInt
}

///|
pub fn MeshTag::new(value : UInt) -> MeshTag {
  { value, }
}

///|
pub fn MeshTag::MeshTag() -> MeshTag {
  MeshTag::new(0U)
}

///|
pub fn MeshTag::value(self : MeshTag) -> UInt {
  self.value
}

///|
pub impl ToJson for MeshTag with fn to_json(self) {
  self.value |> ToJson::to_json
}

///|
pub impl @json.FromJson for MeshTag with fn from_json(json, path) {
  let value : UInt = @json.from_json(json, path~)
  MeshTag::new(value)
}

///|
pub struct SkinnedMeshInverseBindposes {
  values : Array[SkinningMat4]
  affines : Array[@math.Affine3]
}

///|
pub impl @asset.Asset for SkinnedMeshInverseBindposes with fn asset_debug_name() {
  "mgstudio_mesh::SkinnedMeshInverseBindposes"
}

///|
pub impl @asset.Asset for SkinnedMeshInverseBindposes with fn asset_as_image(
  _self,
) {
  None
}

///|
let skinned_mesh_inverse_bindposes_asset_resource_keys : @asset.AssetResourceKeys[
  SkinnedMeshInverseBindposes,
] = @asset.register_asset_resource_keys(
  SkinnedMeshInverseBindposes::asset_debug_name(),
)

///|
pub impl @asset.Asset for SkinnedMeshInverseBindposes with fn asset_resource_keys() {
  skinned_mesh_inverse_bindposes_asset_resource_keys
}

///|
pub fn SkinnedMeshInverseBindposes::new(
  values : Array[SkinningMat4],
) -> SkinnedMeshInverseBindposes {
  let affines : Array[@math.Affine3] = []
  for value in values {
    affines.push(skinning_mat4_to_affine3(value))
  }
  { values, affines, }
}

///|
pub fn SkinnedMeshInverseBindposes::values(
  self : SkinnedMeshInverseBindposes,
) -> Array[SkinningMat4] {
  self.values
}

///|
pub fn SkinnedMeshInverseBindposes::get(
  self : SkinnedMeshInverseBindposes,
  index : Int,
) -> SkinningMat4? {
  if index < 0 || index >= self.values.length() {
    None
  } else {
    Some(self.values[index])
  }
}

///|
pub fn SkinnedMeshInverseBindposes::affine(
  self : SkinnedMeshInverseBindposes,
  index : Int,
) -> @math.Affine3? {
  if index < 0 || index >= self.affines.length() {
    None
  } else {
    Some(self.affines[index])
  }
}

///|
pub fn SkinnedMeshInverseBindposes::len(
  self : SkinnedMeshInverseBindposes,
) -> Int {
  self.values.length()
}

///|
pub struct SkinnedMesh {
  inverse_bindposes : @asset.Handle[SkinnedMeshInverseBindposes]
  joints : Array[@core.Entity]
  joint_table_ids : Array[Int]
  joint_row_indices : Array[Int]
}

///|
pub fn SkinnedMesh::new(
  inverse_bindposes : @asset.Handle[SkinnedMeshInverseBindposes],
  joints : Array[@core.Entity],
) -> SkinnedMesh {
  {
    inverse_bindposes,
    joints,
    joint_table_ids: Array::make(joints.length(), -1),
    joint_row_indices: Array::make(joints.length(), -1),
  }
}

///|
pub fn SkinnedMesh::joints(self : SkinnedMesh) -> Array[@core.Entity] {
  self.joints
}

///|
pub fn SkinnedMesh::inverse_bindposes(
  self : SkinnedMesh,
) -> @asset.Handle[SkinnedMeshInverseBindposes] {
  self.inverse_bindposes
}

///|
fn SkinnedMesh::ensure_joint_row_cache(self : SkinnedMesh) -> Unit {
  while self.joint_table_ids.length() < self.joints.length() {
    self.joint_table_ids.push(-1)
  }
  while self.joint_row_indices.length() < self.joints.length() {
    self.joint_row_indices.push(-1)
  }
}

///|
pub fn SkinnedMesh::joint_global_transform_cached(
  self : SkinnedMesh,
  column : @ecs.ComponentColumn[@transform.GlobalTransform],
  joint_index : Int,
) -> @transform.GlobalTransform? {
  if joint_index < 0 || joint_index >= self.joints.length() {
    return None
  }
  self.ensure_joint_row_cache()
  let joint = self.joints[joint_index]
  if joint_index < self.joint_table_ids.length() &&
    joint_index < self.joint_row_indices.length() {
    let table_id = self.joint_table_ids[joint_index]
    let row_index = self.joint_row_indices[joint_index]
    if table_id >= 0 && row_index >= 0 {
      match
        column.table_value_at_cached_entity_row(joint, table_id, row_index) {
        Some(global_transform) => return Some(global_transform)
        None => ()
      }
    }
  }
  match column.get_fast(joint) {
    Some(global_transform) => {
      match column.table_row_location(joint) {
        Some((table_id, row_index)) => {
          self.joint_table_ids[joint_index] = table_id
          self.joint_row_indices[joint_index] = row_index
        }
        None => ()
      }
      Some(global_transform)
    }
    None => None
  }
}

///|
pub fn SkinnedMesh::joint_changed_global_transform_cached(
  self : SkinnedMesh,
  column : @ecs.ComponentColumn[@transform.GlobalTransform],
  joint_index : Int,
  system_ticks : @core.SystemTicks,
) -> @transform.GlobalTransform? {
  if joint_index < 0 || joint_index >= self.joints.length() {
    return None
  }
  self.ensure_joint_row_cache()
  let joint = self.joints[joint_index]
  if joint_index < self.joint_table_ids.length() &&
    joint_index < self.joint_row_indices.length() {
    let table_id = self.joint_table_ids[joint_index]
    let row_index = self.joint_row_indices[joint_index]
    if table_id >= 0 && row_index >= 0 {
      match
        column.table_changed_value_at_entity_row(
          joint, table_id, row_index, system_ticks,
        ) {
        Some(global_transform) => return Some(global_transform)
        None => ()
      }
    }
  }
  match column.table_row_location(joint) {
    Some((table_id, row_index)) => {
      self.joint_table_ids[joint_index] = table_id
      self.joint_row_indices[joint_index] = row_index
      column.table_changed_value_at_entity_row(
        joint, table_id, row_index, system_ticks,
      )
    }
    None => None
  }
}

///|
pub struct MorphTargetMesh {
  source_mesh : @asset.Handle[Mesh]
}

///|
pub fn MorphTargetMesh::new(
  source_mesh : @asset.Handle[Mesh],
) -> MorphTargetMesh {
  { source_mesh, }
}

///|
pub fn MorphTargetMesh::source_mesh(
  self : MorphTargetMesh,
) -> @asset.Handle[Mesh] {
  self.source_mesh
}

///|
pub struct MorphWeights {
  values : Array[Float]
}

///|
pub fn MorphWeights::new(values : Array[Float]) -> MorphWeights {
  { values, }
}

///|
pub fn MorphWeights::values(self : MorphWeights) -> Array[Float] {
  self.values
}

///|
pub struct DynamicSkinnedMeshBounds {}

///|
#warnings("-unnecessary_annotation")
pub fn DynamicSkinnedMeshBounds::new() -> DynamicSkinnedMeshBounds {
  DynamicSkinnedMeshBounds::{ }
}

///|
pub let ecs_key_mesh2d : @ecs.ComponentKey[Mesh2d] = @ecs.register_component(
  debug_name="mgstudio_render::mesh::components::Mesh2d",
)

///|
pub let ecs_key_mesh3d : @ecs.ComponentKey[Mesh3d] = @ecs.register_component(
  debug_name="mgstudio_render::mesh::components::Mesh3d",
)

///|
pub let ecs_key_mesh_tag : @ecs.ComponentKey[MeshTag] = @ecs.register_component(
  debug_name="mgstudio_render::mesh::components::MeshTag",
)

///|
pub let ecs_key_skinned_mesh : @ecs.ComponentKey[SkinnedMesh] = @ecs.register_component(
  debug_name="mgstudio_render::mesh::skinning::SkinnedMesh",
)

///|
pub let ecs_key_morph_target_mesh : @ecs.ComponentKey[MorphTargetMesh] = @ecs.register_component(
  debug_name="mgstudio_render::mesh::morph::MorphTargetMesh",
)

///|
pub let ecs_key_morph_weights : @ecs.ComponentKey[MorphWeights] = @ecs.register_component(
  debug_name="mgstudio_render::mesh::morph::MorphWeights",
)

///|
pub let ecs_key_dynamic_skinned_mesh_bounds : @ecs.ComponentKey[
  DynamicSkinnedMeshBounds,
] = @ecs.register_component(
  debug_name="mgstudio_render::mesh::skinning::DynamicSkinnedMeshBounds",
)

///|
pub impl @ecs.Component for Mesh2d with fn component() {
  ecs_key_mesh2d
}

///|
pub impl @ecs.Component for Mesh3d with fn component() {
  ecs_key_mesh3d
}

///|
pub impl @ecs.Component for MeshTag with fn component() {
  ecs_key_mesh_tag
}

///|
pub impl @ecs.Component for SkinnedMesh with fn component() {
  ecs_key_skinned_mesh
}

///|
pub impl @ecs.Component for MorphTargetMesh with fn component() {
  ecs_key_morph_target_mesh
}

///|
pub impl @ecs.Component for MorphWeights with fn component() {
  ecs_key_morph_weights
}

///|
pub impl @ecs.Component for DynamicSkinnedMeshBounds with fn component() {
  ecs_key_dynamic_skinned_mesh_bounds
}

///|
pub extend DynamicSkinnedMeshBounds with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend Mesh2d with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend Mesh2d with @json.FromJson::{from_json}

///|
pub extend Mesh2d with ToJson::{to_json}

///|
pub extend Mesh3d with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend Mesh3d with @json.FromJson::{from_json}

///|
pub extend Mesh3d with ToJson::{to_json}

///|
pub extend MeshTag with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend MeshTag with @json.FromJson::{from_json}

///|
pub extend MeshTag with ToJson::{to_json}

///|
pub extend MorphTargetMesh with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend MorphWeights with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend SkinnedMesh with @Milky2018/mgstudio/ecs.Component::{component}

///|
pub extend SkinnedMeshInverseBindposes with @Milky2018/mgstudio/asset.Asset::{
  asset_as_image,
  asset_resource_keys,
  asset_debug_name,
}
