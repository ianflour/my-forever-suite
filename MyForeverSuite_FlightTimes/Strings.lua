local _, ns = ...
local L = ns.NewLocale("enUS")
if not L then
return
end
L.FLIGHTTIMES_TOOLTIP = "Time on the Flight Map"
L.FLIGHTTIMES_TOOLTIP_DESC = "Show how long each flight takes on the flight map's tooltips: the time you "
.. "flew it before, or a guess from the route's length."
L.FLIGHTTIMES_BAR = "Flight Bar"
L.FLIGHTTIMES_BAR_DESC = "Show a bar of the time left while you fly. Move it in Edit Mode."
L.FLIGHTTIMES_CHAT_DESC = "Say in chat when a route's time is learned."
L.FLIGHTTIMES_TIME = "Flight time: %s"
L.FLIGHTTIMES_ESTIMATE = "Flight time: about %s"
L.FLIGHTTIMES_LEFT = "%s left"
L.FLIGHTTIMES_LEFT_ESTIMATE = "About %s left"
L.FLIGHTTIMES_ELAPSED = "Flying for %s"
L.FLIGHTTIMES_LEARNED = "Learned this flight's time: %s."
