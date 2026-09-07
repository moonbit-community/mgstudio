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
priv struct PendingGltfSceneRequest {
  scene_handle : @asset.Handle[Scene]
  gltf_path : String
  scene_index : Int
  loader_settings : @asset.ImageLoaderSettings
  gltf_blob : @asset.Handle[@asset.Blob]
  mut doc : ParsedGltfDocument?
  buffer_blobs : Array[@asset.Handle[@asset.Blob]?]
  mut buffer_bytes : Array[Bytes?]
}

///|
priv struct PendingGltfAnimationRequest {
  clip_handle : @asset.Handle[@animation.AnimationClip]
  gltf_path : String
  animation_index : Int
  loader_settings : @asset.ImageLoaderSettings
  gltf_blob : @asset.Handle[@asset.Blob]
  mut doc : ParsedGltfDocument?
  buffer_blobs : Array[@asset.Handle[@asset.Blob]?]
  mut buffer_bytes : Array[Bytes?]
}

///|
priv struct PendingGltfMeshRequest {
  mesh_handle : @asset.Handle[@mesh.Mesh]
  gltf_path : String
  mesh_index : Int
  primitive_index : Int
  loader_settings : @asset.ImageLoaderSettings
  gltf_blob : @asset.Handle[@asset.Blob]
  mut doc : ParsedGltfDocument?
  buffer_blobs : Array[@asset.Handle[@asset.Blob]?]
  mut buffer_bytes : Array[Bytes?]
}

///|
priv struct SceneGltfPendingRequestsState {
  mut pending_scene_requests : Array[PendingGltfSceneRequest]
  mut pending_animation_requests : Array[PendingGltfAnimationRequest]
  mut pending_mesh_requests : Array[PendingGltfMeshRequest]
}

///|
fn SceneGltfPendingRequestsState::SceneGltfPendingRequestsState() -> SceneGltfPendingRequestsState {
  {
    pending_scene_requests: [],
    pending_animation_requests: [],
    pending_mesh_requests: [],
  }
}

///|
let ecs_key_scene_gltf_pending_requests_state : @ecs.ResourceKey[
  SceneGltfPendingRequestsState,
] = @ecs.register_resource(
  debug_name="mgstudio.scene.SceneGltfPendingRequestsState",
)

///|
impl @app.Resource for SceneGltfPendingRequestsState with fn resource() {
  ecs_key_scene_gltf_pending_requests_state
}

///|
fn scene_gltf_pending_requests_state_ref_or_abort(
  world : @ecs.World,
) -> @ecs.ResourceMut[SceneGltfPendingRequestsState] {
  match world.get_resource_mut(ecs_key_scene_gltf_pending_requests_state) {
    Some(state) => state
    None =>
      abort(
        "scene gltf pending state is missing; ScenePlugin must initialize SceneGltfPendingRequestsState before queueing or resolving gltf requests",
      )
  }
}

///|
priv struct GltfBufferDef {
  uri : String?
  byte_length : Int
}

///|
priv struct GltfBufferViewDef {
  buffer : Int
  byte_offset : Int
  byte_length : Int
  byte_stride : Int?
}

///|
priv struct GltfAccessorDef {
  buffer_view : Int?
  byte_offset : Int
  component_type : Int
  count : Int
  accessor_type : String
  min : @math.Vec3?
  max : @math.Vec3?
}

///|
priv struct GltfPrimitiveDef {
  primitive_index : Int
  position : Int?
  normal : Int?
  tangent : Int?
  uv0 : Int?
  uv1 : Int?
  joint_indices : Int?
  joint_weights : Int?
  custom_attributes : Array[(String, Int)]
  morph_targets : Array[GltfMorphTargetDef]
  indices : Int?
  material : Int?
  extras : String?
}

///|
priv struct GltfMorphTargetDef {
  position : Int?
  normal : Int?
  tangent : Int?
}

///|
priv struct GltfMeshDef {
  name : String
  extras : String?
  weights : Array[Float]
  morph_target_names : Array[String]
  primitives : Array[GltfPrimitiveDef]
}

///|
priv struct GltfNodeDef {
  name : String
  mesh : Int?
  camera : Int?
  light : Int?
  skin : Int?
  children : Array[Int]
  lod_nodes : Array[Int]
  extras : String?
  transform : @transform.Transform
}

///|
priv struct GltfSkinDef {
  inverse_bind_matrices : Int?
  joints : Array[Int]
}

///|
priv struct GltfSceneDef {
  name : String
  nodes : Array[Int]
  extras : String?
}

///|
priv enum GltfCameraProjectionDef {
  Perspective(Float, Float, Float?, Float?)
  Orthographic(Float, Float, Float)
}

///|
priv struct GltfCameraDef {
  projection : GltfCameraProjectionDef
}

///|
priv enum GltfLightKindDef {
  Directional
  Point
  Spot(Float, Float)
}

///|
priv struct GltfLightDef {
  name : String
  extras : String?
  color : @color.Color
  intensity : Float
  range : Float?
  kind : GltfLightKindDef
}

///|
priv struct GltfMaterialDef {
  name : String
  extras : String?
  double_sided : Bool
  base_color : @color.Color
  base_color_texture : Int?
  base_color_uv_offset : @math.Vec2
  base_color_uv_scale : @math.Vec2
  clearcoat : Float
  clearcoat_roughness : Float
  clearcoat_texture : Int?
  clearcoat_roughness_texture : Int?
  clearcoat_normal_texture : Int?
  anisotropy_strength : Float
  anisotropy_rotation : Float
  anisotropy_texture : Int?
  reflectance : Float
  specular_tint : @color.Color
  specular_texture : Int?
  specular_tint_texture : Int?
  ior : Float
  specular_transmission : Float
  specular_transmission_texture : Int?
  thickness : Float
  thickness_texture : Int?
  attenuation_distance : Float
  attenuation_color : @color.Color
  normal_texture : Int?
  emissive_texture : Int?
  metallic_roughness_texture : Int?
  occlusion_texture : Int?
  metallic : Float
  roughness : Float
  emissive : @color.Color
  alpha_mode : @pbr.AlphaMode3d
  unlit : Bool
}

///|
priv struct GltfSamplerDef {
  mag_filter : Int?
  min_filter : Int?
  wrap_s : Int?
  wrap_t : Int?
}

///|
priv struct GltfTextureDef {
  source : Int?
  sampler : Int?
}

///|
priv struct GltfImageDef {
  uri : String?
  mime_type : String?
  buffer_view : Int?
}

///|
priv struct GltfAnimationSamplerDef {
  input : Int?
  output : Int?
  interpolation : @animation.GltfInterpolation
}

///|
priv struct GltfAnimationChannelDef {
  sampler : Int?
  target_node : Int?
  target_path : String
}

///|
priv struct GltfAnimationDef {
  name : String
  samplers : Array[GltfAnimationSamplerDef]
  channels : Array[GltfAnimationChannelDef]
}

///|
priv struct ParsedGltfDocument {
  default_scene : Int
  buffers : Array[GltfBufferDef]
  buffer_views : Array[GltfBufferViewDef]
  accessors : Array[GltfAccessorDef]
  cameras : Array[GltfCameraDef]
  lights : Array[GltfLightDef]
  meshes : Array[GltfMeshDef]
  nodes : Array[GltfNodeDef]
  skins : Array[GltfSkinDef]
  scenes : Array[GltfSceneDef]
  materials : Array[GltfMaterialDef]
  samplers : Array[GltfSamplerDef]
  textures : Array[GltfTextureDef]
  images : Array[GltfImageDef]
  animations : Array[GltfAnimationDef]
}

///|
priv enum GltfResolveBuffersState {
  Pending
  Fatal
  Ready(Array[Bytes])
}

///|
priv enum GltfAssetLabel {
  Scene(Int)
  Node(Int)
  Mesh(Int)
  Primitive(Int, Int)
  MorphTarget(Int, Int)
  Texture(Int)
  Material(Int, Bool)
  DefaultMaterial
  Animation(Int)
  Skin(Int)
  InverseBindMatrices(Int)
}

///|
const SCENE_GLTF_ASSET_LABEL_MESH_PREFIX : String = "Mesh"

///|
const SCENE_GLTF_ASSET_LABEL_PRIMITIVE_SEGMENT : String = "/Primitive"

///|
const SCENE_GLTF_ASSET_LABEL_MORPH_TARGET_SUFFIX : String = "/MorphTargets"

///|
const SCENE_GLTF_ASSET_LABEL_MATERIAL_PREFIX : String = "Material"

///|
const SCENE_GLTF_ASSET_LABEL_MATERIAL_INVERTED_SUFFIX : String = " (inverted)"

///|
const SCENE_GLTF_ASSET_LABEL_SKIN_PREFIX : String = "Skin"

///|
const SCENE_GLTF_ASSET_LABEL_INVERSE_BIND_MATRICES_SUFFIX : String = "/InverseBindMatrices"

///|
fn scene_gltf_parse_non_negative_int(payload : String) -> Int? {
  let parsed = @string.parse_int(payload[:], base=10) catch { _ => -1 }
  if parsed < 0 {
    None
  } else {
    Some(parsed)
  }
}

///|
fn scene_gltf_parse_prefixed_index(label : String, prefix : String) -> Int? {
  if !label.has_prefix(prefix) {
    return None
  }
  let suffix = label[prefix.length():label.length()].to_owned()
  if suffix.length() == 0 {
    None
  } else {
    scene_gltf_parse_non_negative_int(suffix)
  }
}

///|
fn scene_gltf_parse_mesh_primitive_label(label : String) -> (Int, Int)? {
  if !label.has_prefix(SCENE_GLTF_ASSET_LABEL_MESH_PREFIX) {
    return None
  }
  guard label.find(SCENE_GLTF_ASSET_LABEL_PRIMITIVE_SEGMENT)
    is Some(split_index) else {
    return None
  }
  let mesh_start = SCENE_GLTF_ASSET_LABEL_MESH_PREFIX.length()
  let primitive_start = split_index +
    SCENE_GLTF_ASSET_LABEL_PRIMITIVE_SEGMENT.length()
  let mesh_text = label[mesh_start:split_index].to_owned()
  let primitive_text = label[primitive_start:label.length()].to_owned()
  if mesh_text.length() == 0 || primitive_text.length() == 0 {
    return None
  }
  guard scene_gltf_parse_non_negative_int(mesh_text) is Some(mesh_index) else {
    return None
  }
  guard scene_gltf_parse_non_negative_int(primitive_text)
    is Some(primitive_index) else {
    return None
  }
  Some((mesh_index, primitive_index))
}

///|
fn scene_gltf_parse_material_label(label : String) -> (Int, Bool)? {
  if !label.has_prefix(SCENE_GLTF_ASSET_LABEL_MATERIAL_PREFIX) {
    return None
  }
  let payload = label[SCENE_GLTF_ASSET_LABEL_MATERIAL_PREFIX.length():label.length()].to_owned()
  if payload.length() == 0 {
    return None
  }
  let mut is_scale_inverted = false
  let mut index_payload = payload
  if payload.has_suffix(SCENE_GLTF_ASSET_LABEL_MATERIAL_INVERTED_SUFFIX) {
    let end = payload.length() -
      SCENE_GLTF_ASSET_LABEL_MATERIAL_INVERTED_SUFFIX.length()
    if end <= 0 {
      return None
    }
    index_payload = payload[0:end].to_owned()
    is_scale_inverted = true
  }
  guard scene_gltf_parse_non_negative_int(index_payload) is Some(index) else {
    return None
  }
  Some((index, is_scale_inverted))
}

///|
fn scene_parse_gltf_asset_label(label : String) -> GltfAssetLabel? {
  if label == "DefaultMaterial" {
    return Some(DefaultMaterial)
  }
  if label.has_suffix(SCENE_GLTF_ASSET_LABEL_MORPH_TARGET_SUFFIX) {
    let end = label.length() -
      SCENE_GLTF_ASSET_LABEL_MORPH_TARGET_SUFFIX.length()
    if end <= 0 {
      return None
    }
    let primitive_label = label[0:end].to_owned()
    if scene_gltf_parse_mesh_primitive_label(primitive_label)
      is Some((mesh, primitive)) {
      return Some(MorphTarget(mesh, primitive))
    }
    return None
  }
  if scene_gltf_parse_mesh_primitive_label(label) is Some((mesh, primitive)) {
    return Some(Primitive(mesh, primitive))
  }
  if label.has_suffix(SCENE_GLTF_ASSET_LABEL_INVERSE_BIND_MATRICES_SUFFIX) &&
    label.has_prefix(SCENE_GLTF_ASSET_LABEL_SKIN_PREFIX) {
    let end = label.length() -
      SCENE_GLTF_ASSET_LABEL_INVERSE_BIND_MATRICES_SUFFIX.length()
    if end <= SCENE_GLTF_ASSET_LABEL_SKIN_PREFIX.length() {
      return None
    }
    let index_payload = label[SCENE_GLTF_ASSET_LABEL_SKIN_PREFIX.length():end].to_owned()
    if scene_gltf_parse_non_negative_int(index_payload) is Some(index) {
      return Some(InverseBindMatrices(index))
    }
    return None
  }
  if scene_gltf_parse_material_label(label) is Some((index, is_scale_inverted)) {
    return Some(Material(index, is_scale_inverted))
  }
  if scene_gltf_parse_prefixed_index(label, "Scene") is Some(index) {
    return Some(Scene(index))
  }
  if scene_gltf_parse_prefixed_index(label, "Node") is Some(index) {
    return Some(Node(index))
  }
  if scene_gltf_parse_prefixed_index(label, "Mesh") is Some(index) {
    return Some(Mesh(index))
  }
  if scene_gltf_parse_prefixed_index(label, "Texture") is Some(index) {
    return Some(Texture(index))
  }
  if scene_gltf_parse_prefixed_index(label, "Animation") is Some(index) {
    return Some(Animation(index))
  }
  if scene_gltf_parse_prefixed_index(label, "Skin") is Some(index) {
    return Some(Skin(index))
  }
  None
}

///|
fn scene_touch_gltf_asset_label(label : GltfAssetLabel?) -> Unit {
  match label {
    Some(Scene(index)) => ignore(index)
    Some(Node(index)) => ignore(index)
    Some(Mesh(index)) => ignore(index)
    Some(Primitive(mesh, primitive)) => {
      ignore(mesh)
      ignore(primitive)
    }
    Some(MorphTarget(mesh, primitive)) => {
      ignore(mesh)
      ignore(primitive)
    }
    Some(Texture(index)) => ignore(index)
    Some(Material(index, is_scale_inverted)) => {
      ignore(index)
      ignore(is_scale_inverted)
    }
    Some(DefaultMaterial) => ()
    Some(Animation(index)) => ignore(index)
    Some(Skin(index)) => ignore(index)
    Some(InverseBindMatrices(index)) => ignore(index)
    None => ()
  }
}

///|
fn scene_split_gltf_asset_path(
  asset_path : String,
) -> (String, GltfAssetLabel?) {
  if asset_path.rev_find("#") is Some(index) {
    let base_path = asset_path[0:index].to_owned()
    let label_start = index + 1
    if label_start >= asset_path.length() {
      return (base_path, None)
    }
    let label = asset_path[label_start:asset_path.length()].to_owned()
    let parsed_label = scene_parse_gltf_asset_label(label)
    scene_touch_gltf_asset_label(parsed_label)
    (base_path, parsed_label)
  } else {
    (asset_path, None)
  }
}

///|
fn scene_pending_remove_scene_handle(
  world : @ecs.World,
  handle : @asset.Handle[Scene],
) -> Unit {
  scene_gltf_pending_requests_state_ref_or_abort(world).modify(fn(state) {
    let filtered : Array[PendingGltfSceneRequest] = []
    for req in state.pending_scene_requests {
      if req.scene_handle.id() != handle.id() {
        filtered.push(req)
      }
    }
    state.pending_scene_requests = filtered
  })
}

///|
fn scene_pending_remove_animation_handle(
  world : @ecs.World,
  handle : @asset.Handle[@animation.AnimationClip],
) -> Unit {
  scene_gltf_pending_requests_state_ref_or_abort(world).modify(fn(state) {
    let filtered : Array[PendingGltfAnimationRequest] = []
    for req in state.pending_animation_requests {
      if req.clip_handle.id() != handle.id() {
        filtered.push(req)
      }
    }
    state.pending_animation_requests = filtered
  })
}

///|
fn scene_pending_remove_mesh_handle(
  world : @ecs.World,
  handle : @asset.Handle[@mesh.Mesh],
) -> Unit {
  scene_gltf_pending_requests_state_ref_or_abort(world).modify(fn(state) {
    let filtered : Array[PendingGltfMeshRequest] = []
    for req in state.pending_mesh_requests {
      if req.mesh_handle.id() != handle.id() {
        filtered.push(req)
      }
    }
    state.pending_mesh_requests = filtered
  })
}

