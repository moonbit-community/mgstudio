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
/// Fully composed source code of a shader module, with all shader defs applied.
/// This mirrors Bevy's `ShaderCacheSource` surface inside `bevy_shader`.
pub(all) enum ShaderCacheSource {
  SpirV(Bytes)
  Wgsl(String)
} derive(Eq, Debug)

///|
/// An id of a cached pipeline, typically representing a unique shader +
/// shader-def combination inside a pipeline cache.
pub type CachedPipelineId = Int

///|
/// Shader cache bookkeeping owned by the `shader` package.
/// `ShaderId` stays generic here because exact `AssetId<Shader>` ownership is
/// still blocked by the current `shader <-> asset` package cycle.
struct ShaderData[ShaderModule, ShaderId] {
  pipelines : @hashset.HashSet[CachedPipelineId]
  processed_shaders : @hashmap.HashMap[Array[ShaderDefVal], ShaderModule]
  resolved_imports : @hashmap.HashMap[ShaderImport, ShaderId]
  dependents : @hashset.HashSet[ShaderId]
}

///|
pub fn[ShaderModule, ShaderId : Hash + Eq] ShaderData::ShaderData() -> ShaderData[
  ShaderModule,
  ShaderId,
] {
  {
    pipelines: HashSet([]),
    processed_shaders: HashMap([]),
    resolved_imports: HashMap([]),
    dependents: HashSet([]),
  }
}

///|
pub fn[ShaderModule, ShaderId] ShaderData::track_pipeline(
  self : ShaderData[ShaderModule, ShaderId],
  pipeline : CachedPipelineId,
) -> Unit {
  self.pipelines.add(pipeline)
}

///|
pub fn[ShaderModule, ShaderId] ShaderData::pipeline_count(
  self : ShaderData[ShaderModule, ShaderId],
) -> Int {
  self.pipelines.length()
}

///|
pub fn[ShaderModule, ShaderId] ShaderData::cache_processed_shader(
  self : ShaderData[ShaderModule, ShaderId],
  shader_defs : Array[ShaderDefVal],
  shader_module : ShaderModule,
) -> Unit {
  self.processed_shaders.set(shader_defs, shader_module)
}

///|
pub fn[ShaderModule, ShaderId] ShaderData::get_processed_shader(
  self : ShaderData[ShaderModule, ShaderId],
  shader_defs : Array[ShaderDefVal],
) -> ShaderModule? {
  self.processed_shaders.get(shader_defs)
}

///|
pub fn[ShaderModule, ShaderId] ShaderData::processed_shader_count(
  self : ShaderData[ShaderModule, ShaderId],
) -> Int {
  self.processed_shaders.length()
}

///|
pub fn[ShaderModule, ShaderId] ShaderData::resolve_import(
  self : ShaderData[ShaderModule, ShaderId],
  shader_import : ShaderImport,
  shader_id : ShaderId,
) -> Unit {
  self.resolved_imports.set(shader_import, shader_id)
}

///|
pub fn[ShaderModule, ShaderId] ShaderData::resolved_import(
  self : ShaderData[ShaderModule, ShaderId],
  shader_import : ShaderImport,
) -> ShaderId? {
  self.resolved_imports.get(shader_import)
}

///|
pub fn[ShaderModule, ShaderId : Hash + Eq] ShaderData::track_dependent(
  self : ShaderData[ShaderModule, ShaderId],
  shader_id : ShaderId,
) -> Unit {
  self.dependents.add(shader_id)
}

///|
pub fn[ShaderModule, ShaderId] ShaderData::dependent_count(
  self : ShaderData[ShaderModule, ShaderId],
) -> Int {
  self.dependents.length()
}

///|
pub(all) suberror ShaderCacheError {
  ShaderNotLoaded(@asset.AssetId[Shader])
  ProcessShaderError(String)
  ShaderImportNotYetAvailable
  CreateShaderModule(String)
}

