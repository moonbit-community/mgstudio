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
pub(all) enum KeyCode {
  KeyA
  KeyB
  KeyC
  KeyD
  KeyE
  KeyF
  KeyG
  KeyH
  KeyI
  KeyJ
  KeyK
  KeyL
  KeyM
  KeyN
  KeyO
  KeyP
  KeyQ
  KeyR
  KeyS
  KeyT
  KeyU
  KeyV
  KeyW
  KeyX
  KeyY
  KeyZ
  Digit1
  Digit2
  Digit3
  Digit4
  Digit5
  Digit6
  Digit7
  Digit8
  Digit9
  Digit0
  F1
  F2
  F3
  F4
  F5
  F6
  F7
  F8
  F9
  F10
  F11
  F12
  Tab
  Enter
  Backspace
  ShiftLeft
  ShiftRight
  ControlLeft
  ControlRight
  ArrowUp
  ArrowDown
  ArrowLeft
  ArrowRight
  PageUp
  PageDown
  Space
  Escape
  Semicolon
  Comma
  Period
  Slash
  Minus
  Equal
  NumpadAdd
  NumpadSubtract
  BracketLeft
  BracketRight
  Quote
} derive(Eq, Hash, Debug, ToJson, FromJson)

///|
pub(all) enum MouseButton {
  Left
  Right
  Middle
} derive(Eq, Hash, Debug, ToJson, FromJson)

