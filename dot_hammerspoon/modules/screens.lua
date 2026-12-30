local M = {}

local CHROME_BUNDLE = "com.google.Chrome"
local DEBOUNCE_SEC = 0.5

local function is_builtin(screen)
  local name = screen:name() or ""
  return name:find("Built%-in") ~= nil or name:find("Color LCD") ~= nil or name:find("Liquid Retina") ~= nil
end

local function external_screen()
  local screens = hs.screen.allScreens()
  if #screens < 2 then
    return nil
  end
  for _, screen in ipairs(screens) do
    if not is_builtin(screen) then
      return screen
    end
  end
  local primary = hs.screen.primaryScreen()
  for _, screen in ipairs(screens) do
    if primary and screen:id() ~= primary:id() then
      return screen
    end
  end
  return nil
end

local function nearly_fills(win, screen)
  local frame = win:frame()
  local target = screen:frame()
  return math.abs(frame.x - target.x) < 8
    and math.abs(frame.y - target.y) < 8
    and math.abs(frame.w - target.w) < 8
    and math.abs(frame.h - target.h) < 8
end

local function place_chrome(screen)
  local app = hs.application.get(CHROME_BUNDLE)
  if not app then
    return
  end
  local win = app:focusedWindow() or app:mainWindow()
  if not win or not win:isStandard() then
    return
  end
  local current = win:screen()
  if current and current:id() == screen:id() and nearly_fills(win, screen) then
    return
  end
  win:moveToScreen(screen)
  win:maximize()
end

local function overlaps_screen(frame, screen)
  local target = screen:frame()
  local width = math.min(frame.x + frame.w, target.x + target.w) - math.max(frame.x, target.x)
  local height = math.min(frame.y + frame.h, target.y + target.h) - math.max(frame.y, target.y)
  return width > 20 and height > 20
end

local function rescue_offscreen()
  local home = hs.screen.primaryScreen()
  if not home then
    return
  end
  local screens = hs.screen.allScreens()
  for _, win in ipairs(hs.window.allWindows()) do
    if win:isStandard() and not win:isMinimized() then
      local frame = win:frame()
      local visible = false
      for _, screen in ipairs(screens) do
        if overlaps_screen(frame, screen) then
          visible = true
          break
        end
      end
      if not visible then
        win:moveToScreen(home)
      end
    end
  end
end

local had_external = false

local function apply_layout()
  local ext = external_screen()
  if ext and not had_external then
    place_chrome(ext)
  elseif not ext and had_external then
    rescue_offscreen()
  end
  had_external = ext ~= nil
end

function M.init()
  if M.timer then
    M.timer:stop()
    M.timer = nil
  end
  if M.watcher then
    M.watcher:stop()
  end

  had_external = false
  apply_layout()

  M.watcher = hs.screen.watcher.new(function()
    if M.timer then
      M.timer:stop()
    end
    M.timer = hs.timer.doAfter(DEBOUNCE_SEC, apply_layout)
  end)
  M.watcher:start()
end

return M
