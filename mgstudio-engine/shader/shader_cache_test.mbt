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
test "shader cache data preserves shader-def sequence as cache key" {
  let data : ShaderData[String, Int] = ShaderData()
  let ab = [@shader.shader_def("A"), UInt("MODE", 2U)]
  let ba = [@shader.ShaderDefVal::UInt("MODE", 2U), @shader.shader_def("A")]
  let abb = [@shader.shader_def("A"), UInt("MODE", 2U), @shader.shader_def("A")]
  data.cache_processed_shader(ab, "module-ab")

  debug_inspect(data.processed_shader_count(), content="1")
  debug_inspect(data.get_processed_shader(ab), content="Some(\"module-ab\")")
  debug_inspect(data.get_processed_shader(ba), content="None")
  debug_inspect(data.get_processed_shader(abb), content="None")
}

///|
test "shader cache data tracks pipelines imports and dependents" {
  let data : ShaderData[String, String] = ShaderData()
  data.track_pipeline(3)
  data.track_pipeline(3)
  data.track_pipeline(8)
  data.resolve_import(Custom("bevy_render::view"), "shader-view")
  data.track_dependent("shader-a")
  data.track_dependent("shader-a")
  data.track_dependent("shader-b")

  debug_inspect(data.pipeline_count(), content="2")
  debug_inspect(
    data.resolved_import(Custom("bevy_render::view")),
    content="Some(\"shader-view\")",
  )
  debug_inspect(data.dependent_count(), content="2")
}

///|
test "shader cache source keeps fully composed source variants" {
  debug_inspect(
    @shader.ShaderCacheSource::Wgsl("fn main() {}"),
    content="Wgsl(\"fn main() {}\")",
  )
  debug_inspect(
    @shader.ShaderCacheSource::SpirV(@utf8.encode("SPV")),
    content="SpirV(<Bytes: [0x53, 0x50, 0x56]>)",
  )
}

///|
fn shader_cache_dummy_load_module(
  _device : Int,
  source : @shader.ShaderCacheSource,
  _validate : @shader.ValidateShader,
) -> String raise @shader.ShaderCacheError {
  match source {
    Wgsl(text) =>
      if text == "" {
        raise CreateShaderModule("empty WGSL source in shader cache test")
      } else {
        text
      }
    SpirV(_) => "spirv"
  }
}

///|
fn shader_cache_test_wesl_shader(
  path : String,
  source : String,
) -> @shader.Shader {
  @shader.Shader::from_wesl(source, path)
}

///|
fn shader_cache_test_shader(
  import_path : @shader.ShaderImport,
  imports : Array[@shader.ShaderImport],
) -> @shader.Shader {
  {
    path: import_path.module_name(),
    source: Wgsl("fn main() {}"),
    import_path,
    imports,
    additional_imports: [],
    shader_defs: [],
    file_dependencies: [],
    validate_shader: Disabled,
  }
}

///|
test "shader cache lifecycle tracks waiting imports and dependent invalidation" {
  let cache : @shader.ShaderCache[String, Int] = @shader.ShaderCache::new(
    0, shader_cache_dummy_load_module,
  )
  let base_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(1)
  let child_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(2)

  ignore(
    cache.set_shader(
      child_id,
      shader_cache_test_shader(Custom("test::child"), [Custom("test::base")]),
    ),
  )
  let child_data_before = match cache.data.get(child_id.index()) {
    Some(data) => data
    None => ShaderData()
  }
  child_data_before.track_pipeline(7)
  cache.data.set(child_id.index(), child_data_before)

  debug_inspect(cache.contains_shader(child_id), content="true")
  debug_inspect(
    cache.waiting_on_import.contains(Custom("test::base")),
    content="true",
  )

  ignore(
    cache.set_shader(
      base_id,
      shader_cache_test_shader(Custom("test::base"), []),
    ),
  )

  let child_data_after = match cache.data.get(child_id.index()) {
    Some(data) => data
    None => abort("expected child shader data after import resolution")
  }
  debug_inspect(
    child_data_after.resolved_import(Custom("test::base")),
    content="Some(1)",
  )
  debug_inspect(
    cache.waiting_on_import.contains(Custom("test::base")),
    content="false",
  )

  let invalidated = cache.remove(base_id)
  debug_inspect(invalidated.length(), content="1")
  debug_inspect(invalidated[0], content="7")
  debug_inspect(cache.contains_shader(base_id), content="false")
}

