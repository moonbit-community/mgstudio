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
pub struct PickingEvents {
  mut events : Array[@pointer_events.PointerEvent]
} derive(ToJson, FromJson)

///|
pub fn PickingEvents::PickingEvents() -> PickingEvents {
  { events: [], }
}

///|
pub fn PickingEvents::push(
  self : PickingEvents,
  event : @pointer_events.PointerEvent,
) -> Unit {
  self.events.push(event)
}

///|
pub fn PickingEvents::drain(
  self : PickingEvents,
) -> Array[@pointer_events.PointerEvent] {
  let out = self.events
  self.events = []
  out
}

///|
let ecs_res_key_picking_events : @ecs.ResourceKey[PickingEvents] = @ecs.register_resource(
  debug_name="picking.picking_events",
)

///|
pub impl Resource for PickingEvents with fn resource() {
  ecs_res_key_picking_events
}

///|
pub fn get_picking_events_resource(
  world : @ecs.World,
) -> @ecs.ResourceAccess[PickingEvents] {
  world.resource(ecs_res_key_picking_events)
}

///|
pub struct PointerMove {}

///|
pub struct PointerEnter {}

///|
pub struct PointerOver {}

///|
pub struct PointerLeave {}

///|
pub struct PointerOut {}

///|
pub struct PointerDown {}

///|
pub struct PointerUp {}

///|
pub struct PointerClick {}

///|
pub struct PointerDragStart {}

///|
pub struct PointerDrag {}

///|
pub struct PointerDragEnd {}

///|
pub(open) trait PointerObserverKind {
  fn event_kind() -> @pointer_events.PointerEventKind
  fn source_label() -> String
}

///|
pub impl PointerObserverKind for PointerMove with fn event_kind() {
  ignore(PointerMove::{ })
  Move
}

///|
pub impl PointerObserverKind for PointerMove with fn source_label() {
  "Pointer<Move>"
}

///|
pub impl PointerObserverKind for PointerEnter with fn event_kind() {
  ignore(PointerEnter::{ })
  Enter
}

///|
pub impl PointerObserverKind for PointerEnter with fn source_label() {
  "Pointer<Enter>"
}

///|
pub impl PointerObserverKind for PointerOver with fn event_kind() {
  ignore(PointerOver::{ })
  Enter
}

///|
pub impl PointerObserverKind for PointerOver with fn source_label() {
  "Pointer<Over>"
}

///|
pub impl PointerObserverKind for PointerLeave with fn event_kind() {
  ignore(PointerLeave::{ })
  Leave
}

///|
pub impl PointerObserverKind for PointerLeave with fn source_label() {
  "Pointer<Leave>"
}

///|
pub impl PointerObserverKind for PointerOut with fn event_kind() {
  ignore(PointerOut::{ })
  Leave
}

///|
pub impl PointerObserverKind for PointerOut with fn source_label() {
  "Pointer<Out>"
}

///|
pub impl PointerObserverKind for PointerDown with fn event_kind() {
  ignore(PointerDown::{ })
  Down
}

///|
pub impl PointerObserverKind for PointerDown with fn source_label() {
  "Pointer<Down>"
}

///|
pub impl PointerObserverKind for PointerUp with fn event_kind() {
  ignore(PointerUp::{ })
  Up
}

///|
pub impl PointerObserverKind for PointerUp with fn source_label() {
  "Pointer<Up>"
}

///|
pub impl PointerObserverKind for PointerClick with fn event_kind() {
  ignore(PointerClick::{ })
  Click
}

///|
pub impl PointerObserverKind for PointerClick with fn source_label() {
  "Pointer<Click>"
}

///|
pub impl PointerObserverKind for PointerDragStart with fn event_kind() {
  ignore(PointerDragStart::{ })
  DragStart
}

///|
pub impl PointerObserverKind for PointerDragStart with fn source_label() {
  "Pointer<DragStart>"
}

///|
pub impl PointerObserverKind for PointerDrag with fn event_kind() {
  ignore(PointerDrag::{ })
  Drag
}

///|
pub impl PointerObserverKind for PointerDrag with fn source_label() {
  "Pointer<Drag>"
}

///|
pub impl PointerObserverKind for PointerDragEnd with fn event_kind() {
  ignore(PointerDragEnd::{ })
  DragEnd
}

///|
pub impl PointerObserverKind for PointerDragEnd with fn source_label() {
  "Pointer<DragEnd>"
}

