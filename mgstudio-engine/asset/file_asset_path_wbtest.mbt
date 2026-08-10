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
test "file asset path: explicit root takes precedence over executable path" {
  let current_dir = @env.current_dir().unwrap()
  let executable_path = @path.Path::join(current_dir, "bin/example.exe")
  assert_eq(
    file_asset_base_path_from(Some(current_dir), executable_path.to_string()),
    @path.Path::normalize(current_dir).to_string(),
  )
}

///|
test "file asset path: executable directory is the native fallback" {
  let current_dir = @env.current_dir().unwrap()
  let executable_path = @path.Path::join(current_dir, "bin/example.exe")
  assert_eq(
    file_asset_base_path_from(None, executable_path.to_string()),
    @path.Path::join(current_dir, "bin").normalize().to_string(),
  )
}

///|
test "file asset path: relative source path is joined to the base" {
  assert_eq(
    file_asset_root_path_from("/project", "assets/models"),
    @path.Path::normalize("/project/assets/models").to_string(),
  )
}

///|
test "file asset path: absolute source path bypasses the base" {
  assert_eq(
    file_asset_root_path_from("/project", "/shared/assets"),
    @path.Path::normalize("/shared/assets").to_string(),
  )
}

///|
test "file asset path: invalid explicit root is rejected" {
  assert_false(
    file_asset_explicit_root_is_valid(
      "/__mgstudio_missing_asset_root_for_file_asset_test__",
    ),
  )
}

///|
test "asset plugin stores resolved default and processed roots" {
  let lifecycle_world = @ecs.World::new()
  defer lifecycle_world.close()
  let app = @app.App::new(lifecycle_world).add_plugins(
    AssetPlugin::AssetPlugin(),
  )
  let server = app.world().get_resource(asset_server_resource_key).unwrap()
  assert_eq(
    server.asset_root_path(),
    file_asset_root_path(DEFAULT_ASSET_FILE_PATH),
  )
  assert_eq(
    server.processed_file_path,
    Some(file_asset_root_path(DEFAULT_PROCESSED_ASSET_FILE_PATH)),
  )
}
