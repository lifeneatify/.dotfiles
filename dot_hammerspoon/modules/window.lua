local M = {}

function M.init(config)
  local modal_mgr = spoon.ModalMgr
  local winwin = spoon.WinWin
  if not modal_mgr or not winwin then
    return
  end

  modal_mgr:new("resizeM")
  local cmodal = modal_mgr.modal_list["resizeM"]

  cmodal:bind("", "escape", "退出", function()
    modal_mgr:deactivate({ "resizeM" })
  end)
  cmodal:bind("", "Q", "退出", function()
    modal_mgr:deactivate({ "resizeM" })
  end)
  cmodal:bind("", "tab", "键位提示", function()
    modal_mgr:toggleCheatsheet()
  end)

  -- 微调移动
  cmodal:bind(
    "",
    "A",
    "向左移动",
    function()
      winwin:stepMove("left")
    end,
    nil,
    function()
      winwin:stepMove("left")
    end
  )
  cmodal:bind(
    "",
    "D",
    "向右移动",
    function()
      winwin:stepMove("right")
    end,
    nil,
    function()
      winwin:stepMove("right")
    end
  )
  cmodal:bind(
    "",
    "W",
    "向上移动",
    function()
      winwin:stepMove("up")
    end,
    nil,
    function()
      winwin:stepMove("up")
    end
  )
  cmodal:bind(
    "",
    "S",
    "向下移动",
    function()
      winwin:stepMove("down")
    end,
    nil,
    function()
      winwin:stepMove("down")
    end
  )

  -- 半屏
  cmodal:bind("", "H", "左半屏", function()
    winwin:stash()
    winwin:moveAndResize("halfleft")
  end)
  cmodal:bind("", "L", "右半屏", function()
    winwin:stash()
    winwin:moveAndResize("halfright")
  end)
  cmodal:bind("", "K", "上半屏", function()
    winwin:stash()
    winwin:moveAndResize("halfup")
  end)
  cmodal:bind("", "J", "下半屏", function()
    winwin:stash()
    winwin:moveAndResize("halfdown")
  end)

  -- 四角
  cmodal:bind("", "Y", "屏幕左上角", function()
    winwin:stash()
    winwin:moveAndResize("cornerNW")
  end)
  cmodal:bind("", "O", "屏幕右上角", function()
    winwin:stash()
    winwin:moveAndResize("cornerNE")
  end)
  cmodal:bind("", "U", "屏幕左下角", function()
    winwin:stash()
    winwin:moveAndResize("cornerSW")
  end)
  cmodal:bind("", "I", "屏幕右下角", function()
    winwin:stash()
    winwin:moveAndResize("cornerSE")
  end)

  -- 常用布局
  cmodal:bind("", "F", "全屏", function()
    winwin:stash()
    winwin:moveAndResize("fullscreen")
  end)
  cmodal:bind("", "C", "居中", function()
    winwin:stash()
    winwin:moveAndResize("center")
  end)
  cmodal:bind("", "G", "左三分之二屏居中分屏", function()
    winwin:stash()
    winwin:moveAndResize("centermost")
  end)
  cmodal:bind("", "Z", "展示显示", function()
    winwin:stash()
    winwin:moveAndResize("show")
  end)
  cmodal:bind("", "V", "编辑显示", function()
    winwin:stash()
    winwin:moveAndResize("shows")
  end)
  cmodal:bind("", "X", "二分之一居中分屏", function()
    winwin:stash()
    winwin:moveAndResize("center-2")
  end)

  -- 缩放与微调大小
  cmodal:bind(
    "",
    "=",
    "窗口放大",
    function()
      winwin:moveAndResize("expand")
    end,
    nil,
    function()
      winwin:moveAndResize("expand")
    end
  )
  cmodal:bind(
    "",
    "-",
    "窗口缩小",
    function()
      winwin:moveAndResize("shrink")
    end,
    nil,
    function()
      winwin:moveAndResize("shrink")
    end
  )
  cmodal:bind(
    "ctrl",
    "H",
    "向左收缩窗口",
    function()
      winwin:stepResize("left")
    end,
    nil,
    function()
      winwin:stepResize("left")
    end
  )
  cmodal:bind(
    "ctrl",
    "L",
    "向右扩展窗口",
    function()
      winwin:stepResize("right")
    end,
    nil,
    function()
      winwin:stepResize("right")
    end
  )
  cmodal:bind(
    "ctrl",
    "K",
    "向上收缩窗口",
    function()
      winwin:stepResize("up")
    end,
    nil,
    function()
      winwin:stepResize("up")
    end
  )
  cmodal:bind(
    "ctrl",
    "J",
    "向下扩展窗口",
    function()
      winwin:stepResize("down")
    end,
    nil,
    function()
      winwin:stepResize("down")
    end
  )

  -- 跨屏移动与撤销/重做
  cmodal:bind("", "left", "窗口移至左边屏幕", function()
    winwin:stash()
    winwin:moveToScreen("left")
  end)
  cmodal:bind("", "right", "窗口移至右边屏幕", function()
    winwin:stash()
    winwin:moveToScreen("right")
  end)
  cmodal:bind("", "up", "窗口移至上边屏幕", function()
    winwin:stash()
    winwin:moveToScreen("up")
  end)
  cmodal:bind("", "down", "窗口移至下边屏幕", function()
    winwin:stash()
    winwin:moveToScreen("down")
  end)
  cmodal:bind("", "space", "窗口移至下一个屏幕", function()
    winwin:stash()
    winwin:moveToScreen("next")
  end)
  cmodal:bind("", "B", "撤销最后一个窗口操作", function()
    winwin:undo()
  end)
  cmodal:bind("", "R", "重做最后一个窗口操作", function()
    winwin:redo()
  end)

  -- 三分屏
  cmodal:bind("", "[", "左三分之二屏", function()
    winwin:stash()
    winwin:moveAndResize("mostleft")
  end)
  cmodal:bind("", "]", "右三分之二屏", function()
    winwin:stash()
    winwin:moveAndResize("mostright")
  end)
  cmodal:bind("", ",", "左三分之一屏", function()
    winwin:stash()
    winwin:moveAndResize("lesshalfleft")
  end)
  cmodal:bind("", ".", "中三分之一屏", function()
    winwin:stash()
    winwin:moveAndResize("onethird")
  end)
  cmodal:bind("", "/", "右三分之一屏", function()
    winwin:stash()
    winwin:moveAndResize("lesshalfright")
  end)

  cmodal:bind("", "t", "将光标移至所在窗口中心位置", function()
    winwin:centerCursor()
  end)

  local keys = config.keys and config.keys.resizeM
  if keys and keys[2] and #keys[2] > 0 then
    modal_mgr.supervisor:bind(keys[1], keys[2], "进入窗口管理模式", function()
      modal_mgr:deactivateAll()
      modal_mgr:activate({ "resizeM" }, "#B22222")
    end)
  end
end

return M