///|
pub struct OnPointer[_] {
  event : @pointer_events.PointerEvent
}

///|
pub fn[K] OnPointer::event(self : OnPointer[K]) -> @pointer_events.PointerEvent {
  self.event
}

///|
pub fn[K] OnPointer::pointer(self : OnPointer[K]) -> @pointer_events.PointerId {
  self.event.pointer
}

///|
pub fn[K] OnPointer::position(self : OnPointer[K]) -> @math.Vec2 {
  self.event.position
}

///|
pub fn[K] OnPointer::target(self : OnPointer[K]) -> @core.Entity? {
  self.event.target
}

///|
pub fn[K] OnPointer::delta(self : OnPointer[K]) -> @math.Vec2 {
  self.event.delta
}

///|
pub fn[K] OnPointer::distance(self : OnPointer[K]) -> @math.Vec2 {
  self.event.distance
}

///|
priv struct PointerObserverRuntimeState {
  mut current_pointer_event : @pointer_events.PointerEvent?
}

///|
let pointer_observer_runtime_state : PointerObserverRuntimeState = {
  current_pointer_event: None,
}

///|
fn current_pointer_event_abort_missing() -> @pointer_events.PointerEvent {
  match pointer_observer_runtime_state.current_pointer_event {
    Some(event) => event
    None => abort("OnPointer requires an active pointer event")
  }
}

///|
pub impl[K] SystemParam for OnPointer[K] with fn init_state(world) {
  system_param_empty_state(world)
}

///|
pub impl[K] SystemParam for OnPointer[K] with fn get(_state) {
  { event: current_pointer_event_abort_missing(), }
}

///|
pub impl[K] SystemParam for OnPointer[K] with fn store(self, state) {
  system_param_store_no_state(self, state)
}

///|
priv struct PointerObserverEntry {
  kind : @pointer_events.PointerEventKind
  source : String
  target : @core.Entity?
  system : SystemFn[@ecs.World]
  run_state : ObserverSystemRunState
}

///|
priv struct PointerObserverRegistry {
  entries : Array[PointerObserverEntry]
}

///|
fn PointerObserverRegistry::PointerObserverRegistry() -> PointerObserverRegistry {
  { entries: [], }
}

///|
let ecs_res_key_pointer_observer_registry : @ecs.ResourceKey[
  PointerObserverRegistry,
] = @ecs.register_resource(debug_name="app.pointer_observer_registry")

///|
fn get_pointer_observer_registry_resource(
  world : @ecs.World,
) -> @ecs.ResourceAccess[PointerObserverRegistry] {
  world.resource(ecs_res_key_pointer_observer_registry)
}

///|
fn register_pointer_observer_entry_in_world(
  world : @ecs.World,
  kind : @pointer_events.PointerEventKind,
  source : String,
  target : @core.Entity?,
  system : SystemFn[@ecs.World],
) -> Unit {
  let registry_res = get_pointer_observer_registry_resource(world)
  let entry = {
    kind,
    source,
    target,
    system,
    run_state: observer_system_run_state_new(),
  }
  match registry_res.get_mut() {
    Some(registry) => registry.modify(fn(value) { value.entries.push(entry) })
    None => {
      let registry = PointerObserverRegistry::PointerObserverRegistry()
      registry.entries.push(entry)
      registry_res.insert(registry)
    }
  }
}

///|
fn register_pointer_observer_entry_in_sub_app(
  sub_app : SubApp[@ecs.World],
  kind : @pointer_events.PointerEventKind,
  source : String,
  target : @core.Entity?,
  system : SystemFn[@ecs.World],
) -> SubApp[@ecs.World] {
  register_pointer_observer_entry_in_world(
    sub_app.world(),
    kind,
    source,
    target,
    system,
  )
  sub_app
}

///|
pub fn[K : PointerObserverKind] SubApp::add_pointer_observer(
  self : SubApp[@ecs.World],
  observer : (OnPointer[K]) -> Unit,
) -> SubApp[@ecs.World] {
  register_pointer_observer_entry_in_sub_app(
    self,
    K::event_kind(),
    K::source_label(),
    None,
    system_param(observer),
  )
}

///|
pub fn[K : PointerObserverKind] App::add_pointer_observer(
  self : App[@ecs.World],
  observer : (OnPointer[K]) -> Unit,
) -> App[@ecs.World] {
  self.sub_apps.main = self.sub_apps.main.add_pointer_observer(observer)
  self
}

