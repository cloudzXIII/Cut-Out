SMODS.Joker {
    key = 'private_parking',
    atlas = 'CUTOUTJokerEvolutions',
    pos = { x = 6, y = 13 },
    rarity = 2,
    cost = 6,
    blueprint_compat = true,
    discovered = true,

    -- only obtained by evolving a Reserved Parking
    in_pool = function(self)
        return false
    end,

    config = { extra = { stop = false, odds = 2, dollars = 1 } },

    abn_artist_credits = {
        artist = "Dogg-Fly"
    },

    loc_txt = {
        name = "Private Parking",
        text = {
            "{C:attention}Face{} cards held in hand count toward scoring",
            "Each {C:attention}face{} card held in hand has a",
            "{C:green}#1# in #2#{} chance to give {C:money}$#3#{}"
        }
    },

    loc_vars = function(self, info_queue, card)
        local numerator, denominator = SMODS.get_probability_vars(
            card, 1, card.ability.extra.odds, 'abn_private_parking')
        return {
            vars = {
                numerator,
                denominator,
                card.ability.extra.dollars,
            }
        }
    end,

    calculate = function(self, card, context)
        if not card.ability.extra.stop and context.individual and context.cardarea == G.play then
            if context.other_card == context.scoring_hand[#context.scoring_hand] then
                card.ability.extra.stop = true
                for i = 1, #G.hand.cards do
                    local hand_card = G.hand.cards[i]
                    if hand_card:is_face() then
                        SMODS.score_card(hand_card, context)
                    end
                end
                card.ability.extra.stop = false
            end
        end

        if context.individual and context.cardarea == G.hand and not context.end_of_round then
            if context.other_card:is_face()
                and SMODS.pseudorandom_probability(card, 'abn_private_parking', 1, card.ability.extra.odds, 'abn_private_parking') then
                if context.other_card.debuff then
                    return {
                        message = localize('k_debuffed'),
                        colour = G.C.RED,
                    }
                else
                    return {
                        dollars = card.ability.extra.dollars,
                    }
                end
            end
        end
    end,
}