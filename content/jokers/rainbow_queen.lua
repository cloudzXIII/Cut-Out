SMODS.Joker {
    key = 'rainbow_queen',
    atlas = 'CUTOUTJokerEvolutions',
    pos = { x = 2, y = 6 },
    rarity = 2,
    cost = 6,
    blueprint_compat = true,
    discovered = true,

    -- only obtained by evolving a Shoot the Moon
    in_pool = function(self)
        return false
    end,

    config = { extra = { mult = 13, xchips_per_suit = 0.3 } },

    abn_artist_credits = {
        artist = "Gud"
    },

    loc_txt = {
        name = "Rainbow Queen",
        text = {
			{
				"Each scoring and held {C:attention}Queen{} also",
				"gives its {C:chips}Chip{} value as {C:red}Mult{}",
			},
            {
				"Held {C:attention}Queens{} give {C:red}+#1#{} Mult",
			},
			{
				"{X:chips,C:white}X#2#{} Chips per {C:attention}different",
				"{C:attention}suit{} of {C:attention}Queen{} in scoring hand"
			},
        }
    },

    loc_vars = function(self, info_queue, card)
        return {
            vars = {
                card.ability.extra.mult,
                card.ability.extra.xchips_per_suit,
            }
        }
    end,

    calculate = function(self, card, context)
        if context.individual and context.cardarea == G.play and context.other_card:get_id() == 12 then
            return {
                mult = context.other_card:get_chip_bonus(),
            }
        end

        if context.individual and context.cardarea == G.hand and not context.end_of_round
            and context.other_card:get_id() == 12 then
            return {
                mult = context.other_card:get_chip_bonus() + card.ability.extra.mult,
            }
        end

        if context.joker_main then
            local queen_suits = {}
            local different_queen_suits = 0
            for _, scored_card in ipairs(context.scoring_hand) do
                if scored_card:get_id() == 12 and not SMODS.has_no_suit(scored_card)
                    and not queen_suits[scored_card.base.suit] then
                    queen_suits[scored_card.base.suit] = true
                    different_queen_suits = different_queen_suits + 1
                end
            end

            if different_queen_suits > 0 then
                return {
                    xchips = 1 + card.ability.extra.xchips_per_suit * different_queen_suits,
                }
            end
        end
    end,
}