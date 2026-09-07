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
// Bevy source: `bevy/crates/bevy_pbr/src/wireframe.rs::wireframe_3d`.

///|
pub struct Wireframe3dRenderNode {}

///|
#warnings("-unnecessary_annotation")
pub fn Wireframe3dRenderNode::Wireframe3dRenderNode() -> Wireframe3dRenderNode {
  Wireframe3dRenderNode::{ }
}

///|
pub fn Wireframe3dRenderNode::label(self : Wireframe3dRenderNode) -> String {
  ignore(self)
  "wireframe_3d"
}

///|
pub suberror Wireframe3dRenderNodeSkipReason {
  MissingPhase
  EmptyPhase
}

///|
pub struct Wireframe3dRenderNodePlan {
  label : String
  retained_view_entity : @core.Entity
  item_count : Int
  viewport_enabled : Bool
  command_plan_count : Int
  command_skip_count : Int
  command_failure_count : Int
} derive(Eq, Debug)

///|
pub fn Wireframe3dRenderNodePlan::new(
  retained_view_entity : @core.Entity,
  item_count : Int,
  viewport_enabled : Bool,
  command_plan_count? : Int = 0,
  command_skip_count? : Int = 0,
  command_failure_count? : Int = 0,
) -> Wireframe3dRenderNodePlan {
  {
    label: "wireframe_3d",
    retained_view_entity,
    item_count,
    viewport_enabled,
    command_plan_count,
    command_skip_count,
    command_failure_count,
  }
}

///|
pub fn Wireframe3dRenderNodePlan::label(
  self : Wireframe3dRenderNodePlan,
) -> String {
  self.label
}

///|
pub fn Wireframe3dRenderNodePlan::retained_view_entity(
  self : Wireframe3dRenderNodePlan,
) -> @core.Entity {
  self.retained_view_entity
}

///|
pub fn Wireframe3dRenderNodePlan::item_count(
  self : Wireframe3dRenderNodePlan,
) -> Int {
  self.item_count
}

///|
pub fn Wireframe3dRenderNodePlan::viewport_enabled(
  self : Wireframe3dRenderNodePlan,
) -> Bool {
  self.viewport_enabled
}

///|
pub fn Wireframe3dRenderNodePlan::command_plan_count(
  self : Wireframe3dRenderNodePlan,
) -> Int {
  self.command_plan_count
}

///|
pub fn Wireframe3dRenderNodePlan::command_skip_count(
  self : Wireframe3dRenderNodePlan,
) -> Int {
  self.command_skip_count
}

///|
pub fn Wireframe3dRenderNodePlan::command_failure_count(
  self : Wireframe3dRenderNodePlan,
) -> Int {
  self.command_failure_count
}

///|
pub fn wireframe_3d_render_node_plan(
  phases : Wireframe3dPhases,
  retained_view_entity : @core.Entity,
  viewport_enabled : Bool,
) -> Wireframe3dRenderNodePlan raise Wireframe3dRenderNodeSkipReason {
  guard phases.phase(retained_view_entity) is Some(phase) else {
    raise MissingPhase
  }
  if phase.is_empty() {
    raise EmptyPhase
  }
  Wireframe3dRenderNodePlan::new(
    retained_view_entity,
    phase.len(),
    viewport_enabled,
  )
}

///|
pub fn wireframe_3d_render_node_command_plan(
  phases : Wireframe3dPhases,
  retained_view_entity : @core.Entity,
  viewport_enabled : Bool,
  draw_functions : Wireframe3dDrawFunctions,
  render_wireframe_instances : RenderWireframeInstances,
  render_wireframe_assets : RenderWireframeAssets,
  render_mesh_instances : RenderMeshInstances,
  render_meshes : @render_mesh.RenderMeshAssets,
  mesh_allocator : @render_mesh.MeshAllocator,
  wide_bind_groups : WireframeWideBindGroups,
) -> Wireframe3dRenderNodePlan raise Wireframe3dRenderNodeSkipReason {
  guard phases.phase(retained_view_entity) is Some(phase) else {
    raise MissingPhase
  }
  if phase.is_empty() {
    raise EmptyPhase
  }
  let mut command_plan_count = 0
  let mut command_skip_count = 0
  let mut command_failure_count = 0
  for item in phase.items() {
    let decision = Some(
      wireframe_3d_render_command_decision(
        item, draw_functions, render_wireframe_instances, render_wireframe_assets,
        render_mesh_instances, render_meshes, mesh_allocator, wide_bind_groups,
      ),
    ) catch {
      _ => None
    }
    match decision {
      Some(Planned(_)) => command_plan_count = command_plan_count + 1
      Some(Skipped) => command_skip_count = command_skip_count + 1
      None => command_failure_count = command_failure_count + 1
    }
  }
  Wireframe3dRenderNodePlan::new(
    retained_view_entity,
    phase.len(),
    viewport_enabled,
    command_plan_count~,
    command_skip_count~,
    command_failure_count~,
  )
}

///|
pub extend Wireframe3dRenderNodePlan with Debug::{to_repr}

///|
pub extend Wireframe3dRenderNodePlan with Eq::{not_equal, equal}
