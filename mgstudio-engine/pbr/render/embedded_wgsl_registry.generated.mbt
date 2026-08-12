// Auto-generated. Do not edit manually.

///|
fn register_embedded_wgsl_sources_generated() -> Unit {
  @shader_source.load_embedded_shader_source(
    "post_process/auto_exposure/auto_exposure.wgsl", auto_exposure_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "post_process/auto_exposure/auto_exposure.wgsl",
    @asset.asset_text_to_bytes(auto_exposure_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/render/build_indirect_params.wgsl", build_indirect_params_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/build_indirect_params.wgsl",
    @asset.asset_text_to_bytes(build_indirect_params_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/clustered_forward.wgsl", clustered_forward_wgsl_source, "bevy_pbr::clustered_forward",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/clustered_forward.wgsl",
    @asset.asset_text_to_bytes(clustered_forward_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/fog.wgsl", fog_wgsl_source, "bevy_pbr::fog",
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/forward_io.wgsl", forward_io_wgsl_source, "bevy_pbr::forward_io",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/forward_io.wgsl",
    @asset.asset_text_to_bytes(forward_io_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/mesh_bindings.wgsl", mesh_bindings_wgsl_source, "bevy_pbr::mesh_bindings",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/mesh_bindings.wgsl",
    @asset.asset_text_to_bytes(mesh_bindings_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/mesh_functions.wgsl", mesh_functions_wgsl_source, "bevy_pbr::mesh_functions",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/mesh_functions.wgsl",
    @asset.asset_text_to_bytes(mesh_functions_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/render/mesh_preprocess.wgsl", mesh_preprocess_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/mesh_preprocess.wgsl",
    @asset.asset_text_to_bytes(mesh_preprocess_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/mesh_types.wgsl", mesh_types_wgsl_source, "bevy_pbr::mesh_types",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/mesh_types.wgsl",
    @asset.asset_text_to_bytes(mesh_types_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/mesh_view_bindings.wgsl", mesh_view_bindings_wgsl_source, "bevy_pbr::mesh_view_bindings",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/mesh_view_bindings.wgsl",
    @asset.asset_text_to_bytes(mesh_view_bindings_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/mesh_view_types.wgsl", mesh_view_types_wgsl_source, "bevy_pbr::mesh_view_types",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/mesh_view_types.wgsl",
    @asset.asset_text_to_bytes(mesh_view_types_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/render/mesh.wgsl", mesh_wgsl_source,
  )
  @shader_source.load_embedded_shader_source(
    "shaders/bevy_pbr/mesh.wgsl", mesh_wgsl_source,
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/morph.wgsl", morph_wgsl_source, "bevy_pbr::morph",
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/occlusion_culling.wgsl", occlusion_culling_wgsl_source, "bevy_pbr::occlusion_culling",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/occlusion_culling.wgsl",
    @asset.asset_text_to_bytes(occlusion_culling_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/parallax_mapping.wgsl", parallax_mapping_wgsl_source, "bevy_pbr::parallax_mapping",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/parallax_mapping.wgsl",
    @asset.asset_text_to_bytes(parallax_mapping_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/pbr_ambient.wgsl", pbr_ambient_wgsl_source, "bevy_pbr::ambient",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/pbr_ambient.wgsl",
    @asset.asset_text_to_bytes(pbr_ambient_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/pbr_bindings.wgsl", pbr_bindings_wgsl_source, "bevy_pbr::pbr_bindings",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/pbr_bindings.wgsl",
    @asset.asset_text_to_bytes(pbr_bindings_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/pbr_fragment.wgsl", pbr_fragment_wgsl_source, "bevy_pbr::pbr_fragment",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/pbr_fragment.wgsl",
    @asset.asset_text_to_bytes(pbr_fragment_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/pbr_functions.wgsl", pbr_functions_wgsl_source, "bevy_pbr::pbr_functions",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/pbr_functions.wgsl",
    @asset.asset_text_to_bytes(pbr_functions_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/pbr_lighting.wgsl", pbr_lighting_wgsl_source, "bevy_pbr::lighting",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/pbr_lighting.wgsl",
    @asset.asset_text_to_bytes(pbr_lighting_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/pbr_prepass_functions.wgsl", pbr_prepass_functions_wgsl_source, "bevy_pbr::pbr_prepass_functions",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/pbr_prepass_functions.wgsl",
    @asset.asset_text_to_bytes(pbr_prepass_functions_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/render/pbr_prepass.wgsl", pbr_prepass_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/pbr_prepass.wgsl",
    @asset.asset_text_to_bytes(pbr_prepass_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/pbr_types.wgsl", pbr_types_wgsl_source, "bevy_pbr::pbr_types",
  )
  @shader_source.load_embedded_shader_source(
    "pbr/render/pbr.wgsl", pbr_wgsl_source,
  )
  @shader_source.load_embedded_shader_source(
    "shaders/bevy_pbr/pbr.wgsl", pbr_wgsl_source,
  )
  @shader_source.load_embedded_shader_source(
    "pbr/render/reset_indirect_batch_sets.wgsl", reset_indirect_batch_sets_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/reset_indirect_batch_sets.wgsl",
    @asset.asset_text_to_bytes(reset_indirect_batch_sets_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/rgb9e5.wgsl", rgb9e5_wgsl_source, "bevy_pbr::rgb9e5",
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/shadow_sampling.wgsl", shadow_sampling_wgsl_source, "bevy_pbr::shadow_sampling",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/shadow_sampling.wgsl",
    @asset.asset_text_to_bytes(shadow_sampling_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "shaders/screen_space_texture_material.wgsl", screen_space_texture_material_wgsl_source,
  )
  @asset.register_embedded_asset_virtual_bytes(
    "shaders/screen_space_texture_material.wgsl",
    @asset.asset_text_to_bytes(screen_space_texture_material_wgsl_source),
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/shadows.wgsl", shadows_wgsl_source, "bevy_pbr::shadows",
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/skinning.wgsl", skinning_wgsl_source, "bevy_pbr::skinning",
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/utils.wgsl", utils_wgsl_source, "bevy_pbr::utils",
  )
  @shader_source.load_embedded_shader_source_with_import_path(
    "pbr/render/view_transformations.wgsl", view_transformations_wgsl_source, "bevy_pbr::view_transformations",
  )
  @asset.register_embedded_asset_virtual_bytes(
    "pbr/render/view_transformations.wgsl",
    @asset.asset_text_to_bytes(view_transformations_wgsl_source),
  )
  @shader_source.load_embedded_shader_source(
    "pbr/render/wireframe.wgsl", wireframe_wgsl_source,
  )
}