///|
pub fn ShaderCacheError::message(self : ShaderCacheError) -> String {
  match self {
    ShaderNotLoaded(asset_id) =>
      "Pipeline could not be compiled because the shader was not loaded: \{asset_id.index().to_string()}"
    ProcessShaderError(reason) => reason
    ShaderImportNotYetAvailable => "Shader import not yet available."
    CreateShaderModule(reason) => "Could not create shader module: \{reason}"
  }
}

///|
pub struct ShaderCache[ShaderModule, RenderDevice] {
  device : RenderDevice
  load_module : (RenderDevice, ShaderCacheSource, ValidateShader) -> ShaderModule raise ShaderCacheError
  data : @hashmap.HashMap[Int, ShaderData[ShaderModule, Int]]
  shaders : @hashmap.HashMap[Int, Shader]
  import_path_shaders : @hashmap.HashMap[ShaderImport, @asset.AssetId[Shader]]
  waiting_on_import : @hashmap.HashMap[
    ShaderImport,
    Array[@asset.AssetId[Shader]],
  ]
  composer : @wgsl_compose.Composer
  module_path_to_asset_id : @hashmap.HashMap[
    @wesl.ModulePath,
    @asset.AssetId[Shader],
  ]
}

///|
fn shader_cache_asset_key(asset_id : @asset.AssetId[Shader]) -> Int {
  asset_id.index()
}

///|
fn shader_cache_copy_asset_id_array(
  items : Array[@asset.AssetId[Shader]],
) -> Array[@asset.AssetId[Shader]] {
  let copied : Array[@asset.AssetId[Shader]] = []
  for item in items {
    copied.push(item)
  }
  copied
}

///|
pub(all) struct ShaderResolver {
  module_path_to_asset_id : @hashmap.HashMap[
    @wesl.ModulePath,
    @asset.AssetId[Shader],
  ]
  shaders : @hashmap.HashMap[Int, Shader]
}

///|
fn ShaderResolver::new(
  module_path_to_asset_id : @hashmap.HashMap[
    @wesl.ModulePath,
    @asset.AssetId[Shader],
  ],
  shaders : @hashmap.HashMap[Int, Shader],
) -> ShaderResolver {
  { module_path_to_asset_id, shaders, }
}

///|
pub impl @wesl.Resolver for ShaderResolver with fn resolve_source(self, path) {
  match self.module_path_to_asset_id.get(path) {
    Some(asset_id) =>
      match self.shaders.get(shader_cache_asset_key(asset_id)) {
        Some(shader) =>
          match shader.source {
            Wesl(source) => source
            _ => raise ModuleNotFound(path, "shader import is not a wesl asset")
          }
        None => raise ModuleNotFound(path, "shader import not yet available")
      }
    None => raise ModuleNotFound(path, "shader import not yet available")
  }
}