///|
fn scene_queue_gltf_request(
  world : @ecs.World,
  asset_server : @asset.AssetServer,
  scene_handle : @asset.Handle[Scene],
  scene_asset_path : String,
) -> Unit {
  scene_pending_remove_scene_handle(world, scene_handle)
  let (gltf_path, label) = scene_split_gltf_asset_path(scene_asset_path)
  let scene_index = match label {
    Some(Scene(index)) => index
    _ => 0
  }
  scene_gltf_pending_requests_state_ref_or_abort(world).modify(fn(state) {
    state.pending_scene_requests.push({
      scene_handle,
      gltf_path,
      scene_index,
      loader_settings: asset_server.gltf_loader_settings_for_asset_path(
        scene_asset_path,
      ),
      gltf_blob: asset_server.load_bytes(gltf_path),
      doc: None,
      buffer_blobs: [],
      buffer_bytes: [],
    })
  })
}

///|
fn scene_queue_gltf_animation_request(
  world : @ecs.World,
  asset_server : @asset.AssetServer,
  clip_handle : @asset.Handle[@animation.AnimationClip],
  animation_asset_path : String,
) -> Unit {
  scene_pending_remove_animation_handle(world, clip_handle)
  let (gltf_path, label) = scene_split_gltf_asset_path(animation_asset_path)
  let animation_index = match label {
    Some(Animation(index)) => index
    _ => 0
  }
  scene_gltf_pending_requests_state_ref_or_abort(world).modify(fn(state) {
    state.pending_animation_requests.push({
      clip_handle,
      gltf_path,
      animation_index,
      loader_settings: asset_server.gltf_loader_settings_for_asset_path(
        animation_asset_path,
      ),
      gltf_blob: asset_server.load_bytes(gltf_path),
      doc: None,
      buffer_blobs: [],
      buffer_bytes: [],
    })
  })
}

///|
fn scene_queue_gltf_mesh_request(
  world : @ecs.World,
  asset_server : @asset.AssetServer,
  mesh_handle : @asset.Handle[@mesh.Mesh],
  mesh_asset_path : String,
) -> Unit {
  scene_pending_remove_mesh_handle(world, mesh_handle)
  let (gltf_path, label) = scene_split_gltf_asset_path(mesh_asset_path)
  let (mesh_index, primitive_index) = match label {
    Some(Primitive(mesh, primitive)) => (mesh, primitive)
    _ =>
      abort(
        "Mesh asset loading requires a glTF primitive label such as Mesh0/Primitive0",
      )
  }
  scene_gltf_pending_requests_state_ref_or_abort(world).modify(fn(state) {
    state.pending_mesh_requests.push({
      mesh_handle,
      gltf_path,
      mesh_index,
      primitive_index,
      loader_settings: asset_server.gltf_loader_settings_for_asset_path(
        mesh_asset_path,
      ),
      gltf_blob: asset_server.load_bytes(gltf_path),
      doc: None,
      buffer_blobs: [],
      buffer_bytes: [],
    })
  })
}

///|
fn json_number(value : Json) -> Double? {
  if value is Number(number, ..) {
    Some(number)
  } else {
    None
  }
}

///|
fn json_string(value : Json) -> String? {
  if value is String(s) {
    Some(s)
  } else {
    None
  }
}

///|
fn json_object(value : Json) -> Map[String, Json]? {
  if value is Object(obj) {
    Some(obj)
  } else {
    None
  }
}

///|
fn json_array(value : Json) -> Array[Json]? {
  if value is Array(arr) {
    Some(arr)
  } else {
    None
  }
}

///|
fn json_get_int(obj : Map[String, Json], key : String) -> Int? {
  guard obj.get(key) is Some(value) else { return None }
  guard json_number(value) is Some(number) else { return None }
  Some(number.to_int())
}

///|
fn json_get_float(obj : Map[String, Json], key : String) -> Float? {
  guard obj.get(key) is Some(value) else { return None }
  guard json_number(value) is Some(number) else { return None }
  Some(Float::from_double(number))
}

///|
fn json_get_string(obj : Map[String, Json], key : String) -> String? {
  guard obj.get(key) is Some(value) else { return None }
  json_string(value)
}

///|
fn json_get_object(obj : Map[String, Json], key : String) -> Map[String, Json]? {
  guard obj.get(key) is Some(value) else { return None }
  json_object(value)
}

///|
fn json_get_array(obj : Map[String, Json], key : String) -> Array[Json]? {
  guard obj.get(key) is Some(value) else { return None }
  json_array(value)
}

///|
fn json_get_bool(obj : Map[String, Json], key : String) -> Bool? {
  guard obj.get(key) is Some(value) else { return None }
  match value {
    True => Some(true)
    False => Some(false)
    _ => None
  }
}

///|
fn json_array_float(values : Array[Json], index : Int) -> Float? {
  guard values.get(index) is Some(value) else { return None }
  guard json_number(value) is Some(number) else { return None }
  Some(Float::from_double(number))
}

///|
fn gltf_parse_vec3(value : Json, default_value : @math.Vec3) -> @math.Vec3 {
  guard json_array(value) is Some(values) else { return default_value }
  guard json_array_float(values, 0) is Some(x) else { return default_value }
  guard json_array_float(values, 1) is Some(y) else { return default_value }
  guard json_array_float(values, 2) is Some(z) else { return default_value }
  @math.Vec3::new(x, y, z)
}

///|
fn gltf_parse_accessor_bound_vec3(
  obj : Map[String, Json],
  key : String,
) -> @math.Vec3? {
  guard json_get_array(obj, key) is Some(values) else { return None }
  guard json_array_float(values, 0) is Some(x) else { return None }
  guard json_array_float(values, 1) is Some(y) else { return None }
  guard json_array_float(values, 2) is Some(z) else { return None }
  Some(@math.Vec3::new(x, y, z))
}

///|
fn gltf_parse_vec2(value : Json, default_value : @math.Vec2) -> @math.Vec2 {
  guard json_array(value) is Some(items) else { return default_value }
  guard items.length() >= 2 else { return default_value }
  guard json_array_float(items, 0) is Some(x) else { return default_value }
  guard json_array_float(items, 1) is Some(y) else { return default_value }
  @math.Vec2::new(x, y)
}

///|
fn gltf_parse_quat(value : Json, default_value : @math.Quat) -> @math.Quat {
  guard json_array(value) is Some(values) else { return default_value }
  guard json_array_float(values, 0) is Some(x) else { return default_value }
  guard json_array_float(values, 1) is Some(y) else { return default_value }
  guard json_array_float(values, 2) is Some(z) else { return default_value }
  guard json_array_float(values, 3) is Some(w) else { return default_value }
  @math.Quat::new(x, y, z, w).normalize()
}

///|
fn gltf_parse_color(value : Json, default_value : @color.Color) -> @color.Color {
  guard json_array(value) is Some(values) else { return default_value }
  guard json_array_float(values, 0) is Some(r) else { return default_value }
  guard json_array_float(values, 1) is Some(g) else { return default_value }
  guard json_array_float(values, 2) is Some(b) else { return default_value }
  let a = match json_array_float(values, 3) {
    Some(alpha) => alpha
    None => default_value.a
  }
  @color.Color::new(r, g, b, a)
}

///|
fn gltf_parse_emissive(
  value : Json,
  default_value : @color.Color,
) -> @color.Color {
  guard json_array(value) is Some(values) else { return default_value }
  guard json_array_float(values, 0) is Some(r) else { return default_value }
  guard json_array_float(values, 1) is Some(g) else { return default_value }
  guard json_array_float(values, 2) is Some(b) else { return default_value }
  @color.Color::new(r, g, b, 1.0F)
}

///|
fn quat_from_basis(
  x_axis : @math.Vec3,
  y_axis : @math.Vec3,
  z_axis : @math.Vec3,
) -> @math.Quat {
  let m00 = x_axis.x
  let m01 = y_axis.x
  let m02 = z_axis.x
  let m10 = x_axis.y
  let m11 = y_axis.y
  let m12 = z_axis.y
  let m20 = x_axis.z
  let m21 = y_axis.z
  let m22 = z_axis.z
  let trace = m00 + m11 + m22
  if trace > 0.0F {
    let s = @math.sqrt(trace + 1.0F) * 2.0F
    return @math.Quat::new(
      (m21 - m12) / s,
      (m02 - m20) / s,
      (m10 - m01) / s,
      0.25F * s,
    ).normalize()
  }
  if m00 > m11 && m00 > m22 {
    let s = @math.sqrt(1.0F + m00 - m11 - m22) * 2.0F
    return @math.Quat::new(
      0.25F * s,
      (m01 + m10) / s,
      (m02 + m20) / s,
      (m21 - m12) / s,
    ).normalize()
  }
  if m11 > m22 {
    let s = @math.sqrt(1.0F + m11 - m00 - m22) * 2.0F
    return @math.Quat::new(
      (m01 + m10) / s,
      0.25F * s,
      (m12 + m21) / s,
      (m02 - m20) / s,
    ).normalize()
  }
  let s = @math.sqrt(1.0F + m22 - m00 - m11) * 2.0F
  @math.Quat::new((m02 + m20) / s, (m12 + m21) / s, 0.25F * s, (m10 - m01) / s).normalize()
}

///|
fn gltf_parse_transform_from_matrix(
  values : Array[Json],
) -> @transform.Transform? {
  if values.length() != 16 {
    return None
  }
  let numbers : Array[Float] = []
  for i in 0..<16 {
    guard json_array_float(values, i) is Some(value) else { return None }
    numbers.push(value)
  }

  let x_axis = @math.Vec3::new(numbers[0], numbers[1], numbers[2])
  let y_axis = @math.Vec3::new(numbers[4], numbers[5], numbers[6])
  let z_axis = @math.Vec3::new(numbers[8], numbers[9], numbers[10])
  let translation = @math.Vec3::new(numbers[12], numbers[13], numbers[14])

  let sx = x_axis.length()
  let sy = y_axis.length()
  let sz = z_axis.length()
  let safe_x = if sx <= 1.0e-6F {
    @math.Vec3::new(1.0F, 0.0F, 0.0F)
  } else {
    x_axis.mul_scalar(1.0F / sx)
  }
  let safe_y = if sy <= 1.0e-6F {
    @math.Vec3::new(0.0F, 1.0F, 0.0F)
  } else {
    y_axis.mul_scalar(1.0F / sy)
  }
  let safe_z = if sz <= 1.0e-6F {
    @math.Vec3::new(0.0F, 0.0F, 1.0F)
  } else {
    z_axis.mul_scalar(1.0F / sz)
  }

  Some(
    @transform.Transform::new(
      translation,
      quat_from_basis(safe_x, safe_y, safe_z),
      @math.Vec3::new(sx, sy, sz),
    ),
  )
}

///|
fn gltf_parse_node_transform(obj : Map[String, Json]) -> @transform.Transform {
  if json_get_array(obj, "matrix") is Some(values) {
    if gltf_parse_transform_from_matrix(values) is Some(transform) {
      return transform
    }
  }

  let translation = if obj.get("translation") is Some(value) {
    gltf_parse_vec3(value, @math.Vec3::zero())
  } else {
    @math.Vec3::zero()
  }
  let rotation = if obj.get("rotation") is Some(value) {
    gltf_parse_quat(value, @math.Quat::identity())
  } else {
    @math.Quat::identity()
  }
  let scale = if obj.get("scale") is Some(value) {
    gltf_parse_vec3(value, @math.Vec3::splat(1.0F))
  } else {
    @math.Vec3::splat(1.0F)
  }
  @transform.Transform::new(translation, rotation, scale)
}

///|
fn gltf_parse_node_lod_ids(obj : Map[String, Json]) -> Array[Int] {
  let lod_node_ids : Array[Int] = []
  guard json_get_object(obj, "extensions") is Some(extensions) else {
    return lod_node_ids
  }
  guard json_get_object(extensions, "MSFT_lod") is Some(msft_lod) else {
    return lod_node_ids
  }
  guard json_get_array(msft_lod, "ids") is Some(ids) else {
    return lod_node_ids
  }
  for id_value in ids {
    if json_number(id_value) is Some(number) {
      let node_index = number.to_int()
      if node_index >= 0 {
        lod_node_ids.push(node_index)
      }
    }
  }
  lod_node_ids
}

///|
fn gltf_parse_extras(obj : Map[String, Json]) -> String? {
  match obj.get("extras") {
    Some(extras) => Some(extras.stringify())
    None => None
  }
}

///|
fn gltf_primitive_display_name(
  mesh : GltfMeshDef,
  material_name : String?,
) -> @ecs.Name? {
  let mesh_name = if mesh.name == "" { "Mesh" } else { mesh.name }
  match material_name {
    Some(name) => Some(@ecs.Name::new("\{mesh_name}.\{name}"))
    None => Some(@ecs.Name::new(mesh_name))
  }
}

///|
fn gltf_parse_texture_index(obj : Map[String, Json], key : String) -> Int? {
  guard json_get_object(obj, key) is Some(texture_info) else { return None }
  json_get_int(texture_info, "index")
}

///|
fn gltf_parse_texture_transform(
  texture_info : Map[String, Json],
) -> (@math.Vec2, @math.Vec2) {
  let mut uv_offset = @math.Vec2::new(0.0F, 0.0F)
  let mut uv_scale = @math.Vec2::new(1.0F, 1.0F)
  guard json_get_object(texture_info, "extensions") is Some(extensions) else {
    return (uv_offset, uv_scale)
  }
  guard json_get_object(extensions, "KHR_texture_transform") is Some(transform) else {
    return (uv_offset, uv_scale)
  }
  if transform.get("offset") is Some(value) {
    uv_offset = gltf_parse_vec2(value, uv_offset)
  }
  if transform.get("scale") is Some(value) {
    uv_scale = gltf_parse_vec2(value, uv_scale)
  }
  (uv_offset, uv_scale)
}

///|
fn gltf_parse_material_alpha_mode(obj : Map[String, Json]) -> @pbr.AlphaMode3d {
  guard json_get_string(obj, "alphaMode") is Some(alpha_mode) else {
    return Opaque
  }
  match alpha_mode {
    "BLEND" => Blend
    "MASK" => {
      let cutoff = match json_get_float(obj, "alphaCutoff") {
        Some(value) => value
        None => 0.5F
      }
      Mask(cutoff)
    }
    _ => Opaque
  }
}

///|
fn gltf_parse_material_unlit(obj : Map[String, Json]) -> Bool {
  guard json_get_object(obj, "extensions") is Some(extensions) else {
    return false
  }
  extensions.get("KHR_materials_unlit") is Some(_)
}

///|
fn gltf_parse_material_clearcoat(
  obj : Map[String, Json],
) -> (Float, Float, Int?, Int?, Int?) {
  guard json_get_object(obj, "extensions") is Some(extensions) else {
    return (0.0F, 0.0F, None, None, None)
  }
  guard json_get_object(extensions, "KHR_materials_clearcoat")
    is Some(clearcoat_ext) else {
    return (0.0F, 0.0F, None, None, None)
  }
  let clearcoat_factor = match
    json_get_float(clearcoat_ext, "clearcoatFactor") {
    Some(v) => if v < 0.0F { 0.0F } else if v > 1.0F { 1.0F } else { v }
    None => 0.0F
  }
  let clearcoat_roughness_factor = match
    json_get_float(clearcoat_ext, "clearcoatRoughnessFactor") {
    Some(v) => if v < 0.0F { 0.0F } else if v > 1.0F { 1.0F } else { v }
    None => 0.0F
  }
  (
    clearcoat_factor,
    clearcoat_roughness_factor,
    gltf_parse_texture_index(clearcoat_ext, "clearcoatTexture"),
    gltf_parse_texture_index(clearcoat_ext, "clearcoatRoughnessTexture"),
    gltf_parse_texture_index(clearcoat_ext, "clearcoatNormalTexture"),
  )
}

///|
fn gltf_parse_material_anisotropy(
  obj : Map[String, Json],
) -> (Float, Float, Int?) {
  guard json_get_object(obj, "extensions") is Some(extensions) else {
    return (0.0F, 0.0F, None)
  }
  guard json_get_object(extensions, "KHR_materials_anisotropy")
    is Some(anisotropy_ext) else {
    return (0.0F, 0.0F, None)
  }
  let anisotropy_strength = match
    json_get_float(anisotropy_ext, "anisotropyStrength") {
    Some(v) => if v < 0.0F { 0.0F } else if v > 1.0F { 1.0F } else { v }
    None => 0.0F
  }
  let anisotropy_rotation = match
    json_get_float(anisotropy_ext, "anisotropyRotation") {
    Some(v) => v
    None => 0.0F
  }
  (
    anisotropy_strength,
    anisotropy_rotation,
    gltf_parse_texture_index(anisotropy_ext, "anisotropyTexture"),
  )
}

///|
fn gltf_parse_rgb_color_factor(
  value : Json?,
  default_value : @color.Color,
) -> @color.Color {
  guard value is Some(json) else { return default_value }
  guard json_array(json) is Some(values) else { return default_value }
  guard json_array_float(values, 0) is Some(r) else { return default_value }
  guard json_array_float(values, 1) is Some(g) else { return default_value }
  guard json_array_float(values, 2) is Some(b) else { return default_value }
  @color.Color::new(r, g, b, 1.0F)
}

