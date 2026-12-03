module GLFW
  class Window
    getter session : Session
    getter? closed = false
    getter cursor : Cursor?
    @handle : Pointer(LibGLFW::Window)
    @sharing_window : Window?

    def initialize(width : Int32 = 640, height : Int32 = 480, title : String = "", monitor : Monitor? = nil, share : Window? = nil)
      GLFW.check
      @session = GLFW.session
      @sharing_window = share
      @handle = LibGLFW.create_window(width, height, title, monitor ? monitor.to_unsafe : Pointer(Void).null, share ? share.to_unsafe : Pointer(Void).null)
      GLFW.check_error
      raise Error.new("Could not create GLFW window") if @handle.null?
      session.windows[@handle.address] = self
    end

    def to_unsafe
      check
      @handle
    end

    {% if flag?(:win32) %}
      # Returns the window's Win32 `HWND` for native graphics APIs such as
      # DXGI swapchains. The handle is borrowed: it stays valid until `#close`.
      def win32_window : Pointer(Void)
        hwnd = LibGLFW.get_win32_window(to_unsafe)
        GLFW.check_error
        raise Error.new("GLFW window has no Win32 handle") if hwnd.null?
        hwnd
      end
    {% end %}

    {% if flag?(:darwin) %}
      # Returns the window's `NSWindow` for native AppKit integration, such
      # as reading tablet pressure from its events. The handle is borrowed:
      # it stays valid until `#close`.
      def cocoa_window : Pointer(Void)
        handle = LibGLFW.get_cocoa_window(to_unsafe)
        GLFW.check_error
        raise Error.new("GLFW window has no Cocoa handle") if handle.null?
        handle
      end
    {% end %}

    protected def check
      session.check
      raise Error.new("GLFW window is closed") if closed?
    end

    def close
      return if closed?
      check
      LibGLFW.destroy_window(@handle)
      GLFW.check_error
      session.windows.delete(@handle.address)
      @cursor = nil
      @sharing_window = nil
      @closed = true
    end

    def should_close? : Bool
      value = LibGLFW.window_should_close(to_unsafe)
      GLFW.check_error
      value == 1
    end

    def should_close=(value : Bool)
      LibGLFW.set_window_should_close(to_unsafe, value ? 1 : 0)
      GLFW.check_error
    end

    {% for name, native in {size: :get_window_size, position: :get_window_pos, framebuffer_size: :get_framebuffer_size, content_scale: :get_window_content_scale, cursor_position: :get_cursor_pos} %}
      def {{name.id}}
        LibGLFW.{{native.id}}(to_unsafe, out x, out y)
        GLFW.check_error
        {x, y}
      end
    {% end %}

    {% for entry in [{:size, :set_window_size, Int32}, {:position, :set_window_pos, Int32}, {:cursor_position, :set_cursor_pos, Float64}] %}
      {% name, native, type = entry[0], entry[1], entry[2] %}
      def {{name.id}}=(value : Tuple({{type}}, {{type}}))
        LibGLFW.{{native.id}}(to_unsafe, value[0], value[1])
        GLFW.check_error
      end
    {% end %}

    def frame_size : Tuple(Int32, Int32, Int32, Int32)
      LibGLFW.get_window_frame_size(to_unsafe, out left, out top, out right, out bottom)
      GLFW.check_error
      {left, top, right, bottom}
    end

    {% for name, native in {show: :show_window, hide: :hide_window, iconify: :iconify_window, restore: :restore_window, maximize: :maximize_window, focus: :focus_window, request_attention: :request_window_attention} %}
      def {{name.id}}
        LibGLFW.{{native.id}}(to_unsafe)
        GLFW.check_error
      end
    {% end %}

    # Per GLFW's thread-safety specification, context binding and buffer swaps
    # may be called from a dedicated render thread as well as the session thread.
    {% for name, native in {make_context_current: :make_context_current, swap_buffers: :swap_buffers} %}
      def {{name.id}}
        raise Error.new("GLFW session is closed") if session.closed?
        raise Error.new("GLFW window is closed") if closed?
        LibGLFW.{{native.id}}(@handle)
        GLFW.check_error
      end
    {% end %}

    {% for entry in [{:title, String, :set_window_title}, {:opacity, Float32, :set_window_opacity}, {:clipboard, String, :set_clipboard_string}] %}
      {% name, type, native = entry[0], entry[1], entry[2] %}
      def {{name.id}}=(value : {{type}})
        LibGLFW.{{native.id}}(to_unsafe, value)
        GLFW.check_error
      end
    {% end %}

    {% for name, native in {title: :get_window_title, clipboard: :get_clipboard_string} %}
      def {{name.id}} : String?
        ptr = LibGLFW.{{native.id}}(to_unsafe)
        GLFW.check_error
        String.new(ptr) unless ptr.null?
      end
    {% end %}

    def opacity : Float32
      value = LibGLFW.get_window_opacity(to_unsafe)
      GLFW.check_error
      value
    end

    def size_limits(min_width : Int32, min_height : Int32, max_width : Int32, max_height : Int32)
      LibGLFW.set_window_size_limits(to_unsafe, min_width, min_height, max_width, max_height)
      GLFW.check_error
    end

    def aspect_ratio(numerator : Int32, denominator : Int32)
      LibGLFW.set_window_aspect_ratio(to_unsafe, numerator, denominator)
      GLFW.check_error
    end

    def monitor : Monitor?
      ptr = LibGLFW.get_window_monitor(to_unsafe)
      GLFW.check_error
      Monitor.wrap(ptr) unless ptr.null?
    end

    def set_monitor(monitor : Monitor?, x : Int32, y : Int32, width : Int32, height : Int32, refresh_rate : Int32 = LibGLFW::DONT_CARE)
      LibGLFW.set_window_monitor(to_unsafe, monitor ? monitor.to_unsafe : Pointer(Void).null, x, y, width, height, refresh_rate)
      GLFW.check_error
    end

    def attribute(name : WindowHint) : Int32
      result = LibGLFW.get_window_attrib(to_unsafe, name.value)
      GLFW.check_error
      result
    end

    def set_attribute(name : WindowHint, value : Bool | Int32)
      LibGLFW.set_window_attrib(to_unsafe, name.value, value.is_a?(Bool) ? (value ? 1 : 0) : value)
      GLFW.check_error
    end

    def input_mode(mode : InputMode) : Int32
      result = LibGLFW.get_input_mode(to_unsafe, mode.value)
      GLFW.check_error
      result
    end

    def set_input_mode(mode : InputMode, value : Int32 | Bool | CursorMode)
      LibGLFW.set_input_mode(to_unsafe, mode.value, value.is_a?(Bool) ? (value ? 1 : 0) : value.to_i)
      GLFW.check_error
    end

    def key(key : Key) : Action
      result = LibGLFW.get_key(to_unsafe, key.value)
      GLFW.check_error
      Action.new(result)
    end

    def mouse_button(button : MouseButton) : Action
      result = LibGLFW.get_mouse_button(to_unsafe, button.value)
      GLFW.check_error
      Action.new(result)
    end

    def cursor=(cursor : Cursor?)
      LibGLFW.set_cursor(to_unsafe, cursor ? cursor.to_unsafe : Pointer(Void).null)
      GLFW.check_error
      @cursor = cursor
    end

    def icons=(images : Array(Image))
      native = images.map(&.to_unsafe)
      LibGLFW.set_window_icon(to_unsafe, native.size, native.empty? ? Pointer(LibGLFW::Image).null : native.to_unsafe)
      GLFW.keep_alive(images)
      GLFW.check_error
    end
  end
end
