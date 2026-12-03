SMODS.Joker {
    key = 'hallucinogenic_joker',
    atlas = 'CUTOUTJokerEvolutions',
    pos = { x = 9, y = 13 },
    rarity = 2,
    cost = 6,
    blueprint_compat = true,
    discovered = true,

    -- only obtained by evolving a Hallucination
    in_pool = function(self)
        return false
    end,

    config = { extra = { spectral_odds = 5, nightshift_odds = 7, tarot_odds = 2 } },

    abn_artist_credits = {
        artist = "Honkz"
    },

    loc_txt = {
        name = "Hallucinogenic Joker",
        text = {
            "When any {C:attention}Booster Pack{} is opened:",
            "{C:green}#1# in #2#{} chance to create a {C:dark_edition}Negative{} {C:attention}Modded{} {C:spectral}Spectral{} card",
            "{C:green}#3# in #4#{} chance to create a {C:dark_edition}Negative{} {C:nightshift_cards}Nightshift{} card",
            "{C:green}#5# in #6#{} chance to create a {C:tarot}Tarot{} card",
            "{C:inactive}(Must have room)"
        }
    },

    loc_vars = function(self, info_queue, card)
        local spectral_numerator, spectral_denominator = SMODS.get_probability_vars(
            card, 1, card.ability.extra.spectral_odds, 'abn_hallucinogenic_spectral')
        local nightshift_numerator, nightshift_denominator = SMODS.get_probability_vars(
            card, 1, card.ability.extra.nightshift_odds, 'abn_hallucinogenic_nightshift')
        local tarot_numerator, tarot_denominator = SMODS.get_probability_vars(
            card, 1, card.ability.extra.tarot_odds, 'abn_hallucinogenic_tarot')
        return {
            vars = {
                spectral_numerator,
                spectral_denominator,
                nightshift_numerator,
                nightshift_denominator,
                tarot_numerator,
                tarot_denominator,
            }
        }
    end,

    calculate = function(self, card, context)
        if context.open_booster then
            local nightshift_set = 'nightshift_cards'

            local ret
            local function add_message(message, colour)
                local effect = { message = message, colour = colour, message_card = context.blueprint_card or card }
                if not ret then
                    ret = effect
                else
                    local tail = ret
                    while tail.extra do tail = tail.extra end
                    tail.extra = effect
                end
            end

            if #G.consumeables.cards + G.GAME.consumeable_buffer < G.consumeables.config.card_limit
                and SMODS.pseudorandom_probability(card, 'abn_hallucinogenic_tarot', 1, card.ability.extra.tarot_odds, 'abn_hallucinogenic_tarot') then
                G.GAME.consumeable_buffer = G.GAME.consumeable_buffer + 1
                G.E_MANAGER:add_event(Event({
                    trigger = 'before',
                    delay = 0.0,
                    func = function()
                        SMODS.add_card { set = 'Tarot', key_append = 'abn_hallucinogenic_tarot' }
                        G.GAME.consumeable_buffer = math.max(0, G.GAME.consumeable_buffer - 1)
                        return true
                    end,
                }))
                add_message(localize('k_plus_tarot'), G.C.SECONDARY_SET.Tarot)
            end

            if SMODS.pseudorandom_probability(card, 'abn_hallucinogenic_spectral', 1, card.ability.extra.spectral_odds, 'abn_hallucinogenic_spectral') then
                local modded_spectrals = {}
                for _, center in ipairs(G.P_CENTER_POOLS.Spectral) do
                    if center.original_mod and not center.hidden then
                        modded_spectrals[#modded_spectrals + 1] = center.key
                    end
                end

                if #modded_spectrals > 0 then
                    local spectral_key = pseudorandom_element(modded_spectrals, pseudoseed('abn_hallucinogenic_spectral'))
                    G.E_MANAGER:add_event(Event({
                        trigger = 'before',
                        delay = 0.0,
                        func = function()
                            SMODS.add_card { key = spectral_key, edition = 'e_negative', key_append = 'abn_hallucinogenic_spectral' }
                            return true
                        end,
                    }))
                    add_message(localize('k_plus_spectral'), G.C.SECONDARY_SET.Spectral)
                end
            end

            if G.P_CENTER_POOLS[nightshift_set] and #G.P_CENTER_POOLS[nightshift_set] > 0
                and SMODS.pseudorandom_probability(card, 'abn_hallucinogenic_nightshift', 1, card.ability.extra.nightshift_odds, 'abn_hallucinogenic_nightshift') then
                G.E_MANAGER:add_event(Event({
                    trigger = 'before',
                    delay = 0.0,
                    func = function()
                        SMODS.add_card { set = nightshift_set, edition = 'e_negative', key_append = 'abn_hallucinogenic_nightshift' }
                        return true
                    end,
                }))
                add_message("+1 Nightshift", G.C.DARK_EDITION)
            end

            return ret
        end
    end,
}