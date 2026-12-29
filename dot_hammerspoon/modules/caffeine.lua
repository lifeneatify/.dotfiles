local M = {}

local function update_menubar()
  if not M.menubar then
    return
  end
  local active = hs.caffeinate.get("displayIdle")
  M.menubar:setTitle(active and "☕" or "💤")
  M.menubar:setTooltip(active and "Caffeine: ON (点击关闭)" or "Caffeine: OFF (点击开启)")
end

local function toggle_caffeine()
  hs.caffeinate.toggle("displayIdle")
  update_menubar()
end

function M.init(config)
  if M.menubar then
    M.menubar:delete()
  end
  M.menubar = hs.menubar.new()
  if M.menubar then
    M.menubar:setClickCallback(toggle_caffeine)
    update_menubar()
  end

  local keys = config.keys and config.keys.caffeine
  if spoon.ModalMgr and keys and keys[2] and #keys[2] > 0 then
    spoon.ModalMgr.supervisor:bind(keys[1], keys[2], "切换防休眠 (Caffeine)", toggle_caffeine)
  end
end

return M
