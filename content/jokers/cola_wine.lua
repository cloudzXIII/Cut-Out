SMODS.Joker {
    key = 'cola_wine',
    atlas = 'CUTOUTJokerEvolutions',
    pos = { x = 8, y = 14 },
    rarity = 2,
    cost = 6,
    blueprint_compat = false,
    eternal_compat = false,
    discovered = true,

    -- only obtained by evolving a Diet Cola
    in_pool = function(self)
        return false
    end,

    abn_artist_credits = {
        artist = "Dogg-Fly"
    },

    loc_txt = {
        name = "Cola Wine",
        text = {
            "After a {C:attention}Boss Blind{} is {C:attention}defeated{}",
			"Create a random {C:attention}Modded Tag{}",
            "Sell this Joker to give the",
			"{C:attention}Discontinued{} {C:dark_edition}Enhancement{} to all Jokers",
        }
    },
	
	loc_vars = function(self, info_queue, card)
        info_queue[#info_queue + 1] = G.P_CENTERS.m_abn_discontinued
    end,

    calculate = function(self, card, context)
        if context.end_of_round and context.main_eval and not context.blueprint
            and G.GAME.blind and G.GAME.blind.boss then
            local tag_keys = {}
            for tag_key, tag_center in pairs(G.P_TAGS) do
                if tag_center.original_mod and not (tag_center.config and tag_center.config.hazard) then
                    tag_keys[#tag_keys + 1] = tag_key
                end
            end
            table.sort(tag_keys)

            if #tag_keys > 0 then
                local chosen_tag_key = pseudorandom_element(tag_keys, pseudoseed('abn_cola_wine'))
                G.E_MANAGER:add_event(Event({
                    func = function()
                        add_tag(Tag(chosen_tag_key))
                        play_sound('generic1', 0.9 + math.random() * 0.1, 0.8)
                        play_sound('holo1', 1.2 + math.random() * 0.1, 0.4)
                        return true
                    end
                }))
                return {
                    message = "+1 Tag",
                    colour = G.C.ATTENTION,
                }
            end
        end

        if context.selling_self and not context.blueprint then
            for _, other_joker in ipairs(G.jokers.cards) do
                if other_joker ~= card then
                    other_joker:add_sticker('abn_stk_discontinued', true)
                    other_joker:juice_up(0.5, 0.5)
                end
            end
        end
    end,
}