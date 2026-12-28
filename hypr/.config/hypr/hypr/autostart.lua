-- Session startup commands. These replace exec-once entries from hyprland.conf.

hl.on("hyprland.start", function()
	hl.exec_cmd("bloodshell ipc list >/dev/null 2>&1 || bloodshell run")
	hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
	hl.exec_cmd("pgrep -x hyprpaper >/dev/null || hyprpaper")
	hl.exec_cmd("sleep 5; pgrep -x keepassxc >/dev/null || keepassxc")
	hl.exec_cmd("pgrep -x hypridle >/dev/null || hypridle")
	hl.exec_cmd("wl-paste --type text --watch cliphist store")
	hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
