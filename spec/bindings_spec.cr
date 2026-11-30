require "spec"
require "../src/lib_glfw"

it "covers the pinned portable GLFW header without dropping declarations" do
  header = File.read(File.join(__DIR__, "../vendor/glfw3.h"))
  bindings = File.read(File.join(__DIR__, "../src/lib_glfw.cr"))
  declared = header.scan(/^GLFWAPI .+? (glfw\w+)\(/m).map(&.[1]).sort
  generated = bindings.scan(/fun \w+ = (glfw\w+)\b/).map(&.[1]).sort
  generated.should eq(declared)
  generated.size.should eq(124)
end

it "matches GLFW 3.4 portable value layouts on this architecture" do
  sizeof(LibGLFW::Vidmode).should eq(24)
  sizeof(LibGLFW::Gamepadstate).should eq(40)
  offsetof(LibGLFW::Gamepadstate, @axes).should eq(16)
  sizeof(LibGLFW::Allocator).should eq(sizeof(Void*) * 4)
  offsetof(LibGLFW::Image, @pixels).should eq(8)
  LibGLFW::GAMEPAD_BUTTON_CROSS.should eq(LibGLFW::GAMEPAD_BUTTON_A)
end
