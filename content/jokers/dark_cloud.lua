SMODS.Joker {
    key = 'dark_cloud',
    atlas = 'CUTOUTJokerEvolutions',
    pos = { x = 7, y = 12 }, 
    rarity = 2,
    cost = 7,
    blueprint_compat = true,
    discovered = true,

    in_pool = function(self)
        return false
    end,

    config = { extra = { mult = 9, odds = 9, dollars = 1 } },

    abn_artist_credits = {
        artist = "Sustato"
    },

    loc_txt = {
        name = "Dark Cloud",
        text = {
			{
				"{C:mult}+#1#{} Mult per {C:attention}9{} in your {C:attention}full deck{}",
			},
			{
				"Each scoring {C:attention}9{} has a {C:green}#3# in #4#{} chance",
				"to be {C:attention}copied{} to your hand",
			},
			{
				"Earn {C:money}$#5#{} per {C:attention}9{}",
				"in your {C:attention}full deck{} at the {C:attention}end of round{}",
				"{C:inactive}Currently:{} {C:mult}+#2#{C:inactive} {C:inactive}Mult{} {C:money}+$#6#{}",
			},
        }
    },

    loc_vars = function(self, info_queue, card)
        local nine_tally = 0
        for _, playing_card in ipairs(G.playing_cards or {}) do
            if playing_card:get_id() == 9 then
                nine_tally = nine_tally + 1
            end
        end

        local numerator, denominator = SMODS.get_probability_vars(
            card, 1, card.ability.extra.odds, 'abn_dark_cloud')

        return {
            vars = {
                card.ability.extra.mult,
                card.ability.extra.mult * nine_tally,
                numerator,
                denominator,
                card.ability.extra.dollars,
				card.ability.extra.dollars * nine_tally,
            }
        }
    end,

    calculate = function(self, card, context)
        if context.individual and context.cardarea == G.play and context.other_card:get_id() == 9
            and SMODS.pseudorandom_probability(card, 'abn_dark_cloud', 1, card.ability.extra.odds, 'abn_dark_cloud') then
            G.playing_card = (G.playing_card and G.playing_card + 1) or 1
            local copied_card = copy_card(context.other_card, nil, nil, G.playing_card)
            copied_card:add_to_deck()
            G.deck.config.card_limit = G.deck.config.card_limit + 1
            table.insert(G.playing_cards, copied_card)
            G.hand:emplace(copied_card)
            copied_card.states.visible = nil

            G.E_MANAGER:add_event(Event({
                func = function()
                    copied_card:start_materialize()
                    return true
                end
            }))

            return {
                message = localize('k_copied_ex'),
                colour = G.C.ATTENTION,
                card = card,
                playing_cards_created = { true },
            }
        end

        if context.joker_main then
            local nine_tally = 0
            for _, playing_card in ipairs(G.playing_cards or {}) do
                if playing_card:get_id() == 9 then
                    nine_tally = nine_tally + 1
                end
            end

            if nine_tally > 0 then
                return {
                    mult = card.ability.extra.mult * nine_tally,
                }
            end
        end
    end,

    calc_dollar_bonus = function(self, card)
        local nine_tally = 0
        for _, playing_card in ipairs(G.playing_cards or {}) do
            if playing_card:get_id() == 9 then
                nine_tally = nine_tally + 1
            end
        end

        if nine_tally > 0 then
            return card.ability.extra.dollars * nine_tally
        end
    end,
}