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

local ITERM_BUNDLE = "com.googlecode.iterm2"
local GHOSTTY_BUNDLE = "com.mitchellh.ghostty"

local CLEAR_NOTIFICATIONS_SCRIPT = [[
tell application "System Events"
  tell process "NotificationCenter"
    try
      if not (exists window "Notification Center") then
        click menu bar item 1 of menu bar 1
        delay 0.3
      end if
    end try
    try
      repeat 30 times
        set clearButtons to {}
        try
          set clearButtons to buttons of UI element 1 of scroll area 1 of group 1 of window 1 whose name is "Clear" or name is "Clear All" or name is "清除" or name is "全部清除"
        end try
        if (count of clearButtons) is 0 then exit repeat
        click item 1 of clearButtons
        delay 0.05
      end repeat
    end try
    try
      key code 53
    end try
  end tell
end tell
]]

local function finder_folder()
  local script = [[
    tell application "Finder"
      if (count of Finder windows) is 0 then
        return POSIX path of (path to home folder)
      end if
      return POSIX path of (target of front Finder window as alias)
    end tell
  ]]
  local ok, path = hs.osascript.applescript(script)
  if ok and type(path) == "string" and path ~= "" then
    return path
  end
  return os.getenv("HOME") or ""
end

local function open_finder_in_ghostty(path)
  local escaped = path:gsub("\\", "\\\\"):gsub('"', '\\"')
  local ok = hs.osascript.applescript(string.format(
    [[
tell application "Ghostty"
  set cfg to new surface configuration
  set initial working directory of cfg to "%s"
  if (count of windows) > 0 then
    new tab in front window with configuration cfg
  else
    new window with configuration cfg
  end if
end tell
]],
    escaped
  ))
  return ok
end

local function open_finder_in_iterm(path)
  local escaped = path:gsub("\\", "\\\\"):gsub('"', '\\"')
  hs.osascript.applescript(string.format(
    [[
tell application "iTerm"
  if it is running and (count of windows) > 0 then
    tell current window
      create tab with default profile
    end tell
  else
    create window with default profile
  end if
  tell current session of current window
    write text "cd " & quoted form of "%s"
  end tell
end tell
]],
    escaped
  ))
end

local function open_finder_in_terminal()
  local path = finder_folder()
  if path == "" then
    return
  end

  local ghostty_running = hs.application.get(GHOSTTY_BUNDLE) ~= nil
  local ghostty_installed = hs.application.pathForBundleID(GHOSTTY_BUNDLE) ~= nil
  local iterm_installed = hs.application.pathForBundleID(ITERM_BUNDLE) ~= nil

  -- Prefer Ghostty when it is already running; fall back to iTerm otherwise.
  if ghostty_running and open_finder_in_ghostty(path) then
    return
  end

  if iterm_installed then
    open_finder_in_iterm(path)
    return
  end

  if ghostty_installed and open_finder_in_ghostty(path) then
    return
  end

  hs.notify
    .new({
      title = "Terminal",
      informativeText = "Neither Ghostty nor iTerm2 is installed",
    })
    :send()
end

local function clear_notifications()
  hs.osascript.applescript(CLEAR_NOTIFICATIONS_SCRIPT)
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

  bind_supervisor(keys.finder_terminal, "在终端打开 Finder 目录", open_finder_in_terminal)
  bind_supervisor(keys.clear_notifications, "清除通知", clear_notifications)
end

return M
