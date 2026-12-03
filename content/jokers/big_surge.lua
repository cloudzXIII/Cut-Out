SMODS.Joker {
    key = 'big_surge',
    atlas = 'CUTOUTJokerEvolutions',
    pos = { x = 8, y = 13 },
    rarity = 2,
    cost = 6,
    blueprint_compat = true,
    discovered = true,

    -- only obtained by evolving a To the Moon
    in_pool = function(self)
        return false
    end,

    config = { extra = { interest = 1, chips = 0, smult = 8 } },

    abn_artist_credits = {
        artist = "TanTinch"
    },

    loc_txt = {
        name = "Big Surge",
        text = {
            "When {C:attention}Blind is selected{} gain",
			"{C:attention}#2#X{} this Joker's {C:money}sell value{} as {C:chips}Chips",
            "Earn an extra {C:money}$#3#{} of interest for every",
            "{C:money}$5{} you have at {C:attention}end of round{}",
			"{C:inactive}Currently:{} {C:chips}+#1#{} {C:inactive}Chips{}",
        }
    },

    loc_vars = function(self, info_queue, card)
        return {
            vars = {
                card.ability.extra.chips,
                card.ability.extra.smult,
                card.ability.extra.interest,
            }
        }
    end,

    add_to_deck = function(self, card, from_debuff)
        G.GAME.interest_amount = G.GAME.interest_amount + card.ability.extra.interest
    end,

    remove_from_deck = function(self, card, from_debuff)
        G.GAME.interest_amount = G.GAME.interest_amount - card.ability.extra.interest
    end,

    calculate = function(self, card, context)
        if context.setting_blind and not context.blueprint then
            card.ability.extra.chips = card.ability.extra.chips
                + card.ability.extra.smult * card.sell_cost
            return {
                message = localize('k_upgrade_ex'),
                colour = G.C.CHIPS,
            }
        end

        if context.joker_main and card.ability.extra.chips > 0 then
            return {
                chips = card.ability.extra.chips,
            }
        end
    end,
}