///|
pub fn[K : PointerObserverKind, P2 : SystemParam] SubApp::add_pointer_observer2(
  self : SubApp[@ecs.World],
  observer : (OnPointer[K], P2) -> Unit,
) -> SubApp[@ecs.World] {
  register_pointer_observer_entry_in_sub_app(
    self,
    K::event_kind(),
    K::source_label(),
    None,
    system_param2(observer),
  )
}

///|
pub fn[K : PointerObserverKind, P2 : SystemParam] App::add_pointer_observer2(
  self : App[@ecs.World],
  observer : (OnPointer[K], P2) -> Unit,
) -> App[@ecs.World] {
  self.sub_apps.main = self.sub_apps.main.add_pointer_observer2(observer)
  self
}

///|
pub fn[K : PointerObserverKind, P2 : SystemParam, P3 : SystemParam] SubApp::add_pointer_observer3(
  self : SubApp[@ecs.World],
  observer : (OnPointer[K], P2, P3) -> Unit,
) -> SubApp[@ecs.World] {
  register_pointer_observer_entry_in_sub_app(
    self,
    K::event_kind(),
    K::source_label(),
    None,
    system_param3(observer),
  )
}

///|
pub fn[K : PointerObserverKind, P2 : SystemParam, P3 : SystemParam] App::add_pointer_observer3(
  self : App[@ecs.World],
  observer : (OnPointer[K], P2, P3) -> Unit,
) -> App[@ecs.World] {
  self.sub_apps.main = self.sub_apps.main.add_pointer_observer3(observer)
  self
}

///|
pub fn[
  K : PointerObserverKind,
  P2 : SystemParam,
  P3 : SystemParam,
  P4 : SystemParam,
] SubApp::add_pointer_observer4(
  self : SubApp[@ecs.World],
  observer : (OnPointer[K], P2, P3, P4) -> Unit,
) -> SubApp[@ecs.World] {
  register_pointer_observer_entry_in_sub_app(
    self,
    K::event_kind(),
    K::source_label(),
    None,
    system_param4(observer),
  )
}

///|
pub fn[
  K : PointerObserverKind,
  P2 : SystemParam,
  P3 : SystemParam,
  P4 : SystemParam,
] App::add_pointer_observer4(
  self : App[@ecs.World],
  observer : (OnPointer[K], P2, P3, P4) -> Unit,
) -> App[@ecs.World] {
  self.sub_apps.main = self.sub_apps.main.add_pointer_observer4(observer)
  self
}

///|
pub fn dispatch_pointer_observers_system(world : @ecs.World) -> Unit {
  let registry_res = get_pointer_observer_registry_resource(world)
  let events_res = get_picking_events_resource(world)
  guard registry_res.get() is Some(registry) else { return }
  guard events_res.get() is Some(events) else { return }
  for event in events.events {
    for entry in registry.entries {
      if entry.kind == event.kind {
        match entry.target {
          Some(target) => {
            guard event.target == Some(target) else { continue }
          }
          None => ()
        }
        pointer_observer_runtime_state.current_pointer_event = Some(event)
        run_registered_observer_system(
          world,
          entry.run_state,
          entry.system,
          source=entry.source,
        )
        pointer_observer_runtime_state.current_pointer_event = None
      }
    }
  }
}

///|
pub extend OnPointer with SystemParam::{init_state, get, access, store}

///|
pub extend PickingEvents with @json.FromJson::{from_json}

///|
pub extend PickingEvents with Resource::{resource}

///|
pub extend PickingEvents with ToJson::{to_json}

///|
pub extend PointerClick with PointerObserverKind::{source_label, event_kind}

///|
pub extend PointerDown with PointerObserverKind::{source_label, event_kind}

///|
pub extend PointerDrag with PointerObserverKind::{source_label, event_kind}

///|
pub extend PointerDragEnd with PointerObserverKind::{source_label, event_kind}

///|
pub extend PointerDragStart with PointerObserverKind::{source_label, event_kind}

///|
pub extend PointerEnter with PointerObserverKind::{source_label, event_kind}

///|
pub extend PointerLeave with PointerObserverKind::{source_label, event_kind}

///|
pub extend PointerMove with PointerObserverKind::{source_label, event_kind}

///|
pub extend PointerOut with PointerObserverKind::{source_label, event_kind}

///|
pub extend PointerOver with PointerObserverKind::{source_label, event_kind}

///|
pub extend PointerUp with PointerObserverKind::{source_label, event_kind}
