local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.PERFORMANCE_FPS = "Framerate"
L.PERFORMANCE_FPS_DESC = "Show your frames per second."
L.PERFORMANCE_LATENCY = "Latency"
L.PERFORMANCE_LATENCY_DESC = "Show your latency: the median of your home and world latency, so one spike doesn't throw it off."
L.PERFORMANCE_WINDOW = "Latency Over"
L.PERFORMANCE_WINDOW_DESC = "How far back the latency median looks. The game updates its latency readings about every 30 seconds."
L.PERFORMANCE_COLORS = "Colors"
L.PERFORMANCE_COLORS_DESC = "Green, yellow or red by how good the numbers are: 60 and 30 frames per second, 100 and 250 ms."
L.PERFORMANCE_BOX = "Background"
L.PERFORMANCE_BOX_DESC = "Draw a box behind the numbers. Off: just the text."
L.PERFORMANCE_FPS_TEXT = "%s fps"
L.PERFORMANCE_MS_TEXT = "%s ms"
L.PERFORMANCE_KBS = "%.1f / %.1f KB/s"
L.PERFORMANCE_TIP_FPS = "Framerate"
L.PERFORMANCE_TIP_MEDIAN = "Latency (median, %s)"
L.PERFORMANCE_TIP_HOME = "Home (chat, auction house)"
L.PERFORMANCE_TIP_WORLD = "World (combat, movement)"
L.PERFORMANCE_TIP_BANDWIDTH = "Down / Up"
L.PERFORMANCE_TIP_NOTE = "Move it in Layout Mode (/mfs layout)."
L.PERFORMANCE_TIP_SUITE = "My Forever Suite"
L.PERFORMANCE_TIP_LOADED = "%d of %d modules loaded"
L.PERFORMANCE_TIP_WAITING = "Load when needed: %s"
L.PERFORMANCE_TIP_MEMORY = "Suite memory"
