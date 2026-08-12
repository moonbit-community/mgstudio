// Auto-generated. Do not edit manually.

///|
fn register_embedded_wgsl_sources_generated() -> Unit {
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/lightmap/lightmap.wgsl", lightmap_wgsl_source, "bevy_pbr::lightmap",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/lightmap/lightmap.wgsl",
    @asset.asset_text_to_bytes(lightmap_wgsl_source),
  )
}
