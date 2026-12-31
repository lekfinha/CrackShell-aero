local cfg = require("config.programs")

-- Switch workspaces 1–10
for i = 1, 10 do
	local key = i % 10 -- 10 maps to key 0
	hl.bind(cfg.mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
end

-- Switch workspaces with mainMod + CTRL + arrow keys
hl.bind(cfg.mainMod .. " + up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(cfg.mainMod .. " + down", hl.dsp.focus({ workspace = "e+1" }))

-- Scroll through workspaces with mainMod + scroll
hl.bind(cfg.mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(cfg.mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Special workspace
--
-- Acá colgaba `on_created_empty = "imv ~/Pictures/Calde/waguri-dance.gif"` en
-- una workspace_rule, que el fork marca como deprecado
-- (`hyprctl deprecated-config`). No se portó: estaba muerto hace rato. No hay
-- paquete imv instalado y ~/Pictures/Calde/waguri-dance.gif no existe.
--
-- Si vuelve, va en esta tecla y no en un handler de "workspace.created", que
-- es lo que sugiere el mensaje de deprecación. Probado: para un espacio
-- especial ese evento no sirve. Un especial vacío no llega a existir —
-- alternarlo sin ventanas no crea nada— así que el evento nunca se emite.
-- Y el comando necesita `{ workspace = "special:scratchpad" }` en las reglas
-- del exec_cmd para reemplazar el contexto que daba la regla vieja, o la
-- ventana abre en el espacio actual.
hl.bind(cfg.mainMod .. " + S", hl.dsp.workspace.toggle_special("scratchpad"))

-- Carrusel o mosaico, por espacio. El estado vive en
-- ~/.config/hypr/state/workspace_layouts y lo vuelve a aplicar
-- config/layouts.lua en cada lectura de la config.
hl.bind(cfg.mainMod .. " + G", hl.dsp.exec_cmd("~/.local/share/scripts/hypr/toggle-layout.sh"))
