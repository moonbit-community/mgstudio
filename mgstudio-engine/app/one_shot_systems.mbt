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
pub struct SystemId {
  index : Int
} derive(Eq, Debug)

///|
pub(all) suberror RegisteredSystemError {
  UnknownRegisteredSystem(SystemId)
}

///|
priv struct RegisteredSystemsResource {
  configs : Array[SystemConfig[@ecs.World]]
}

///|
let ecs_res_key_registered_systems : @ecs.ResourceKey[RegisteredSystemsResource] = @ecs.register_resource(
  debug_name="mgstudio_ecs::system::RegisteredSystems",
)

///|
fn ensure_registered_systems(world : @ecs.World) -> Unit {
  let existing = world.get_resource(ecs_res_key_registered_systems)
  if existing is None {
    world.insert_resource(ecs_res_key_registered_systems, { configs: [], })
  }
}

///|
fn registered_systems_ref(
  world : @ecs.World,
) -> @ecs.ResourceMut[RegisteredSystemsResource] {
  ensure_registered_systems(world)
  match world.get_resource_mut(ecs_res_key_registered_systems) {
    Some(resource_ref) => resource_ref
    None => abort("Registered one-shot systems resource should exist")
  }
}

///|
fn run_registered_system_config(
  world : @ecs.World,
  config : SystemConfig[@ecs.World],
) -> Unit raise Error {
  for cond_i in 0..<config.run_ifs.length() {
    let cond = config.run_ifs[cond_i]
    let cond_this_run = world.increment_change_tick()
    let cond_ticks = @core.SystemTicks::new(
      config.run_if_last_run_ticks[cond_i],
      cond_this_run,
    )
    let cond_ctx = world.get_tick_context()
    cond_ctx.set(cond_ticks)
    world.set_tick_context(cond_ctx)
    let prev_world = app_execution_context_state.current_world
    app_execution_context_state.current_world = Some(world)
    let prev_ticks = app_execution_context_state.current_system_ticks
    app_execution_context_state.current_system_ticks = Some(cond_ticks)
    let should_run = with_system_param_scope(world, fn() { cond.run(world) })
    app_execution_context_state.current_system_ticks = prev_ticks
    app_execution_context_state.current_world = prev_world
    config.run_if_last_run_ticks[cond_i] = cond_this_run
    if !should_run {
      raise @ecs.Skipped("Registered system run condition returned false")
    }
  }

  let this_run = world.increment_change_tick()
  let sys_ticks = @core.SystemTicks::new(config.last_run_tick, this_run)
  let ctx = world.get_tick_context()
  ctx.set(sys_ticks)
  world.set_tick_context(ctx)
  let prev_world = app_execution_context_state.current_world
  app_execution_context_state.current_world = Some(world)
  let prev_ticks = app_execution_context_state.current_system_ticks
  app_execution_context_state.current_system_ticks = Some(sys_ticks)
  let prev_outcome = current_system_execution_outcome()
  reset_system_execution_outcome()
  with_system_param_scope(world, fn() { (config.system)(world) })
  let outcome = current_system_execution_outcome()
  system_execution_runtime_state.outcome = prev_outcome
  app_execution_context_state.current_system_ticks = prev_ticks
  app_execution_context_state.current_world = prev_world
  match outcome {
    Success => config.last_run_tick = this_run
    Skipped(message) => raise @ecs.Skipped(message)
    Invalid(message) => raise @ecs.Invalid(message)
    Error(err) => {
      config.last_run_tick = this_run
      match config.error_handler {
        Some(handler) => handler(err, system_context(config, System, None))
        None => raise err
      }
    }
  }
}

///|
pub fn register_system(
  world : @ecs.World,
  system : SystemConfig[@ecs.World],
) -> SystemId {
  let configs_ref = registered_systems_ref(world)
  configs_ref.modify(fn(value) {
    let system_id = SystemId::{ index: value.configs.length(), }
    value.configs.push(system)
    system_id
  })
}

///|
pub fn run_system(world : @ecs.World, system_id : SystemId) -> Unit raise Error {
  let configs_ref = registered_systems_ref(world)
  let configs = configs_ref.peek().configs
  guard system_id.index >= 0 && system_id.index < configs.length() else {
    raise UnknownRegisteredSystem(system_id)
  }
  run_registered_system_config(world, configs[system_id.index])
}

///|
pub fn run_system_once(
  world : @ecs.World,
  system : SystemConfig[@ecs.World],
) -> Unit raise Error {
  run_registered_system_config(world, system)
}

///|
pub fn register_world_system(
  world : @ecs.World,
  system_fn : (@ecs.World) -> Unit,
) -> SystemId {
  register_system(world, system(system_fn))
}

///|
pub fn[P1 : SystemParam] register_system_param(
  world : @ecs.World,
  system_fn : (P1) -> Unit,
) -> SystemId {
  register_system(world, system(system_param(system_fn)))
}

///|
pub fn[P1 : SystemParam, P2 : SystemParam] register_system_param2(
  world : @ecs.World,
  system_fn : (P1, P2) -> Unit,
) -> SystemId {
  register_system(world, system(system_param2(system_fn)))
}

///|
pub fn[P1 : SystemParam, P2 : SystemParam, P3 : SystemParam] register_system_param3(
  world : @ecs.World,
  system_fn : (P1, P2, P3) -> Unit,
) -> SystemId {
  register_system(world, system(system_param3(system_fn)))
}

///|
pub fn[P1 : SystemParam, P2 : SystemParam, P3 : SystemParam, P4 : SystemParam] register_system_param4(
  world : @ecs.World,
  system_fn : (P1, P2, P3, P4) -> Unit,
) -> SystemId {
  register_system(world, system(system_param4(system_fn)))
}

///|
pub fn run_world_system_once(
  world : @ecs.World,
  system_fn : (@ecs.World) -> Unit,
) -> Unit raise Error {
  run_system_once(world, system(system_fn))
}

///|
pub fn[P1 : SystemParam] run_system_once_param(
  world : @ecs.World,
  system_fn : (P1) -> Unit,
) -> Unit raise Error {
  run_system_once(world, system(system_param(system_fn)))
}

///|
pub fn[P1 : SystemParam, P2 : SystemParam] run_system_once_param2(
  world : @ecs.World,
  system_fn : (P1, P2) -> Unit,
) -> Unit raise Error {
  run_system_once(world, system(system_param2(system_fn)))
}

///|
pub fn[P1 : SystemParam, P2 : SystemParam, P3 : SystemParam] run_system_once_param3(
  world : @ecs.World,
  system_fn : (P1, P2, P3) -> Unit,
) -> Unit raise Error {
  run_system_once(world, system(system_param3(system_fn)))
}

///|
pub fn[P1 : SystemParam, P2 : SystemParam, P3 : SystemParam, P4 : SystemParam] run_system_once_param4(
  world : @ecs.World,
  system_fn : (P1, P2, P3, P4) -> Unit,
) -> Unit raise Error {
  run_system_once(world, system(system_param4(system_fn)))
}

///|
pub extend SystemId with Debug::{to_repr}

///|
pub extend SystemId with Eq::{not_equal, equal}
