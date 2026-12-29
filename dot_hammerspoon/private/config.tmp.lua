local common = require("private.common")

return common.build_config("tmp", {
  { key = "f", name = "Finder", id = "com.apple.finder" },
  { key = "g", name = "Ghostty" },
  { key = "m", name = "Activity Monitor", id = "com.apple.ActivityMonitor" },
  { key = "s", name = "Safari", id = "com.apple.Safari" },
})
