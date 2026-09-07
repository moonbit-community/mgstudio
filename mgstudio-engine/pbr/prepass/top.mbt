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
// Bevy source: `bevy/crates/bevy_pbr/src/prepass/mod.rs`.

///|
const PREPASS_PIPELINE_PLUGIN_NAME : String = "mgstudio.pbr.prepass.PrepassPipelinePlugin"

///|
const PREPASS_PLUGIN_NAME : String = "mgstudio.pbr.prepass.PrepassPlugin"

///|
pub const EARLY_PREPASS_LABEL : String = @core_prepass.EARLY_PREPASS_LABEL

///|
pub const LATE_PREPASS_LABEL : String = @core_prepass.LATE_PREPASS_LABEL

///|
pub struct PrepassPlugin {
  debug_flags : @render.RenderDebugFlags
}

///|
pub fn PrepassPlugin::PrepassPlugin() -> PrepassPlugin {
  { debug_flags: RenderDebugFlags(), }
}

///|
pub fn PrepassPlugin::new(
  debug_flags : @render.RenderDebugFlags,
) -> PrepassPlugin {
  { debug_flags, }
}

///|
pub fn PrepassPlugin::debug_flags(
  self : PrepassPlugin,
) -> @render.RenderDebugFlags {
  self.debug_flags
}

///|
pub impl @app.Plugin for PrepassPlugin with fn name(_self) {
  PREPASS_PLUGIN_NAME
}

///|
pub impl @app.Plugin for PrepassPlugin with fn build(self, app) {
  prepass_plugin_with(app, self)
}

///|
pub struct PrepassPipelinePlugin {}

///|
#warnings("-unnecessary_annotation")
pub fn PrepassPipelinePlugin::PrepassPipelinePlugin() -> PrepassPipelinePlugin {
  PrepassPipelinePlugin::{ }
}

///|
pub impl @app.Plugin for PrepassPipelinePlugin with fn name(_self) {
  PREPASS_PIPELINE_PLUGIN_NAME
}

///|
pub impl @app.Plugin for PrepassPipelinePlugin with fn build(self, app) {
  register_embedded_wgsl_sources()
  prepass_pipeline_plugin_install_with(app, self)
}

///|
pub type PrepassNode = @core_prepass.PrepassNode

///|
pub type PrepassRunKind = @core_prepass.PrepassRunKind

///|
pub type PrepassViewState = @core_prepass.PrepassViewState

///|
pub type PrepassColorAttachmentPlan = @core_prepass.PrepassColorAttachmentPlan

///|
pub type PrepassRunPlan = @core_prepass.PrepassRunPlan

///|
pub struct AnyPrepassPluginLoaded {
  debug_flags : @render.RenderDebugFlags
}

///|
pub fn AnyPrepassPluginLoaded::AnyPrepassPluginLoaded() -> AnyPrepassPluginLoaded {
  { debug_flags: RenderDebugFlags(), }
}

///|
pub fn AnyPrepassPluginLoaded::debug_flags(
  self : AnyPrepassPluginLoaded,
) -> @render.RenderDebugFlags {
  self.debug_flags
}

///|
pub struct PrepassPipelineState {
  pipeline_ready : Bool
  view_bind_group_ready : Bool
} derive(Eq, Debug)

///|
pub fn PrepassPipelineState::PrepassPipelineState() -> PrepassPipelineState {
  { pipeline_ready: false, view_bind_group_ready: false, }
}

///|
pub type DepthPrepass = @core_pipeline.DepthPrepass

///|
pub type NormalPrepass = @core_pipeline.NormalPrepass

///|
pub type MotionVectorPrepass = @core_pipeline.MotionVectorPrepass

///|
pub type DeferredPrepass = @core_pipeline.DeferredPrepass

///|
pub struct PreviousViewData {
  transform : @transform.Transform
  clip_from_world : @pbr_render.ProjectionMatrix3d
}

