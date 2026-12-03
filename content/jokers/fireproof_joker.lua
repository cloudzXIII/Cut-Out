SMODS.Joker {
    key = 'fireproof_joker',
    atlas = 'CUTOUTJokerEvolutions',
    pos = { x = 3, y = 7 },
    rarity = 3,
    cost = 8,
    blueprint_compat = false,
    discovered = true,

    -- only obtained by evolving a Burnt Joker
    in_pool = function(self)
        return false
    end,

    config = { extra = { on_fire = false } },

    abn_artist_credits = {
        artist = "Nevermade"
    },

    loc_txt = {
        name = "Fireproof Joker",
        text = {
            "Upgrade the {C:attention}hand{} and the {C:planet}Planet{} {C:attention}Rank{}",
			"of the first {C:mult}discarded{} hand each round",
            "Upgrade the played {C:attention}hand{} each time",
			"the score catches {C:attention}fire{}"
        }
    },

    calculate = function(self, card, context)
        if context.pre_discard and G.GAME.current_round.discards_used <= 0 and not context.hook then
            local text = G.FUNCS.get_poker_hand_info(G.hand.highlighted)

            card_eval_status_text(card, 'extra', nil, nil, nil, { message = localize('k_upgrade_ex') })
            SMODS.smart_level_up_hand(card, text, false, 1)

            for _, discarded_card in ipairs(G.hand.highlighted) do
                if not SMODS.has_no_rank(discarded_card) then
                    ABN.level_up_rank(card, discarded_card.base.value, 1, true)
                end
            end
        end

        if context.final_scoring_step and G.GAME.blind and SMODS.calculate_round_score() > G.GAME.blind.chips then
            card.ability.extra.on_fire = true
        end

        if context.after and card.ability.extra.on_fire then
            card.ability.extra.on_fire = false
            card_eval_status_text(card, 'extra', nil, nil, nil, { message = localize('k_upgrade_ex') })
            SMODS.smart_level_up_hand(card, context.scoring_name, false, 1)
        end
    end,
}