///|
fn[ShaderModule, RenderDevice] shader_cache_compiled_source(
  cache : ShaderCache[ShaderModule, RenderDevice],
  shader : Shader,
  shader_defs : Array[ShaderDefVal],
) -> ShaderCacheSource raise ShaderCacheError {
  match shader.source {
    SpirV(data) => SpirV(data)
    Wgsl(text) => {
      for shader_import in shader.imports {
        shader_cache_add_import_to_composer(cache, shader_import)
      }
      let defines : Map[String, Bool] = Map([])
      let value_defines = @wgsl_common.bevy_wgsl_value_defines()
      // Bevy supplies this only when `GpuArrayBuffer` selects its uniform
      // fallback for the active RenderDevice. The composer profile value is a
      // standalone test default and must not choose a runtime binding class.
      value_defines.remove("PER_OBJECT_BUFFER_BATCH_SIZE")
      for shader_def in shader_defs {
        match shader_def {
          Bool(name, value) => defines.set(name, value)
          Int(name, value) => value_defines.set(name, Int(value))
          UInt(name, value) => value_defines.set(name, UInt(value))
          String(name, value) => value_defines.set(name, Raw(value))
        }
      }
      for shader_def in shader.shader_defs {
        match shader_def {
          Bool(name, value) => defines.set(name, value)
          Int(name, value) => value_defines.set(name, Int(value))
          UInt(name, value) => value_defines.set(name, UInt(value))
          String(name, value) => value_defines.set(name, Raw(value))
        }
      }
      let options : @wgsl_common.WgslComposeOptions = {
        defines,
        value_defines,
        redirects: [],
        additional_imports: shader.additional_imports,
        immediate_specializations: [],
      }
      let composed = try {
        if shader.path == "" {
          cache.composer.compose_wgsl_source(text, options)
        } else {
          cache.composer.register_source(shader.path, text)
          cache.composer.compose_wgsl_runtime_valid(shader.path, options)
        }
      } catch {
        err => raise ProcessShaderError(err.message())
      }
      Wgsl(composed)
    }
    Glsl(_, _) =>
      raise ProcessShaderError("shader cache does not process glsl modules")
    Wesl(_) =>
      match shader.import_path {
        AssetPath(path) => {
          let module_path = @wesl.ModulePath::from_path(path)
          let resolver = ShaderResolver::new(
            cache.module_path_to_asset_id,
            cache.shaders,
          )
          let features = @wesl.Features::default()
          for shader_def in shader_defs {
            match shader_def {
              Bool(key, value) =>
                features.set_feature(key, @wesl.Feature::from_bool(value))
              Int(_, _) => ()
              UInt(_, _) => ()
              String(_, _) => ()
            }
          }
          let compiler_options = {
            ..@wesl.CompileOptions::default(),
            lower: true,
            features,
          }
          let compiled = @wesl.compile(
            module_path,
            resolver,
            @wesl.EscapeMangler::default(),
            compiler_options,
          ) catch {
            err => {
              let message = err.message()
              if message.contains("shader import not yet available") {
                raise ShaderImportNotYetAvailable
              }
              raise ProcessShaderError(message)
            }
          }
          Wgsl(compiled.to_string())
        }
        Custom(module_path) =>
          raise ProcessShaderError(
            "wesl shader must use an asset import path: \{module_path}",
          )
      }
  }
}

///|
fn[ShaderModule, RenderDevice] shader_cache_add_import_to_composer(
  cache : ShaderCache[ShaderModule, RenderDevice],
  shader_import : ShaderImport,
) -> Unit raise ShaderCacheError {
  let module_name = shader_import.module_name()
  if cache.composer.contains_module(module_name) {
    return
  }
  let import_asset_id = match cache.import_path_shaders.get(shader_import) {
    Some(asset_id) => asset_id
    None => raise ShaderImportNotYetAvailable
  }
  let imported_shader = match
    cache.shaders.get(shader_cache_asset_key(import_asset_id)) {
    Some(shader) => shader
    None => raise ShaderImportNotYetAvailable
  }
  match imported_shader.source {
    Wgsl(_) if imported_shader.path != "" =>
      if cache.composer.registered_source(imported_shader.path) is Some(_) {
        return
      }
    _ => ()
  }
  for dependency in imported_shader.imports {
    shader_cache_add_import_to_composer(cache, dependency)
  }
  match imported_shader.source {
    Wgsl(source) if imported_shader.path != "" =>
      cache.composer.register_source(imported_shader.path, source)
    _ => {
      let descriptor = imported_shader.composable_module_descriptor()
      ignore(
        cache.composer.add_composable_module({
          source: descriptor.source,
          file_path: descriptor.file_path,
          as_name: descriptor.as_name,
          additional_imports: descriptor.additional_imports,
          shader_defs: Map(descriptor.shader_defs.to_array()),
        }) catch {
          err => raise ProcessShaderError(err.message())
        },
      )
    }
  }
}

