module GLFW
  class Cursor
    getter session : Session
    getter? closed = false
    @handle : Pointer(LibGLFW::Cursor)

    def initialize(shape : CursorShape)
      GLFW.check
      @session = GLFW.session
      @handle = LibGLFW.create_standard_cursor(shape.value)
      GLFW.check_error
      raise Error.new("Could not create cursor") if @handle.null?
      session.cursors << self
    end

    def initialize(image : Image, x : Int32, y : Int32)
      GLFW.check
      @session = GLFW.session
      native = image.to_unsafe
      @handle = LibGLFW.create_cursor(pointerof(native), x, y)
      GLFW.keep_alive(image)
      GLFW.check_error
      raise Error.new("Could not create cursor") if @handle.null?
      session.cursors << self
    end

    def to_unsafe
      session.check
      raise Error.new("Cursor is closed") if closed?
      @handle
    end

    def close
      return if closed?
      session.check
      session.windows.each_value { |window| window.cursor = nil if window.cursor == self }
      LibGLFW.destroy_cursor(to_unsafe)
      GLFW.check_error
      session.cursors.delete(self)
      @closed = true
    end
  end

  class Monitor
    @session : Session
    getter? connected = true

    private def initialize(@handle : Pointer(LibGLFW::Monitor), @session : Session)
    end

    # :nodoc:
    def self.wrap(handle : Pointer(LibGLFW::Monitor))
      session = GLFW.session
      session.monitors[handle.address] ||= new(handle, session)
    end

    # :nodoc:
    def disconnect
      @connected = false
      @session.monitors.delete(@handle.address)
    end

    def to_unsafe
      @session.check
      raise Error.new("Monitor has disconnected") unless connected?
      @handle
    end

    {% for name, native in {position: :get_monitor_pos, physical_size: :get_monitor_physical_size, content_scale: :get_monitor_content_scale} %}
      def {{name.id}}
        LibGLFW.{{native.id}}(to_unsafe, out x, out y)
        GLFW.check_error
        {x, y}
      end
    {% end %}

    def workarea : Tuple(Int32, Int32, Int32, Int32)
      LibGLFW.get_monitor_workarea(to_unsafe, out x, out y, out width, out height)
      GLFW.check_error
      {x, y, width, height}
    end

    def name : String
      ptr = LibGLFW.get_monitor_name(to_unsafe)
      GLFW.check_error
      String.new(ptr)
    end

    def video_modes : Array(VideoMode)
      ptr = LibGLFW.get_video_modes(to_unsafe, out count)
      GLFW.check_error
      Array(VideoMode).new(count) { |i| ptr[i] }
    end

    def video_mode : VideoMode
      ptr = LibGLFW.get_video_mode(to_unsafe)
      GLFW.check_error
      raise Error.new("No video mode") if ptr.null?
      ptr.value
    end

    def gamma=(value : Float32)
      LibGLFW.set_gamma(to_unsafe, value)
      GLFW.check_error
    end

    def gamma_ramp : GammaRamp
      ptr = LibGLFW.get_gamma_ramp(to_unsafe)
      GLFW.check_error
      raise Error.new("No gamma ramp") if ptr.null?
      ramp = ptr.value
      GammaRamp.new(Array(UInt16).new(ramp.size.to_i) { |i| ramp.red[i] }, Array(UInt16).new(ramp.size.to_i) { |i| ramp.green[i] }, Array(UInt16).new(ramp.size.to_i) { |i| ramp.blue[i] })
    end

    def gamma_ramp=(ramp : GammaRamp)
      native = ramp.to_unsafe
      LibGLFW.set_gamma_ramp(to_unsafe, pointerof(native))
      GLFW.keep_alive(ramp)
      GLFW.check_error
    end
  end

  struct Joystick
    getter id : Int32

    def initialize(@id)
      raise ArgumentError.new("Joystick id must be 0..15") unless (0..15).includes?(id)
    end

    {% for name, native in {present?: :joystick_present, gamepad?: :joystick_is_gamepad} %}
      def {{name.id}} : Bool
        GLFW.check
        value = LibGLFW.{{native.id}}(id)
        GLFW.check_error
        value == 1
      end
    {% end %}

    {% for name, native in {name: :get_joystick_name, guid: :get_joystick_guid, gamepad_name: :get_gamepad_name} %}
      def {{name.id}} : String?
        GLFW.check
        ptr = LibGLFW.{{native.id}}(id)
        GLFW.check_error
        String.new(ptr) unless ptr.null?
      end
    {% end %}

    {% for name, type in {axes: Float32, buttons: UInt8, hats: UInt8} %}
      def {{name.id}} : Array({{type}})
        GLFW.check
        ptr = LibGLFW.get_joystick_{{name.id}}(id, out count)
        GLFW.check_error
        Array({{type}}).new(count) { |i| ptr[i] }
      end
    {% end %}

    def gamepad_state : GamepadState?
      GLFW.check
      result = LibGLFW.get_gamepad_state(id, out state)
      GLFW.check_error
      state if result == 1
    end
  end

  enum Key
    def name(scancode : Int32 = 0) : String?
      GLFW.check
      ptr = LibGLFW.get_key_name(value, scancode)
      GLFW.check_error
      String.new(ptr) unless ptr.null?
    end

    def scancode : Int32
      GLFW.check
      code = LibGLFW.get_key_scancode(value)
      GLFW.check_error
      code
    end
  end

  def self.raw_mouse_motion_supported? : Bool
    check
    LibGLFW.raw_mouse_motion_supported == 1
  end

  def self.update_gamepad_mappings(mappings : String) : Bool
    check
    result = LibGLFW.update_gamepad_mappings(mappings)
    check_error
    result == 1
  end
end