///|
fn gltf_parse_material_specular(
  obj : Map[String, Json],
) -> (Float, @color.Color, Int?, Int?) {
  guard json_get_object(obj, "extensions") is Some(extensions) else {
    return (0.5F, @color.Color::white(), None, None)
  }
  guard json_get_object(extensions, "KHR_materials_specular")
    is Some(specular_ext) else {
    return (0.5F, @color.Color::white(), None, None)
  }
  let reflectance = json_get_float(specular_ext, "specularFactor").unwrap_or(
      1.0F,
    ) *
    0.5F
  (
    reflectance,
    gltf_parse_rgb_color_factor(
      specular_ext.get("specularColorFactor"),
      @color.Color::white(),
    ),
    gltf_parse_texture_index(specular_ext, "specularTexture"),
    gltf_parse_texture_index(specular_ext, "specularColorTexture"),
  )
}

///|
fn gltf_parse_material_ior(obj : Map[String, Json]) -> Float {
  guard json_get_object(obj, "extensions") is Some(extensions) else {
    return 1.5F
  }
  guard json_get_object(extensions, "KHR_materials_ior") is Some(ior_ext) else {
    return 1.5F
  }
  json_get_float(ior_ext, "ior").unwrap_or(1.5F)
}

///|
/// `KHR_materials_transmission`: `transmissionFactor` (spec default 0) plus
/// the transmission texture, mirroring `bevy_gltf`'s `material.transmission()`
/// handling in the glTF material loader.
fn gltf_parse_material_transmission(obj : Map[String, Json]) -> (Float, Int?) {
  guard json_get_object(obj, "extensions") is Some(extensions) else {
    return (0.0F, None)
  }
  guard json_get_object(extensions, "KHR_materials_transmission")
    is Some(transmission_ext) else {
    return (0.0F, None)
  }
  (
    json_get_float(transmission_ext, "transmissionFactor").unwrap_or(0.0F),
    gltf_parse_texture_index(transmission_ext, "transmissionTexture"),
  )
}

///|
/// `KHR_materials_volume`: thickness factor/texture plus attenuation
/// distance/color, mirroring `bevy_gltf`'s `material.volume()` handling.
/// Absent extension or fields fall back to the spec defaults Bevy uses:
/// thickness 0, attenuation distance +inf, attenuation color white.
fn gltf_parse_material_volume(
  obj : Map[String, Json],
) -> (Float, Int?, Float, @color.Color) {
  let default_attenuation_distance = 1.0F / 0.0F
  guard json_get_object(obj, "extensions") is Some(extensions) else {
    return (0.0F, None, default_attenuation_distance, @color.Color::white())
  }
  guard json_get_object(extensions, "KHR_materials_volume") is Some(volume_ext) else {
    return (0.0F, None, default_attenuation_distance, @color.Color::white())
  }
  (
    json_get_float(volume_ext, "thicknessFactor").unwrap_or(0.0F),
    gltf_parse_texture_index(volume_ext, "thicknessTexture"),
    json_get_float(volume_ext, "attenuationDistance").unwrap_or(
      default_attenuation_distance,
    ),
    gltf_parse_rgb_color_factor(
      volume_ext.get("attenuationColor"),
      @color.Color::white(),
    ),
  )
}

///|
/// `KHR_materials_emissive_strength`: scalar multiplier folded into the
/// emissive factor at load, mirroring `bevy_gltf`'s
/// `material.emissive_strength().unwrap_or(1.0)`.
fn gltf_parse_material_emissive_strength(obj : Map[String, Json]) -> Float {
  guard json_get_object(obj, "extensions") is Some(extensions) else {
    return 1.0F
  }
  guard json_get_object(extensions, "KHR_materials_emissive_strength")
    is Some(emissive_strength_ext) else {
    return 1.0F
  }
  json_get_float(emissive_strength_ext, "emissiveStrength").unwrap_or(1.0F)
}

///|
fn gltf_sampler_mag_filter(filter : Int) -> @image.ImageFilterMode? {
  match filter {
    9728 => Some(Nearest)
    9729 => Some(Linear)
    _ => None
  }
}

///|
fn gltf_sampler_min_filter(filter : Int) -> @image.ImageFilterMode? {
  match filter {
    9728 => Some(Nearest)
    9729 => Some(Linear)
    9984 => Some(Nearest)
    9985 => Some(Linear)
    9986 => Some(Nearest)
    9987 => Some(Linear)
    _ => None
  }
}

///|
fn gltf_sampler_mipmap_filter(filter : Int) -> @image.ImageFilterMode? {
  match filter {
    9728 => Some(Nearest)
    9729 => Some(Nearest)
    9984 => Some(Nearest)
    9985 => Some(Nearest)
    9986 => Some(Linear)
    9987 => Some(Linear)
    _ => None
  }
}

///|
fn gltf_sampler_address_mode(wrap_mode : Int) -> @image.ImageAddressMode {
  match wrap_mode {
    33071 => ClampToEdge
    33648 => MirrorRepeat
    _ => Repeat
  }
}

///|
fn gltf_parse_animation_interpolation(
  obj : Map[String, Json],
) -> @animation.GltfInterpolation {
  @animation.gltf_interpolation_from_name(json_get_string(obj, "interpolation"))
}

///|
fn gltf_parse_node_light_index(obj : Map[String, Json]) -> Int? {
  guard json_get_object(obj, "extensions") is Some(extensions_obj) else {
    return None
  }
  guard json_get_object(extensions_obj, "KHR_lights_punctual")
    is Some(light_obj) else {
    return None
  }
  json_get_int(light_obj, "light")
}

///|
fn gltf_parse_camera_projection(
  obj : Map[String, Json],
) -> GltfCameraProjectionDef {
  let perspective_default = @camera.PerspectiveProjection3d::PerspectiveProjection3d()
  let orthographic_default = @camera.OrthographicProjection3d::default_3d()
  let camera_type = json_get_string(obj, "type").unwrap_or("")
  if camera_type == "orthographic" &&
    json_get_object(obj, "orthographic") is Some(orthographic_obj) {
    let xmag = match json_get_float(orthographic_obj, "xmag") {
      Some(value) => value
      None => 1.0F
    }
    let znear = match json_get_float(orthographic_obj, "znear") {
      Some(value) => value
      None => orthographic_default.near()
    }
    let zfar = match json_get_float(orthographic_obj, "zfar") {
      Some(value) => value
      None => orthographic_default.far()
    }
    return Orthographic(xmag, znear, zfar)
  }
  let perspective_obj = json_get_object(obj, "perspective")
  let yfov = match perspective_obj {
    Some(value) =>
      match json_get_float(value, "yfov") {
        Some(result) => result
        None => perspective_default.fov()
      }
    None => perspective_default.fov()
  }
  let znear = match perspective_obj {
    Some(value) =>
      match json_get_float(value, "znear") {
        Some(result) => result
        None => perspective_default.near()
      }
    None => perspective_default.near()
  }
  let zfar = match perspective_obj {
    Some(value) => json_get_float(value, "zfar")
    None => None
  }
  let aspect_ratio = match perspective_obj {
    Some(value) => json_get_float(value, "aspectRatio")
    None => None
  }
  Perspective(yfov, znear, zfar, aspect_ratio)
}

///|
fn gltf_parse_cameras(root : Map[String, Json]) -> Array[GltfCameraDef] {
  let cameras : Array[GltfCameraDef] = []
  if json_get_array(root, "cameras") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        cameras.push({ projection: gltf_parse_camera_projection(obj), })
      } else {
        cameras.push({
          projection: Perspective(
            @camera.PerspectiveProjection3d::PerspectiveProjection3d().fov(),
            @camera.PerspectiveProjection3d::PerspectiveProjection3d().near(),
            None,
            None,
          ),
        })
      }
    }
  }
  cameras
}

///|
fn gltf_parse_srgb_color(
  value : Json,
  default_value : @color.Color,
) -> @color.Color {
  guard json_array(value) is Some(values) else { return default_value }
  guard json_array_float(values, 0) is Some(r) else { return default_value }
  guard json_array_float(values, 1) is Some(g) else { return default_value }
  guard json_array_float(values, 2) is Some(b) else { return default_value }
  @color.Color::srgb(r, g, b)
}

///|
fn gltf_parse_lights(root : Map[String, Json]) -> Array[GltfLightDef] {
  let lights : Array[GltfLightDef] = []
  guard json_get_object(root, "extensions") is Some(extensions_obj) else {
    return lights
  }
  guard json_get_object(extensions_obj, "KHR_lights_punctual")
    is Some(light_extensions_obj) else {
    return lights
  }
  guard json_get_array(light_extensions_obj, "lights") is Some(entries) else {
    return lights
  }
  for entry in entries {
    if json_object(entry) is Some(obj) {
      let light_type = json_get_string(obj, "type").unwrap_or("point")
      let spot_obj = json_get_object(obj, "spot")
      let kind = if light_type == "directional" {
        GltfLightKindDef::Directional
      } else if light_type == "spot" {
        let inner_cone_angle = match spot_obj {
          Some(value) =>
            match json_get_float(value, "innerConeAngle") {
              Some(result) => result
              None => 0.0F
            }
          None => 0.0F
        }
        let outer_cone_angle = match spot_obj {
          Some(value) =>
            match json_get_float(value, "outerConeAngle") {
              Some(result) => result
              None => @math.pi() / 4.0F
            }
          None => @math.pi() / 4.0F
        }
        Spot(inner_cone_angle, outer_cone_angle)
      } else {
        Point
      }
      let color = match obj.get("color") {
        Some(value) => gltf_parse_srgb_color(value, @color.Color::white())
        None => @color.Color::white()
      }
      lights.push({
        name: json_get_string(obj, "name").unwrap_or(""),
        extras: gltf_parse_extras(obj),
        color,
        intensity: match json_get_float(obj, "intensity") {
          Some(value) => value
          None => 1.0F
        },
        range: json_get_float(obj, "range"),
        kind,
      })
    } else {
      lights.push({
        name: "",
        extras: None,
        color: @color.Color::white(),
        intensity: 1.0F,
        range: None,
        kind: Point,
      })
    }
  }
  lights
}

