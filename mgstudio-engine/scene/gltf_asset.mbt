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
pub struct Gltf {
  scenes : Array[@asset.Handle[Scene]]
  named_scenes : Array[(String, @asset.Handle[Scene])]
  materials : Array[@asset.Handle[@pbr.StandardMaterial]]
  named_materials : Array[(String, @asset.Handle[@pbr.StandardMaterial])]
  default_scene : @asset.Handle[Scene]?
  animations : Array[@asset.Handle[@animation.AnimationClip]]
  named_animations : Array[(String, @asset.Handle[@animation.AnimationClip])]
  source : String?
}

///|
pub impl @asset.Asset for Gltf with fn asset_debug_name() {
  "mgstudio_scene::Gltf"
}

///|
pub impl @asset.Asset for Gltf with fn asset_as_image(_self) {
  None
}

///|
let gltf_asset_resource_keys : @asset.AssetResourceKeys[Gltf] = @asset.register_asset_resource_keys(
  Gltf::asset_debug_name(),
)

///|
pub impl @asset.Asset for Gltf with fn asset_resource_keys() {
  gltf_asset_resource_keys
}

///|
pub fn Gltf::new(
  scenes : Array[@asset.Handle[Scene]],
  named_scenes? : Array[(String, @asset.Handle[Scene])] = [],
  materials? : Array[@asset.Handle[@pbr.StandardMaterial]] = [],
  named_materials? : Array[(String, @asset.Handle[@pbr.StandardMaterial])] = [],
  default_scene : @asset.Handle[Scene]?,
  animations? : Array[@asset.Handle[@animation.AnimationClip]] = [],
  named_animations? : Array[(String, @asset.Handle[@animation.AnimationClip])] = [],
  source? : String? = None,
) -> Gltf {
  {
    scenes,
    named_scenes,
    materials,
    named_materials,
    default_scene,
    animations,
    named_animations,
    source,
  }
}

///|
fn gltf_asset_default() -> Gltf {
  {
    scenes: [],
    named_scenes: [],
    materials: [],
    named_materials: [],
    default_scene: None,
    animations: [],
    named_animations: [],
    source: None,
  }
}

///|
fn scene_gltf_scene_asset_path(
  root_path : @asset.AssetPath,
  scene_index : Int,
) -> String {
  @asset.asset_format_path(
    root_path.with_label(Some("Scene\{scene_index.to_string()}")),
  )
}

///|
fn scene_load_gltf_root_asset(
  asset_server : @asset.AssetServer,
  path : @asset.AssetPath,
  bytes : Bytes,
) -> Gltf {
  let root_path = path.with_label(None)
  let formatted_path = @asset.asset_format_path(root_path)
  let loader_settings = asset_server.gltf_loader_settings_for_asset_path(
    formatted_path,
  )
  let parsed = match gltf_parse_source(formatted_path, bytes) {
    Some(parsed) => parsed
    None => abort("Failed to parse glTF asset \{formatted_path}")
  }
  let (doc, buffer_bytes) = parsed
  let resolved_buffer_bytes : Array[Bytes] = []
  for maybe_bytes in buffer_bytes {
    resolved_buffer_bytes.push(
      match maybe_bytes {
        Some(blob) => blob
        None => Bytes::from_array([])
      },
    )
  }
  let scenes : Array[@asset.Handle[Scene]] = []
  let named_scenes : Array[(String, @asset.Handle[Scene])] = []
  let materials : Array[@asset.Handle[@pbr.StandardMaterial]] = []
  let named_materials : Array[(String, @asset.Handle[@pbr.StandardMaterial])] = []
  let animations : Array[@asset.Handle[@animation.AnimationClip]] = []
  let named_animations : Array[
    (String, @asset.Handle[@animation.AnimationClip]),
  ] = []
  for scene_index in 0..<doc.scenes.length() {
    let scene_handle = scene_load_gltf_scene(
      asset_server,
      scene_gltf_scene_asset_path(root_path, scene_index),
    )
    scenes.push(scene_handle)
    let scene_name = doc.scenes[scene_index].name
    if scene_name != "" {
      named_scenes.push((scene_name, scene_handle))
    }
  }
  if gltf_loader_should_load_materials(loader_settings) {
    let image_cache : Array[@asset.Handle[@asset.Image]?] = []
    for _ in doc.images {
      image_cache.push(None)
    }
    let material_cache : Array[@pbr.MeshMaterial3dTyped[@pbr.StandardMaterial]?] = []
    for _ in doc.materials {
      material_cache.push(None)
    }
    for material_index, material_def in doc.materials {
      guard scene_build_material_component(
          asset_server, formatted_path, doc, resolved_buffer_bytes, loader_settings,
          false, material_index, material_cache, image_cache,
        )
        is Some(component) else {
        continue
      }
      let handle = component.handle()
      materials.push(handle)
      if material_def.name != "" {
        named_materials.push((material_def.name, handle))
      }
    }
  }
  let default_scene = if scenes.length() == 0 {
    None
  } else {
    let scene_index = gltf_select_scene_index(doc, doc.default_scene)
    Some(scenes[scene_index])
  }
  for animation_index, animation in doc.animations {
    let handle = scene_load_gltf_animation(
      asset_server,
      @asset.asset_format_path(
        root_path.with_label(Some("Animation\{animation_index.to_string()}")),
      ),
    )
    animations.push(handle)
    if animation.name != "" {
      named_animations.push((animation.name, handle))
    }
  }
  @gltf_loader_extensions.gltf_extension_notify_animations_collected(
    @asset.asset_format_path(root_path),
    animations,
    named_animations,
    gltf_collect_animation_root_indices(doc),
  )
  let source = if loader_settings.include_source {
    match gltf_parse_glb(bytes) {
      Some(parsed_glb) => Some(parsed_glb.0)
      None => Some(bytes_text(bytes))
    }
  } else {
    None
  }
  Gltf::new(
    scenes,
    named_scenes~,
    materials~,
    named_materials~,
    default_scene,
    animations~,
    named_animations~,
    source~,
  )
}

///|
pub extend Gltf with @Milky2018/mgstudio/asset.Asset::{
  asset_as_image,
  asset_resource_keys,
  asset_debug_name,
}