///|
pub struct PreviousGlobalTransform {
  affine : @math.Affine3
}

///|
pub fn PreviousGlobalTransform::new(
  transform : @transform.Transform,
) -> PreviousGlobalTransform {
  { affine: @transform.GlobalTransform::from_transform(transform).affine(), }
}

///|
// Bevy's `PreviousGlobalTransform(pub Affine3A)` stores a by-value copy
// (`Affine3A` is `Copy`). MoonBit affines are shared mutable references and
// transform propagation mutates `GlobalTransform.affine` in place
// (`set_from`/`set_mul_transform`), so storing the incoming reference would
// alias the live transform and make "previous" always equal "current" --
// zeroing every propagated child's motion vector. Snapshot at the boundary.
fn previous_global_transform_snapshot(affine : @math.Affine3) -> @math.Affine3 {
  @math.Affine3::from_mat3_translation(
    @math.Mat3::from_cols(
      @math.Vec3::new(
        affine.matrix3.x_axis.x,
        affine.matrix3.x_axis.y,
        affine.matrix3.x_axis.z,
      ),
      @math.Vec3::new(
        affine.matrix3.y_axis.x,
        affine.matrix3.y_axis.y,
        affine.matrix3.y_axis.z,
      ),
      @math.Vec3::new(
        affine.matrix3.z_axis.x,
        affine.matrix3.z_axis.y,
        affine.matrix3.z_axis.z,
      ),
    ),
    @math.Vec3::new(
      affine.translation.x,
      affine.translation.y,
      affine.translation.z,
    ),
  )
}

///|
pub fn PreviousGlobalTransform::from_affine(
  affine : @math.Affine3,
) -> PreviousGlobalTransform {
  { affine: previous_global_transform_snapshot(affine), }
}

///|
pub fn PreviousGlobalTransform::from_global_transform(
  transform : @transform.GlobalTransform,
) -> PreviousGlobalTransform {
  { affine: previous_global_transform_snapshot(transform.affine()), }
}

///|
pub fn PreviousGlobalTransform::affine(
  self : PreviousGlobalTransform,
) -> @math.Affine3 {
  self.affine
}

///|
pub fn PreviousGlobalTransform::transform(
  self : PreviousGlobalTransform,
) -> @transform.Transform {
  let (scale, rotation, translation) = self.affine.to_scale_rotation_translation()
  @transform.Transform::new(translation, rotation, scale)
}

///|
pub fn PreviousViewData::new(
  transform : @transform.Transform,
  clip_from_world : @pbr_render.ProjectionMatrix3d,
) -> PreviousViewData {
  { transform, clip_from_world, }
}

///|
pub fn PreviousViewData::transform(
  self : PreviousViewData,
) -> @transform.Transform {
  self.transform
}

///|
pub fn PreviousViewData::clip_from_world(
  self : PreviousViewData,
) -> @pbr_render.ProjectionMatrix3d {
  self.clip_from_world
}

///|
pub let ecs_key_depth_prepass : @ecs.ComponentKey[DepthPrepass] = @core_pipeline.ecs_key_depth_prepass

///|
pub let ecs_key_normal_prepass : @ecs.ComponentKey[NormalPrepass] = @core_pipeline.ecs_key_normal_prepass

///|
pub let ecs_key_motion_vector_prepass : @ecs.ComponentKey[MotionVectorPrepass] = @core_pipeline.ecs_key_motion_vector_prepass

///|
pub let ecs_key_deferred_prepass : @ecs.ComponentKey[DeferredPrepass] = @core_pipeline.ecs_key_deferred_prepass

///|
pub let ecs_key_previous_view_data : @ecs.ComponentKey[PreviousViewData] = @ecs.register_component(
  debug_name="pbr.prepass.previous_view_data",
)

///|
pub let ecs_key_previous_global_transform : @ecs.ComponentKey[
  PreviousGlobalTransform,
] = @ecs.register_component(debug_name="pbr.prepass.previous_global_transform")

