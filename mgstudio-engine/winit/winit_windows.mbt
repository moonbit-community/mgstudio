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
pub struct WinitWindowEntry {
  entity : @core.Entity
  window : @window.HostWindow
} derive(Eq)

///|
pub fn WinitWindowEntry::new(
  entity : @core.Entity,
  window : @window.HostWindow,
) -> WinitWindowEntry {
  { entity, window, }
}

///|
pub struct WinitWindows {
  windows : Array[WinitWindowEntry]
} derive(Eq)

///|
pub fn WinitWindows::new() -> WinitWindows {
  { windows: [], }
}

///|
pub fn WinitWindows::sync_windows(
  self : WinitWindows,
  world : @ecs.World,
) -> Unit {
  self.windows.clear()
  for entry in @window.window_host_entries(world) {
    self.windows.push(WinitWindowEntry::new(entry.entity, entry.host_window))
  }
}

///|
pub fn WinitWindows::get_window(
  self : WinitWindows,
  entity : @core.Entity,
) -> @window.HostWindow? {
  for entry in self.windows {
    if entry.entity == entity {
      return Some(entry.window)
    }
  }
  None
}

///|
pub fn WinitWindows::get_window_entity(
  self : WinitWindows,
  window : @window.HostWindow,
) -> @core.Entity? {
  for entry in self.windows {
    if entry.window == window {
      return Some(entry.entity)
    }
  }
  None
}

///|
pub fn WinitWindows::remove_window(
  self : WinitWindows,
  entity : @core.Entity,
) -> @window.HostWindow? {
  for i, entry in self.windows {
    if entry.entity == entity {
      return Some(self.windows.remove(i).window)
    }
  }
  None
}

///|
pub fn get_selected_videomode(
  monitor : @window_core.MonitorHandle,
  selection : @window.VideoModeSelection,
) -> @window_core.VideoMode? {
  match selection {
    Current => monitor.current_video_mode()
    Specific(specified) => {
      for mode in monitor.video_modes() {
        if mode == specified {
          return Some(mode)
        }
      }
      None
    }
  }
}

///|
pub fn select_monitor(
  monitors : WinitMonitors,
  primary_monitor : @window_core.MonitorHandle?,
  current_monitor : @window_core.MonitorHandle?,
  monitor_selection : @window.MonitorSelection,
) -> @window_core.MonitorHandle? {
  match monitor_selection {
    Current => {
      if current_monitor is None {
        @window.host_debug_string(
          value="mgstudio_winit: cannot select current monitor on window creation",
        )
      }
      current_monitor
    }
    Primary => primary_monitor
    Index(n) => monitors.nth(n)
    Entity(entity) => monitors.find_entity(entity)
  }
}

///|
pub fn WinitWindows::WinitWindows() -> WinitWindows {
  WinitWindows::new()
}

///|
let ecs_key_winit_windows : @ecs.ResourceKey[WinitWindows] = @ecs.register_resource(
  debug_name="mgstudio_winit::WinitWindows",
)

///|
pub impl @app.Resource for WinitWindows with fn resource() {
  ecs_key_winit_windows
}

///|
pub fn winit_sync_windows_resource_system(world : @ecs.World) -> Unit {
  let windows = match world.get_resource(WinitWindows::resource()) {
    Some(windows) => windows
    None => WinitWindows()
  }
  windows.sync_windows(world)
  world.insert_resource(WinitWindows::resource(), windows)
}

///|
pub extend WinitWindowEntry with Eq::{not_equal, equal}

///|
pub extend WinitWindows with @Milky2018/mgstudio/app.Resource::{resource}

///|
pub extend WinitWindows with Eq::{not_equal, equal}
