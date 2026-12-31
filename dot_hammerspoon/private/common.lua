local M = {}

local shared_apps = {
  { key = "g", name = "Ghostty", id = "com.mitchellh.ghostty" },
}

local function load_private_apps(profile)
  local path = hs.configdir .. "/private/apps." .. profile .. ".private.lua"
  local ok, private_apps = pcall(dofile, path)
  if ok and type(private_apps) == "table" then
    return private_apps
  end
  return {}
end

local function merge_apps(base_apps, override_apps)
  local merged = {}
  local index_by_key = {}

  for _, app in ipairs(base_apps or {}) do
    table.insert(merged, app)
    if app.key then
      index_by_key[string.lower(app.key)] = #merged
    end
  end

  for _, app in ipairs(override_apps or {}) do
    local key = app.key and string.lower(app.key)
    if key and index_by_key[key] then
      merged[index_by_key[key]] = app
    else
      table.insert(merged, app)
      if key then
        index_by_key[key] = #merged
      end
    end
  end

  table.sort(merged, function(a, b)
    return string.lower(a.key or "") < string.lower(b.key or "")
  end)

  return merged
end

local function apply_local_overrides(config)
  local path = hs.configdir .. "/private/local.lua"
  local ok, override = pcall(dofile, path)
  if ok and type(override) == "function" then
    override(config)
  end
end

function M.build_config(profile, apps)
  local config = {
    profile = profile,
    spoons = {
      "AClock",
      "KSheet",
      "CountDown",
      "WinWin",
      "VolumeScroll",
      "MountedVolumes",
      "HeadphoneAutoPause",
      "HSearch",
    },
    modules = {
      "reload",
      "usb",
      "volume",
      "apps",
      "window",
      "screens",
      "system",
      "extras",
    },
    apps = merge_apps(merge_apps(shared_apps, apps), load_private_apps(profile)),
    keys = {
      supervisor = { { "cmd", "shift", "ctrl" }, "Q" },
      help = { { "alt", "shift" }, "/" },
      reload = { { "cmd", "shift", "ctrl" }, "R" },
      appM = { "alt", "A" },
      resizeM = { "alt", "R" },
      countdownM = { "alt", "I" },
      cheatsheetM = { "alt", "S" },
      aclock = { "alt", "T" },
      browser_link = { "alt", "V" },
      hsearch = { "alt", "G" },
      clipshowM = { "alt", "C" },
      finder_terminal = { "alt", "O" },
      clear_notifications = { "alt", "N" },
      lock = { "alt", "L" },
      docs = { "alt", "H" },
      console = { "alt", "Z" },
    },
  }

  apply_local_overrides(config)
  return config
end

return M