///|
pub let ecs_key_prepass_view_state : @ecs.ResourceKey[PrepassViewState] = @core_prepass.ecs_key_prepass_view_state

///|
pub let ecs_key_any_prepass_plugin_loaded : @ecs.ResourceKey[
  AnyPrepassPluginLoaded,
] = @ecs.register_resource(debug_name="pbr.prepass.any_prepass_plugin_loaded")

///|
pub let ecs_key_prepass_pipeline_state : @ecs.ResourceKey[PrepassPipelineState] = @ecs.register_resource(
  debug_name="pbr.prepass.pipeline_state",
)

///|
pub impl @app.Resource for AnyPrepassPluginLoaded with fn resource() {
  ecs_key_any_prepass_plugin_loaded
}

///|
pub impl @app.Resource for PrepassPipelineState with fn resource() {
  ecs_key_prepass_pipeline_state
}

///|
pub impl @ecs.Component for PreviousViewData with fn component() {
  ecs_key_previous_view_data
}

///|
pub impl @ecs.Component for PreviousGlobalTransform with fn component() {
  ecs_key_previous_global_transform
}

///|
pub fn prepass_pipeline_plugin(
  app : @app.App[@ecs.World],
) -> @app.App[@ecs.World] {
  app.add_plugins(PrepassPipelinePlugin::PrepassPipelinePlugin())
}

///|
pub fn prepass_pipeline_plugin_with(
  app : @app.App[@ecs.World],
  plugin : PrepassPipelinePlugin,
) -> @app.App[@ecs.World] {
  app.add_plugins(plugin)
}

///|
fn prepass_pipeline_plugin_install_with(
  app : @app.App[@ecs.World],
  _plugin : PrepassPipelinePlugin,
) -> @app.App[@ecs.World] {
  let app = if app.contains_resource(ecs_key_prepass_pipeline_state) {
    app
  } else {
    app.insert_world_resource(
      ecs_key_prepass_pipeline_state,
      PrepassPipelineState(),
    )
  }
  app.add_pre_update_system(prepass_update_pipeline_state)
}

///|
pub fn prepass_plugin(app : @app.App[@ecs.World]) -> @app.App[@ecs.World] {
  prepass_plugin_with(app, PrepassPlugin())
}

///|
pub fn prepass_plugin_with(
  app : @app.App[@ecs.World],
  plugin : PrepassPlugin,
) -> @app.App[@ecs.World] {
  let app = prepass_pipeline_plugin(app)
  let app = if app.contains_resource(ecs_key_any_prepass_plugin_loaded) {
    app
  } else {
    app.insert_world_resource(ecs_key_any_prepass_plugin_loaded, {
      debug_flags: plugin.debug_flags,
    })
  }
  @core_prepass.prepass_plugin_with(app, PrepassPlugin())
}

///|
pub fn prepass_any_color_attachment_enabled(
  has_normal~ : Bool,
  has_motion_vectors~ : Bool,
  has_deferred~ : Bool,
  has_deferred_lighting_pass_id~ : Bool,
) -> Bool {
  @core_prepass.prepass_any_color_attachment_enabled(
    has_normal~,
    has_motion_vectors~,
    has_deferred~,
    has_deferred_lighting_pass_id~,
  )
}

///|
pub fn prepass_has_any_phase(state : PrepassViewState) -> Bool {
  @core_prepass.prepass_has_any_phase(state)
}

///|
pub fn prepass_should_skip_due_to_deferred(state : PrepassViewState) -> Bool {
  @core_prepass.prepass_should_skip_due_to_deferred(state)
}

///|
pub fn early_prepass_should_run(state : PrepassViewState) -> Bool {
  @core_prepass.early_prepass_should_run(state)
}

///|
pub fn late_prepass_should_run(state : PrepassViewState) -> Bool {
  @core_prepass.late_prepass_should_run(state)
}

