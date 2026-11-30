require "../src/glfw"

# Instantiate every typed portable entry point, including destructive operations
# that should not run against a developer's display settings in a test suite.
def compile_glfw_api(window : GLFW::Window, monitor : GLFW::Monitor, cursor : GLFW::Cursor)
  GLFW.version
  GLFW.version_string
  GLFW.init_hint(GLFW::InitHint::JoystickHatButtons, true)
  GLFW.platform
  GLFW.platform_supported?(GLFW::Platform::Cocoa)
  GLFW.default_window_hints
  GLFW.window_hint(GLFW::WindowHint::CocoaFrameName, "test")
  GLFW.wait_events
  GLFW.wait_events(0.1)
  GLFW.post_empty_event
  GLFW.on_monitor { |m, event| }
  GLFW.on_joystick { |j, event| }
  GLFW.time = GLFW.time
  GLFW.timer_value
  GLFW.timer_frequency
  GLFW.current_context
  GLFW.detach_context
  GLFW.swap_interval(0)
  GLFW.extension_supported?("GL_ARB_direct_state_access")
  GLFW.proc_address("glClear")
  GLFW.raw_mouse_motion_supported?
  GLFW.update_gamepad_mappings("")
  GLFW.vulkan_supported?
  GLFW.required_instance_extensions
  window.size = {32, 32}
  window.position = {0, 0}
  window.cursor_position = {0.0, 0.0}
  window.cursor_position
  window.content_scale
  window.frame_size
  window.title = "test"
  window.title
  window.opacity = window.opacity
  window.clipboard = "test"
  window.clipboard
  window.size_limits(1, 1, 100, 100)
  window.aspect_ratio(1, 1)
  window.monitor
  window.set_monitor(nil, 0, 0, 32, 32)
  window.attribute(GLFW::WindowHint::Focused)
  window.set_attribute(GLFW::WindowHint::Resizable, true)
  window.input_mode(GLFW::InputMode::Cursor)
  window.set_input_mode(GLFW::InputMode::Cursor, GLFW::CursorMode::Normal)
  window.key(GLFW::Key::A)
  GLFW::Key::A.name
  GLFW::Key::A.scancode
  window.mouse_button(GLFW::MouseButton::Button1)
  window.icons = [GLFW::Image.new(2, 2, Bytes.new(16))]
  window.show
  window.hide
  window.iconify
  window.restore
  window.maximize
  window.focus
  window.request_attention
  window.make_context_current
  window.swap_buffers
  window.on_position { |x, y| }
  window.on_size { |w, h| }
  window.on_close { }
  window.on_refresh { }
  window.on_focus { |v| }
  window.on_iconify { |v| }
  window.on_maximize { |v| }
  window.on_framebuffer_size { |w, h| }
  window.on_content_scale { |x, y| }
  window.on_char { |c| }
  window.on_char_mods { |c, mods| }
  window.on_mouse_button { |b, a, mods| }
  window.on_cursor_position { |x, y| }
  window.on_cursor_enter { |v| }
  window.on_scroll { |x, y| }
  window.on_drop { |paths| }
  window.on_key { |k, s, a, mods| }
  window.clear_key_callback
  monitor.physical_size
  monitor.content_scale
  monitor.gamma = 1_f32
  monitor.gamma_ramp = monitor.gamma_ramp
  GLFW::Cursor.new(GLFW::Image.new(2, 2, Bytes.new(16)), 0, 0).close
  GLFW::Window.new(32, 32, "shared", monitor, window).close
  joystick = GLFW::Joystick.new(0)
  joystick.present?
  joystick.gamepad?
  joystick.name
  joystick.guid
  joystick.axes
  joystick.buttons
  joystick.hats
  joystick.gamepad_name
  joystick.gamepad_state
end

if ENV["GLFW_EXERCISE_DESTRUCTIVE_API"]? == "1"
  GLFW.run do
    compile_glfw_api(GLFW::Window.new, GLFW.primary_monitor.not_nil!, GLFW::Cursor.new(GLFW::CursorShape::Arrow))
  end
end
