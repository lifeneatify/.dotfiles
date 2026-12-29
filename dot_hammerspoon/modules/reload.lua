local M = {}

local function schedule_reload()
  if M.reload_timer then
    M.reload_timer:stop()
  end
  M.reload_timer = hs.timer.doAfter(0.3, function()
    hs.reload()
  end)
end

local function on_files_changed(files)
  for _, file in ipairs(files) do
    if file:sub(-4) == ".lua" then
      schedule_reload()
      return
    end
  end
end

function M.init(config)
  if M.watcher then
    M.watcher:stop()
  end
  M.watcher = hs.pathwatcher.new(hs.configdir, on_files_changed):start()

  local keys = config.keys and config.keys.reload
  if keys and keys[2] and #keys[2] > 0 then
    hs.hotkey.bind(keys[1], keys[2], "重新加载配置", function()
      hs.reload()
    end)
  end

  hs.alert.show("Hammerspoon 配置已加载")
end

return M