///|
pub fn prepass_should_copy_depth_to_prepass_depth(
  state : PrepassViewState,
) -> Bool {
  @core_prepass.prepass_should_copy_depth_to_prepass_depth(state)
}

///|
pub fn prepass_has_any_color_attachment(state : PrepassViewState) -> Bool {
  @core_prepass.prepass_has_any_color_attachment(state)
}

///|
pub fn prepass_color_attachment_plan(
  state : PrepassViewState,
) -> PrepassColorAttachmentPlan {
  @core_prepass.prepass_color_attachment_plan(state)
}

///|
pub fn prepass_run_kind_label(kind : PrepassRunKind) -> String {
  @core_prepass.prepass_run_kind_label(kind)
}

///|
pub fn prepass_run_kind_should_run(
  kind : PrepassRunKind,
  state : PrepassViewState,
) -> Bool {
  @core_prepass.prepass_run_kind_should_run(kind, state)
}

///|
pub fn prepass_run_plan(
  kind : PrepassRunKind,
  state : PrepassViewState,
  has_skybox_prepass_pipeline? : Bool = false,
  has_skybox_prepass_bind_group? : Bool = false,
  has_previous_view_uniform_offset? : Bool = false,
  skybox_pipeline_ready? : Bool = false,
) -> PrepassRunPlan {
  @core_prepass.prepass_run_plan(
    kind,
    state,
    has_skybox_prepass_pipeline~,
    has_skybox_prepass_bind_group~,
    has_previous_view_uniform_offset~,
    skybox_pipeline_ready~,
  )
}

///|
pub fn prepass_update_pipeline_state(world : @ecs.World) -> Unit {
  let prepass_components_query : @ecs.Query[
    @core.Entity,
    @ecs.Or[
      (
        @ecs.With[DepthPrepass],
        @ecs.With[NormalPrepass],
        @ecs.Or[(@ecs.With[MotionVectorPrepass], @ecs.With[DeferredPrepass])],
      ),
    ],
  ] = @ecs.query_filtered(
    world,
    @ecs.Or::new(
      (
        @ecs.With::new(ecs_key_depth_prepass),
        @ecs.With::new(ecs_key_normal_prepass),
        @ecs.Or::new(
          (
            @ecs.With::new(ecs_key_motion_vector_prepass),
            @ecs.With::new(ecs_key_deferred_prepass),
          ),
        ),
      ),
    ),
  )
  let has_prepass_components = prepass_components_query.count() > 0
  let view_state : PrepassViewState? = world.get_resource(
    ecs_key_prepass_view_state,
  )
  let view_bind_group_ready = match view_state {
    Some(state) => prepass_has_any_phase(state)
    None => false
  }
  let pipeline_ready = has_prepass_components || view_bind_group_ready
  let next = PrepassPipelineState::{ pipeline_ready, view_bind_group_ready, }
  let current : PrepassPipelineState? = world.get_resource(
    ecs_key_prepass_pipeline_state,
  )
  match current {
    Some(state) =>
      if state != next {
        world.insert_resource(ecs_key_prepass_pipeline_state, next)
      }
    None => world.insert_resource(ecs_key_prepass_pipeline_state, next)
  }
}

///|
pub extend AnyPrepassPluginLoaded with @Milky2018/mgstudio/app.Resource::{
  resource,
}

///|
pub extend PrepassPipelinePlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend PrepassPipelineState with @Milky2018/mgstudio/app.Resource::{
  resource,
}

///|
pub extend PrepassPipelineState with Debug::{to_repr}

///|
pub extend PrepassPipelineState with Eq::{not_equal, equal}

///|
pub extend PrepassPlugin with @Milky2018/mgstudio/app.Plugin::{
  name,
  ready,
  finish,
  build,
  cleanup,
  is_unique,
}

///|
pub extend PreviousGlobalTransform with @Milky2018/mgstudio/ecs.Component::{
  component,
}

///|
pub extend PreviousViewData with @Milky2018/mgstudio/ecs.Component::{component}
