-- This resource triggers no events of its own. It listens to one from the character resource: the player's stats
-- (and the drugs in the blood) as they change.
-- server to client (from character)
addEvent("characterStatsSynced", true) -- stats table; drugs.Lsd decides whether this resource leaves the sky alone
