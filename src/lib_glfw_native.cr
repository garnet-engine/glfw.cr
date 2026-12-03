# Platform native-access functions from glfw3native.h. Kept apart from the
# generated portable binding in lib_glfw.cr, which covers glfw3.h only.
{% if flag?(:win32) %}
  lib LibGLFW
    # Returns the `HWND` of *window*, or null on error.
    fun get_win32_window = glfwGetWin32Window(window : Pointer(Window)) : Pointer(Void)
  end
{% end %}

{% if flag?(:darwin) %}
  lib LibGLFW
    # Returns the `NSWindow` of *window*, or null on error.
    fun get_cocoa_window = glfwGetCocoaWindow(window : Pointer(Window)) : Pointer(Void)
  end
{% end %}
