local _, ns = ...
-- English texts only this module uses: they load with the module.
local L = ns.NewLocale("enUS")
if not L then
return
end
L.DARKMOONDECKS_CARDS = "Cards %d/8, %d to buy: %s"
L.DARKMOONDECKS_ALL_CARDS = "All 8 cards: combine them"
L.DARKMOONDECKS_DECK = "Deck %s"
L.DARKMOONDECKS_HAVE_DECK = "You have the deck: turn it in at the Faire"
L.DARKMOONDECKS_ALT_DECK = "%s has the deck"
L.DARKMOONDECKS_FREE = "have it"
L.DARKMOONDECKS_OWNED = "you have it"
L.DARKMOONDECKS_CLICK = "Click: put what to buy on a shopping list"
L.DARKMOONDECKS_HINT = "Cheapest way: the deck or the cards you're missing. Click one to shop for it."
L.DARKMOONDECKS_NO_PRICES = "No prices yet: scan the auction house with Auctionator."
L.DARKMOONDECKS_NO_AUCTIONATOR = "Darkmoon Decks: shopping lists need Auctionator."
L.DARKMOONDECKS_NOTHING = "Darkmoon Decks: nothing to buy for %s."
L.DARKMOONDECKS_SHOPPING = "Darkmoon Decks: what to buy for %s is on the shopping list \"%s\"."
