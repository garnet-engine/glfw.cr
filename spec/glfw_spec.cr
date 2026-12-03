require "spec"
require "../src/glfw"

describe GLFW do
  it "owns windows for a session and invalidates them even on exceptions" do
    saved = nil
    expect_raises(Exception, "session failure") do
      GLFW.run do |session|
        GLFW.window_hint(GLFW::WindowHint::ClientAPI, GLFW::ClientAPI::None)
        GLFW.window_hint(GLFW::WindowHint::Visible, false)
        # Windows clamps titled windows to a minimum width of about 120 pixels.
        window = GLFW::Window.new(320, 240, "typed GLFW")
        saved = window
        window.size.should eq({320, 240})
        window.should_close?.should be_false
        window.should_close = true
        window.should_close?.should be_true
        cursor = GLFW::Cursor.new(GLFW::CursorShape::Arrow)
        window.cursor = cursor
        GC.collect
        window.cursor.should be(cursor)
        window.on_key { |key, scancode, action, modifiers| }
        window.on_drop { |paths| }
        GLFW.poll_events
        raise "session failure"
      end
    end
    saved.not_nil!.closed?.should be_true
    expect_raises(GLFW::Error) { saved.not_nil!.size }
    GLFW.run { GLFW.monitors.should_not be_empty }
  end

  it "copies image bytes and validates RGBA dimensions" do
    bytes = Bytes.new(16, 255_u8)
    image = GLFW::Image.new(2, 2, bytes)
    bytes[0] = 0
    image.pixels[0].should eq(255)
    expect_raises(ArgumentError) { GLFW::Image.new(2, 2, Bytes.new(4)) }
  end

  it "reports native errors as Crystal exceptions and rejects nested sessions" do
    GLFW.run do
      expect_raises(GLFW::Error) { GLFW.run { } }
      expect_raises(GLFW::Error) { GLFW.window_hint(GLFW::WindowHint.new(-1), 0) }
    end
  end
end

it "dispatches copied callback arguments after C returns and permits closing in handlers" do
  GLFW.run do |session|
    GLFW.window_hint(GLFW::WindowHint::ClientAPI, GLFW::ClientAPI::None)
    GLFW.window_hint(GLFW::WindowHint::Visible, false)
    window = GLFW::Window.new(32, 32)
    observed = [] of GLFW::Key
    window.on_key do |key, scancode, action, modifiers|
      observed << key
      action.should eq(GLFW::Action::Press)
      modifiers.shift?.should be_true
      window.close
      raise "callback error"
    end
    # Call the actual registered C trampoline without needing synthetic OS input.
    callback = LibGLFW.set_key_callback(window, ->(w : Pointer(Void), k : Int32, s : Int32, a : Int32, m : Int32) { })
    callback.call(window.to_unsafe, LibGLFW::KEY_A, 0, LibGLFW::PRESS, LibGLFW::MOD_SHIFT)
    observed.should be_empty
    expect_raises(Exception, "callback error") { session.dispatch }
    observed.should eq([GLFW::Key::A])
    window.closed?.should be_true
  end
end

it "copies monitor data and rejects use after disconnect" do
  GLFW.run do
    monitor = GLFW.primary_monitor.not_nil!
    monitor.name.should_not be_empty
    monitor.video_modes.should_not be_empty
    monitor.video_mode.width.should be > 0
    monitor.position.size.should eq(2)
    monitor.workarea.size.should eq(4)
    monitor.disconnect
    expect_raises(GLFW::Error, "disconnected") { monitor.name }
  end
end

it "detaches an explicitly closed shared cursor from every window" do
  GLFW.run do
    GLFW.window_hint(GLFW::WindowHint::ClientAPI, GLFW::ClientAPI::None)
    GLFW.window_hint(GLFW::WindowHint::Visible, false)
    first = GLFW::Window.new(32, 32)
    second = GLFW::Window.new(32, 32)
    cursor = GLFW::Cursor.new(GLFW::CursorShape::Arrow)
    first.cursor = second.cursor = cursor
    cursor.close
    cursor.close
    first.cursor.should be_nil
    second.cursor.should be_nil
    expect_raises(GLFW::Error, "closed") { first.cursor = cursor }
  end
end

{% if flag?(:win32) %}
  it "exposes the Win32 HWND of a window for native graphics APIs" do
    GLFW.run do
      GLFW.window_hint(GLFW::WindowHint::ClientAPI, GLFW::ClientAPI::None)
      GLFW.window_hint(GLFW::WindowHint::Visible, false)
      window = GLFW::Window.new(64, 64)
      window.win32_window.null?.should be_false
      window.close
      expect_raises(GLFW::Error) { window.win32_window }
    end
  end
{% end %}

{% if flag?(:darwin) %}
  it "exposes the Cocoa NSWindow of a window for native AppKit integration" do
    GLFW.run do
      GLFW.window_hint(GLFW::WindowHint::ClientAPI, GLFW::ClientAPI::None)
      GLFW.window_hint(GLFW::WindowHint::Visible, false)
      window = GLFW::Window.new(64, 64)
      window.cocoa_window.null?.should be_false
      window.close
      expect_raises(GLFW::Error) { window.cocoa_window }
    end
  end
{% end %}
