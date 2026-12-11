local function apply_private_config(app_list)
  hspoon_list = {
    "AClock",
    "KSheet",
    "CountDown",
    "WinWin",
    "VolumeScroll",
    "MountedVolumes",
    "HeadphoneAutoPause",
    "HSearch",
  }

  hsapp_list = app_list

  hswhints_keys = {"alt", "tab"}
  hsappM_keys = {"alt", "A"}
  hscountdM_keys = {"alt", "I"}
  hsresizeM_keys = {"alt", "R"}
  hscheats_keys = {"alt", "S"}
  hsaclock_keys = {"alt", "T"}
  hstype_keys = {"alt", "V"}
  hsconsole_keys = {"alt", "Z"}
  hsupervisor_keys = {{"cmd", "shift", "ctrl"}, "Q"}
  hsreload_keys = {{"cmd", "shift", "ctrl"}, "R"}
  hshelp_keys = {{"alt", "shift"}, "/"}
end

return apply_private_config