///|
pub(all) enum ButtonState {
  Pressed
  Released
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn ButtonState::is_pressed(self : ButtonState) -> Bool {
  match self {
    Pressed => true
    Released => false
  }
}

///|
pub(all) enum Key {
  Character(String)
  Enter
  Backspace
  Tab
  Shift
  Control
  ArrowUp
  ArrowDown
  ArrowLeft
  ArrowRight
  PageUp
  PageDown
  Space
  Escape
  Function(Int)
} derive(Eq, ToJson, FromJson)

///|
pub(all) struct KeyboardInput {
  key_code : KeyCode
  logical_key : Key
  state : ButtonState
  repeat : Bool
  text : String?
} derive(ToJson, FromJson)

///|
pub(all) struct KeyboardCharacter {
  character : String
} derive(ToJson, FromJson)

///|
pub(all) struct KeyboardFocusLost {} derive(Eq, ToJson, FromJson)

///|
pub(all) struct MouseButtonInput {
  button : MouseButton
  state : ButtonState
} derive(ToJson, FromJson)

///|
pub(all) struct MouseMotion {
  delta : @math.Vec2
} derive(ToJson, FromJson)

///|
pub(all) enum MouseScrollUnit {
  Line
  Pixel
} derive(ToJson, FromJson)

///|
pub(all) struct MouseWheel {
  unit : MouseScrollUnit
  x : Float
  y : Float
} derive(ToJson, FromJson)

///|
pub(all) struct PinchGesture {
  delta : Float
} derive(ToJson, FromJson)

///|
pub(all) struct RotationGesture {
  delta : Float
} derive(ToJson, FromJson)

///|
pub(all) struct DoubleTapGesture {} derive(ToJson, FromJson)

///|
pub(all) struct PanGesture {
  delta : @math.Vec2
} derive(ToJson, FromJson)

///|
pub(all) enum TouchPhase {
  Started
  Moved
  Ended
  Canceled
} derive(ToJson, FromJson)

///|
pub(all) struct TouchInput {
  id : Int
  phase : TouchPhase
  position : @math.Vec2
} derive(ToJson, FromJson)

///|
pub let ecs_key_keyboard_input : @ecs.MessageKey[KeyboardInput] = @ecs.register_message(
  debug_name="mgstudio_input::keyboard::KeyboardInput",
)

///|
pub let ecs_key_keyboard_character : @ecs.MessageKey[KeyboardCharacter] = @ecs.register_message(
  debug_name="mgstudio_input::keyboard::KeyboardCharacter",
)

///|
pub let ecs_key_keyboard_focus_lost : @ecs.MessageKey[KeyboardFocusLost] = @ecs.register_message(
  debug_name="mgstudio_input::keyboard::KeyboardFocusLost",
)

///|
pub let ecs_key_mouse_button_input : @ecs.MessageKey[MouseButtonInput] = @ecs.register_message(
  debug_name="mgstudio_input::mouse::MouseButtonInput",
)

///|
pub let ecs_key_mouse_motion : @ecs.MessageKey[MouseMotion] = @ecs.register_message(
  debug_name="mgstudio_input::mouse::MouseMotion",
)

///|
pub let ecs_key_mouse_wheel : @ecs.MessageKey[MouseWheel] = @ecs.register_message(
  debug_name="mgstudio_input::mouse::MouseWheel",
)

///|
pub let ecs_key_pinch_gesture : @ecs.MessageKey[PinchGesture] = @ecs.register_message(
  debug_name="mgstudio_input::gestures::PinchGesture",
)

///|
pub let ecs_key_rotation_gesture : @ecs.MessageKey[RotationGesture] = @ecs.register_message(
  debug_name="mgstudio_input::gestures::RotationGesture",
)

///|
pub let ecs_key_double_tap_gesture : @ecs.MessageKey[DoubleTapGesture] = @ecs.register_message(
  debug_name="mgstudio_input::gestures::DoubleTapGesture",
)

///|
pub let ecs_key_pan_gesture : @ecs.MessageKey[PanGesture] = @ecs.register_message(
  debug_name="mgstudio_input::gestures::PanGesture",
)

///|
pub let ecs_key_touch_input : @ecs.MessageKey[TouchInput] = @ecs.register_message(
  debug_name="mgstudio_input::touch::TouchInput",
)

///|
pub impl @ecs.Message for KeyboardInput with fn message() {
  ecs_key_keyboard_input
}

///|
pub impl @ecs.Message for KeyboardCharacter with fn message() {
  ecs_key_keyboard_character
}

///|
pub impl @ecs.Message for KeyboardFocusLost with fn message() {
  ecs_key_keyboard_focus_lost
}

///|
pub impl @ecs.Message for MouseButtonInput with fn message() {
  ecs_key_mouse_button_input
}

///|
pub impl @ecs.Message for MouseMotion with fn message() {
  ecs_key_mouse_motion
}

///|
pub impl @ecs.Message for MouseWheel with fn message() {
  ecs_key_mouse_wheel
}

///|
pub impl @ecs.Message for PinchGesture with fn message() {
  ecs_key_pinch_gesture
}

///|
pub impl @ecs.Message for RotationGesture with fn message() {
  ecs_key_rotation_gesture
}

///|
pub impl @ecs.Message for DoubleTapGesture with fn message() {
  ecs_key_double_tap_gesture
}

///|
pub impl @ecs.Message for PanGesture with fn message() {
  ecs_key_pan_gesture
}

///|
pub impl @ecs.Message for TouchInput with fn message() {
  ecs_key_touch_input
}

///|
pub extend ButtonState with @json.FromJson::{from_json}

///|
pub extend ButtonState with Debug::{to_repr}

///|
pub extend ButtonState with Eq::{not_equal, equal}

///|
pub extend ButtonState with ToJson::{to_json}

///|
pub extend DoubleTapGesture with @Milky2018/mgstudio/ecs.Message::{message}

///|
pub extend DoubleTapGesture with @json.FromJson::{from_json}

///|
pub extend DoubleTapGesture with ToJson::{to_json}

///|
pub extend Key with @json.FromJson::{from_json}

///|
pub extend Key with Eq::{not_equal, equal}

///|
pub extend Key with ToJson::{to_json}

///|
pub extend KeyCode with @json.FromJson::{from_json}

///|
pub extend KeyCode with Debug::{to_repr}

///|
pub extend KeyCode with Eq::{not_equal, equal}

///|
pub extend KeyCode with Hash::{hash, hash_combine}

///|
pub extend KeyCode with ToJson::{to_json}

///|
pub extend KeyboardCharacter with @Milky2018/mgstudio/ecs.Message::{message}

///|
pub extend KeyboardCharacter with @json.FromJson::{from_json}

///|
pub extend KeyboardCharacter with ToJson::{to_json}

///|
pub extend KeyboardFocusLost with @Milky2018/mgstudio/ecs.Message::{message}

///|
pub extend KeyboardFocusLost with @json.FromJson::{from_json}

///|
pub extend KeyboardFocusLost with Eq::{not_equal, equal}

///|
pub extend KeyboardFocusLost with ToJson::{to_json}

///|
pub extend KeyboardInput with @Milky2018/mgstudio/ecs.Message::{message}

///|
pub extend KeyboardInput with @json.FromJson::{from_json}

///|
pub extend KeyboardInput with ToJson::{to_json}

///|
pub extend MouseButton with @json.FromJson::{from_json}

///|
pub extend MouseButton with Debug::{to_repr}

///|
pub extend MouseButton with Eq::{not_equal, equal}

///|
pub extend MouseButton with Hash::{hash, hash_combine}

///|
pub extend MouseButton with ToJson::{to_json}

///|
pub extend MouseButtonInput with @Milky2018/mgstudio/ecs.Message::{message}

///|
pub extend MouseButtonInput with @json.FromJson::{from_json}

///|
pub extend MouseButtonInput with ToJson::{to_json}

///|
pub extend MouseMotion with @Milky2018/mgstudio/ecs.Message::{message}

///|
pub extend MouseMotion with @json.FromJson::{from_json}

///|
pub extend MouseMotion with ToJson::{to_json}

///|
pub extend MouseScrollUnit with @json.FromJson::{from_json}

///|
pub extend MouseScrollUnit with ToJson::{to_json}

///|
pub extend MouseWheel with @Milky2018/mgstudio/ecs.Message::{message}

///|
pub extend MouseWheel with @json.FromJson::{from_json}

///|
pub extend MouseWheel with ToJson::{to_json}

///|
pub extend PanGesture with @Milky2018/mgstudio/ecs.Message::{message}

///|
pub extend PanGesture with @json.FromJson::{from_json}

///|
pub extend PanGesture with ToJson::{to_json}

///|
pub extend PinchGesture with @Milky2018/mgstudio/ecs.Message::{message}

///|
pub extend PinchGesture with @json.FromJson::{from_json}

///|
pub extend PinchGesture with ToJson::{to_json}

///|
pub extend RotationGesture with @Milky2018/mgstudio/ecs.Message::{message}

///|
pub extend RotationGesture with @json.FromJson::{from_json}

///|
pub extend RotationGesture with ToJson::{to_json}

///|
pub extend TouchInput with @Milky2018/mgstudio/ecs.Message::{message}

///|
pub extend TouchInput with @json.FromJson::{from_json}

///|
pub extend TouchInput with ToJson::{to_json}

///|
pub extend TouchPhase with @json.FromJson::{from_json}

///|
pub extend TouchPhase with ToJson::{to_json}
