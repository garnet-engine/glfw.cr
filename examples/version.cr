require "../src/glfw"

# Prints the linked GLFW version and initializes a session without opening a
# window. Useful to check that the native library links and loads.
puts "GLFW #{GLFW.version.join('.')} (#{GLFW.version_string})"
GLFW.run do
  puts "Initialized GLFW on #{GLFW.platform}"
end
