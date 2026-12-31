local M = {}

local default_apps = {
  { key = "f", name = "Finder" },
  { key = "s", name = "Safari" },
  { key = "t", name = "Terminal" },
  { key = "v", id = "com.apple.ActivityMonitor" },
  { key = "y", id = "com.apple.systempreferences" },
  { key = "g", name = "Ghostty", id = "com.mitchellh.ghostty" },
}

function M.init(config)
  local modal_mgr = spoon.ModalMgr
  if not modal_mgr then
    return
  end

  modal_mgr:new("appM")
  local cmodal = modal_mgr.modal_list["appM"]
  cmodal:bind("", "escape", "退出", function()
    modal_mgr:deactivate({ "appM" })
  end)
  cmodal:bind("", "Q", "退出", function()
    modal_mgr:deactivate({ "appM" })
  end)

  local apps = (config.apps and #config.apps > 0) and config.apps or default_apps
  for _, app in ipairs(apps) do
    if app.id then
      local located_name = hs.application.nameForBundleID(app.id)
      if located_name then
        cmodal:bind("", app.key, located_name, function()
          hs.application.launchOrFocusByBundleID(app.id)
          modal_mgr:deactivate({ "appM" })
        end)
      end
    elseif app.name then
      cmodal:bind("", app.key, app.name, function()
        hs.application.launchOrFocus(app.name)
        modal_mgr:deactivate({ "appM" })
      end)
    end
  end

  local keys = config.keys and config.keys.appM
  if keys and keys[2] and #keys[2] > 0 then
    modal_mgr.supervisor:bind(keys[1], keys[2], "进入 AppM 模式，快速打开应用", function()
      modal_mgr:deactivateAll()
      modal_mgr:activate({ "appM" }, "#FFBD2E", true)
    end)
  end
end

return M