///|
fn[ShaderModule, RenderDevice] shader_cache_data_or_default(
  cache : ShaderCache[ShaderModule, RenderDevice],
  shader_key : Int,
) -> ShaderData[ShaderModule, Int] {
  match cache.data.get(shader_key) {
    Some(data) => data
    None => ShaderData()
  }
}

///|
fn[ShaderModule, RenderDevice] shader_cache_clear(
  cache : ShaderCache[ShaderModule, RenderDevice],
  asset_id : @asset.AssetId[Shader],
) -> Array[CachedPipelineId] {
  let shaders_to_clear : Array[Int] = [shader_cache_asset_key(asset_id)]
  let pipelines_to_queue : Array[CachedPipelineId] = []
  while shaders_to_clear.length() > 0 {
    let shader_key = shaders_to_clear.pop().unwrap()
    match cache.data.get(shader_key) {
      Some(shader_data) => {
        shader_data.processed_shaders.clear()
        for pipeline_id in shader_data.pipelines.iter() {
          pipelines_to_queue.push(pipeline_id)
        }
        for dependent_key in shader_data.dependents.iter() {
          shaders_to_clear.push(dependent_key)
        }
        cache.data.set(shader_key, shader_data)
      }
      None => ()
    }
    match cache.shaders.get(shader_key) {
      Some(shader) =>
        cache.composer.remove_composable_module(
          shader.import_path.module_name(),
        )
      None => ()
    }
  }
  pipelines_to_queue
}

///|
pub fn[ShaderModule, RenderDevice] ShaderCache::new(
  device : RenderDevice,
  load_module : (RenderDevice, ShaderCacheSource, ValidateShader) -> ShaderModule raise ShaderCacheError,
) -> ShaderCache[ShaderModule, RenderDevice] {
  {
    device,
    load_module,
    data: HashMap([]),
    shaders: HashMap([]),
    import_path_shaders: HashMap([]),
    waiting_on_import: HashMap([]),
    composer: @wgsl_compose.Composer::default(),
    module_path_to_asset_id: HashMap([]),
  }
}

///|
pub fn[ShaderModule, RenderDevice] ShaderCache::contains_shader(
  self : ShaderCache[ShaderModule, RenderDevice],
  asset_id : @asset.AssetId[Shader],
) -> Bool {
  self.shaders.contains(shader_cache_asset_key(asset_id))
}

///|
fn shader_cache_import_paths(shader : Shader) -> Array[ShaderImport] {
  let import_paths = [shader.import_path]
  if shader.path != "" {
    let asset_path = AssetPath(shader.path)
    if !import_paths.contains(asset_path) {
      import_paths.push(asset_path)
    }
  }
  import_paths
}

///|
pub fn[ShaderModule, RenderDevice] ShaderCache::set_shader(
  self : ShaderCache[ShaderModule, RenderDevice],
  asset_id : @asset.AssetId[Shader],
  shader : Shader,
) -> Array[CachedPipelineId] {
  let shader_key = shader_cache_asset_key(asset_id)
  let pipelines_to_queue = shader_cache_clear(self, asset_id)
  for import_path in shader_cache_import_paths(shader) {
    self.import_path_shaders.set(import_path, asset_id)
    match self.waiting_on_import.get(import_path) {
      Some(waiting_shaders) => {
        for waiting_shader in waiting_shaders {
          let waiting_key = shader_cache_asset_key(waiting_shader)
          let waiting_data = shader_cache_data_or_default(self, waiting_key)
          waiting_data.resolve_import(import_path, shader_key)
          self.data.set(waiting_key, waiting_data)

          let import_data = shader_cache_data_or_default(self, shader_key)
          import_data.track_dependent(waiting_key)
          self.data.set(shader_key, import_data)
        }
        ignore(self.waiting_on_import.remove(import_path))
      }
      None => ()
    }
  }

  for shader_import in shader.imports {
    match self.import_path_shaders.get(shader_import) {
      Some(import_asset_id) => {
        let shader_data = shader_cache_data_or_default(self, shader_key)
        let import_key = shader_cache_asset_key(import_asset_id)
        shader_data.resolve_import(shader_import, import_key)
        self.data.set(shader_key, shader_data)

        let import_data = shader_cache_data_or_default(self, import_key)
        import_data.track_dependent(shader_key)
        self.data.set(import_key, import_data)
      }
      None => {
        let waiting_shaders = match self.waiting_on_import.get(shader_import) {
          Some(items) => shader_cache_copy_asset_id_array(items)
          None => []
        }
        waiting_shaders.push(asset_id)
        self.waiting_on_import.set(shader_import, waiting_shaders)
      }
    }
  }

  if shader.source is Wesl(_) {
    match shader.import_path {
      AssetPath(path) =>
        self.module_path_to_asset_id.set(
          @wesl.ModulePath::from_path(path),
          asset_id,
        )
      Custom(_) => ()
    }
  }

  self.shaders.set(shader_key, shader)
  pipelines_to_queue
}

