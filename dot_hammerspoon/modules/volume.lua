local M = {}

local function change_volume(diff)
  return function()
    local device = hs.audiodevice.defaultOutputDevice()
    if not device then
      return
    end

    local current = device:volume()
    if current == nil then
      return
    end

    local new_volume = math.min(100, math.max(0, math.floor(current + diff)))
    if new_volume > 0 then
      device:setMuted(false)
    end

    hs.alert.closeAll(0.0)
    hs.alert.show("Volume " .. new_volume .. "%", {}, 0.5)
    device:setVolume(new_volume)
  end
end

function M.init()
  hs.hotkey.bind({ "cmd", "alt", "control" }, "Down", change_volume(-3))
  hs.hotkey.bind({ "cmd", "alt", "control" }, "Up", change_volume(3))
end

return M
