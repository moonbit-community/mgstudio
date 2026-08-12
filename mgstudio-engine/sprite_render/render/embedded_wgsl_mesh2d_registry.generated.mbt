// Auto-generated registry wiring. Do not edit manually.

///|
fn register_embedded_mesh2d_wgsl_sources_generated() -> Unit {
  @shader_source.load_embedded_shader_source(
    "sprite_render/mesh2d/color_material.wgsl", mesh2d_color_material_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "sprite_render/mesh2d/color_material.wgsl",
    @asset.asset_text_to_bytes(mesh2d_color_material_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "sprite_render/mesh2d/mesh2d_bindings.wgsl", mesh2d_bindings_wgsl_source, "bevy_sprite::mesh2d_bindings",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "sprite_render/mesh2d/mesh2d_bindings.wgsl",
    @asset.asset_text_to_bytes(mesh2d_bindings_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "sprite_render/mesh2d/mesh2d_functions.wgsl", mesh2d_functions_wgsl_source, "bevy_sprite::mesh2d_functions",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "sprite_render/mesh2d/mesh2d_functions.wgsl",
    @asset.asset_text_to_bytes(mesh2d_functions_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "sprite_render/mesh2d/mesh2d_types.wgsl", mesh2d_types_wgsl_source, "bevy_sprite::mesh2d_types",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "sprite_render/mesh2d/mesh2d_types.wgsl",
    @asset.asset_text_to_bytes(mesh2d_types_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "sprite_render/mesh2d/mesh2d_vertex_output.wgsl", mesh2d_vertex_output_wgsl_source,
    "bevy_sprite::mesh2d_vertex_output",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "sprite_render/mesh2d/mesh2d_vertex_output.wgsl",
    @asset.asset_text_to_bytes(mesh2d_vertex_output_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "sprite_render/mesh2d/mesh2d_view_bindings.wgsl", mesh2d_view_bindings_wgsl_source,
    "bevy_sprite::mesh2d_view_bindings",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "sprite_render/mesh2d/mesh2d_view_bindings.wgsl",
    @asset.asset_text_to_bytes(mesh2d_view_bindings_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "sprite_render/mesh2d/mesh2d_view_types.wgsl", mesh2d_view_types_wgsl_source,
    "bevy_sprite::mesh2d_view_types",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "sprite_render/mesh2d/mesh2d_view_types.wgsl",
    @asset.asset_text_to_bytes(mesh2d_view_types_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "sprite_render/mesh2d/mesh2d.wgsl", mesh2d_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "sprite_render/mesh2d/mesh2d.wgsl",
    @asset.asset_text_to_bytes(mesh2d_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "sprite_render/mesh2d/wireframe2d.wgsl", wireframe2d_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "sprite_render/mesh2d/wireframe2d.wgsl",
    @asset.asset_text_to_bytes(wireframe2d_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "sprite_render/render/sprite.wgsl", sprite_render_sprite_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "sprite_render/render/sprite.wgsl",
    @asset.asset_text_to_bytes(sprite_render_sprite_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "sprite_render/render/sprite_view_bindings.wgsl", sprite_render_sprite_view_bindings_wgsl_source,
    "bevy_sprite::sprite_view_bindings",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "sprite_render/render/sprite_view_bindings.wgsl",
    @asset.asset_text_to_bytes(sprite_render_sprite_view_bindings_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "sprite_render/sprite_mesh/sprite_material.wgsl", sprite_render_sprite_material_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "sprite_render/sprite_mesh/sprite_material.wgsl",
    @asset.asset_text_to_bytes(sprite_render_sprite_material_wgsl_source),
  )
}