///|
fn gltf_parse_document(source : String) -> ParsedGltfDocument? {
  let root_json = @json.parse(source) catch { _ => return None }
  guard json_object(root_json) is Some(root) else { return None }

  let default_scene = match json_get_int(root, "scene") {
    Some(index) => if index < 0 { 0 } else { index }
    None => 0
  }

  let buffers : Array[GltfBufferDef] = []
  if json_get_array(root, "buffers") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        buffers.push({
          uri: json_get_string(obj, "uri"),
          byte_length: match json_get_int(obj, "byteLength") {
            Some(v) => v
            None => 0
          },
        })
      } else {
        buffers.push({ uri: None, byte_length: 0, })
      }
    }
  }

  let buffer_views : Array[GltfBufferViewDef] = []
  if json_get_array(root, "bufferViews") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        buffer_views.push({
          buffer: match json_get_int(obj, "buffer") {
            Some(index) => index
            None => -1
          },
          byte_offset: match json_get_int(obj, "byteOffset") {
            Some(offset) => offset
            None => 0
          },
          byte_length: match json_get_int(obj, "byteLength") {
            Some(length) => length
            None => 0
          },
          byte_stride: json_get_int(obj, "byteStride"),
        })
      } else {
        buffer_views.push({
          buffer: -1,
          byte_offset: 0,
          byte_length: 0,
          byte_stride: None,
        })
      }
    }
  }

  let accessors : Array[GltfAccessorDef] = []
  if json_get_array(root, "accessors") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        accessors.push({
          buffer_view: json_get_int(obj, "bufferView"),
          byte_offset: match json_get_int(obj, "byteOffset") {
            Some(offset) => offset
            None => 0
          },
          component_type: match json_get_int(obj, "componentType") {
            Some(component) => component
            None => 0
          },
          count: match json_get_int(obj, "count") {
            Some(count) => count
            None => 0
          },
          accessor_type: match json_get_string(obj, "type") {
            Some(value) => value
            None => ""
          },
          min: gltf_parse_accessor_bound_vec3(obj, "min"),
          max: gltf_parse_accessor_bound_vec3(obj, "max"),
        })
      } else {
        accessors.push({
          buffer_view: None,
          byte_offset: 0,
          component_type: 0,
          count: 0,
          accessor_type: "",
          min: None,
          max: None,
        })
      }
    }
  }

  let cameras = gltf_parse_cameras(root)
  let lights = gltf_parse_lights(root)

  let meshes : Array[GltfMeshDef] = []
  if json_get_array(root, "meshes") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        let primitives : Array[GltfPrimitiveDef] = []
        let weights : Array[Float] = []
        let morph_target_names : Array[String] = []
        if json_get_array(obj, "weights") is Some(weight_entries) {
          for weight_entry in weight_entries {
            if json_number(weight_entry) is Some(number) {
              weights.push(Float::from_double(number))
            }
          }
        }
        if json_get_object(obj, "extras") is Some(extras_obj) &&
          json_get_array(extras_obj, "targetNames") is Some(target_name_entries) {
          for target_name_entry in target_name_entries {
            if json_string(target_name_entry) is Some(target_name) {
              morph_target_names.push(target_name)
            }
          }
        }
        if json_get_array(obj, "primitives") is Some(primitive_entries) {
          for primitive_index, primitive_entry in primitive_entries {
            if json_object(primitive_entry) is Some(primitive_obj) {
              let attributes = json_get_object(primitive_obj, "attributes")
              let position = match attributes {
                Some(attr_obj) => json_get_int(attr_obj, "POSITION")
                None => None
              }
              let uv0 = match attributes {
                Some(attr_obj) => json_get_int(attr_obj, "TEXCOORD_0")
                None => None
              }
              let uv1 = match attributes {
                Some(attr_obj) => json_get_int(attr_obj, "TEXCOORD_1")
                None => None
              }
              let normal = match attributes {
                Some(attr_obj) => json_get_int(attr_obj, "NORMAL")
                None => None
              }
              let tangent = match attributes {
                Some(attr_obj) => json_get_int(attr_obj, "TANGENT")
                None => None
              }
              let joint_indices = match attributes {
                Some(attr_obj) => json_get_int(attr_obj, "JOINTS_0")
                None => None
              }
              let joint_weights = match attributes {
                Some(attr_obj) => json_get_int(attr_obj, "WEIGHTS_0")
                None => None
              }
              let custom_attributes : Array[(String, Int)] = []
              if attributes is Some(attr_obj) {
                for entry in attr_obj.iter() {
                  let (key, value) = entry
                  if key != "POSITION" &&
                    key != "NORMAL" &&
                    key != "TANGENT" &&
                    key != "TEXCOORD_0" &&
                    key != "TEXCOORD_1" &&
                    key != "COLOR_0" &&
                    key != "JOINTS_0" &&
                    key != "WEIGHTS_0" &&
                    key.has_prefix("_") &&
                    json_number(value) is Some(number) {
                    custom_attributes.push((key, number.to_int()))
                  }
                }
              }
              let morph_targets : Array[GltfMorphTargetDef] = []
              if json_get_array(primitive_obj, "targets")
                is Some(target_entries) {
                for target_entry in target_entries {
                  if json_object(target_entry) is Some(target_obj) {
                    morph_targets.push({
                      position: json_get_int(target_obj, "POSITION"),
                      normal: json_get_int(target_obj, "NORMAL"),
                      tangent: json_get_int(target_obj, "TANGENT"),
                    })
                  } else {
                    morph_targets.push({
                      position: None,
                      normal: None,
                      tangent: None,
                    })
                  }
                }
              }
              primitives.push({
                primitive_index,
                position,
                normal,
                tangent,
                uv0,
                uv1,
                joint_indices,
                joint_weights,
                custom_attributes,
                morph_targets,
                indices: json_get_int(primitive_obj, "indices"),
                material: json_get_int(primitive_obj, "material"),
                extras: gltf_parse_extras(primitive_obj),
              })
            } else {
              primitives.push({
                primitive_index,
                position: None,
                normal: None,
                tangent: None,
                uv0: None,
                uv1: None,
                joint_indices: None,
                joint_weights: None,
                custom_attributes: [],
                morph_targets: [],
                indices: None,
                material: None,
                extras: None,
              })
            }
          }
        }
        meshes.push({
          name: json_get_string(obj, "name").unwrap_or(""),
          extras: gltf_parse_extras(obj),
          weights,
          morph_target_names,
          primitives,
        })
      } else {
        meshes.push({
          name: "",
          extras: None,
          weights: [],
          morph_target_names: [],
          primitives: [],
        })
      }
    }
  }

  let nodes : Array[GltfNodeDef] = []
  if json_get_array(root, "nodes") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        let children : Array[Int] = []
        if json_get_array(obj, "children") is Some(child_entries) {
          for child_entry in child_entries {
            if json_number(child_entry) is Some(number) {
              children.push(number.to_int())
            }
          }
        }
        nodes.push({
          name: match json_get_string(obj, "name") {
            Some(value) => value
            None => ""
          },
          mesh: json_get_int(obj, "mesh"),
          camera: json_get_int(obj, "camera"),
          light: gltf_parse_node_light_index(obj),
          skin: json_get_int(obj, "skin"),
          children,
          lod_nodes: gltf_parse_node_lod_ids(obj),
          extras: gltf_parse_extras(obj),
          transform: gltf_parse_node_transform(obj),
        })
      } else {
        nodes.push({
          name: "",
          mesh: None,
          camera: None,
          light: None,
          skin: None,
          children: [],
          lod_nodes: [],
          extras: None,
          transform: @transform.Transform::identity(),
        })
      }
    }
  }

  let skins : Array[GltfSkinDef] = []
  if json_get_array(root, "skins") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        let joints : Array[Int] = []
        if json_get_array(obj, "joints") is Some(joint_entries) {
          for joint_entry in joint_entries {
            if json_number(joint_entry) is Some(number) {
              joints.push(number.to_int())
            }
          }
        }
        skins.push({
          inverse_bind_matrices: json_get_int(obj, "inverseBindMatrices"),
          joints,
        })
      } else {
        skins.push({ inverse_bind_matrices: None, joints: [], })
      }
    }
  }

  let scenes : Array[GltfSceneDef] = []
  if json_get_array(root, "scenes") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        let node_indices : Array[Int] = []
        if json_get_array(obj, "nodes") is Some(node_entries) {
          for node_entry in node_entries {
            if json_number(node_entry) is Some(number) {
              node_indices.push(number.to_int())
            }
          }
        }
        scenes.push({
          name: json_get_string(obj, "name").unwrap_or(""),
          nodes: node_indices,
          extras: gltf_parse_extras(obj),
        })
      } else {
        scenes.push({ name: "", nodes: [], extras: None, })
      }
    }
  }

  let materials : Array[GltfMaterialDef] = []
  if json_get_array(root, "materials") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        let mut base_color = @color.Color::white()
        let mut metallic = 1.0F
        let mut roughness = 1.0F
        let mut clearcoat = 0.0F
        let mut clearcoat_roughness = 0.0F
        let mut clearcoat_texture : Int? = None
        let mut clearcoat_roughness_texture : Int? = None
        let mut clearcoat_normal_texture : Int? = None
        let mut anisotropy_strength = 0.0F
        let mut anisotropy_rotation = 0.0F
        let mut anisotropy_texture : Int? = None
        let mut reflectance = 0.5F
        let mut specular_tint = @color.Color::white()
        let mut specular_texture : Int? = None
        let mut specular_tint_texture : Int? = None
        let mut ior = 1.5F
        let mut base_color_texture : Int? = None
        let mut base_color_uv_offset = @math.Vec2::new(0.0F, 0.0F)
        let mut base_color_uv_scale = @math.Vec2::new(1.0F, 1.0F)
        let mut metallic_roughness_texture : Int? = None

        if json_get_object(obj, "pbrMetallicRoughness") is Some(pbr) {
          if pbr.get("baseColorFactor") is Some(value) {
            base_color = gltf_parse_color(value, base_color)
          }
          if json_get_float(pbr, "metallicFactor") is Some(value) {
            metallic = value
          }
          if json_get_float(pbr, "roughnessFactor") is Some(value) {
            roughness = value
          }
          if json_get_object(pbr, "baseColorTexture") is Some(base_color_tex) {
            base_color_texture = json_get_int(base_color_tex, "index")
            let (uv_offset, uv_scale) = gltf_parse_texture_transform(
              base_color_tex,
            )
            base_color_uv_offset = uv_offset
            base_color_uv_scale = uv_scale
          }
          metallic_roughness_texture = gltf_parse_texture_index(
            pbr, "metallicRoughnessTexture",
          )
        }
        let (
          parsed_clearcoat,
          parsed_clearcoat_roughness,
          parsed_clearcoat_texture,
          parsed_clearcoat_roughness_texture,
          parsed_clearcoat_normal_texture,
        ) = gltf_parse_material_clearcoat(obj)
        clearcoat = parsed_clearcoat
        clearcoat_roughness = parsed_clearcoat_roughness
        clearcoat_texture = parsed_clearcoat_texture
        clearcoat_roughness_texture = parsed_clearcoat_roughness_texture
        clearcoat_normal_texture = parsed_clearcoat_normal_texture
        let (
          parsed_anisotropy_strength,
          parsed_anisotropy_rotation,
          parsed_anisotropy_texture,
        ) = gltf_parse_material_anisotropy(obj)
        anisotropy_strength = parsed_anisotropy_strength
        anisotropy_rotation = parsed_anisotropy_rotation
        anisotropy_texture = parsed_anisotropy_texture
        let (
          parsed_reflectance,
          parsed_specular_tint,
          parsed_specular_texture,
          parsed_specular_tint_texture,
        ) = gltf_parse_material_specular(obj)
        reflectance = parsed_reflectance
        specular_tint = parsed_specular_tint
        specular_texture = parsed_specular_texture
        specular_tint_texture = parsed_specular_tint_texture
        ior = gltf_parse_material_ior(obj)
        let (specular_transmission, specular_transmission_texture) = gltf_parse_material_transmission(
          obj,
        )
        let (
          thickness,
          thickness_texture,
          attenuation_distance,
          attenuation_color,
        ) = gltf_parse_material_volume(obj)

        let base_emissive = if obj.get("emissiveFactor") is Some(value) {
          gltf_parse_emissive(value, @color.Color::new(0.0F, 0.0F, 0.0F, 1.0F))
        } else {
          @color.Color::new(0.0F, 0.0F, 0.0F, 1.0F)
        }
        // Bevy scales the whole emissive color by the strength via
        // `LinearRgba`'s componentwise `Mul<f32>`, alpha included.
        let emissive_strength = gltf_parse_material_emissive_strength(obj)
        let emissive = @color.Color::new(
          base_emissive.r * emissive_strength,
          base_emissive.g * emissive_strength,
          base_emissive.b * emissive_strength,
          base_emissive.a * emissive_strength,
        )

        materials.push({
          name: json_get_string(obj, "name").unwrap_or(""),
          extras: gltf_parse_extras(obj),
          double_sided: json_get_bool(obj, "doubleSided").unwrap_or(false),
          base_color,
          base_color_texture,
          base_color_uv_offset,
          base_color_uv_scale,
          clearcoat,
          clearcoat_roughness,
          clearcoat_texture,
          clearcoat_roughness_texture,
          clearcoat_normal_texture,
          anisotropy_strength,
          anisotropy_rotation,
          anisotropy_texture,
          reflectance,
          specular_tint,
          specular_texture,
          specular_tint_texture,
          ior,
          specular_transmission,
          specular_transmission_texture,
          thickness,
          thickness_texture,
          attenuation_distance,
          attenuation_color,
          normal_texture: gltf_parse_texture_index(obj, "normalTexture"),
          emissive_texture: gltf_parse_texture_index(obj, "emissiveTexture"),
          metallic_roughness_texture,
          occlusion_texture: gltf_parse_texture_index(obj, "occlusionTexture"),
          metallic,
          roughness,
          emissive,
          alpha_mode: gltf_parse_material_alpha_mode(obj),
          unlit: gltf_parse_material_unlit(obj),
        })
      } else {
        materials.push({
          name: "",
          extras: None,
          double_sided: false,
          base_color: @color.Color::white(),
          base_color_texture: None,
          base_color_uv_offset: @math.Vec2::new(0.0F, 0.0F),
          base_color_uv_scale: @math.Vec2::new(1.0F, 1.0F),
          clearcoat: 0.0F,
          clearcoat_roughness: 0.0F,
          clearcoat_texture: None,
          clearcoat_roughness_texture: None,
          clearcoat_normal_texture: None,
          anisotropy_strength: 0.0F,
          anisotropy_rotation: 0.0F,
          anisotropy_texture: None,
          reflectance: 0.5F,
          specular_tint: @color.Color::white(),
          specular_texture: None,
          specular_tint_texture: None,
          ior: 1.5F,
          specular_transmission: 0.0F,
          specular_transmission_texture: None,
          thickness: 0.0F,
          thickness_texture: None,
          attenuation_distance: 1.0F / 0.0F,
          attenuation_color: @color.Color::white(),
          normal_texture: None,
          emissive_texture: None,
          metallic_roughness_texture: None,
          occlusion_texture: None,
          metallic: 1.0F,
          roughness: 1.0F,
          emissive: @color.Color::new(0.0F, 0.0F, 0.0F, 1.0F),
          alpha_mode: Opaque,
          unlit: false,
        })
      }
    }
  }

  let samplers : Array[GltfSamplerDef] = []
  if json_get_array(root, "samplers") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        samplers.push({
          mag_filter: json_get_int(obj, "magFilter"),
          min_filter: json_get_int(obj, "minFilter"),
          wrap_s: json_get_int(obj, "wrapS"),
          wrap_t: json_get_int(obj, "wrapT"),
        })
      } else {
        samplers.push({
          mag_filter: None,
          min_filter: None,
          wrap_s: None,
          wrap_t: None,
        })
      }
    }
  }

  let textures : Array[GltfTextureDef] = []
  if json_get_array(root, "textures") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        textures.push({
          source: json_get_int(obj, "source"),
          sampler: json_get_int(obj, "sampler"),
        })
      } else {
        textures.push({ source: None, sampler: None, })
      }
    }
  }

  let images : Array[GltfImageDef] = []
  if json_get_array(root, "images") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        images.push({
          uri: json_get_string(obj, "uri"),
          mime_type: json_get_string(obj, "mimeType"),
          buffer_view: json_get_int(obj, "bufferView"),
        })
      } else {
        images.push({ uri: None, mime_type: None, buffer_view: None, })
      }
    }
  }

  let animations : Array[GltfAnimationDef] = []
  if json_get_array(root, "animations") is Some(entries) {
    for entry in entries {
      if json_object(entry) is Some(obj) {
        let animation_samplers : Array[GltfAnimationSamplerDef] = []
        if json_get_array(obj, "samplers") is Some(sampler_entries) {
          for sampler_entry in sampler_entries {
            if json_object(sampler_entry) is Some(sampler_obj) {
              animation_samplers.push({
                input: json_get_int(sampler_obj, "input"),
                output: json_get_int(sampler_obj, "output"),
                interpolation: gltf_parse_animation_interpolation(sampler_obj),
              })
            } else {
              animation_samplers.push({
                input: None,
                output: None,
                interpolation: @animation.gltf_interpolation_from_name(None),
              })
            }
          }
        }

        let channels : Array[GltfAnimationChannelDef] = []
        if json_get_array(obj, "channels") is Some(channel_entries) {
          for channel_entry in channel_entries {
            if json_object(channel_entry) is Some(channel_obj) {
              let target = json_get_object(channel_obj, "target")
              channels.push({
                sampler: json_get_int(channel_obj, "sampler"),
                target_node: match target {
                  Some(target_obj) => json_get_int(target_obj, "node")
                  None => None
                },
                target_path: match target {
                  Some(target_obj) =>
                    match json_get_string(target_obj, "path") {
                      Some(path) => path
                      None => ""
                    }
                  None => ""
                },
              })
            } else {
              channels.push({
                sampler: None,
                target_node: None,
                target_path: "",
              })
            }
          }
        }
        animations.push({
          name: json_get_string(obj, "name").unwrap_or(""),
          samplers: animation_samplers,
          channels,
        })
      } else {
        animations.push({ name: "", samplers: [], channels: [], })
      }
    }
  }

  Some({
    default_scene,
    buffers,
    buffer_views,
    accessors,
    cameras,
    lights,
    meshes,
    nodes,
    skins,
    scenes,
    materials,
    samplers,
    textures,
    images,
    animations,
  })
}

///|
fn hex_nibble(code : Int) -> Int? {
  if code >= 48 && code <= 57 {
    return Some(code - 48)
  }
  if code >= 65 && code <= 70 {
    return Some(code - 55)
  }
  if code >= 97 && code <= 102 {
    return Some(code - 87)
  }
  None
}

///|
fn uri_percent_decode_bytes(payload : String) -> Bytes? {
  let out : Array[Byte] = []
  let mut i = 0
  let len = payload.length()
  while i < len {
    let code = payload.code_unit_at(i).to_int() & 0xFFFF
    if code == 37 && i + 2 < len {
      let c1 = payload.code_unit_at(i + 1).to_int() & 0xFFFF
      let c2 = payload.code_unit_at(i + 2).to_int() & 0xFFFF
      guard hex_nibble(c1) is Some(h1) else { return None }
      guard hex_nibble(c2) is Some(h2) else { return None }
      out.push((h1 * 16 + h2).to_byte())
      i = i + 3
      continue
    }
    guard code <= 255 else { return None }
    out.push(code.to_byte())
    i = i + 1
  }
  Some(Bytes::from_array(out))
}

///|
fn data_uri_decode_bytes(uri : String) -> Bytes? {
  guard uri.has_prefix("data:") else { return None }
  guard uri.find(",") is Some(split) else { return None }
  let head = uri[0:split].to_owned()
  let payload = uri[split + 1:uri.length()].to_owned()
  if head.contains(";base64") {
    let decoded = @base64.decode(payload[:], ignore_whitespace=true) catch {
      _ => @base64.decode_lossy(payload[:], ignore_whitespace=true)
    }
    return Some(decoded)
  }
  uri_percent_decode_bytes(payload)
}

///|
fn bytes_slice(bytes : Bytes, start : Int, end_ : Int) -> Bytes? {
  guard start >= 0 && end_ >= start && end_ <= bytes.length() else {
    return None
  }
  let out : Array[Byte] = []
  for i in start..<end_ {
    out.push(bytes[i])
  }
  Some(Bytes::from_array(out))
}

///|
fn bytes_text(bytes : Bytes) -> String {
  let chars : Array[Char] = []
  for byte in bytes {
    let code = byte.to_int() & 0xFF
    if code.to_char() is Some(ch) {
      chars.push(ch)
    } else {
      chars.push(Int::unsafe_to_char(0xFFFD))
    }
  }
  String::from_array(chars)
}

///|
fn gltf_parse_glb(blob_bytes : Bytes) -> (String, Bytes?)? {
  guard bytes_read_u32_le(blob_bytes, 0) is Some(magic) else { return None }
  guard magic == 0x46546C67U else { return None } // 'glTF'
  guard bytes_read_u32_le(blob_bytes, 4) is Some(version) else { return None }
  guard version == 2U else { return None }
  guard bytes_read_u32_le(blob_bytes, 8) is Some(total_u) else { return None }
  guard total_u <= 2_147_483_647U else { return None }
  let total = total_u.reinterpret_as_int()
  guard total >= 12 && total <= blob_bytes.length() else { return None }

  let mut offset = 12
  let mut json_chunk : String? = None
  let mut bin_chunk : Bytes? = None
  while offset + 8 <= total {
    guard bytes_read_u32_le(blob_bytes, offset) is Some(chunk_len_u) else {
      return None
    }
    guard bytes_read_u32_le(blob_bytes, offset + 4) is Some(chunk_type) else {
      return None
    }
    guard chunk_len_u <= 2_147_483_647U else { return None }
    let chunk_len = chunk_len_u.reinterpret_as_int()
    let start = offset + 8
    let end_ = start + chunk_len
    guard chunk_len >= 0 && end_ <= total else { return None }
    guard bytes_slice(blob_bytes, start, end_) is Some(chunk_data) else {
      return None
    }

    if chunk_type == 0x4E4F534AU && json_chunk is None { // JSON
      json_chunk = Some(bytes_text(chunk_data))
    } else if chunk_type == 0x004E4942U && bin_chunk is None { // BIN
      bin_chunk = Some(chunk_data)
    }
    offset = end_
  }
  guard offset == total else { return None }
  guard json_chunk is Some(json_text) else { return None }
  Some((json_text, bin_chunk))
}

///|
fn gltf_parse_source(
  gltf_path : String,
  blob_bytes : Bytes,
) -> (ParsedGltfDocument, Array[Bytes?])? {
  let mut source_json : String? = None
  let mut embedded_bin : Bytes? = None

  if gltf_path.has_suffix(".glb") {
    if gltf_parse_glb(blob_bytes) is Some(parsed_glb) {
      source_json = Some(parsed_glb.0)
      embedded_bin = parsed_glb.1
    } else {
      return None
    }
  } else if bytes_read_u32_le(blob_bytes, 0) is Some(magic) &&
    magic == 0x46546C67U {
    if gltf_parse_glb(blob_bytes) is Some(parsed_glb) {
      source_json = Some(parsed_glb.0)
      embedded_bin = parsed_glb.1
    } else {
      return None
    }
  } else {
    source_json = Some(bytes_text(blob_bytes))
  }

  guard source_json is Some(json_text) else { return None }
  guard gltf_parse_document(json_text) is Some(doc) else { return None }

  let initial_buffer_bytes : Array[Bytes?] = []
  for _ in doc.buffers {
    initial_buffer_bytes.push(None)
  }
  if embedded_bin is Some(bin) {
    let mut assigned = false
    for i in 0..<doc.buffers.length() {
      if doc.buffers[i].uri is None && !assigned {
        initial_buffer_bytes[i] = Some(bin)
        assigned = true
      }
    }
  }

  Some((doc, initial_buffer_bytes))
}

