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
test "shader runtime: requests only the root shader import closure" {
  let root_path = "shader/tests/runtime_lazy/root.wgsl"
  let dependency_path = "shader/tests/runtime_lazy/dependency.wgsl"
  let unrelated_path = "shader/tests/runtime_lazy/unrelated.wgsl"
  let dependency_source =
    #|#define_import_path runtime_lazy_dependency
    #|const DEPENDENCY_VALUE: f32 = 1.0;
    #|
    #|
  let unrelated_source =
    #|#define_import_path runtime_lazy_unrelated
    #|const UNRELATED_VALUE: f32 = 2.0;
    #|
    #|
  let root_source =
    #|#import runtime_lazy_dependency::DEPENDENCY_VALUE
    #|fn root_value() -> f32 {
    #|  return DEPENDENCY_VALUE;
    #|}
    #|
    #|
  @shader_source.load_embedded_shader_source_with_import_path(
    dependency_path, dependency_source, "runtime_lazy_dependency",
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    unrelated_path, unrelated_source, "runtime_lazy_unrelated",
  )
  @shader_source.load_embedded_shader_source(root_path, root_source)

  let lifecycle_world = @ecs.World::new()
  let mut app = @app.App::new(lifecycle_world)
    .add_plugins(@asset.AssetPlugin::AssetPlugin())
    .add_plugins(ShaderPlugin::ShaderPlugin())
    .finish()
  defer app.shutdown() |> ignore

  let mut compiled : String? = None
  for _ in 0..<120 {
    compiled = shader_runtime_compile_source(app.world(), root_path, []) catch {
      err => abort(err.message())
    }
    if compiled is Some(_) {
      break
    }
    app = app.update()
  }

  inspect(compiled is Some(_), content="true")
  let paths = shader_asset_paths_or_abort(app.world())
  inspect(
    paths.find(@asset.asset_canonical_path(dependency_path)) is Some(_),
    content="true",
  )
  inspect(
    paths.find(@asset.asset_canonical_path(unrelated_path)) is None,
    content="true",
  )
}

///|
test "shader runtime: compiles a loaded shader through its stable handle" {
  let path = "shader/tests/runtime_handle/root.wgsl"
  let source =
    #|fn handle_value() -> f32 {
    #|  return 1.0;
    #|}
    #|
  @shader_source.load_embedded_shader_source(path, source)
  let lifecycle_world = @ecs.World::new()
  let mut app = @app.App::new(lifecycle_world)
    .add_plugins(@asset.AssetPlugin::AssetPlugin())
    .add_plugins(ShaderPlugin::ShaderPlugin())
    .finish()
  defer app.shutdown() |> ignore
  let asset_server = app
    .world()
    .get_resource(@asset.AssetServer::resource())
    .unwrap()
  let handle : @asset.Handle[Shader] = @asset.asset_with_world(app.world(), fn() {
    asset_server.load(path)
  })
  let mut compiled : String? = None
  for _ in 0..<6 {
    compiled = shader_runtime_compile_handle(app.world(), handle, path, []) catch {
      err => abort(err.message())
    }
    if compiled is Some(_) {
      break
    }
    app = app.update()
  }
  let assets_key : @ecs.ResourceKey[@asset.Assets[Shader]] = @asset.assets_resource_key()
  let assets = app.world().get_resource(assets_key).unwrap()
  inspect(assets.contains(handle), content="true")
  inspect(asset_server.load_state(handle) == Loaded, content="true")
  inspect(compiled is Some(_), content="true")
}