///|
test "shader cache composes custom WGSL imports from Shader assets" {
  let cache : @shader.ShaderCache[String, Int] = @shader.ShaderCache::new(
    0, shader_cache_dummy_load_module,
  )
  let library_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(21)
  let root_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(22)
  ignore(
    cache.set_shader(
      library_id,
      @shader.Shader::from_wgsl(
        "#define_import_path test::math\nfn answer() -> f32 { return 42.0; }\n",
        "shaders/math.wgsl",
      ),
    ),
  )
  ignore(
    cache.set_shader(
      root_id,
      @shader.Shader::from_wgsl(
        "#import test::math::answer\n@fragment fn fragment() -> @location(0) vec4<f32> { return vec4(answer()); }\n",
        "shaders/root.wgsl",
      ),
    ),
  )

  let compiled = try! cache.get(root_id.index(), root_id, [])

  debug_inspect(compiled.contains("return 42f"), content="true")
  debug_inspect(compiled.contains("#import"), content="false")
}

///|
test "shader cache resolves quoted imports through an asset-path alias" {
  let cache : @shader.ShaderCache[String, Int] = @shader.ShaderCache::new(
    0, shader_cache_dummy_load_module,
  )
  let library_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(31)
  let root_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(32)
  ignore(
    cache.set_shader(
      library_id,
      @shader.Shader::from_wgsl(
        "#define_import_path test::asset_alias\nfn answer() -> f32 { return 42.0; }\n",
        "shaders/asset_alias.wgsl",
      ),
    ),
  )
  ignore(
    cache.set_shader(
      root_id,
      @shader.Shader::from_wgsl(
        "#import \"shaders/asset_alias.wgsl\"::answer\n@fragment fn fragment() -> @location(0) vec4<f32> { return vec4(answer()); }\n",
        "shaders/asset_alias_root.wgsl",
      ),
    ),
  )
  let compiled = try! cache.get(root_id.index(), root_id, [])
  debug_inspect(compiled.contains("return 42f"), content="true")
}

///|
test "shader cache applies pipeline defs inside imported conditional modules" {
  let cache : @shader.ShaderCache[String, Int] = @shader.ShaderCache::new(
    0, shader_cache_dummy_load_module,
  )
  let library_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(23)
  let root_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(24)
  ignore(
    cache.set_shader(
      library_id,
      @shader.Shader::from_wgsl(
        (
          #|#define_import_path test::conditional
          #|fn answer() -> f32 {
          #|#ifdef OUTER
          #|#ifdef LEFT
          #|  return 1.0;
          #|#else   // LEFT
          #|  return 2.0;
          #|#endif  // LEFT
          #|#else   // OUTER
          #|  return 3.0;
          #|#endif  // OUTER
          #|}
          #|
        ),
        "shaders/conditional.wgsl",
      ),
    ),
  )
  ignore(
    cache.set_shader(
      root_id,
      @shader.Shader::from_wgsl(
        (
          #|#import test::conditional::answer
          #|@fragment fn fragment() -> @location(0) vec4<f32> {
          #|  return vec4(answer());
          #|}
          #|
        ),
        "shaders/conditional_root.wgsl",
      ),
    ),
  )

  let compiled = try! cache.get(root_id.index(), root_id, [
    @shader.shader_def("OUTER"),
    @shader.shader_def("LEFT"),
  ])
  debug_inspect(compiled.contains("return 1f"), content="true")
  debug_inspect(compiled.contains("return 2f"), content="false")
  debug_inspect(compiled.contains("return 3f"), content="false")
}

///|
test "shader cache leaves runtime buffer binding mode to pipeline shader defs" {
  let storage_cache : @shader.ShaderCache[String, Int] = @shader.ShaderCache::new(
    0, shader_cache_dummy_load_module,
  )
  let storage_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(31)
  ignore(
    storage_cache.set_shader(
      storage_id,
      @shader.Shader::from_wgsl(
        (
          #|#ifdef PER_OBJECT_BUFFER_BATCH_SIZE
          #|var<uniform> mesh: array<u32, #{PER_OBJECT_BUFFER_BATCH_SIZE}u>;
          #|#else
          #|var<storage> mesh: array<u32>;
          #|#endif
          #|
        ),
        "shaders/runtime_buffer_mode.wgsl",
      ),
    ),
  )
  let storage_source = try! storage_cache.get(storage_id.index(), storage_id, [])
  debug_inspect(storage_source.contains("var<storage> mesh"), content="true")
  debug_inspect(storage_source.contains("var<uniform> mesh"), content="false")

  let uniform_cache : @shader.ShaderCache[String, Int] = @shader.ShaderCache::new(
    0, shader_cache_dummy_load_module,
  )
  let uniform_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(32)
  ignore(
    uniform_cache.set_shader(
      uniform_id,
      @shader.Shader::from_wgsl(
        (
          #|#ifdef PER_OBJECT_BUFFER_BATCH_SIZE
          #|var<uniform> mesh: array<u32, #{PER_OBJECT_BUFFER_BATCH_SIZE}u>;
          #|#else
          #|var<storage> mesh: array<u32>;
          #|#endif
          #|
        ),
        "shaders/runtime_buffer_mode.wgsl",
      ),
    ),
  )
  let uniform_source = try! uniform_cache.get(uniform_id.index(), uniform_id, [
    UInt("PER_OBJECT_BUFFER_BATCH_SIZE", 4U),
  ])
  debug_inspect(uniform_source.contains("var<uniform> mesh"), content="true")
  debug_inspect(uniform_source.contains("var<storage> mesh"), content="false")
}

