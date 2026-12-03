SMODS.Joker {
    key = 'tracing_paper',
    atlas = 'CUTOUTJokerEvolutions',
    pos = { x = 1, y = 7 },
    rarity = 3,
    cost = 8,
    blueprint_compat = false,
    discovered = true,

    -- only obtained by evolving an Invisible Joker
    in_pool = function(self)
        return false
    end,

    abn_use_config = { colour = G.C.PURPLE, text = "TRACE" },

    abn_artist_credits = {
        artist = "Honkz"
    },

    loc_txt = {
        name = "Tracing Paper",
        text = {
            "Select a {C:attention}Joker{} to create",
            "a {C:dark_edition}Negative{} {C:abn_perishable}Perishable{} copy",
            "and create an {C:attention}Invisible Joker{}",
            "{C:inactive}(Destroys this Joker when used)"
        }
    },

    can_use = function(self, card)
        if G.jokers and G.jokers.highlighted and #G.jokers.highlighted > 0 then
            local valid_targets = 0
            for i = 1, #G.jokers.highlighted do
                if G.jokers.highlighted[i] ~= card then
                    valid_targets = valid_targets + 1
                end
            end
            return valid_targets == 1
        end
        return false
    end,

    use = function(self, card)
        local target
        for i = 1, #G.jokers.highlighted do
            if G.jokers.highlighted[i] ~= card then
                target = G.jokers.highlighted[i]
                break
            end
        end

        for _, highlighted_joker in ipairs(G.jokers.highlighted) do
            highlighted_joker.highlighted = false
        end
        G.jokers.highlighted = {}

        if not target then return end

        G.E_MANAGER:add_event(Event({
            trigger = 'immediate',
            func = function()
                target:juice_up(0.5, 0.5)

                local copy = copy_card(target)
                copy:set_edition({ negative = true }, true, true)
                copy:add_sticker('perishable', true)
                copy:add_to_deck()
                G.jokers:emplace(copy)
                copy:juice_up(0.6, 0.6)
                return true
            end
        }))

        G.E_MANAGER:add_event(Event({
            trigger = 'after',
            delay = 0.3,
            func = function()
                play_sound('tarot1')
                card:start_dissolve()
                return true
            end
        }))

        G.E_MANAGER:add_event(Event({
            trigger = 'after',
            delay = 0.5,
            func = function()
                SMODS.add_card { key = 'j_invisible' }
                return true
            end
        }))
    end,
}