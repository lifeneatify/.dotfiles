local M = {}

local function on_volume_event(event_type, info)
  local path = info and info.path or ""
  local name = path:match("([^/]+)$") or path

  if event_type == hs.fs.volume.didMount then
    hs.notify
      .new({
        title = "Volume Mounted",
        informativeText = name,
      })
      :send()
  elseif event_type == hs.fs.volume.didUnmount then
    hs.notify
      .new({
        title = "Volume Unmounted",
        informativeText = name,
      })
      :send()
  end
end

function M.init()
  if M.watcher then
    M.watcher:stop()
  end
  M.watcher = hs.fs.volume.new(on_volume_event):start()
end

return M