///|
fn gltf_component_count(accessor_type : String) -> Int? {
  match accessor_type {
    "SCALAR" => Some(1)
    "VEC2" => Some(2)
    "VEC3" => Some(3)
    "VEC4" => Some(4)
    "MAT4" => Some(16)
    _ => None
  }
}

///|
fn gltf_component_size(component_type : Int) -> Int? {
  match component_type {
    5121 => Some(1)
    5123 => Some(2)
    5125 => Some(4)
    5126 => Some(4)
    _ => None
  }
}

///|
fn gltf_accessor_layout(
  doc : ParsedGltfDocument,
  accessor_index : Int,
) -> (Int, Int, Int, Int, Int, Int)? {
  guard accessor_index >= 0 && accessor_index < doc.accessors.length() else {
    return None
  }
  let accessor = doc.accessors[accessor_index]
  guard accessor.buffer_view is Some(buffer_view_index) else { return None }
  guard buffer_view_index >= 0 && buffer_view_index < doc.buffer_views.length() else {
    return None
  }
  let view = doc.buffer_views[buffer_view_index]
  let buffer_index = view.buffer
  guard buffer_index >= 0 else { return None }
  guard gltf_component_size(accessor.component_type) is Some(component_size) else {
    return None
  }
  guard gltf_component_count(accessor.accessor_type) is Some(component_count) else {
    return None
  }
  let stride = match view.byte_stride {
    Some(s) => if s <= 0 { component_size * component_count } else { s }
    None => component_size * component_count
  }
  let base_offset = view.byte_offset + accessor.byte_offset
  let required_span = if accessor.count <= 0 {
    0
  } else {
    stride * (accessor.count - 1) + component_size * component_count
  }
  guard base_offset >= 0 &&
    view.byte_length >= required_span &&
    base_offset + required_span <= view.byte_offset + view.byte_length else {
    return None
  }
  Some(
    (
      buffer_index,
      base_offset,
      stride,
      accessor.count,
      accessor.component_type,
      component_count,
    ),
  )
}

///|
fn bytes_read_u8(bytes : Bytes, offset : Int) -> Int? {
  guard offset >= 0 && offset < bytes.length() else { return None }
  Some(bytes[offset].to_int() & 0xFF)
}

///|
fn bytes_read_u16_le(bytes : Bytes, offset : Int) -> Int? {
  guard bytes_read_u8(bytes, offset) is Some(b0) else { return None }
  guard bytes_read_u8(bytes, offset + 1) is Some(b1) else { return None }
  Some(b0 | (b1 << 8))
}

///|
fn bytes_read_u32_le(bytes : Bytes, offset : Int) -> UInt? {
  guard bytes_read_u8(bytes, offset) is Some(b0) else { return None }
  guard bytes_read_u8(bytes, offset + 1) is Some(b1) else { return None }
  guard bytes_read_u8(bytes, offset + 2) is Some(b2) else { return None }
  guard bytes_read_u8(bytes, offset + 3) is Some(b3) else { return None }
  Some(
    b0.reinterpret_as_uint() |
    (b1.reinterpret_as_uint() << 8) |
    (b2.reinterpret_as_uint() << 16) |
    (b3.reinterpret_as_uint() << 24),
  )
}

///|
fn bytes_read_f32_le(bytes : Bytes, offset : Int) -> Float? {
  guard bytes_read_u32_le(bytes, offset) is Some(bits) else { return None }
  Some(Float::reinterpret_from_uint(bits))
}

///|
fn gltf_read_accessor_vec3(
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  accessor_index : Int,
) -> Array[@math.Vec3]? {
  guard gltf_accessor_layout(doc, accessor_index) is Some(layout) else {
    return None
  }
  let buffer_index = layout.0
  let base_offset = layout.1
  let stride = layout.2
  let count = layout.3
  let component_type = layout.4
  let component_count = layout.5
  guard buffer_index < buffer_bytes.length() else { return None }
  let bytes = buffer_bytes[buffer_index]
  guard component_type == 5126 && component_count == 3 else { return None }
  let out : Array[@math.Vec3] = []
  for i in 0..<count {
    let offset = base_offset + i * stride
    guard bytes_read_f32_le(bytes, offset) is Some(x) else { return None }
    guard bytes_read_f32_le(bytes, offset + 4) is Some(y) else { return None }
    guard bytes_read_f32_le(bytes, offset + 8) is Some(z) else { return None }
    out.push(@math.Vec3::new(x, y, z))
  }
  Some(out)
}

///|
fn gltf_read_accessor_vec2(
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  accessor_index : Int,
) -> Array[@math.Vec2]? {
  guard gltf_accessor_layout(doc, accessor_index) is Some(layout) else {
    return None
  }
  let buffer_index = layout.0
  let base_offset = layout.1
  let stride = layout.2
  let count = layout.3
  let component_type = layout.4
  let component_count = layout.5
  guard buffer_index < buffer_bytes.length() else { return None }
  let bytes = buffer_bytes[buffer_index]
  guard component_type == 5126 && component_count == 2 else { return None }
  let out : Array[@math.Vec2] = []
  for i in 0..<count {
    let offset = base_offset + i * stride
    guard bytes_read_f32_le(bytes, offset) is Some(x) else { return None }
    guard bytes_read_f32_le(bytes, offset + 4) is Some(y) else { return None }
    out.push(@math.Vec2::new(x, y))
  }
  Some(out)
}

///|
fn gltf_read_accessor_joint_indices(
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  accessor_index : Int,
) -> Array[@mesh.MeshJointIndices]? {
  guard gltf_accessor_layout(doc, accessor_index) is Some(layout) else {
    return None
  }
  let buffer_index = layout.0
  let base_offset = layout.1
  let stride = layout.2
  let count = layout.3
  let component_type = layout.4
  let component_count = layout.5
  guard buffer_index < buffer_bytes.length() else { return None }
  let bytes = buffer_bytes[buffer_index]
  guard component_count == 4 else { return None }
  let out : Array[@mesh.MeshJointIndices] = []
  for i in 0..<count {
    let offset = base_offset + i * stride
    match component_type {
      5121 => {
        guard bytes_read_u8(bytes, offset) is Some(x) else { return None }
        guard bytes_read_u8(bytes, offset + 1) is Some(y) else { return None }
        guard bytes_read_u8(bytes, offset + 2) is Some(z) else { return None }
        guard bytes_read_u8(bytes, offset + 3) is Some(w) else { return None }
        out.push(@mesh.MeshJointIndices::new(x, y, z, w))
      }
      5123 => {
        guard bytes_read_u16_le(bytes, offset) is Some(x) else { return None }
        guard bytes_read_u16_le(bytes, offset + 2) is Some(y) else {
          return None
        }
        guard bytes_read_u16_le(bytes, offset + 4) is Some(z) else {
          return None
        }
        guard bytes_read_u16_le(bytes, offset + 6) is Some(w) else {
          return None
        }
        out.push(@mesh.MeshJointIndices::new(x, y, z, w))
      }
      _ => return None
    }
  }
  Some(out)
}

///|
fn gltf_read_accessor_vec4(
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  accessor_index : Int,
) -> Array[@math.Vec4]? {
  guard gltf_read_accessor_f32_components(doc, buffer_bytes, accessor_index)
    is Some(decoded) else {
    return None
  }
  guard decoded.0 == 4 else { return None }
  guard decoded.1.length() % 4 == 0 else { return None }
  let out : Array[@math.Vec4] = []
  let vec_count = decoded.1.length() / 4
  for i in 0..<vec_count {
    out.push(
      @math.Vec4::new(
        decoded.1[i * 4],
        decoded.1[i * 4 + 1],
        decoded.1[i * 4 + 2],
        decoded.1[i * 4 + 3],
      ),
    )
  }
  Some(out)
}

///|
fn gltf_read_accessor_mat4(
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  accessor_index : Int,
) -> Array[@mesh.SkinningMat4]? {
  guard gltf_read_accessor_f32_components(doc, buffer_bytes, accessor_index)
    is Some(decoded) else {
    return None
  }
  guard decoded.0 == 16 else { return None }
  guard decoded.1.length() % 16 == 0 else { return None }
  let out : Array[@mesh.SkinningMat4] = []
  let matrix_count = decoded.1.length() / 16
  for i in 0..<matrix_count {
    let base = i * 16
    // glTF MAT4 data is column-major; SkinningMat4 fields are row-major.
    out.push(
      @mesh.SkinningMat4::from_values(
        decoded.1[base],
        decoded.1[base + 4],
        decoded.1[base + 8],
        decoded.1[base + 12],
        decoded.1[base + 1],
        decoded.1[base + 5],
        decoded.1[base + 9],
        decoded.1[base + 13],
        decoded.1[base + 2],
        decoded.1[base + 6],
        decoded.1[base + 10],
        decoded.1[base + 14],
        decoded.1[base + 3],
        decoded.1[base + 7],
        decoded.1[base + 11],
        decoded.1[base + 15],
      ),
    )
  }
  Some(out)
}

///|
fn gltf_read_accessor_indices(
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  accessor_index : Int,
) -> Array[Int]? {
  guard gltf_accessor_layout(doc, accessor_index) is Some(layout) else {
    return None
  }
  let buffer_index = layout.0
  let base_offset = layout.1
  let stride = layout.2
  let count = layout.3
  let component_type = layout.4
  let component_count = layout.5
  guard buffer_index < buffer_bytes.length() else { return None }
  let bytes = buffer_bytes[buffer_index]
  guard component_count == 1 else { return None }
  let out : Array[Int] = []
  for i in 0..<count {
    let offset = base_offset + i * stride
    match component_type {
      5121 => {
        guard bytes_read_u8(bytes, offset) is Some(value) else { return None }
        out.push(value)
      }
      5123 => {
        guard bytes_read_u16_le(bytes, offset) is Some(value) else {
          return None
        }
        out.push(value)
      }
      5125 => {
        guard bytes_read_u32_le(bytes, offset) is Some(value) else {
          return None
        }
        guard value <= 2_147_483_647U else { return None }
        out.push(value.reinterpret_as_int())
      }
      _ => return None
    }
  }
  Some(out)
}

///|
fn gltf_read_accessor_f32_components(
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  accessor_index : Int,
) -> (Int, Array[Float])? {
  guard gltf_accessor_layout(doc, accessor_index) is Some(layout) else {
    return None
  }
  let buffer_index = layout.0
  let base_offset = layout.1
  let stride = layout.2
  let count = layout.3
  let component_type = layout.4
  let component_count = layout.5
  guard buffer_index < buffer_bytes.length() else { return None }
  let bytes = buffer_bytes[buffer_index]
  guard component_type == 5126 else { return None }
  let out : Array[Float] = []
  for i in 0..<count {
    let offset = base_offset + i * stride
    for c in 0..<component_count {
      guard bytes_read_f32_le(bytes, offset + c * 4) is Some(value) else {
        return None
      }
      out.push(value)
    }
  }
  Some((component_count, out))
}

///|
fn gltf_read_accessor_timestamps(
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  accessor_index : Int,
) -> Array[Float]? {
  guard gltf_read_accessor_f32_components(doc, buffer_bytes, accessor_index)
    is Some(decoded) else {
    return None
  }
  guard decoded.0 == 1 else { return None }
  Some(decoded.1)
}

///|
fn gltf_node_path_name(node : GltfNodeDef, node_index : Int) -> String {
  if node.name == "" {
    "GltfNode\{node_index.to_string()}"
  } else {
    node.name
  }
}

///|
fn gltf_collect_node_name_paths(
  doc : ParsedGltfDocument,
) -> Array[Array[String]?] {
  let paths : Array[Array[String]?] = []
  for _ in doc.nodes {
    paths.push(None)
  }

  fn walk_node_paths(
    node_index : Int,
    current_path : Array[String],
    visited : Array[Bool],
  ) -> Unit {
    guard node_index >= 0 && node_index < doc.nodes.length() else { return }
    if visited[node_index] {
      return
    }
    visited[node_index] = true
    let node = doc.nodes[node_index]

    let next_path : Array[String] = []
    for part in current_path {
      next_path.push(part)
    }
    next_path.push(gltf_node_path_name(node, node_index))

    for child in node.children {
      walk_node_paths(child, next_path, visited)
    }

    paths[node_index] = Some(next_path)
    visited[node_index] = false
  }

  for scene in doc.scenes {
    for root_node in scene.nodes {
      let visited : Array[Bool] = []
      for _ in doc.nodes {
        visited.push(false)
      }
      walk_node_paths(root_node, [], visited)
    }
  }

  for i in 0..<doc.nodes.length() {
    if paths[i] is None {
      paths[i] = Some([gltf_node_path_name(doc.nodes[i], i)])
    }
  }

  paths
}

///|
fn gltf_collect_node_parents(doc : ParsedGltfDocument) -> Array[Int?] {
  let parents : Array[Int?] = []
  for _ in doc.nodes {
    parents.push(None)
  }
  for parent_index, node in doc.nodes {
    for child in node.children {
      if child >= 0 && child < parents.length() {
        parents[child] = Some(parent_index)
      }
    }
  }
  parents
}

///|
fn gltf_collect_animation_root_indices(doc : ParsedGltfDocument) -> Array[Int] {
  let roots : Array[Int] = []
  let parents = gltf_collect_node_parents(doc)
  for animation in doc.animations {
    for channel in animation.channels {
      guard channel.target_node is Some(target_node) else { continue }
      let mut root = target_node
      while root >= 0 &&
            root < parents.length() &&
            parents[root] is Some(parent) {
        root = parent
      }
      let mut duplicate = false
      for existing in roots {
        if existing == root {
          duplicate = true
          break
        }
      }
      if !duplicate {
        roots.push(root)
      }
    }
  }
  roots
}

///|
fn path_dirname(path : String) -> String {
  if path.rev_find("/") is Some(split) {
    return path[0:split].to_owned()
  }
  ""
}

///|
fn path_join(base_dir : String, relative : String) -> String {
  if relative.has_prefix("data:") ||
    relative.contains("://") ||
    relative.has_prefix("/") {
    return relative
  }
  let normalized = if relative.has_prefix("./") {
    relative[2:relative.length()].to_owned()
  } else {
    relative
  }
  if base_dir == "" {
    normalized
  } else {
    "\{base_dir}/\{normalized}"
  }
}

///|
fn scene_try_resolve_request_buffers(
  asset_server : @asset.AssetServer,
  gltf_path : String,
  doc : ParsedGltfDocument,
  buffer_blobs : Array[@asset.Handle[@asset.Blob]?],
  buffer_bytes : Array[Bytes?],
) -> GltfResolveBuffersState {
  if buffer_bytes.length() != doc.buffers.length() {
    buffer_bytes.clear()
    for _ in doc.buffers {
      buffer_bytes.push(None)
    }
  }
  if buffer_blobs.length() != doc.buffers.length() {
    buffer_blobs.clear()
    for _ in doc.buffers {
      buffer_blobs.push(None)
    }
  }

  let base_dir = path_dirname(gltf_path)
  for i in 0..<doc.buffers.length() {
    if buffer_bytes[i] is Some(_) {
      continue
    }
    let buffer = doc.buffers[i]
    match buffer.uri {
      Some(uri) =>
        if uri.has_prefix("data:") {
          if data_uri_decode_bytes(uri) is Some(decoded) {
            buffer_bytes[i] = Some(decoded)
          } else {
            return Fatal
          }
        } else {
          let resolved_path = path_join(base_dir, uri)
          if buffer_blobs[i] is None {
            buffer_blobs[i] = Some(asset_server.load_bytes(resolved_path))
          }
          guard buffer_blobs[i] is Some(blob) else { return Pending }
          guard @asset.asset_blob_read_bytes(blob) is Some(bytes) else {
            return Pending
          }
          buffer_bytes[i] = Some(bytes)
        }
      None =>
        if buffer.byte_length == 0 {
          buffer_bytes[i] = Some(Bytes::new(0))
        } else {
          return Fatal
        }
    }
  }

  let resolved_buffers : Array[Bytes] = []
  for maybe_bytes in buffer_bytes {
    guard maybe_bytes is Some(bytes) else { return Pending }
    resolved_buffers.push(bytes)
  }
  Ready(resolved_buffers)
}

///|
fn gltf_loader_should_load_meshes(
  settings : @asset.ImageLoaderSettings,
) -> Bool {
  settings.load_meshes.contains(@asset.RenderAssetUsages::main_world()) ||
  settings.load_meshes.contains(@asset.RenderAssetUsages::render_world())
}

///|
fn gltf_loader_should_load_materials(
  settings : @asset.ImageLoaderSettings,
) -> Bool {
  settings.load_materials.contains(@asset.RenderAssetUsages::main_world()) ||
  settings.load_materials.contains(@asset.RenderAssetUsages::render_world())
}

