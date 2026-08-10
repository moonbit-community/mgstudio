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
// Bevy source: `bevy/crates/bevy_asset/src/io/file/mod.rs`.

///|
const DEFAULT_ASSET_FILE_PATH : String = "assets"

///|
const DEFAULT_PROCESSED_ASSET_FILE_PATH : String = "imported_assets/Default"

///|
extern "c" fn file_asset_executable_path_ffi() -> Bytes = "mgstudio_asset_executable_path"

///|
fn normalized_absolute_path(path : String) -> String {
  @path.Path::resolve(@path.Path::normalize(path)).to_string()
}

///|
fn file_asset_base_path_from(
  explicit_root : String?,
  executable_path : String,
) -> String {
  match explicit_root {
    Some(root) if root.trim().to_owned() != "" =>
      normalized_absolute_path(root.trim().to_owned())
    _ =>
      @path.Path::normalize(executable_path).dirname().normalize().to_string()
  }
}

///|
fn file_asset_explicit_root_is_valid(path : String) -> Bool {
  @fs.is_dir(path) catch {
    _ => false
  }
}

///|
/// Returns the filesystem base path used by the default file asset source.
///
/// `MGSTUDIO_ASSET_ROOT` overrides the native executable directory. Relative
/// override values are resolved before use.
pub fn file_asset_base_path() -> String {
  let explicit_root = @env.get_env_var("MGSTUDIO_ASSET_ROOT")
  let executable_path = @utf8.decode_lossy(file_asset_executable_path_ffi())
  if explicit_root is Some(root) && root.trim().to_owned() != "" {
    let resolved = file_asset_base_path_from(explicit_root, executable_path)
    if !file_asset_explicit_root_is_valid(resolved) {
      abort(
        "MGSTUDIO_ASSET_ROOT does not exist or is not a directory: \{resolved}",
      )
    }
    return resolved
  }
  if executable_path == "" {
    abort("Failed to determine the native executable path for asset loading")
  }
  file_asset_base_path_from(None, executable_path)
}

///|
fn file_asset_root_path_from(base_path : String, file_path : String) -> String {
  let normalized = @path.Path::normalize(file_path)
  if normalized.is_absolute() {
    normalized.to_string()
  } else {
    @path.Path::join(base_path, normalized).normalize().to_string()
  }
}

///|
/// Resolves an asset source path against `file_asset_base_path()`.
/// Absolute paths are returned unchanged apart from normalization.
pub fn file_asset_root_path(file_path : String) -> String {
  file_asset_root_path_from(file_asset_base_path(), file_path)
}
