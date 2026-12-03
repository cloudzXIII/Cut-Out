SMODS.Joker {
    key = 'return_to_sender',
    atlas = 'CUTOUTJokerEvolutions',
    pos = { x = 7, y = 13 },
    rarity = 2,
    cost = 6,
    blueprint_compat = true,
    discovered = true,

    -- only obtained by evolving a Mail-In Rebate
    in_pool = function(self)
        return false
    end,

    config = { extra = { dollars = 5 } },

    abn_artist_credits = {
        artist = "Dogg-Fly"
    },

    loc_txt = {
        name = "Return to Sender",
        text = {
            "Earn {C:money}$#1#{} for each discarded {C:attention}#2#{}",
            "If the {C:attention}first{} {C:mult}discard{} contains a {C:attention}#2#{}",
			"it doesn't count toward your {C:mult}discards{}",
            "{C:inactive}Rank changes every round"
        }
    },

    loc_vars = function(self, info_queue, card)
        local mail_card = G.GAME and G.GAME.current_round and G.GAME.current_round.mail_card
        local rank = mail_card and mail_card.rank or 'Ace'
        return {
            vars = {
                card.ability.extra.dollars,
                localize(rank, 'ranks'),
            }
        }
    end,

    calculate = function(self, card, context)
        if context.pre_discard and not context.hook and not context.blueprint
            and G.GAME.current_round.discards_used <= 0 then
            for _, highlighted_card in ipairs(G.hand.highlighted) do
                if highlighted_card:get_id() == G.GAME.current_round.mail_card.id then
					G.GAME.current_round.discards_left = G.GAME.current_round.discards_left + 1
                end
            end
        end

        if context.discard and not context.other_card.debuff
            and context.other_card:get_id() == G.GAME.current_round.mail_card.id then
            return {
                dollars = card.ability.extra.dollars,
            }
        end
    end,
}