local M = {}

local browsers = {
  {
    id = "com.apple.Safari",
    script = 'tell application "Safari" to get {URL, name} of current tab of window 1',
  },
  {
    id = "com.google.Chrome",
    script = 'tell application "Google Chrome" to get {URL, title} of active tab of window 1',
  },
  {
    id = "com.brave.Browser",
    script = 'tell application "Brave Browser" to get {URL, title} of active tab of window 1',
  },
  {
    id = "com.vivaldi.Vivaldi",
    script = 'tell application "Vivaldi" to get {URL, title} of active tab of window 1',
  },
}

local function paste_front_browser_link()
  local front = hs.application.frontmostApplication()
  local front_id = front and front:bundleID()

  -- 优先检查当前最前置的浏览器
  for _, browser in ipairs(browsers) do
    if browser.id == front_id then
      local ok, data = hs.applescript(browser.script)
      if ok and data and data[1] and data[2] then
        hs.eventtap.keyStrokes("[" .. data[2] .. "](" .. data[1] .. ")")
      end
      return
    end
  end

  -- 否则回退到第一个正在运行的浏览器
  for _, browser in ipairs(browsers) do
    local running = hs.application.applicationsForBundleID(browser.id)
    if running and #running > 0 then
      local ok, data = hs.applescript(browser.script)
      if ok and data and data[1] and data[2] then
        hs.eventtap.keyStrokes("[" .. data[2] .. "](" .. data[1] .. ")")
      end
      return
    end
  end
end

local function bind_supervisor(keys, label, fn)
  if keys and keys[2] and #keys[2] > 0 then
    spoon.ModalMgr.supervisor:bind(keys[1], keys[2], label, fn)
  end
end

function M.init(config)
  if not spoon.ModalMgr then
    return
  end

  local keys = config.keys or {}

  bind_supervisor(keys.lock, "锁屏", function()
    hs.caffeinate.lockScreen()
  end)

  bind_supervisor(keys.docs, "查看 Hammerspoon 手册", function()
    hs.doc.hsdocs.forceExternalBrowser(true)
    hs.doc.hsdocs.moduleEntitiesInSidebar(true)
    hs.doc.hsdocs.help()
  end)

  bind_supervisor(keys.browser_link, "粘贴浏览器当前页面标题和地址", paste_front_browser_link)

  bind_supervisor(keys.console, "打开 Hammerspoon 控制台", function()
    hs.toggleConsole()
  end)
end

return M
