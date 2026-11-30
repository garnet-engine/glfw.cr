require "../src/glfw"

GLFW.run do
  GLFW.window_hint(GLFW::WindowHint::ClientAPI, GLFW::ClientAPI::None)
  window = GLFW::Window.new(800, 600, "GLFW Crystal")
  window.on_key do |key, scancode, action, modifiers|
    window.should_close = true if key.escape? && action.press?
  end
  frames = ENV["GLFW_EXAMPLE_FRAMES"]?.try(&.to_i)
  iterations = 0
  until window.should_close?
    GLFW.wait_events(0.016)
    iterations += 1
    break if frames && iterations >= frames
  end
end
