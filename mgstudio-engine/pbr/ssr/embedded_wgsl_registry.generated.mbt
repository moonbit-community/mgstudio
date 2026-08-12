// Auto-generated. Do not edit manually.

///|
fn register_embedded_wgsl_sources_generated() -> Unit {
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/ssr/raymarch.wgsl", raymarch_wgsl_source, "bevy_pbr::raymarch",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/ssr/raymarch.wgsl",
    @asset.asset_text_to_bytes(raymarch_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/ssr/ssr.wgsl", ssr_wgsl_source, "bevy_pbr::ssr",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/ssr/ssr.wgsl",
    @asset.asset_text_to_bytes(ssr_wgsl_source),
  )
}