///|
fn gltf_loader_default_sampler_descriptor(
  settings : @asset.ImageLoaderSettings,
) -> @image.ImageSamplerDescriptor {
  match settings.sampler {
    Descriptor(descriptor) => descriptor
    _ => @gltf.gltf_default_image_sampler()
  }
}

///|
fn gltf_loader_convert_coordinates(
  settings : @asset.ImageLoaderSettings,
) -> @gltf.GltfConvertCoordinates {
  let default_convert_coordinates = @gltf.gltf_default_convert_coordinates()
  {
    rotate_scene_entity: match
      settings.convert_coordinates_rotate_scene_entity {
      Some(value) => value
      None => default_convert_coordinates.rotate_scene_entity
    },
    rotate_meshes: match settings.convert_coordinates_rotate_meshes {
      Some(value) => value
      None => default_convert_coordinates.rotate_meshes
    },
  }
}

///|
fn gltf_loader_skinned_mesh_bounds_policy_from_settings(
  settings : @asset.ImageLoaderSettings,
) -> @gltf.GltfSkinnedMeshBoundsPolicy {
  let default_policy = @gltf.gltf_default_skinned_mesh_bounds_policy()
  match settings.skinned_mesh_bounds_policy {
    // Keep enum ordinal mapping aligned with Bevy's serialized
    // `GltfSkinnedMeshBoundsPolicy` variant order.
    Some(0) => BindPose
    Some(1) => Dynamic
    Some(2) => NoFrustumCulling
    Some(_) => default_policy
    None => default_policy
  }
}

///|
priv struct GltfNodeCameraComponents {
  camera : @camera_camera.Camera
  camera3d : @camera.Camera3d
  projection : @camera.Projection
}

///|
fn gltf_camera_projection_from_def(
  definition : GltfCameraProjectionDef,
) -> @camera.Projection {
  match definition {
    Perspective(yfov, znear, zfar, aspect_ratio) => {
      let mut projection = @camera.PerspectiveProjection3d::PerspectiveProjection3d()
        .with_fov(yfov)
        .with_near(znear)
      if zfar is Some(far_clip) {
        projection = projection.with_far(far_clip)
      }
      if aspect_ratio is Some(aspect) {
        projection = projection.with_aspect_ratio(aspect)
      }
      Perspective(projection)
    }
    Orthographic(xmag, znear, zfar) =>
      Orthographic(
        @camera.OrthographicProjection3d::default_3d()
        .with_near(znear)
        .with_far(zfar)
        .with_scaling_mode(FixedHorizontal(xmag)),
      )
  }
}

///|

///|
priv struct GltfSceneCameraLoadState {
  mut active_camera_found : Bool
}

///|
fn gltf_scene_node_camera_components(
  doc : ParsedGltfDocument,
  node : GltfNodeDef,
  camera_load_state : GltfSceneCameraLoadState,
) -> GltfNodeCameraComponents? {
  guard node.camera is Some(camera_index) else { return None }
  guard camera_index >= 0 && camera_index < doc.cameras.length() else {
    return None
  }
  let camera = @camera_camera.Camera::Camera().with_is_active(
    !camera_load_state.active_camera_found,
  )
  camera_load_state.active_camera_found = true
  let camera3d = @camera.Camera3d::Camera3d()
  let projection = gltf_camera_projection_from_def(
    doc.cameras[camera_index].projection,
  )
  Some({ camera, camera3d, projection, })
}

///|
priv struct GltfNodeLightComponents {
  name : @ecs.Name?
  extras : @gltf.GltfExtras?
  directional_light : @light.DirectionalLight?
  point_light : @light.PointLight?
  spot_light : @light.SpotLight?
}

///|
fn gltf_scene_node_light_components(
  doc : ParsedGltfDocument,
  node : GltfNodeDef,
) -> GltfNodeLightComponents? {
  guard node.light is Some(light_index) else { return None }
  guard light_index >= 0 && light_index < doc.lights.length() else {
    return None
  }
  let light = doc.lights[light_index]
  let name = if light.name == "" {
    None
  } else {
    Some(@ecs.Name::new(light.name))
  }
  let extras = light.extras.map(@gltf.GltfExtras::new)
  match light.kind {
    Directional =>
      Some({
        name,
        extras,
        directional_light: Some(
          @light.DirectionalLight::new(light.color, light.intensity, false),
        ),
        point_light: None,
        spot_light: None,
      })
    Point => {
      let range = light.range.unwrap_or(20.0F)
      let intensity = light.intensity * @math.pi() * 4.0F
      Some({
        name,
        extras,
        directional_light: None,
        point_light: Some(
          @light.PointLight::PointLight()
          .with_color(light.color)
          .with_intensity(intensity)
          .with_range(range)
          .with_radius(0.0F),
        ),
        spot_light: None,
      })
    }
    Spot(inner_angle, outer_angle) => {
      let range = light.range.unwrap_or(20.0F)
      let intensity = light.intensity * @math.pi() * 4.0F
      Some({
        name,
        extras,
        directional_light: None,
        point_light: None,
        spot_light: Some(
          @light.SpotLight::new(
            light.color,
            intensity,
            range,
            inner_angle,
            outer_angle,
            false,
          ).with_radius(light.range.unwrap_or(0.0F)),
        ),
      })
    }
  }
}

///|
fn gltf_texture_image_sampler(
  doc : ParsedGltfDocument,
  texture_index : Int,
  default_sampler : @image.ImageSamplerDescriptor,
  override_sampler : Bool,
) -> @image.ImageSampler {
  guard texture_index >= 0 && texture_index < doc.textures.length() else {
    return Descriptor(default_sampler)
  }
  if override_sampler {
    return Descriptor(default_sampler)
  }

  let descriptor = @image.ImageSamplerDescriptor::{
    label: default_sampler.label,
    address_mode_u: default_sampler.address_mode_u,
    address_mode_v: default_sampler.address_mode_v,
    address_mode_w: default_sampler.address_mode_w,
    mag_filter: default_sampler.mag_filter,
    min_filter: default_sampler.min_filter,
    mipmap_filter: default_sampler.mipmap_filter,
    lod_min_clamp: default_sampler.lod_min_clamp,
    lod_max_clamp: default_sampler.lod_max_clamp,
    compare: default_sampler.compare,
    anisotropy_clamp: default_sampler.anisotropy_clamp,
    border_color: default_sampler.border_color,
  }
  let sampler = if doc.textures[texture_index].sampler is Some(sampler_index) &&
    sampler_index >= 0 &&
    sampler_index < doc.samplers.length() {
    Some(doc.samplers[sampler_index])
  } else {
    None
  }
  descriptor.address_mode_u = match sampler {
    Some(value) =>
      match value.wrap_s {
        Some(wrap_mode) => gltf_sampler_address_mode(wrap_mode)
        None => Repeat
      }
    None => Repeat
  }
  descriptor.address_mode_v = match sampler {
    Some(value) =>
      match value.wrap_t {
        Some(wrap_mode) => gltf_sampler_address_mode(wrap_mode)
        None => Repeat
      }
    None => Repeat
  }
  if descriptor.anisotropy_clamp == 1 && sampler is Some(value) {
    if value.mag_filter is Some(mag_filter) &&
      gltf_sampler_mag_filter(mag_filter) is Some(image_filter) {
      descriptor.mag_filter = image_filter
    }
    if value.min_filter is Some(min_filter) {
      if gltf_sampler_min_filter(min_filter) is Some(image_filter) {
        descriptor.min_filter = image_filter
      }
      if gltf_sampler_mipmap_filter(min_filter) is Some(image_filter) {
        descriptor.mipmap_filter = image_filter
      }
    }
  }
  Descriptor(descriptor)
}

///|
fn gltf_buffer_view_bytes(
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  buffer_view_index : Int,
) -> Bytes? {
  guard buffer_view_index >= 0 && buffer_view_index < doc.buffer_views.length() else {
    return None
  }
  let buffer_view = doc.buffer_views[buffer_view_index]
  guard buffer_view.buffer >= 0 && buffer_view.buffer < buffer_bytes.length() else {
    return None
  }
  guard buffer_view.byte_offset >= 0 && buffer_view.byte_length >= 0 else {
    return None
  }
  let start = buffer_view.byte_offset
  let end_ = start + buffer_view.byte_length
  guard end_ >= start else { return None }
  bytes_slice(buffer_bytes[buffer_view.buffer], start, end_)
}

///|
fn gltf_material_uses_linear_texture(
  material : GltfMaterialDef,
  texture_index : Int,
) -> Bool {
  material.normal_texture == Some(texture_index) ||
  material.occlusion_texture == Some(texture_index) ||
  material.metallic_roughness_texture == Some(texture_index) ||
  material.clearcoat_texture == Some(texture_index) ||
  material.clearcoat_roughness_texture == Some(texture_index) ||
  material.clearcoat_normal_texture == Some(texture_index) ||
  material.anisotropy_texture == Some(texture_index)
}

///|
fn gltf_texture_is_srgb(doc : ParsedGltfDocument, texture_index : Int) -> Bool {
  for material in doc.materials {
    if gltf_material_uses_linear_texture(material, texture_index) {
      return false
    }
  }
  true
}

///|
fn scene_cached_load_texture(
  asset_server : @asset.AssetServer,
  gltf_path : String,
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  texture_index : Int,
  default_sampler : @image.ImageSamplerDescriptor,
  override_sampler : Bool,
  cache : Array[@asset.Handle[@asset.Image]?],
) -> @asset.Handle[@asset.Image]? {
  guard texture_index >= 0 && texture_index < doc.textures.length() else {
    return None
  }
  if cache[texture_index] is Some(handle) {
    return Some(handle)
  }
  let texture_def = doc.textures[texture_index]
  guard texture_def.source is Some(image_index) else { return None }
  guard image_index >= 0 && image_index < doc.images.length() else {
    return None
  }
  let image_def = doc.images[image_index]
  if image_def.mime_type is Some(_) {
    ()
  }
  let is_srgb = gltf_texture_is_srgb(doc, texture_index)
  let handle = match image_def.uri {
    Some(uri) =>
      if uri.has_prefix("data:") {
        guard data_uri_decode_bytes(uri) is Some(image_blob) else {
          return None
        }
        asset_server.load_texture_bytes(image_blob, false, is_srgb~)
      } else {
        let resolved_path = path_join(path_dirname(gltf_path), uri)
        asset_server.load_with_settings(resolved_path, fn(settings) {
          settings.is_srgb = is_srgb
          settings.sampler = gltf_texture_image_sampler(
            doc, texture_index, default_sampler, override_sampler,
          )
        })
      }
    None => {
      guard image_def.buffer_view is Some(buffer_view_index) else {
        return None
      }
      guard gltf_buffer_view_bytes(doc, buffer_bytes, buffer_view_index)
        is Some(image_blob) else {
        return None
      }
      asset_server.load_texture_bytes(image_blob, false, is_srgb~)
    }
  }
  @asset.asset_set_texture_sampler(
    handle,
    gltf_texture_image_sampler(
      doc, texture_index, default_sampler, override_sampler,
    ),
  )
  cache[texture_index] = Some(handle)
  Some(handle)
}

///|
fn scene_build_material_component(
  asset_server : @asset.AssetServer,
  gltf_path : String,
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  loader_settings : @asset.ImageLoaderSettings,
  is_scale_inverted : Bool,
  material_index : Int,
  material_cache : Array[@pbr.MeshMaterial3dTyped[@pbr.StandardMaterial]?],
  image_cache : Array[@asset.Handle[@asset.Image]?],
) -> @pbr.MeshMaterial3dTyped[@pbr.StandardMaterial]? {
  guard material_index >= 0 && material_index < doc.materials.length() else {
    return None
  }
  if !@gltf.gltf_pbr_material_handler_enabled() {
    return None
  }

  if material_cache[material_index] is Some(component) {
    return Some(component)
  }

  let def = doc.materials[material_index]
  let default_sampler = gltf_loader_default_sampler_descriptor(loader_settings)
  let override_sampler = loader_settings.override_sampler
  let mut material = @pbr.StandardMaterial::StandardMaterial()
  material = material.with_base_color(def.base_color)
  material = material.with_alpha_mode(def.alpha_mode)
  material = material.with_uv_transform(
    @transform.Affine2::from_translation(def.base_color_uv_offset).mul(
      @transform.Affine2::from_scale(def.base_color_uv_scale),
    ),
  )
  material = material.with_clearcoat(def.clearcoat)
  material = material.with_clearcoat_perceptual_roughness(
    def.clearcoat_roughness,
  )
  material = material.with_anisotropy_strength(def.anisotropy_strength)
  material = material.with_anisotropy_rotation(def.anisotropy_rotation)
  material = material.with_reflectance(def.reflectance)
  material = material.with_specular_tint(def.specular_tint)
  material = material.with_ior(def.ior)
  material = material.with_specular_transmission(def.specular_transmission)
  material = material.with_thickness(def.thickness)
  material = material.with_attenuation_distance(def.attenuation_distance)
  material = material.with_attenuation_color(def.attenuation_color)
  material = material.with_metallic(def.metallic)
  material = material.with_perceptual_roughness(def.roughness)
  material = material.with_emissive(def.emissive)
  material = material.with_unlit(def.unlit)
  material = material.with_double_sided(def.double_sided)
  material = material.with_cull_mode(
    gltf_material_cull_mode(def.double_sided, is_scale_inverted),
  )

  if def.base_color_texture is Some(texture_index) {
    material = material.with_base_color_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }
  if def.normal_texture is Some(texture_index) {
    material = material.with_normal_map_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }
  if def.clearcoat_texture is Some(texture_index) {
    material = material.with_clearcoat_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }
  if def.clearcoat_roughness_texture is Some(texture_index) {
    material = material.with_clearcoat_roughness_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }
  if def.clearcoat_normal_texture is Some(texture_index) {
    material = material.with_clearcoat_normal_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }
  if def.anisotropy_texture is Some(texture_index) {
    material = material.with_anisotropy_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }
  if def.specular_texture is Some(texture_index) {
    material = material.with_specular_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }
  if def.specular_tint_texture is Some(texture_index) {
    material = material.with_specular_tint_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }
  if def.specular_transmission_texture is Some(texture_index) {
    material = material.with_specular_transmission_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }
  if def.thickness_texture is Some(texture_index) {
    material = material.with_thickness_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }
  if def.emissive_texture is Some(texture_index) {
    material = material.with_emissive_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }
  if def.metallic_roughness_texture is Some(texture_index) {
    material = material.with_metallic_roughness_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }
  if def.occlusion_texture is Some(texture_index) {
    material = material.with_occlusion_texture(
      scene_cached_load_texture(
        asset_server, gltf_path, doc, buffer_bytes, texture_index, default_sampler,
        override_sampler, image_cache,
      ),
    )
  }

  let component = @pbr.MeshMaterial3dTyped::new(
    @pbr.standard_material_add(material),
  )
  material_cache[material_index] = Some(component)
  Some(component)
}

///|
fn gltf_lod_visibility_range_with_policy(
  policy : GltfLodVisibilityPolicy,
  lod_level : Int,
) -> @visibility.VisibilityRange? {
  if !policy.enabled {
    return None
  }
  let level = if lod_level < 0 { 0 } else { lod_level }
  let level_float = Float::from_double(level.to_double())
  let start_min = if level <= 0 {
    policy.first_start_margin_min
  } else {
    policy.first_end_margin_min + (level_float - 1.0F) * policy.step
  }
  let start_max = if level <= 0 {
    policy.first_start_margin_max
  } else {
    policy.first_end_margin_max + (level_float - 1.0F) * policy.step
  }
  let end_min = policy.first_end_margin_min + level_float * policy.step
  let end_max = policy.first_end_margin_max + level_float * policy.step
  Some(
    @visibility.VisibilityRange::new(
      start_min, start_max, end_min, end_max, false,
    ),
  )
}

///|
fn gltf_lod_visibility_range(lod_level : Int) -> @visibility.VisibilityRange? {
  gltf_lod_visibility_range_with_policy(
    scene_get_gltf_lod_visibility_policy(),
    lod_level,
  )
}

///|
fn gltf_scale_is_inverted(scale : @math.Vec3) -> Bool {
  let mut neg_count = 0
  if scale.x < 0.0F {
    neg_count += 1
  }
  if scale.y < 0.0F {
    neg_count += 1
  }
  if scale.z < 0.0F {
    neg_count += 1
  }
  (neg_count & 1) == 1
}

///|
fn gltf_material_cull_mode(
  double_sided : Bool,
  is_scale_inverted : Bool,
) -> @pbr.Face3d? {
  if double_sided {
    None
  } else if is_scale_inverted {
    Some(Front)
  } else {
    Some(Back)
  }
}

