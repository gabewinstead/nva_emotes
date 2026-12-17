-- ============================================================================
-- CUSTOM STREAMED EMOTES (.ycd files placed in nva_emotes/stream/)
-- ============================================================================
-- Option A: Native NVA Studio Format
-- Drop your .ycd file into nva_emotes/stream/ and register it below:
CustomEmotes = {
    -- Example:
    -- ['mycustompose'] = {
    --     'custom_dict@poses', 'pose_01', 'Custom Pose 01',
    --     category = 'Custom', loop = true, move = false,
    --     prop = { model = 'prop_cs_burger_01', bone = 28422, pos = vector3(0.0, 0.0, 0.0), rot = vector3(0.0, 0.0, 0.0) }
    -- },
}

-- Option B: Direct RPEmotes / DPEmotes Paste-In Compatibility
-- Paste any entries from a free custom emote pack's AnimationListCustom.lua right inside here:
RPEmotesCustom = {
    Emotes = {
        -- Example from free packs:
        -- ['customwave'] = { 'custom@wave', 'wave_clip', 'Custom Wave', AnimationOptions = { EmoteLoop = true, EmoteMoving = true } },
    },
    Dances = {
        -- ['customdance'] = { 'custom@dance', 'dance_clip', 'Custom Dance', AnimationOptions = { EmoteLoop = true } },
    },
    PropEmotes = {
        -- ['customprop'] = { 'custom@prop', 'prop_clip', 'Custom Prop', AnimationOptions = { Prop = 'prop_name', PropBone = 28422, PropPlacement = {0.0, 0.0, 0.0, 0.0, 0.0, 0.0}, EmoteLoop = true, EmoteMoving = true } },
    },
}

-- Auto-merge all custom emotes into EmoteData.Emotes on startup
CreateThread(function()
    for cmd, data in pairs(CustomEmotes) do
        data.category = data.category or 'Custom'
        EmoteData.Emotes[cmd:lower()] = data
    end

    local function importRpGroup(tbl, defaultCat)
        if not tbl then return end
        for cmd, v in pairs(tbl) do
            local opts = v.AnimationOptions or {}
            local entry = {
                v[1],
                v[2],
                v[3] or cmd,
                category = defaultCat,
                loop = opts.EmoteLoop or false,
                move = opts.EmoteMoving or false,
            }
            if opts.Prop and opts.PropPlacement then
                local p = opts.PropPlacement
                entry.prop = {
                    model = opts.Prop,
                    bone = opts.PropBone or 28422,
                    pos = vector3(p[1] or 0.0, p[2] or 0.0, p[3] or 0.0),
                    rot = vector3(p[4] or 0.0, p[5] or 0.0, p[6] or 0.0),
                }
            end
            if opts.SecondProp and opts.SecondPropPlacement then
                local p2 = opts.SecondPropPlacement
                entry.prop2 = {
                    model = opts.SecondProp,
                    bone = opts.SecondPropBone or 58866,
                    pos = vector3(p2[1] or 0.0, p2[2] or 0.0, p2[3] or 0.0),
                    rot = vector3(p2[4] or 0.0, p2[5] or 0.0, p2[6] or 0.0),
                }
            end
            EmoteData.Emotes[cmd:lower()] = entry
        end
    end

    importRpGroup(RPEmotesCustom.Emotes, 'Custom')
    importRpGroup(RPEmotesCustom.Dances, 'Custom')
    importRpGroup(RPEmotesCustom.PropEmotes, 'Custom')
end)