///|
test "shader cache compiles wesl through loaded shader assets and bool defs" {
  let cache : @shader.ShaderCache[String, Int] = @shader.ShaderCache::new(
    0, shader_cache_dummy_load_module,
  )
  let util_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(1)
  let root_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(2)

  ignore(
    cache.set_shader(
      util_id,
      shader_cache_test_wesl_shader(
        "shaders/util.wesl", "fn make_toggle() -> f32 {\n  @if(PARTY_MODE) {\n    return 42.0;\n  } @else {\n    return 7.0;\n  }\n}\n",
      ),
    ),
  )
  ignore(
    cache.set_shader(
      root_id,
      shader_cache_test_wesl_shader(
        "shaders/custom_material.wesl", "import super::util::make_toggle;\n@fragment\nfn fragment() -> f32 {\n  return make_toggle();\n}\n",
      ),
    ),
  )

  let compiled = try! cache.get(root_id.index(), root_id, [
    @shader.shader_def("PARTY_MODE"),
  ])

  debug_inspect(compiled.contains("42.0"), content="true")
  debug_inspect(compiled.contains("7.0"), content="false")
  debug_inspect(
    compiled.contains("package_shaders_util__1make_toggle"),
    content="true",
  )
}

///|
test "shader cache wesl resolver requires imported modules to be loaded as shader assets" {
  let cache : @shader.ShaderCache[String, Int] = @shader.ShaderCache::new(
    0, shader_cache_dummy_load_module,
  )
  let root_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(7)

  ignore(
    cache.set_shader(
      root_id,
      shader_cache_test_wesl_shader(
        "shaders/custom_material.wesl", "import super::util::make_toggle;\n@fragment\nfn fragment() -> f32 {\n  return make_toggle();\n}\n",
      ),
    ),
  )

  let mut import_failed = false
  ignore(cache.get(root_id.index(), root_id, [])) catch {
    ShaderImportNotYetAvailable => import_failed = true
    _ => fail("expected resolver-backed wesl import failure")
  }
  debug_inspect(import_failed, content="true")
}

///|
test "shader cache ignores non-bool defs when compiling wesl condcomp" {
  let cache : @shader.ShaderCache[String, Int] = @shader.ShaderCache::new(
    0, shader_cache_dummy_load_module,
  )
  let util_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(11)
  let root_id : @asset.AssetId[@shader.Shader] = @asset.AssetId::new(12)

  ignore(
    cache.set_shader(
      util_id,
      shader_cache_test_wesl_shader(
        "shaders/util.wesl", "fn make_toggle() -> f32 {\n  @if(PARTY_MODE) {\n    return 42.0;\n  } @else {\n    return 7.0;\n  }\n}\n",
      ),
    ),
  )
  ignore(
    cache.set_shader(
      root_id,
      shader_cache_test_wesl_shader(
        "shaders/custom_material.wesl", "import super::util::make_toggle;\n@fragment\nfn fragment() -> f32 {\n  return make_toggle();\n}\n",
      ),
    ),
  )

  let compiled = try! cache.get(root_id.index(), root_id, [
    UInt("PARTY_MODE", 1U),
  ])

  debug_inspect(compiled.contains("42.0"), content="false")
  debug_inspect(compiled.contains("7.0"), content="true")
}

///|
test "shader cache error messages match lifecycle surface" {
  debug_inspect(
    @shader.ShaderCacheError::ShaderImportNotYetAvailable.message(),
    content="\"Shader import not yet available.\"",
  )
  debug_inspect(
    @shader.ShaderCacheError::CreateShaderModule("bad pipeline").message(),
    content="\"Could not create shader module: bad pipeline\"",
  )
}