///|
fn gltf_select_scene_index(
  doc : ParsedGltfDocument,
  requested_scene_index : Int,
) -> Int {
  if doc.scenes.length() == 0 {
    return -1
  }
  if requested_scene_index >= 0 && requested_scene_index < doc.scenes.length() {
    return requested_scene_index
  }
  if doc.default_scene >= 0 && doc.default_scene < doc.scenes.length() {
    return doc.default_scene
  }
  0
}

///|
fn gltf_scene_extras_for_selected_scene(
  doc : ParsedGltfDocument,
  selected_scene_index : Int,
) -> @gltf.GltfSceneExtras? {
  if selected_scene_index >= 0 && selected_scene_index < doc.scenes.length() {
    doc.scenes[selected_scene_index].extras.map(@gltf.GltfSceneExtras::new)
  } else {
    None
  }
}

///|
fn gltf_select_animation_index(
  doc : ParsedGltfDocument,
  requested_animation_index : Int,
) -> Int {
  if doc.animations.length() == 0 {
    return -1
  }
  if requested_animation_index >= 0 &&
    requested_animation_index < doc.animations.length() {
    return requested_animation_index
  }
  0
}

///|
fn gltf_zero_morph_vec3(vertex_count : Int) -> Array[@math.Vec3] {
  let values : Array[@math.Vec3] = []
  for _ in 0..<vertex_count {
    values.push(@math.Vec3::zero())
  }
  values
}

///|
fn gltf_read_morph_accessor_vec3(
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  accessor : Int?,
  convert_coordinates : @gltf.GltfConvertCoordinates,
) -> Array[@math.Vec3]? {
  guard accessor is Some(accessor_index) else { return None }
  guard gltf_read_accessor_vec3(doc, buffer_bytes, accessor_index)
    is Some(values) else {
    return None
  }
  if convert_coordinates.rotate_meshes {
    Some(values.map(@gltf.gltf_convert_coordinates_vec3))
  } else {
    Some(values)
  }
}

///|
fn scene_build_animation_clip_from_gltf(
  animation_index : Int,
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
) -> @animation.AnimationClip {
  let selected_animation_index = gltf_select_animation_index(
    doc, animation_index,
  )
  if selected_animation_index < 0 {
    return @animation.AnimationClip::new()
  }

  let animation = doc.animations[selected_animation_index]
  let node_paths = gltf_collect_node_name_paths(doc)
  let clip = @animation.AnimationClip::new()
  let mut duration = 0.0F

  for channel in animation.channels {
    guard channel.sampler is Some(sampler_index) else { continue }
    guard sampler_index >= 0 && sampler_index < animation.samplers.length() else {
      continue
    }
    let sampler = animation.samplers[sampler_index]
    guard sampler.input is Some(input_accessor) else { continue }
    guard sampler.output is Some(output_accessor) else { continue }
    guard gltf_read_accessor_timestamps(doc, buffer_bytes, input_accessor)
      is Some(timestamps) else {
      continue
    }
    if timestamps.length() == 0 {
      continue
    }

    let end_time = timestamps[timestamps.length() - 1]
    if end_time > duration {
      duration = end_time
    }

    guard channel.target_node is Some(target_node) else { continue }
    guard target_node >= 0 && target_node < doc.nodes.length() else { continue }
    guard node_paths[target_node] is Some(target_path) else { continue }
    let target_id = @animation.AnimationTargetId::from_names(target_path)

    match channel.target_path {
      "translation" => {
        guard gltf_read_accessor_vec3(doc, buffer_bytes, output_accessor)
          is Some(samples) else {
          continue
        }
        guard @animation.gltf_translation_keyframes_from_samples(
            timestamps,
            samples,
            sampler.interpolation,
          )
          is Some(keyframes) else {
          continue
        }
        clip.add_translation_curve(target_id, keyframes) |> ignore
      }
      "rotation" => {
        guard gltf_read_accessor_vec4(doc, buffer_bytes, output_accessor)
          is Some(samples) else {
          continue
        }
        guard @animation.gltf_rotation_keyframes_from_samples(
            timestamps,
            samples,
            sampler.interpolation,
          )
          is Some(keyframes) else {
          continue
        }
        clip.add_rotation_curve(target_id, keyframes) |> ignore
      }
      "scale" => {
        guard gltf_read_accessor_vec3(doc, buffer_bytes, output_accessor)
          is Some(samples) else {
          continue
        }
        guard @animation.gltf_translation_keyframes_from_samples(
            timestamps,
            samples,
            sampler.interpolation,
          )
          is Some(keyframes) else {
          continue
        }
        clip.add_scale_curve(target_id, keyframes) |> ignore
      }
      "weights" => {
        guard gltf_read_accessor_f32_components(
            doc, buffer_bytes, output_accessor,
          )
          is Some(decoded) else {
          continue
        }
        guard decoded.0 == 1 else { continue }
        guard @animation.gltf_weight_keyframes_from_flat_samples(
            timestamps,
            decoded.1,
            sampler.interpolation,
          )
          is Some(keyframes) else {
          continue
        }
        clip.add_weights_curve(target_id, keyframes) |> ignore
      }
      _ => continue
    }
  }

  clip.set_duration(duration) |> ignore
  clip
}

///|
fn scene_compute_missing_gltf_flat_normals(
  geometry : @mesh.Mesh3dGeometry,
) -> @mesh.Mesh3dGeometry? {
  if geometry.has_normals() || geometry.primitive_topology() != TriangleList {
    return Some(geometry)
  }
  guard geometry.with_duplicated_vertices() is Some(duplicated) else {
    return None
  }
  duplicated.with_computed_flat_normals()
}

///|
// Bevy source: `bevy/crates/bevy_gltf/src/loader/gltf_ext/material.rs::needs_tangents`.
fn scene_gltf_material_needs_tangents(
  doc : ParsedGltfDocument,
  primitive : GltfPrimitiveDef,
) -> Bool {
  guard primitive.material is Some(material_index) else { return false }
  guard material_index >= 0 && material_index < doc.materials.length() else {
    return false
  }
  let material = doc.materials[material_index]
  material.normal_texture is Some(_) ||
  material.clearcoat_normal_texture is Some(_)
}

///|
// Bevy source: `bevy/crates/bevy_gltf/src/loader/mod.rs`.
fn scene_generate_missing_gltf_tangents(
  doc : ParsedGltfDocument,
  primitive : GltfPrimitiveDef,
  geometry : @mesh.Mesh3dGeometry,
) -> @mesh.Mesh3dGeometry {
  if geometry.has_tangents() ||
    !geometry.has_normals() ||
    !scene_gltf_material_needs_tangents(doc, primitive) {
    return geometry
  }
  let tangent_error = geometry.generate_tangents()
  if tangent_error is Some(err) {
    @log.warn(
      "Failed to generate vertex tangents using the mikktspace algorithm: \{Repr(err).to_string()}",
    )
  }
  geometry
}

///|
fn scene_gltf_primitive_aabb(
  doc : ParsedGltfDocument,
  primitive : GltfPrimitiveDef,
  convert_coordinates : @gltf.GltfConvertCoordinates,
) -> @camera.Aabb? {
  guard primitive.position is Some(position_accessor) else { return None }
  guard position_accessor >= 0 && position_accessor < doc.accessors.length() else {
    return None
  }
  let accessor = doc.accessors[position_accessor]
  guard accessor.min is Some(accessor_min) else { return None }
  guard accessor.max is Some(accessor_max) else { return None }
  let (bounds_min, bounds_max) = if convert_coordinates.rotate_meshes {
    let converted_min = @gltf.gltf_convert_coordinates_vec3(accessor_min)
    let converted_max = @gltf.gltf_convert_coordinates_vec3(accessor_max)
    (converted_min.min(converted_max), converted_min.max(converted_max))
  } else {
    (accessor_min, accessor_max)
  }
  Some(@camera.Aabb::from_min_max(bounds_min, bounds_max))
}

///|
fn scene_build_mesh_primitive_from_gltf(
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
  mesh_index : Int,
  primitive_index : Int,
  convert_coordinates : @gltf.GltfConvertCoordinates,
) -> @mesh.Mesh? {
  guard mesh_index >= 0 && mesh_index < doc.meshes.length() else { return None }
  let mesh = doc.meshes[mesh_index]
  guard primitive_index >= 0 && primitive_index < mesh.primitives.length() else {
    return None
  }
  let primitive = mesh.primitives[primitive_index]
  guard primitive.position is Some(position_accessor) else { return None }
  guard gltf_read_accessor_vec3(doc, buffer_bytes, position_accessor)
    is Some(positions) else {
    return None
  }
  if positions.length() == 0 {
    return None
  }

  let mut uvs : Array[@math.Vec2]? = None
  if primitive.uv0 is Some(uv_accessor) {
    if gltf_read_accessor_vec2(doc, buffer_bytes, uv_accessor) is Some(decoded) &&
      decoded.length() == positions.length() {
      uvs = Some(decoded)
    }
  }
  let mut uv1s : Array[@math.Vec2]? = None
  if primitive.uv1 is Some(uv_accessor) {
    if gltf_read_accessor_vec2(doc, buffer_bytes, uv_accessor) is Some(decoded) &&
      decoded.length() == positions.length() {
      uv1s = Some(decoded)
    }
  }

  let indices = match primitive.indices {
    Some(index_accessor) =>
      gltf_read_accessor_indices(doc, buffer_bytes, index_accessor)
    None => None
  }
  let converted_positions = if convert_coordinates.rotate_meshes {
    positions.map(@gltf.gltf_convert_coordinates_vec3)
  } else {
    positions
  }
  let mut geometry = @mesh.Mesh3dGeometry::new_with_positions(
      converted_positions, indices,
    )
    .with_uvs(uvs)
    .with_uv1s(uv1s)
  if primitive.normal is Some(normal_accessor) &&
    gltf_read_accessor_vec3(doc, buffer_bytes, normal_accessor) is Some(normals) {
    let converted_normals = if convert_coordinates.rotate_meshes {
      normals.map(@gltf.gltf_convert_coordinates_vec3)
    } else {
      normals
    }
    geometry = geometry.with_normals(Some(converted_normals))
  }
  if primitive.tangent is Some(tangent_accessor) &&
    gltf_read_accessor_vec4(doc, buffer_bytes, tangent_accessor)
    is Some(tangents) {
    let converted_tangents = if convert_coordinates.rotate_meshes {
      tangents.map(@gltf.gltf_convert_coordinates_vec4)
    } else {
      tangents
    }
    ignore(geometry.replace_tangents(Some(converted_tangents)))
  }
  if primitive.joint_indices is Some(joint_indices_accessor) &&
    primitive.joint_weights is Some(joint_weights_accessor) &&
    gltf_read_accessor_joint_indices(doc, buffer_bytes, joint_indices_accessor)
    is Some(joint_indices) &&
    gltf_read_accessor_vec4(doc, buffer_bytes, joint_weights_accessor)
    is Some(joint_weights) {
    geometry = geometry.with_joint_data(
      Some(joint_indices),
      Some(joint_weights),
    )
  }
  if primitive.morph_targets.length() > 0 {
    let morph_targets : Array[Array[@math.Vec3]] = []
    let morph_target_normals : Array[Array[@math.Vec3]] = []
    let morph_target_tangents : Array[Array[@math.Vec3]] = []
    let mut has_morph_target = false
    let mut has_morph_target_normal = false
    let mut has_morph_target_tangent = false
    let vertex_count = geometry.positions.length()
    for morph_target in primitive.morph_targets {
      let position_values = match
        gltf_read_morph_accessor_vec3(
          doc,
          buffer_bytes,
          morph_target.position,
          convert_coordinates,
        ) {
        Some(values) => {
          has_morph_target = true
          values
        }
        None => gltf_zero_morph_vec3(vertex_count)
      }
      let normal_values = match
        gltf_read_morph_accessor_vec3(
          doc,
          buffer_bytes,
          morph_target.normal,
          convert_coordinates,
        ) {
        Some(values) => {
          has_morph_target = true
          has_morph_target_normal = true
          values
        }
        None => gltf_zero_morph_vec3(vertex_count)
      }
      let tangent_values = match
        gltf_read_morph_accessor_vec3(
          doc,
          buffer_bytes,
          morph_target.tangent,
          convert_coordinates,
        ) {
        Some(values) => {
          has_morph_target = true
          has_morph_target_tangent = true
          values
        }
        None => gltf_zero_morph_vec3(vertex_count)
      }
      morph_targets.push(position_values)
      morph_target_normals.push(normal_values)
      morph_target_tangents.push(tangent_values)
    }
    if has_morph_target {
      let morph_target_names = if mesh.morph_target_names.length() ==
        morph_targets.length() {
        Some(mesh.morph_target_names)
      } else {
        None
      }
      geometry = geometry.with_morph_targets(
        Some(morph_targets),
        morph_target_names~,
        morph_target_normals=if has_morph_target_normal {
          Some(morph_target_normals)
        } else {
          None
        },
        morph_target_tangents=if has_morph_target_tangent {
          Some(morph_target_tangents)
        } else {
          None
        },
      )
    }
  }
  for custom_attribute in primitive.custom_attributes {
    let (attribute_name, accessor_index) = custom_attribute
    if gltf_read_accessor_vec3(doc, buffer_bytes, accessor_index)
      is Some(values) {
      let mapped_name = match
        @gltf.gltf_resolve_custom_vertex_attribute_name(attribute_name) {
        Some(name) => name
        None => attribute_name
      }
      geometry = geometry.with_custom_attribute_vec3(mapped_name, values)
    }
  }
  guard geometry.validate() is None else { return None }
  match scene_compute_missing_gltf_flat_normals(geometry) {
    Some(value) => geometry = value
    None => return None
  }
  geometry = scene_generate_missing_gltf_tangents(doc, primitive, geometry)
  guard geometry.validate() is None else { return None }
  Some(@mesh.Mesh::from_3d_geometry(geometry))
}

