Config = {}

-- Menu & Keybinds
Config.MenuPosition     = 'right'       -- 'right' or 'left'
Config.MenuKeybind      = 'F3'          -- Default key to open Emote Menu (rebindable in GTA settings)
Config.MenuCommand      = 'emotemenu'   -- Also registers /emotes
Config.HandsUpKeybind   = 'X'           -- Cancels active emote if playing; toggles Hands-Up (walkable) if idle
Config.HandsUpCommand   = 'handsup'     -- Also registers /hu

-- Commands
Config.EmoteCommand     = 'e'           -- /e [name] (e.g. /e dance, /e sit)
Config.CancelCommand    = 'emotecancel' -- Also registers /ec
Config.WalkCommand      = 'walk'        -- /walk [name]
Config.MoodCommand      = 'mood'        -- /mood [name]

-- Gameplay Rules
Config.AllowInVehicle   = false         -- Allow upper-body emotes inside vehicles
Config.DisarmOnEmote    = true          -- Holster weapon when playing an emote or putting hands up
Config.SharedMaxDist    = 3.0           -- Max distance (meters) for shared emotes
Config.SharedTimeout    = 12            -- Seconds before a shared emote request expires
Config.PersistWalkMood  = true          -- Save selected Walk Style & Facial Mood locally via KVP
