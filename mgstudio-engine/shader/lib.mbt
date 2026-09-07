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
/// Shader asset API boundary aligned with Bevy's `bevy_shader` crate.
/// Runtime ownership lives in `Milky2018/mgstudio/shader`.

///|
pub(all) struct Shader {
  path : String
  source : Source
  import_path : ShaderImport
  imports : Array[ShaderImport]
  additional_imports : Array[@wgsl_common.ImportDefinition]
  shader_defs : Array[ShaderDefVal]
  file_dependencies : Array[@asset.Handle[Shader]]
  validate_shader : ValidateShader
}

///|
pub impl @asset.Asset for Shader with fn asset_debug_name() {
  "mgstudio_shader::Shader"
}

///|
pub impl @asset.Asset for Shader with fn asset_as_image(_self) {
  None
}

///|
let shader_asset_resource_keys : @asset.AssetResourceKeys[Shader] = @asset.register_asset_resource_keys(
  Shader::asset_debug_name(),
)

///|
pub impl @asset.Asset for Shader with fn asset_resource_keys() {
  shader_asset_resource_keys
}

///|
fn trim_trailing_semicolons(text : String) -> String {
  let mut out = text.trim().to_owned()
  while out.length() > 0 && out.code_unit_at(out.length() - 1).to_int() == 59 { // ';'
    out = out[:out.length() - 1].to_owned().trim().to_owned()
  }
  out
}

///|
fn shader_import_from_raw(raw_import : String) -> ShaderImport {
  let trimmed = trim_trailing_semicolons(raw_import)
  if trimmed.length() >= 2 && trimmed.code_unit_at(0).to_int() == 34 { // '"'
    let mut closing_quote = -1
    for i in 1..<trimmed.length() {
      if trimmed.code_unit_at(i).to_int() == 34 {
        closing_quote = i
        break
      }
    }
    if closing_quote > 0 {
      let tail = trimmed[closing_quote + 1:].trim().to_owned()
      if tail == "" || tail.has_prefix("::") {
        return AssetPath(trimmed[1:closing_quote].to_owned())
      }
    }
  }
  Custom(trimmed)
}

///|
fn preprocess_shader_imports(
  source : String,
  path : String,
) -> (ShaderImport, Array[ShaderImport]) {
  let metadata = @wgsl_common.get_preprocessor_metadata(source) catch {
    _ => return preprocess_shader_import_directives(source, path)
  }
  let shader_import_path = match
    @wgsl_common.wgsl_source_define_import_path(source) {
    Some(module_path) => ShaderImport::Custom(module_path)
    None => AssetPath(path)
  }
  let shader_imports : Array[ShaderImport] = []
  for import_definition in metadata.imports {
    shader_imports.push(
      shader_import_from_raw(import_definition.definition.import_path),
    )
  }
  (shader_import_path, shader_imports)
}

///|
fn shader_import_module_for_target(
  target : String,
  module_paths : @hashmap.HashMap[String, String],
) -> String? {
  let mut resolved : String? = None
  for entry in module_paths.iter() {
    let module_path = entry.0
    if target == module_path || target.has_prefix("\{module_path}::") {
      match resolved {
        Some(previous) if previous.length() >= module_path.length() => ()
        _ => resolved = Some(module_path)
      }
    }
  }
  resolved
}

///|
fn preprocess_shader_import_directives(
  source : String,
  path : String,
) -> (ShaderImport, Array[ShaderImport]) {
  let shader_import_path = match
    @wgsl_common.wgsl_source_define_import_path(source) {
    Some(module_path) => ShaderImport::Custom(module_path)
    None => AssetPath(path)
  }
  let module_paths = @shader_source.copy_embedded_shader_import_module_paths()
  let shader_imports : Array[ShaderImport] = []
  for target in @shader_source.shader_source_import_targets(source) {
    let shader_import = if target.has_prefix("\"") {
      Some(shader_import_from_raw(target))
    } else {
      match shader_import_module_for_target(target, module_paths) {
        Some(module_path) => Some(Custom(module_path))
        None => None
      }
    }
    if shader_import is Some(value) && !shader_imports.contains(value) {
      shader_imports.push(value)
    }
  }
  (shader_import_path, shader_imports)
}

///|
fn shader_drop_extension(path : String) -> String {
  let mut last_slash = -1
  let mut last_dot = -1
  for i in 0..<path.length() {
    let code = path.code_unit_at(i).to_int()
    if code == 47 { // '/'
      last_slash = i
      last_dot = -1
    } else if code == 46 { // '.'
      last_dot = i
    }
  }
  if last_dot > last_slash {
    path[:last_dot].to_owned()
  } else {
    path
  }
}

///|
fn shader_wesl_asset_import_path(path : String) -> String {
  let normalized = shader_drop_extension(path.replace_all(old="\\", new="/"))
  if normalized == "" {
    abort("wesl shader path cannot be empty")
  }
  if normalized.has_prefix("/") {
    normalized
  } else {
    "/\{normalized}"
  }
}

///|
pub fn Shader::new(source : String) -> Shader {
  Shader::from_wgsl(source, "")
}

///|
pub fn Shader::from_wgsl(source : String, path : String) -> Shader {
  let (import_path, imports) = preprocess_shader_imports(source, path)
  {
    path,
    imports,
    import_path,
    source: Wgsl(source),
    additional_imports: [],
    shader_defs: [],
    file_dependencies: [],
    validate_shader: Disabled,
  }
}

///|
pub fn Shader::from_wgsl_with_defs(
  source : String,
  path : String,
  shader_defs : Array[ShaderDefVal],
) -> Shader {
  let shader = Shader::from_wgsl(source, path)
  { ..shader, shader_defs, }
}

///|
pub fn Shader::from_wesl(source : String, path : String) -> Shader {
  let (import_path, imports) = preprocess_shader_imports(source, path)
  match import_path {
    AssetPath(_) => ()
    Custom(module_path) =>
      abort(
        "wesl shaders only support asset-backed import paths: \{module_path}",
      )
  }
  {
    path,
    imports,
    import_path: AssetPath(shader_wesl_asset_import_path(path)),
    source: Wesl(source),
    additional_imports: [],
    shader_defs: [],
    file_dependencies: [],
    validate_shader: Disabled,
  }
}

///|
pub fn Shader::from_glsl(
  source : String,
  stage : ShaderStage,
  path : String,
) -> Shader {
  let (import_path, imports) = preprocess_shader_imports(source, path)
  {
    path,
    imports,
    import_path,
    source: Glsl(source, stage),
    additional_imports: [],
    shader_defs: [],
    file_dependencies: [],
    validate_shader: Disabled,
  }
}

///|
pub fn Shader::from_spirv(source : Bytes, path : String) -> Shader {
  {
    path,
    imports: [],
    import_path: AssetPath(path),
    source: SpirV(source),
    additional_imports: [],
    shader_defs: [],
    file_dependencies: [],
    validate_shader: Disabled,
  }
}

///|
pub fn shader_from_source(source : String) -> Shader {
  Shader::new(source)
}

///|
pub extend Shader with @Milky2018/mgstudio/asset.Asset::{
  asset_as_image,
  asset_resource_keys,
  asset_debug_name,
}
