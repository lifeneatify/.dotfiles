-- Rex config migrated from ~/.tmux.conf and iTerm2.

-- tmux prefix (ctrl+a): send the prefix itself through to the program
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })

-- split window
rex.bind("ctrl+a>-", "pane.split", { direction = "down" })
rex.bind("ctrl+a>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+a>\\", "pane.split", { direction = "right" })

-- select pane
rex.bind("ctrl+a>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+a>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+a>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+a>l", "pane.focus", { direction = "right" })

-- new window
rex.bind("ctrl+a>up", "client.tab.new")

-- kill pane
rex.bind("ctrl+a>q", "pane.close")

-- htop
rex.bind("ctrl+a>shift+1", "pane.split", { direction = "down" })

-- reload config
rex.bind("ctrl+a>r", "client.config.reload")

-- iTerm2: GlobalKeyMap 0xd-0x20000 (shift+enter) sends a newline
rex.bind("shift+enter", "pane.send_key", { key = "enter" })
