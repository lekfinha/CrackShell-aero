local M = {}

M.terminal = "kitty"
-- Was superfile in a kitty window, but spf isn't installed, so
-- kitty-run.sh's exec failed and the terminal closed the instant it
-- opened -- which is what SUPER+E looked like from the outside.
M.fileManager = "dolphin"

M.menuName = "rofi"
M.menu = M.menuName .. " -show drun -modi drun -show-icons"

M.browser = "zen-browser"
M.discord = "vesktop"
M.office = "onlyoffice-desktopeditors"
M.volumeMixer = "pavucontrol"
M.wifi = "kitty ~/.config/hypr/scripts/kitty-run.sh nmtui"

M.bar = "qs -n"
M.closeBar = "qs kill"

M.mainMod = "SUPER"

return M
