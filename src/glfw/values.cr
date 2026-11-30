module GLFW
  # Keep owners of transient native borrows alive through the FFI call.
  def self.keep_alive(value) : Nil
    asm("" :: "r"(pointerof(value)) : "memory" : "volatile")
  end

  class Error < Exception
    getter code : Int32

    def initialize(message : String, @code = 0)
      super(message)
    end
  end

  # Owned RGBA8 pixels. Native borrows remain valid while this value is reachable.
  struct Image
    getter width : Int32, height : Int32
    @pixels : Bytes

    def initialize(@width, @height, pixels : Bytes)
      raise ArgumentError.new("Expected positive RGBA8 dimensions and width * height * 4 bytes") unless width > 0 && height > 0 && width.to_i64 * height * 4 == pixels.size
      @pixels = pixels.dup
    end

    def pixels : Bytes
      @pixels.dup
    end

    def to_unsafe : LibGLFW::Image
      LibGLFW::Image.new(width: width, height: height, pixels: @pixels.to_unsafe)
    end
  end

  alias VideoMode = LibGLFW::Vidmode
  alias GamepadState = LibGLFW::Gamepadstate

  struct GammaRamp
    getter red : Array(UInt16), green : Array(UInt16), blue : Array(UInt16)

    def initialize(red : Array(UInt16), green : Array(UInt16), blue : Array(UInt16))
      raise ArgumentError.new("Gamma channels must have equal nonzero lengths") unless red.size > 0 && red.size == green.size && red.size == blue.size
      @red, @green, @blue = red.dup, green.dup, blue.dup
    end

    def to_unsafe : LibGLFW::Gammaramp
      raise ArgumentError.new("Gamma channel lengths differ") unless red.size == green.size && red.size == blue.size
      LibGLFW::Gammaramp.new(red: red.to_unsafe, green: green.to_unsafe, blue: blue.to_unsafe, size: red.size.to_u32)
    end
  end
end
