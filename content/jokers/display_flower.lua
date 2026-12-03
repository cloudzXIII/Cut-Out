SMODS.Joker {
    key = 'display_flower',
    atlas = 'CUTOUTJokerEvolutions',
    pos = { x = 0, y = 6 }, 
    rarity = 2,
    cost = 6,
    blueprint_compat = true,
    discovered = true,

    in_pool = function(self)
        return false
    end,

    config = { extra = { xmult = 4, flower_pot_xmult = 3 } },

    abn_artist_credits = {
        artist = "Dogg-Fly"
    },

    loc_txt = {
        name = "Display Flower",
        text = {
            "{X:mult,C:white}X#1#{} Mult if hand contains",
			"{C:attention}4{} different suits",
            "{X:mult,C:white}X#2#{} Mult if hand contains",
            "a {C:diamonds}Diamond{}, {C:clubs}Club{}, {C:hearts}Heart{}, and {C:spades}Spade{}"
        }
    },

    loc_vars = function(self, info_queue, card)
        return {
            vars = {
                card.ability.extra.xmult,
                card.ability.extra.flower_pot_xmult,
            }
        }
    end,

    calculate = function(self, card, context)
        if context.joker_main then
            local suits_present = {}
            local different_suits = 0
            for _, scored_card in ipairs(context.scoring_hand) do
                if not SMODS.has_no_suit(scored_card) and not suits_present[scored_card.base.suit] then
                    suits_present[scored_card.base.suit] = true
                    different_suits = different_suits + 1
                end
            end

            if different_suits >= 4 then
                local effect = { xmult = card.ability.extra.xmult }

                if suits_present.Diamonds and suits_present.Clubs and suits_present.Hearts and suits_present.Spades then
                    effect.extra = { xmult = card.ability.extra.flower_pot_xmult }
                end

                return effect
            end
        end
    end,
}