///|
pub fn[ShaderModule, RenderDevice] ShaderCache::get(
  self : ShaderCache[ShaderModule, RenderDevice],
  pipeline : CachedPipelineId,
  asset_id : @asset.AssetId[Shader],
  shader_defs : Array[ShaderDefVal],
) -> ShaderModule raise ShaderCacheError {
  let shader_key = shader_cache_asset_key(asset_id)
  let shader = match self.shaders.get(shader_key) {
    Some(shader) => shader
    None => raise ShaderNotLoaded(asset_id)
  }
  let shader_data = shader_cache_data_or_default(self, shader_key)
  let mut asset_import_count = 0
  for shader_import in shader.imports {
    if shader_import is AssetPath(_) {
      asset_import_count = asset_import_count + 1
    }
  }
  let mut resolved_import_count = 0
  for shader_import in shader_data.resolved_imports.keys() {
    if shader_import is AssetPath(_) {
      resolved_import_count = resolved_import_count + 1
    }
  }
  if asset_import_count != resolved_import_count {
    raise ShaderImportNotYetAvailable
  }

  shader_data.track_pipeline(pipeline)
  match shader_data.get_processed_shader(shader_defs) {
    Some(shader_module) => {
      self.data.set(shader_key, shader_data)
      shader_module
    }
    None => {
      let shader_source = shader_cache_compiled_source(
        self, shader, shader_defs,
      )
      let shader_module = (self.load_module)(
        self.device,
        shader_source,
        shader.validate_shader,
      )
      shader_data.cache_processed_shader(shader_defs, shader_module)
      self.data.set(shader_key, shader_data)
      shader_module
    }
  }
}

///|
pub fn[ShaderModule, RenderDevice] ShaderCache::remove(
  self : ShaderCache[ShaderModule, RenderDevice],
  asset_id : @asset.AssetId[Shader],
) -> Array[CachedPipelineId] {
  let pipelines_to_queue = shader_cache_clear(self, asset_id)
  match self.shaders.get(shader_cache_asset_key(asset_id)) {
    Some(shader) => {
      for import_path in shader_cache_import_paths(shader) {
        self.import_path_shaders.remove(import_path)
      }
      if shader.source is Wesl(_) {
        match shader.import_path {
          AssetPath(path) =>
            ignore(
              self.module_path_to_asset_id.remove(
                @wesl.ModulePath::from_path(path),
              ),
            )
          Custom(_) => ()
        }
      }
    }
    None => ()
  }
  self.shaders.remove(shader_cache_asset_key(asset_id))
  pipelines_to_queue
}

///|
pub extend ShaderCacheSource with Debug::{to_repr}

///|
pub extend ShaderCacheSource with Eq::{not_equal, equal}

///|
pub extend ShaderResolver with @Milky2018/moon_wesl.Resolver::{
  display_name,
  resolve_module,
  resolve_source,
}
