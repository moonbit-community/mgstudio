// Copyright 2025 International Digital Economy Academy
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
priv struct StateTransitionRegistration {
  dependency_depth : Int
  apply : (@ecs.World) -> Unit
  run_exit : (@ecs.World) -> Unit
  run_transition : (@ecs.World) -> Unit
  run_enter : (@ecs.World) -> Unit
  clear_pending : (@ecs.World) -> Unit
}

///|
let state_transition_registrations : Array[StateTransitionRegistration] = []

///|
let state_transition_registration_indices : @hashmap.HashMap[String, Int] = HashMap([],
)

///|
priv struct StateTransitionHookRegistration {
  key : String
  mut config : SystemConfig[@ecs.World]
  matches : (@ecs.World) -> Bool
}

///|
let on_enter_registrations : Array[StateTransitionHookRegistration] = []

///|
let on_exit_registrations : Array[StateTransitionHookRegistration] = []

///|
let on_transition_registrations : Array[StateTransitionHookRegistration] = []

///|
pub struct OnEnter[S] {
  state : S
} derive(Eq, Debug)

///|
pub fn[S] OnEnter::new(state : S) -> OnEnter[S] {
  { state, }
}

///|
pub fn[S] OnEnter::state(self : OnEnter[S]) -> S {
  self.state
}

///|
pub struct OnExit[S] {
  state : S
} derive(Eq, Debug)

///|
pub fn[S] OnExit::new(state : S) -> OnExit[S] {
  { state, }
}

///|
pub fn[S] OnExit::state(self : OnExit[S]) -> S {
  self.state
}

///|
pub struct OnTransition[S] {
  exited : S
  entered : S
} derive(Eq, Debug)

///|
pub fn[S] OnTransition::new(exited : S, entered : S) -> OnTransition[S] {
  { exited, entered, }
}

///|
pub fn[S] OnTransition::exited(self : OnTransition[S]) -> S {
  self.exited
}

///|
pub fn[S] OnTransition::entered(self : OnTransition[S]) -> S {
  self.entered
}

///|
pub struct OnReenter[S] {
  state : S
}

///|
pub fn[S] OnReenter::new(state : S) -> OnReenter[S] {
  { state, }
}

///|
pub fn[S] OnReenter::state(self : OnReenter[S]) -> S {
  self.state
}

///|
pub struct OnReexit[S] {
  state : S
}

///|
pub fn[S] OnReexit::new(state : S) -> OnReexit[S] {
  { state, }
}

///|
pub fn[S] OnReexit::state(self : OnReexit[S]) -> S {
  self.state
}

///|
pub(all) enum StateTransitionSystems {
  DependentTransitions
  ExitSchedules
  TransitionSchedules
  EnterSchedules
} derive(Eq, Debug)

///|
fn[S : States] state_transition_registration_key(state : S) -> String {
  "mgstudio.state.transition<\{state_type_debug_name(state)}>"
}

///|
fn register_state_transition_registration(
  key : String,
  dependency_depth : Int,
  apply : (@ecs.World) -> Unit,
  run_exit : (@ecs.World) -> Unit,
  run_transition : (@ecs.World) -> Unit,
  run_enter : (@ecs.World) -> Unit,
  clear_pending : (@ecs.World) -> Unit,
  replace_existing? : Bool = false,
) -> Unit {
  let registration = StateTransitionRegistration::{
    dependency_depth,
    apply,
    run_exit,
    run_transition,
    run_enter,
    clear_pending,
  }
  if state_transition_registration_indices.get(key) is Some(index) {
    if replace_existing {
      state_transition_registrations[index] = registration
    }
    return
  }
  state_transition_registration_indices.set(
    key,
    state_transition_registrations.length(),
  )
  state_transition_registrations.push(registration)
}

///|
fn[S : States] register_state_transition(state : S) -> Unit {
  let key = state_transition_registration_key(state)
  register_state_transition_registration(
    key,
    state.dependency_depth(),
    fn(world : @ecs.World) { apply_state_transition(world, state) },
    fn(world : @ecs.World) { run_pending_exit(world, state) },
    fn(world : @ecs.World) { run_pending_transition(world, state) },
    fn(world : @ecs.World) { run_pending_enter(world, state) },
    fn(world : @ecs.World) { clear_pending_event(world, state) },
  )
}

///|
fn sorted_state_transition_registration_indices(ascending : Bool) -> Array[Int] {
  let indices : Array[Int] = []
  for i in 0..<state_transition_registrations.length() {
    indices.push(i)
  }
  indices.sort_by(fn(left : Int, right : Int) -> Int {
    let left_depth = state_transition_registrations[left].dependency_depth
    let right_depth = state_transition_registrations[right].dependency_depth
    if ascending {
      left_depth - right_depth
    } else {
      right_depth - left_depth
    }
  })
  indices
}

