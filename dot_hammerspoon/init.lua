hs.hotkey.alertDuration = 0
hs.hints.showTitleThresh = 0
hs.window.animationDuration = 0

local function load_config()
  local ok, cfg = pcall(require, "private.config")
  if ok and type(cfg) == "table" then
    return cfg
  end
  local common = require("private.common")
  return common.build_config("home", {})
end

local config = load_config()

-- ModalMgr 在加载时直接读取这两个全局变量
if config.keys then
  hsupervisor_keys = config.keys.supervisor or hsupervisor_keys
  hshelp_keys = config.keys.help or hshelp_keys
end

hs.loadSpoon("ModalMgr")

for _, spoon_name in ipairs(config.spoons or {}) do
  hs.loadSpoon(spoon_name)
end

for _, module_name in ipairs(config.modules or {}) do
  local ok, mod = pcall(require, "modules." .. module_name)
  if ok and type(mod) == "table" and type(mod.init) == "function" then
    mod.init(config)
  else
    hs.printf("Failed to load module %s: %s", module_name, tostring(mod))
  end
end

spoon.ModalMgr.supervisor:enter()
