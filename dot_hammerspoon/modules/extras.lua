local M = {}

local function setup_countdown(keys)
  local modal_mgr = spoon.ModalMgr
  if not spoon.CountDown then
    return
  end

  modal_mgr:new("countdownM")
  local cmodal = modal_mgr.modal_list["countdownM"]
  cmodal:bind("", "escape", "退出面板", function()
    modal_mgr:deactivate({ "countdownM" })
  end)
  cmodal:bind("", "Q", "退出面板", function()
    modal_mgr:deactivate({ "countdownM" })
  end)
  cmodal:bind("", "0", "1 分钟", function()
    spoon.CountDown:startFor(1)
    modal_mgr:deactivate({ "countdownM" })
  end)
  for i = 1, 9 do
    cmodal:bind("", tostring(i), string.format("%s 分钟", 10 * i), function()
      spoon.CountDown:startFor(10 * i)
      modal_mgr:deactivate({ "countdownM" })
    end)
  end
  cmodal:bind("", "return", "25 分钟", function()
    spoon.CountDown:startFor(25)
    modal_mgr:deactivate({ "countdownM" })
  end)
  cmodal:bind("", "space", "暂停和恢复倒计时", function()
    spoon.CountDown:pauseOrResume()
    modal_mgr:deactivate({ "countdownM" })
  end)

  if keys and keys[2] and #keys[2] > 0 then
    modal_mgr.supervisor:bind(keys[1], keys[2], "进入倒计时面板", function()
      modal_mgr:deactivateAll()
      modal_mgr:activate({ "countdownM" }, "#FF6347", true)
    end)
  end
end

local function setup_cheatsheet(keys)
  local modal_mgr = spoon.ModalMgr
  if not spoon.KSheet then
    return
  end

  modal_mgr:new("cheatsheetM")
  local cmodal = modal_mgr.modal_list["cheatsheetM"]
  cmodal:bind("", "escape", "退出快捷键面板", function()
    spoon.KSheet:hide()
    modal_mgr:deactivate({ "cheatsheetM" })
  end)
  cmodal:bind("", "Q", "退出快捷键面板", function()
    spoon.KSheet:hide()
    modal_mgr:deactivate({ "cheatsheetM" })
  end)

  if keys and keys[2] and #keys[2] > 0 then
    modal_mgr.supervisor:bind(keys[1], keys[2], "显示应用快捷键", function()
      spoon.KSheet:show()
      modal_mgr:deactivateAll()
      modal_mgr:activate({ "cheatsheetM" })
    end)
  end
end

local function setup_aclock(keys)
  if spoon.AClock and keys and keys[2] and #keys[2] > 0 then
    spoon.ModalMgr.supervisor:bind(keys[1], keys[2], "时钟", function()
      spoon.AClock:toggleShow()
    end)
  end
end

local function setup_hsearch(keys)
  if spoon.HSearch and keys and keys[2] and #keys[2] > 0 then
    spoon.ModalMgr.supervisor:bind(keys[1], keys[2], "启动 Hammerspoon 搜索", function()
      spoon.HSearch:toggleShow()
    end)
  end
end

function M.init(config)
  if not spoon.ModalMgr then
    return
  end

  local keys = config.keys or {}
  setup_countdown(keys.countdownM)
  setup_cheatsheet(keys.cheatsheetM)
  setup_aclock(keys.aclock)
  setup_hsearch(keys.hsearch)
end

return M