///|
fn run_registered_state_transitions(world : @ecs.World) -> Unit {
  if !states_plugin_installed(world) {
    return
  }
  let root_to_leaf = sorted_state_transition_registration_indices(true)
  let leaf_to_root = sorted_state_transition_registration_indices(false)
  let prev_stage = app_execution_context_state.current_schedule_stage
  app_execution_context_state.current_schedule_stage = Some(StateTransition)
  for index in root_to_leaf {
    (state_transition_registrations[index].apply)(world)
  }
  for index in leaf_to_root {
    (state_transition_registrations[index].run_exit)(world)
  }
  for index in root_to_leaf {
    (state_transition_registrations[index].run_transition)(world)
  }
  for index in root_to_leaf {
    (state_transition_registrations[index].run_enter)(world)
  }
  for index in root_to_leaf {
    (state_transition_registrations[index].clear_pending)(world)
  }
  app_execution_context_state.current_schedule_stage = prev_stage
}

///|
fn register_state_transition_hook(
  hooks : Array[StateTransitionHookRegistration],
  key : String,
  config : SystemConfig[@ecs.World],
  matches : (@ecs.World) -> Bool,
) -> Unit {
  hooks.push({ key, config, matches, })
}

///|
fn run_state_transition_hooks(
  world : @ecs.World,
  hooks : Array[StateTransitionHookRegistration],
  key : String,
) -> Unit {
  let matched_indices : Array[Int] = []
  for i in 0..<hooks.length() {
    let hook = hooks[i]
    if hook.key == key && (hook.matches)(world) {
      matched_indices.push(i)
    }
  }
  guard matched_indices.length() > 0 else { return }
  let matched_configs : Array[SystemConfig[@ecs.World]] = []
  for index in matched_indices {
    matched_configs.push(hooks[index].config)
  }
  let execution_order : Array[ScheduleExecutionNode] = []
  let execution_batches : Array[Array[ScheduleExecutionNode]] = []
  let system_accesses : Array[SystemAccess] = []
  for i in 0..<matched_configs.length() {
    let access = match matched_configs[i].access_factory {
      Some(access_factory) => access_factory(world)
      None => SystemAccess::exclusive()
    }
    system_accesses.push(access)
    match access.validation_error() {
      Some(message) =>
        report_world_error(
          world,
          @ecs.Invalid(message),
          system_context(
            matched_configs[i],
            Validation,
            current_schedule_stage(),
          ),
        )
      None => {
        let node = ScheduledSystem(i)
        execution_order.push(node)
        execution_batches.push([node])
      }
    }
  }
  let system_ids : Array[Int] = []
  let system_conditions : Array[ScheduleSystemRunConditions[@ecs.World]] = []
  let system_dependencies : Array[Int] = []
  let system_dependents : Array[Array[Int]] = []
  let sets_with_conditions_of_systems : Array[Array[Int]] = []
  for i in 0..<matched_configs.length() {
    system_ids.push(i)
    system_conditions.push(
      schedule_system_run_conditions_from_config(matched_configs[i]),
    )
    system_dependencies.push(0)
    system_dependents.push([])
    sets_with_conditions_of_systems.push([])
  }
  let schedule : SystemSchedule[@ecs.World] = {
    system_ids,
    systems: matched_configs,
    system_accesses,
    system_conditions,
    system_dependencies,
    system_dependents,
    set_ids: [],
    set_run_conditions: [],
    sets_with_conditions_of_systems,
    systems_in_sets_with_conditions: [],
    execution_order,
    single_threaded_batches: execution_batches,
    multi_threaded_batches: execution_batches,
  }
  run_systems(world, schedule, execution_batches, current_schedule_stage())
  for i in 0..<matched_indices.length() {
    hooks[matched_indices[i]].config = matched_configs[i]
  }
}

///|
fn[S : States] enqueue_transition_event(
  world : @ecs.World,
  state : S,
  event : StateTransitionEvent[S],
) -> Unit {
  world.insert_resource(state_transition_event_resource_key(state), event)
  world.insert_resource(
    pending_state_transition_event_resource_key(state),
    event,
  )
}

///|
fn[S : States] run_pending_exit(world : @ecs.World, state : S) -> Unit {
  guard pending_transition(world, state) is Some(event) else { return }
  ignore(event)
  let key = state_transition_registration_key(state)
  run_state_transition_hooks(world, on_exit_registrations, key)
}

///|
fn[S : States] run_pending_transition(world : @ecs.World, state : S) -> Unit {
  guard pending_transition(world, state) is Some(event) else { return }
  ignore(event)
  let key = state_transition_registration_key(state)
  run_state_transition_hooks(world, on_transition_registrations, key)
}

///|
fn[S : States] run_pending_enter(world : @ecs.World, state : S) -> Unit {
  guard pending_transition(world, state) is Some(event) else { return }
  ignore(event)
  let key = state_transition_registration_key(state)
  run_state_transition_hooks(world, on_enter_registrations, key)
}

///|
fn[S : States] clear_pending_event(world : @ecs.World, state : S) -> Unit {
  let key = pending_state_transition_event_resource_key(state)
  ignore(world.drop_resource(key))
}

