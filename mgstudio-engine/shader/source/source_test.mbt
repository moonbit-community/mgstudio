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
test "embedded shader source is read from embedded asset bytes" {
  clear_embedded_shader_sources()
  load_embedded_shader_source("shader/source/test.wgsl", "fn old() {}")
  @embedded_asset.register_embedded_asset_virtual_bytes(
    "shader/source/test.wgsl",
    @embedded_asset.asset_text_to_bytes("fn new() {}"),
  )

  debug_inspect(
    embedded_shader_source_required("shader/source/test.wgsl"),
    content="\"fn new() {}\"",
  )
  let files = embedded_shader_source_files()
  debug_inspect(files.length(), content="1")
  debug_inspect(files[0].source, content="\"fn new() {}\"")
}

///|
test "embedded shader source clear removes only persistent source handles" {
  clear_embedded_shader_sources()
  load_embedded_shader_source("shader/source/clear.wgsl", "fn keep_asset() {}")
  clear_embedded_shader_sources()

  debug_inspect(embedded_shader_source_files().length(), content="0")
  debug_inspect(
    embedded_shader_source("shader/source/clear.wgsl"),
    content="Some(\"fn keep_asset() {}\")",
  )
}

///|
test "embedded shader source generation changes with registrations" {
  let before = embedded_shader_sources_generation()
  load_embedded_shader_source_with_import_path(
    "shader/source/generation.wgsl",
    "#define_import_path shader_source_test::generation\nfn generation() {}",
    "shader_source_test::generation",
  )
  debug_inspect(embedded_shader_sources_generation() > before, content="true")
}

///|
test "shader source import targets tolerate unresolved conditional WGSL" {
  let targets = shader_source_import_targets(
    (
      #|#import bevy_render::bindless::{sampler, texture}
      #|#import bevy_pbr::{
      #|  pbr_functions,
      #|  mesh_view_bindings::view,
      #|}
      #|#ifdef BINDLESS
      #|let material = materials[slot];
      #|#else
      #|let material = material;
      #|#endif
      #|
    ),
  )
  debug_inspect(
    targets.join("|"),
    content="\"bevy_render::bindless::sampler|bevy_render::bindless::texture|bevy_pbr::pbr_functions|bevy_pbr::mesh_view_bindings::view\"",
  )
}

///|
test "embedded shader composer sources use the root import dependency closure" {
  clear_embedded_shader_sources()
  load_embedded_shader_source(
    "shader/source/closure/root.wgsl",
    (
      #|#import mgstudio_test::used::USED
      #|#import "shader/source/closure/file_import.wgsl"::FILE_USED
      #|fn root() -> f32 { return USED + FILE_USED; }
      #|
    ),
  )
  load_embedded_shader_source_with_import_path(
    "shader/source/closure/used.wgsl",
    (
      #|#define_import_path mgstudio_test::used
      #|const USED: f32 = 1.0;
      #|
    ),
    "mgstudio_test::used",
  )
  load_embedded_shader_source(
    "shader/source/closure/file_import.wgsl",
    (
      #|const FILE_USED: f32 = 2.0;
      #|
    ),
  )
  load_embedded_shader_source_with_import_path(
    "shader/source/closure/unused.wgsl",
    (
      #|#define_import_path mgstudio_test::unused
      #|const UNUSED: f32 = 3.0;
      #|
    ),
    "mgstudio_test::unused",
  )

  let files = embedded_shader_composer_source_files(
    Some("shader/source/closure/root.wgsl"),
  )
  let paths : Array[String] = []
  for file in files {
    paths.push(file.rel_path)
  }
  debug_inspect(
    paths.join("|"),
    content="\"shader/source/closure/root.wgsl|shader/source/closure/used.wgsl|shader/source/closure/file_import.wgsl\"",
  )
}