///|
fn scene_build_from_gltf(
  asset_server : @asset.AssetServer,
  request : PendingGltfSceneRequest,
  doc : ParsedGltfDocument,
  buffer_bytes : Array[Bytes],
) -> Scene {
  let selected_scene_index = gltf_select_scene_index(doc, request.scene_index)
  let selected_scene_extras = gltf_scene_extras_for_selected_scene(
    doc, selected_scene_index,
  )
  let convert_coordinates = gltf_loader_convert_coordinates(
    request.loader_settings,
  )
  let skinned_mesh_bounds_policy = gltf_loader_skinned_mesh_bounds_policy_from_settings(
    request.loader_settings,
  )
  let mesh_entity_transform = convert_coordinates.mesh_conversion_transform_inverse()
  let mesh_conversion_matrix = @mesh.SkinningMat4::from_transform(
    convert_coordinates.mesh_conversion_transform(),
  )
  let nodes : Array[SceneNode3d] = []
  let node_paths = gltf_collect_node_name_paths(doc)
  let animation_roots = if request.loader_settings.load_animations {
    gltf_collect_animation_root_indices(doc)
  } else {
    []
  }
  let image_cache : Array[@asset.Handle[@asset.Image]?] = []
  for _ in doc.textures {
    image_cache.push(None)
  }
  let material_cache : Array[@pbr.MeshMaterial3dTyped[@pbr.StandardMaterial]?] = []
  let material_inverted_cache : Array[
    @pbr.MeshMaterial3dTyped[@pbr.StandardMaterial]?,
  ] = []
  for _ in doc.materials {
    material_cache.push(None)
    material_inverted_cache.push(None)
  }
  let skin_inverse_bindposes_cache : Array[
    @asset.Handle[@mesh.SkinnedMeshInverseBindposes]?,
  ] = []
  for _ in doc.skins {
    skin_inverse_bindposes_cache.push(None)
  }
  let visited_nodes : Array[Bool] = []
  for _ in doc.nodes {
    visited_nodes.push(false)
  }
  let meshes_on_skinned_nodes : Array[Bool] = []
  for _ in doc.meshes {
    meshes_on_skinned_nodes.push(false)
  }
  for node in doc.nodes {
    if node.skin is Some(_) &&
      node.mesh is Some(mesh_index) &&
      mesh_index >= 0 &&
      mesh_index < meshes_on_skinned_nodes.length() {
      meshes_on_skinned_nodes[mesh_index] = true
    }
  }

  let default_material_component = @pbr.MeshMaterial3dTyped::new(
    @pbr.standard_material_add(StandardMaterial()),
  )
  let should_load_meshes = gltf_loader_should_load_meshes(
    request.loader_settings,
  )
  let should_load_materials = gltf_loader_should_load_materials(
    request.loader_settings,
  )
  let camera_load_state = GltfSceneCameraLoadState::{
    active_camera_found: false,
  }

  fn node_is_animation_root(node_index : Int) -> Bool {
    for root in animation_roots {
      if root == node_index {
        return true
      }
    }
    false
  }

  fn skin_inverse_bindposes_handle(
    skin_index : Int,
  ) -> @asset.Handle[@mesh.SkinnedMeshInverseBindposes]? {
    if skin_index < 0 || skin_index >= doc.skins.length() {
      return None
    }
    if skin_inverse_bindposes_cache[skin_index] is Some(handle) {
      return Some(handle)
    }
    let skin_def = doc.skins[skin_index]
    let inverse_bindpose_values = match skin_def.inverse_bind_matrices {
      Some(accessor_index) =>
        gltf_read_accessor_mat4(doc, buffer_bytes, accessor_index)
      None => {
        let defaults : Array[@mesh.SkinningMat4] = []
        for _ in skin_def.joints {
          defaults.push(@mesh.SkinningMat4::identity())
        }
        Some(defaults)
      }
    }
    let handle = match inverse_bindpose_values {
      Some(values) => {
        let normalized_values : Array[@mesh.SkinningMat4] = []
        for joint_index in 0..<skin_def.joints.length() {
          if joint_index < values.length() {
            normalized_values.push(
              if convert_coordinates.rotate_meshes {
                values[joint_index].mul(mesh_conversion_matrix)
              } else {
                values[joint_index]
              },
            )
          } else {
            normalized_values.push(@mesh.SkinningMat4::identity())
          }
        }
        let inverse_bindposes_assets : @ecs.ResourceMut[
          @asset.Assets[@mesh.SkinnedMeshInverseBindposes],
        ] = @asset.asset_assets_ref_mut_or_abort()
        Some(
          inverse_bindposes_assets.modify(fn(assets) {
            assets.add(
              @mesh.SkinnedMeshInverseBindposes::new(normalized_values),
            )
          }),
        )
      }
      None => None
    }
    skin_inverse_bindposes_cache[skin_index] = handle
    handle
  }

  fn walk_node(
    node_index : Int,
    parent_scene_node_index : Int?,
    parent_scale_inverted : Bool,
    lod_level : Int,
  ) -> Unit {
    guard node_index >= 0 && node_index < doc.nodes.length() else { return }
    if visited_nodes[node_index] {
      return
    }
    visited_nodes[node_index] = true
    let node = doc.nodes[node_index]
    let is_scale_inverted = parent_scale_inverted !=
      gltf_scale_is_inverted(node.transform.scale)
    let effective_lod_level = if lod_level >= 0 {
      lod_level
    } else if node.lod_nodes.length() > 0 {
      0
    } else {
      -1
    }
    let visibility_range = if effective_lod_level >= 0 {
      gltf_lod_visibility_range(effective_lod_level)
    } else {
      None
    }
    let animation_target = if request.loader_settings.load_animations {
      match node_paths[node_index] {
        Some(path) => Some(@animation.AnimationTargetId::from_names(path))
        None => None
      }
    } else {
      None
    }
    let node_camera_components = if request.loader_settings.load_cameras {
      gltf_scene_node_camera_components(doc, node, camera_load_state)
    } else {
      None
    }
    let scene_node_index = nodes.length()
    nodes.push(
      SceneNode3d::new_empty(
        node.transform,
        visibility_range,
        animation_target,
        animation_root=node_is_animation_root(node_index),
        parent_node_index=parent_scene_node_index,
        name=if node.name == "" {
          None
        } else {
          Some(@ecs.Name::new(node.name))
        },
        gltf_scene_index=Some(@gltf.GltfSceneIndex::new(selected_scene_index)),
        gltf_node_index=Some(@gltf.GltfNodeIndex::new(node_index)),
        gltf_skin_index=node.skin.map(@gltf.GltfSkinIndex::new),
        gltf_extras=node.extras.map(@gltf.GltfExtras::new),
        camera=node_camera_components.map(fn(value) { value.camera }),
        camera3d=node_camera_components.map(fn(value) { value.camera3d }),
        projection=node_camera_components.map(fn(value) { value.projection }),
      ),
    )
    if request.loader_settings.load_lights &&
      gltf_scene_node_light_components(doc, node) is Some(light_components) {
      nodes.push(
        SceneNode3d::new_empty(
          @transform.Transform::identity(),
          None,
          None,
          parent_node_index=Some(scene_node_index),
          name=light_components.name,
          gltf_extras=light_components.extras,
          gltf_light_node_index=Some(@gltf.GltfNodeIndex::new(node_index)),
          directional_light=light_components.directional_light,
          point_light=light_components.point_light,
          spot_light=light_components.spot_light,
        ),
      )
    }

    if should_load_meshes &&
      node.mesh is Some(mesh_index) &&
      mesh_index >= 0 &&
      mesh_index < doc.meshes.length() {
      let mesh = doc.meshes[mesh_index]
      let skin = match node.skin {
        Some(skin_index) =>
          if skin_index >= 0 && skin_index < doc.skins.length() {
            Some(doc.skins[skin_index])
          } else {
            None
          }
        None => None
      }
      let inverse_bindposes = match node.skin {
        Some(skin_index) => skin_inverse_bindposes_handle(skin_index)
        None => None
      }

      for primitive in mesh.primitives {
        guard scene_build_mesh_primitive_from_gltf(
            doc,
            buffer_bytes,
            mesh_index,
            primitive.primitive_index,
            convert_coordinates,
          )
          is Some(mesh_asset) else {
          continue
        }
        if skinned_mesh_bounds_policy == Dynamic &&
          mesh_index >= 0 &&
          mesh_index < meshes_on_skinned_nodes.length() &&
          meshes_on_skinned_nodes[mesh_index] {
          mesh_asset.generate_skinned_mesh_bounds() catch {
            _ => ()
          }
        }
        let material_component = if should_load_materials {
          match primitive.material {
            Some(material_index) =>
              match
                scene_build_material_component(
                  asset_server,
                  request.gltf_path,
                  doc,
                  buffer_bytes,
                  request.loader_settings,
                  is_scale_inverted,
                  material_index,
                  if is_scale_inverted {
                    material_inverted_cache
                  } else {
                    material_cache
                  },
                  image_cache,
                ) {
                Some(component) => component
                None => default_material_component
              }
            None => default_material_component
          }
        } else {
          default_material_component
        }
        let material_name = if should_load_materials {
          match primitive.material {
            Some(material_index) =>
              if material_index >= 0 &&
                material_index < doc.materials.length() &&
                doc.materials[material_index].name != "" {
                Some(
                  @gltf.GltfMaterialName::new(
                    doc.materials[material_index].name,
                  ),
                )
              } else {
                None
              }
            None => None
          }
        } else {
          None
        }
        let primitive_name = gltf_primitive_display_name(
          mesh,
          material_name.map(fn(name) { name.as_str() }),
        )
        let primitive_extras = primitive.extras.map(@gltf.GltfExtras::new)
        let mesh_extras = mesh.extras.map(@gltf.GltfMeshExtras::new)
        let material_extras = if should_load_materials {
          match primitive.material {
            Some(material_index) =>
              if material_index >= 0 && material_index < doc.materials.length() {
                doc.materials[material_index].extras.map(
                  @gltf.GltfMaterialExtras::new,
                )
              } else {
                None
              }
            None => None
          }
        } else {
          None
        }

        nodes.push(
          SceneNode3d::new(
            @mesh.Mesh3d::new(
              @pbr.mesh_assets_mut_or_abort().modify(fn(assets) {
                assets.add(mesh_asset)
              }),
            ),
            material_component,
            mesh_entity_transform,
            visibility_range,
            None,
            parent_node_index=Some(scene_node_index),
            name=primitive_name,
            gltf_scene_index=Some(
              @gltf.GltfSceneIndex::new(selected_scene_index),
            ),
            gltf_node_index=Some(@gltf.GltfNodeIndex::new(node_index)),
            gltf_mesh_index=Some(@gltf.GltfMeshIndex::new(mesh_index)),
            gltf_primitive_index=Some(
              @gltf.GltfPrimitiveIndex::new(
                mesh_index,
                primitive.primitive_index,
              ),
            ),
            gltf_skin_index=node.skin.map(@gltf.GltfSkinIndex::new),
            gltf_mesh_name=if mesh.name == "" {
              None
            } else {
              Some(@gltf.GltfMeshName::new(mesh.name))
            },
            gltf_material_name=material_name,
            gltf_extras=primitive_extras,
            gltf_mesh_extras=mesh_extras,
            gltf_material_extras=material_extras,
            aabb=scene_gltf_primitive_aabb(doc, primitive, convert_coordinates),
            skinned_joint_node_indices=skin.map(fn(value) { value.joints }),
            skinned_inverse_bindposes=inverse_bindposes,
            skinned_mesh_bounds_policy=if node.skin is Some(_) {
              Some(skinned_mesh_bounds_policy)
            } else {
              None
            },
            default_morph_weights=if mesh.weights.length() > 0 {
              Some(mesh.weights)
            } else {
              None
            },
          ),
        )
      }
    }

    let lod_base_level = if effective_lod_level >= 0 {
      effective_lod_level
    } else {
      0
    }
    for lod_index, lod_node_index in node.lod_nodes {
      walk_node(
        lod_node_index,
        parent_scene_node_index,
        parent_scale_inverted,
        lod_base_level + lod_index + 1,
      )
    }

    for child_index in node.children {
      walk_node(
        child_index,
        Some(scene_node_index),
        is_scale_inverted,
        effective_lod_level,
      )
    }
  }

  let scene_root_node_index = if selected_scene_index >= 0 {
    let scene = doc.scenes[selected_scene_index]
    let scene_name = if scene.name != "" {
      scene.name
    } else {
      "Scene\{selected_scene_index.to_string()}"
    }
    nodes.push(
      SceneNode3d::new_empty(
        convert_coordinates.scene_conversion_transform(),
        None,
        None,
        name=Some(@ecs.Name::new(scene_name)),
        gltf_scene_index=Some(@gltf.GltfSceneIndex::new(selected_scene_index)),
        gltf_scene_extras=selected_scene_extras,
      ),
    )
    Some(nodes.length() - 1)
  } else {
    None
  }

  if selected_scene_index >= 0 {
    for root_node in doc.scenes[selected_scene_index].nodes {
      walk_node(root_node, scene_root_node_index, false, -1)
    }
  }

  { nodes3d: nodes, gltf_scene_extras: None, ready: true, }
}

///|
fn scene_try_resolve_scene_request(
  asset_server : @asset.AssetServer,
  request : PendingGltfSceneRequest,
) -> (PendingGltfSceneRequest, Scene?) {
  let updated = request

  if updated.doc is None {
    guard @asset.asset_blob_read_bytes(updated.gltf_blob)
      is Some(gltf_blob_bytes) else {
      return (updated, None)
    }
    guard gltf_parse_source(updated.gltf_path, gltf_blob_bytes) is Some(parsed) else {
      return (updated, Some(Scene::new([])))
    }
    updated.doc = Some(parsed.0)
    updated.buffer_bytes = parsed.1
    updated.buffer_blobs.clear()
    for _ in parsed.0.buffers {
      updated.buffer_blobs.push(None)
    }
  }

  guard updated.doc is Some(doc) else { return (updated, Some(Scene::new([]))) }
  match
    scene_try_resolve_request_buffers(
      asset_server,
      updated.gltf_path,
      doc,
      updated.buffer_blobs,
      updated.buffer_bytes,
    ) {
    Pending => (updated, None)
    Fatal => (updated, Some(Scene::new([])))
    Ready(resolved_buffers) =>
      (
        updated,
        Some(
          scene_build_from_gltf(asset_server, updated, doc, resolved_buffers),
        ),
      )
  }
}

///|
fn scene_try_resolve_animation_request(
  asset_server : @asset.AssetServer,
  request : PendingGltfAnimationRequest,
) -> (PendingGltfAnimationRequest, @animation.AnimationClip?) {
  let updated = request
  if !updated.loader_settings.load_animations {
    return (updated, Some(@animation.AnimationClip::new()))
  }

  if updated.doc is None {
    guard @asset.asset_blob_read_bytes(updated.gltf_blob)
      is Some(gltf_blob_bytes) else {
      return (updated, None)
    }
    guard gltf_parse_source(updated.gltf_path, gltf_blob_bytes) is Some(parsed) else {
      return (updated, Some(@animation.AnimationClip::new()))
    }
    updated.doc = Some(parsed.0)
    updated.buffer_bytes = parsed.1
    updated.buffer_blobs.clear()
    for _ in parsed.0.buffers {
      updated.buffer_blobs.push(None)
    }
  }

  guard updated.doc is Some(doc) else {
    return (updated, Some(@animation.AnimationClip::new()))
  }

  match
    scene_try_resolve_request_buffers(
      asset_server,
      updated.gltf_path,
      doc,
      updated.buffer_blobs,
      updated.buffer_bytes,
    ) {
    Pending => (updated, None)
    Fatal => (updated, Some(@animation.AnimationClip::new()))
    Ready(resolved_buffers) =>
      (
        updated,
        Some(
          scene_build_animation_clip_from_gltf(
            updated.animation_index,
            doc,
            resolved_buffers,
          ),
        ),
      )
  }
}

///|
fn scene_try_resolve_mesh_request(
  asset_server : @asset.AssetServer,
  request : PendingGltfMeshRequest,
) -> (PendingGltfMeshRequest, @mesh.Mesh?) {
  let updated = request
  let convert_coordinates = gltf_loader_convert_coordinates(
    updated.loader_settings,
  )

  if updated.doc is None {
    guard @asset.asset_blob_read_bytes(updated.gltf_blob)
      is Some(gltf_blob_bytes) else {
      return (updated, None)
    }
    guard gltf_parse_source(updated.gltf_path, gltf_blob_bytes) is Some(parsed) else {
      return (updated, None)
    }
    updated.doc = Some(parsed.0)
    updated.buffer_bytes = parsed.1
    updated.buffer_blobs.clear()
    for _ in parsed.0.buffers {
      updated.buffer_blobs.push(None)
    }
  }

  guard updated.doc is Some(doc) else { return (updated, None) }
  match
    scene_try_resolve_request_buffers(
      asset_server,
      updated.gltf_path,
      doc,
      updated.buffer_blobs,
      updated.buffer_bytes,
    ) {
    Pending => (updated, None)
    Fatal => (updated, None)
    Ready(resolved_buffers) =>
      (
        updated,
        scene_build_mesh_primitive_from_gltf(
          doc,
          resolved_buffers,
          updated.mesh_index,
          updated.primitive_index,
          convert_coordinates,
        ),
      )
  }
}

///|
fn scene_process_pending_scene_requests(
  world : @ecs.World,
  asset_server : @asset.AssetServer,
) -> Unit {
  let state = scene_gltf_pending_requests_state_ref_or_abort(world)
  let pending = state.modify(fn(value) {
    let pending = value.pending_scene_requests
    value.pending_scene_requests = []
    pending
  })
  let remaining : Array[PendingGltfSceneRequest] = []
  let scene_assets = scene_assets_from_world_mut_or_abort(world)

  for request in pending {
    let (updated_request, resolved_scene) = scene_try_resolve_scene_request(
      asset_server, request,
    )

    if resolved_scene is Some(scene) {
      scene_assets.modify(fn(assets) {
        ignore(assets.set(updated_request.scene_handle, scene))
      })
    } else {
      remaining.push(updated_request)
    }
  }

  state.modify(fn(value) { value.pending_scene_requests = remaining })
}

///|
fn scene_process_pending_animation_requests(
  world : @ecs.World,
  asset_server : @asset.AssetServer,
) -> Unit {
  let state = scene_gltf_pending_requests_state_ref_or_abort(world)
  let pending = state.modify(fn(value) {
    let pending = value.pending_animation_requests
    value.pending_animation_requests = []
    pending
  })
  let remaining : Array[PendingGltfAnimationRequest] = []

  for request in pending {
    let (updated_request, resolved_clip) = scene_try_resolve_animation_request(
      asset_server, request,
    )

    if resolved_clip is Some(clip) {
      @animation.animation_clip_set(updated_request.clip_handle, clip) |> ignore
    } else {
      remaining.push(updated_request)
    }
  }

  state.modify(fn(value) { value.pending_animation_requests = remaining })
}

///|
fn scene_process_pending_mesh_requests(
  world : @ecs.World,
  asset_server : @asset.AssetServer,
) -> Unit {
  let state = scene_gltf_pending_requests_state_ref_or_abort(world)
  let pending = state.modify(fn(value) {
    let pending = value.pending_mesh_requests
    value.pending_mesh_requests = []
    pending
  })
  let remaining : Array[PendingGltfMeshRequest] = []
  let mesh_assets = scene_mesh_assets_from_world_mut_or_abort(world)

  for request in pending {
    let (updated_request, resolved_mesh) = scene_try_resolve_mesh_request(
      asset_server, request,
    )

    if resolved_mesh is Some(mesh) {
      mesh_assets.modify(fn(assets) {
        ignore(assets.set(updated_request.mesh_handle, mesh))
      })
    } else {
      remaining.push(updated_request)
    }
  }

  state.modify(fn(value) { value.pending_mesh_requests = remaining })
}

///|
fn scene_process_pending_requests(
  world : @ecs.World,
  asset_server : @asset.AssetServer,
) -> Unit {
  scene_process_pending_scene_requests(world, asset_server)
  scene_process_pending_animation_requests(world, asset_server)
  scene_process_pending_mesh_requests(world, asset_server)
}
