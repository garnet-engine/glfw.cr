{% if flag?(:darwin) %}
  lib GLFWMainThread
    fun main? = pthread_main_np : Int32
  end
{% end %}

module GLFW
  # A session owns open windows and cursors until close, keeping callbacks alive.
  # Run on the process main thread. No native initialization happens on require.
  class Session
    getter owner = Thread.current
    getter? closed = false
    getter windows = {} of UInt64 => Window
    getter cursors = [] of Cursor
    getter monitors = {} of UInt64 => Monitor
    @dispatching = false
    @pending = [] of Proc(Nil)
    @joystick_generations = {} of Int32 => UInt64

    def check
      raise Error.new("GLFW session is closed") if closed?
      raise Error.new("GLFW operation requires the session thread") unless Thread.current == owner
    end

    def enqueue(&block : -> Nil)
      @pending << block
    end

    # Increments whenever a joystick slot loses its device during this session.
    # Pollers can recognize a reused slot even when it never appeared empty.
    def joystick_generation(id : Int32) : UInt64
      check
      @joystick_generations.fetch(id, 0_u64)
    end

    protected def joystick_disconnected(id : Int32) : Nil
      @joystick_generations[id] = joystick_generation(id) &+ 1_u64
    end

    # C callbacks only copy/queue data; user procs run after C returns.
    def dispatch
      check
      return if @dispatching
      @dispatching = true
      begin
        until @pending.empty?
          @pending.shift.call
        end
      ensure
        @dispatching = false
      end
    end

    def close
      return if closed?
      check
      windows.values.each(&.close)
      cursors.dup.each(&.close)
      monitors.values.each(&.disconnect)
      @pending.clear
      LibGLFW.terminate
      @closed = true
    end
  end

  @@session : Session?
  @@monitor_callback : Proc(Monitor, Connection, Nil)?
  @@joystick_callback : Proc(Joystick, Connection, Nil)?

  def self.session : Session
    @@session || raise Error.new("Use GLFW inside GLFW.run")
  end

  def self.check
    session.check
  end

  # Query the per-thread native error after returning from C; never unwind through C.
  def self.check_error
    code = LibGLFW.get_error(out description)
    raise Error.new(description.null? ? "GLFW error #{code}" : String.new(description), code) unless code == 0
  end

  def self.run(&)
    {% if flag?(:darwin) %}
      raise Error.new("GLFW requires the process main thread") unless GLFWMainThread.main? == 1
    {% end %}
    raise Error.new("A GLFW session is already active") if @@session
    success = LibGLFW.init
    check_error
    raise Error.new("GLFW initialization failed") unless success == 1
    active = Session.new
    @@session = active
    begin
      LibGLFW.set_monitor_callback(->(handle : Pointer(LibGLFW::Monitor), event : Int32) {
        monitor = Monitor.wrap(handle)
        monitor.disconnect if event == LibGLFW::DISCONNECTED
        session.enqueue { @@monitor_callback.try &.call(monitor, Connection.new(event)); nil }
      })
      LibGLFW.set_joystick_callback(->(id : Int32, event : Int32) {
        session.enqueue do
          session.joystick_disconnected(id) if event == LibGLFW::DISCONNECTED
          @@joystick_callback.try &.call(Joystick.new(id), Connection.new(event))
          nil
        end
      })
      yield active
    ensure
      begin
        active.close
      ensure
        @@session = nil
        @@monitor_callback = nil
        @@joystick_callback = nil
      end
    end
  end

  def self.version : Tuple(Int32, Int32, Int32)
    LibGLFW.get_version(out major, out minor, out revision)
    {major, minor, revision}
  end

  def self.version_string : String
    String.new(LibGLFW.get_version_string)
  end

  def self.init_hint(hint : InitHint, value : Int32 | Bool | Platform)
    LibGLFW.init_hint(hint.value, value.is_a?(Bool) ? (value ? 1 : 0) : value.to_i)
    check_error
  end

  def self.window_hint(hint : WindowHint, value : Int32 | Bool | Enum)
    check
    LibGLFW.window_hint(hint.value, value.is_a?(Bool) ? (value ? 1 : 0) : value.to_i)
    check_error
  end

  def self.window_hint(hint : WindowHint, value : String)
    check
    LibGLFW.window_hint_string(hint.value, value)
    check_error
  end

  def self.default_window_hints
    check
    LibGLFW.default_window_hints
    check_error
  end

  {% for name in %w(poll_events wait_events) %}
    def self.{{name.id}}
      check
      LibGLFW.{{name.id}}
      check_error
      session.dispatch
    end
  {% end %}

  def self.wait_events(timeout : Float64)
    check
    LibGLFW.wait_events_timeout(timeout)
    check_error
    session.dispatch
  end

  def self.post_empty_event
    LibGLFW.post_empty_event
    check_error
  end

  def self.platform : Platform
    check
    Platform.new(LibGLFW.get_platform)
  end

  def self.platform_supported?(platform : Platform) : Bool
    LibGLFW.platform_supported(platform.value) == 1
  end

  def self.monitors : Array(Monitor)
    check
    ptr = LibGLFW.get_monitors(out count)
    check_error
    Array(Monitor).new(count) { |i| Monitor.wrap(ptr[i]) }
  end

  def self.primary_monitor : Monitor?
    check
    ptr = LibGLFW.get_primary_monitor
    check_error
    Monitor.wrap(ptr) unless ptr.null?
  end

  def self.on_monitor(&block : Monitor, Connection -> Nil)
    check
    @@monitor_callback = block
  end

  def self.on_joystick(&block : Joystick, Connection -> Nil)
    check
    @@joystick_callback = block
  end

  {% for name in %w(time timer_value timer_frequency) %}
    def self.{{name.id}}
      value = LibGLFW.get_{{name.id}}
      check_error
      value
    end
  {% end %}

  def self.time=(value : Float64)
    LibGLFW.set_time(value)
    check_error
  end

  def self.detach_context
    LibGLFW.make_context_current(nil)
    check_error
  end

  def self.current_context : Window?
    handle = LibGLFW.get_current_context
    check_error
    session.windows[handle.address]?
  end

  def self.swap_interval(value : Int32)
    LibGLFW.swap_interval(value)
    check_error
  end

  def self.extension_supported?(name : String) : Bool
    result = LibGLFW.extension_supported(name)
    check_error
    result == 1
  end

  def self.proc_address(name : String) : LibGLFW::Glproc
    result = LibGLFW.get_proc_address(name)
    check_error
    result
  end

  def self.vulkan_supported? : Bool
    check
    LibGLFW.vulkan_supported == 1
  end

  def self.required_instance_extensions : Array(String)
    check
    ptr = LibGLFW.get_required_instance_extensions(out count)
    check_error
    Array(String).new(count.to_i) { |i| String.new(ptr[i]) }
  end
end
