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
// Bevy source: `bevy/crates/bevy_asset/src/lib.rs`.
const ASSET_PLUGIN_NAME : String = "mgstudio.asset.AssetPlugin"

///|
pub fn asset_internal_system_set() -> @app.SystemSet {
  @app.system_set("mgstudio.asset.AssetInternalSystems")
}

///|
pub fn asset_tracking_system_set() -> @app.SystemSet {
  @app.system_set("mgstudio.asset.AssetTrackingSystems")
}

///|
pub fn asset_event_system_set() -> @app.SystemSet {
  @app.system_set("mgstudio.asset.AssetEventSystems")
}

///|
pub(all) struct AssetPlugin {
  default_sampler_nearest : Bool
  mode : AssetMode
  file_path : String
  processed_file_path : String
  unapproved_path_mode : UnapprovedPathMode
}

///|
pub fn AssetPlugin::AssetPlugin() -> AssetPlugin {
  {
    default_sampler_nearest: false,
    mode: Unprocessed,
    file_path: DEFAULT_ASSET_FILE_PATH,
    processed_file_path: DEFAULT_PROCESSED_ASSET_FILE_PATH,
    unapproved_path_mode: Forbid,
  }
}

///|
pub fn AssetPlugin::nearest() -> AssetPlugin {
  {
    default_sampler_nearest: true,
    mode: Unprocessed,
    file_path: DEFAULT_ASSET_FILE_PATH,
    processed_file_path: DEFAULT_PROCESSED_ASSET_FILE_PATH,
    unapproved_path_mode: Forbid,
  }
}

///|
pub fn AssetPlugin::with_default_sampler_nearest(
  self : AssetPlugin,
  enabled : Bool,
) -> AssetPlugin {
  {
    default_sampler_nearest: enabled,
    mode: self.mode,
    file_path: self.file_path,
    processed_file_path: self.processed_file_path,
    unapproved_path_mode: self.unapproved_path_mode,
  }
}

///|
pub fn AssetPlugin::with_mode(
  self : AssetPlugin,
  mode : AssetMode,
) -> AssetPlugin {
  { ..self, mode, }
}

///|
pub fn AssetPlugin::with_file_path(
  self : AssetPlugin,
  file_path : String,
) -> AssetPlugin {
  {
    default_sampler_nearest: self.default_sampler_nearest,
    mode: self.mode,
    file_path,
    processed_file_path: self.processed_file_path,
    unapproved_path_mode: self.unapproved_path_mode,
  }
}

///|
pub fn AssetPlugin::with_processed_file_path(
  self : AssetPlugin,
  processed_file_path : String,
) -> AssetPlugin {
  { ..self, processed_file_path, }
}

///|
pub fn AssetPlugin::with_unapproved_path_mode(
  self : AssetPlugin,
  unapproved_path_mode : UnapprovedPathMode,
) -> AssetPlugin {
  { ..self, unapproved_path_mode, }
}

///|
fn asset_plugin_with_server(
  app : @app.App[@ecs.World],
  asset_server : AssetServer,
  file_path : String,
  mode : AssetMode,
  processed_file_path : String,
  unapproved_path_mode : UnapprovedPathMode,
) -> @app.App[@ecs.World] {
  let world = app.world()
  asset_with_world(world, fn() {
    let runtime_assets_dir_override = match
      asset_registered_default_source_dir_override() {
      Some(path) => Some(path)
      None => Some(file_asset_root_path(file_path))
    }
    asset_server.owner_world = Some(world)
    asset_register_builtin_loaders()
    set_runtime_assets_dir_override(runtime_assets_dir_override)
    asset_server.asset_root_path = runtime_assets_dir()
    set_runtime_asset_source_dir_overrides(
      asset_registered_source_dir_entries(),
    )
    set_runtime_asset_source_readers(asset_registered_source_reader_entries())
    asset_server.mode = mode
    asset_server.processed_file_path = Some(
      file_asset_root_path(processed_file_path),
    )
    asset_server.unapproved_path_mode = unapproved_path_mode
  })
  let app = init_asset(
      init_asset(
        init_asset(
          app
          .insert_resource(asset_server)
          .init_resource(fn() { CompressedImageFormats::none() }),
          fn() { LoadedFolder::{ handles: [], } },
        ),
        fn() { Image::new(0, 0, Bytes::from_array([])) },
      ),
      fn() { TextureAtlasLayout::new_empty(@math.UVec2::zero()) },
    )
    .configure_sets(PreUpdate, asset_tracking_system_set(), after=[
      asset_internal_system_set(),
    ])
    .add_pre_update_system_config(
      @app.system(asset_system).in_set(asset_internal_system_set()),
    )
    .add_post_update_system_config(
      @app.system(asset_update_event_messages).in_set(asset_event_system_set()),
    )
  let image_assets_key : @ecs.ResourceKey[Assets[Image]] = assets_resource_key()
  let images = match app.world().get_resource_mut(image_assets_key) {
    Some(images) => images
    None => abort("AssetPlugin must initialize Assets<Image>")
  }
  asset_with_world(world, fn() {
    ignore(
      images.modify(fn(assets) {
        let white = assets.add(
          Image::new(
            1,
            1,
            Bytes::from_array([
              (255).to_byte(),
              (255).to_byte(),
              (255).to_byte(),
              (255).to_byte(),
            ]),
          ),
        )
        let transparent = assets.add(
          Image::new(
            1,
            1,
            Bytes::from_array([
              (255).to_byte(),
              (255).to_byte(),
              (255).to_byte(),
              (0).to_byte(),
            ]),
          ),
        )
        if white.id() != asset_white_texture().id() ||
          transparent.id() != asset_transparent_texture().id() {
          abort("AssetPlugin built-in image handles must be initialized first")
        }
      }),
    )
  })
  app
}

///|
pub fn asset_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  asset_plugin_with_server(
    app,
    asset_server_standalone(),
    DEFAULT_ASSET_FILE_PATH,
    Unprocessed,
    DEFAULT_PROCESSED_ASSET_FILE_PATH,
    Forbid,
  )
}

///|
pub fn asset_plugin_nearest(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  let asset_server = asset_server_standalone()
  asset_server.default_sampler_nearest = true
  asset_plugin_with_server(
    app,
    asset_server,
    DEFAULT_ASSET_FILE_PATH,
    Unprocessed,
    DEFAULT_PROCESSED_ASSET_FILE_PATH,
    Forbid,
  )
}

///|
pub impl @app.Plugin for AssetPlugin with fn name(_self) {
  ASSET_PLUGIN_NAME
}

///|
pub impl @app.Plugin for AssetPlugin with fn build(self, app) {
  let asset_server = asset_server_standalone()
  asset_server.default_sampler_nearest = self.default_sampler_nearest
  asset_plugin_with_server(
    app,
    asset_server,
    self.file_path,
    self.mode,
    self.processed_file_path,
    self.unapproved_path_mode,
  )
}

///|
pub extend AssetPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}
