local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.LIBRARY_OPEN = "Library Books Window"
L.LIBRARY_OPEN_BUTTON = "Open"
L.LIBRARY_OPEN_DESC = "Open or close the Library Books window. You can also type /library."
L.LIBRARY_MACRO_WHAT = "Library Books window"
L.LIBRARY_SLASH_HELP = "open the Library Books window"
L.LIBRARY_MAP_PINS = "Map Pins"
L.LIBRARY_MAP_PINS_DESC = "A book on the world map where each book you haven't handed in lies."
L.LIBRARY_HIDE_DONE = "Hide handed in"
L.LIBRARY_HIDE_DONE_DESC = "Leave the books you've handed in out of the window's list."
L.LIBRARY_STATE_DONE = "Handed in"
L.LIBRARY_STATE_LOG = "In your quest log: take it to the librarian"
L.LIBRARY_STATE_FIND = "Still to find"
L.LIBRARY_CLICK = "Click to set a waypoint."
L.LIBRARY_IN_DUNGEON = "In a dungeon"
L.LIBRARY_NO_SPOT = "Unknown spot"
L.LIBRARY_SUMMARY = "Handed in: %d of %d. Librarian: %s"
L.LIBRARY_MILESTONE = "%d books: %s"
L.LIBRARY_DONE = "(done)"
L.LIBRARY_READY = "(ready: go to the librarian)"
L.LIBRARY_GO = "Waypoint: Librarian"
L.LIBRARY_SOURCE = "Books and spots: QuestieDB"
L.LIBRARY_ROUTE = "Route: all books"
L.LIBRARY_ROUTE_STOP = "Stop the route"
L.LIBRARY_ROUTE_DESC = "A waypoint on the nearest book you still have to find. When you pick it up, the waypoint moves on to the next nearest, until you have them all; then it takes you to the librarian."
L.LIBRARY_ROUTE_NEXT = "Library: next book %s (%s)."
L.LIBRARY_ROUTE_DONE = "Library: no book left to find. Take them to %s."