///|
fn[S : States] register_on_enter_system(
  state : S,
  config : SystemConfig[@ecs.World],
) -> Unit {
  let key = state_transition_registration_key(state)
  register_state_transition_hook(on_enter_registrations, key, config, fn(
    world : @ecs.World,
  ) {
    match pending_transition(world, state) {
      Some(event) =>
        if event.entered == event.exited {
          false
        } else {
          match event.entered {
            Some(entered) => entered == state
            None => false
          }
        }
      None => false
    }
  })
}

///|
fn[S : States] register_on_exit_system(
  state : S,
  config : SystemConfig[@ecs.World],
) -> Unit {
  let key = state_transition_registration_key(state)
  register_state_transition_hook(on_exit_registrations, key, config, fn(
    world : @ecs.World,
  ) {
    match pending_transition(world, state) {
      Some(event) =>
        if event.entered == event.exited {
          false
        } else {
          match event.exited {
            Some(exited) => exited == state
            None => false
          }
        }
      None => false
    }
  })
}

///|
fn[S : States] register_on_transition_system(
  exited : S,
  entered : S,
  config : SystemConfig[@ecs.World],
) -> Unit {
  let key = state_transition_registration_key(exited)
  register_state_transition_hook(on_transition_registrations, key, config, fn(
    world : @ecs.World,
  ) {
    match pending_transition(world, exited) {
      Some(event) =>
        event.exited != event.entered &&
        event.exited == Some(exited) &&
        event.entered == Some(entered)
      None => false
    }
  })
}

///|
fn[S : States] register_on_reenter_system(
  state : S,
  config : SystemConfig[@ecs.World],
) -> Unit {
  let key = state_transition_registration_key(state)
  register_state_transition_hook(on_enter_registrations, key, config, fn(
    world : @ecs.World,
  ) {
    match pending_transition(world, state) {
      Some(event) => event.exited == Some(state) && event.entered == Some(state)
      None => false
    }
  })
}

///|
fn[S : States] register_on_reexit_system(
  state : S,
  config : SystemConfig[@ecs.World],
) -> Unit {
  let key = state_transition_registration_key(state)
  register_state_transition_hook(on_exit_registrations, key, config, fn(
    world : @ecs.World,
  ) {
    match pending_transition(world, state) {
      Some(event) => event.exited == Some(state) && event.entered == Some(state)
      None => false
    }
  })
}

///|
fn[S : States] internal_apply_state_transition(
  world : @ecs.World,
  state : S,
  current_state : State[S]?,
  new_state : S?,
  allow_same_state_transitions : Bool,
) -> Unit {
  let current_key = state_resource_key(state)
  let previous_key = previous_state_resource_key(state)
  match new_state {
    Some(entered) =>
      match current_state {
        Some(current) => {
          let exited = current.get()
          if !allow_same_state_transitions && exited == entered {
            return
          }
          world.insert_resource(current_key, State::new(entered))
          world.insert_resource(previous_key, { value: exited, })
          let event = StateTransitionEvent::{
            exited: Some(exited),
            entered: Some(entered),
            allow_same_state_transitions,
          }
          enqueue_transition_event(world, state, event)
        }
        None => {
          world.insert_resource(current_key, State::new(entered))
          ignore(world.drop_resource(previous_key))
          let event = StateTransitionEvent::{
            exited: None,
            entered: Some(entered),
            allow_same_state_transitions,
          }
          enqueue_transition_event(world, state, event)
        }
      }
    None =>
      match current_state {
        Some(current) => {
          let exited = current.get()
          ignore(world.drop_resource(current_key))
          world.insert_resource(previous_key, { value: exited, })
          let event = StateTransitionEvent::{
            exited: Some(exited),
            entered: None,
            allow_same_state_transitions,
          }
          enqueue_transition_event(world, state, event)
        }
        None => ()
      }
  }
}

///|
fn[S : States] apply_state_transition(world : @ecs.World, state : S) -> Unit {
  let next_key = next_state_resource_key(state)
  let current_key = state_resource_key(state)
  guard world_next_state(world, state) is Some(next_state) else { return }
  guard take_next_state(next_state)
    is Some((queued_state, allow_same_state_transitions)) else {
    return
  }
  world.insert_resource(next_key, Unchanged)
  let current_state : State[S]? = read_world_resource(world, current_key)
  internal_apply_state_transition(
    world,
    state,
    current_state,
    Some(queued_state),
    allow_same_state_transitions,
  )
}

///|
pub extend OnEnter with Debug::{to_repr}

///|
pub extend OnEnter with Eq::{not_equal, equal}

///|
pub extend OnExit with Debug::{to_repr}

///|
pub extend OnExit with Eq::{not_equal, equal}

///|
pub extend OnTransition with Debug::{to_repr}

///|
pub extend OnTransition with Eq::{not_equal, equal}

///|
pub extend StateTransitionSystems with Debug::{to_repr}

///|
pub extend StateTransitionSystems with Eq::{not_equal, equal}
