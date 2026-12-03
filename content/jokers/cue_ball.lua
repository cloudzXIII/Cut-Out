SMODS.Joker {
    key = 'cue_ball',
    atlas = 'CUTOUTJokerEvolutions',
    pos = { x = 0, y = 5 }, 
    rarity = 2,
    cost = 6,
    blueprint_compat = true,
    discovered = true,

    -- only obtained by evolving an 8 Ball
    in_pool = function(self)
        return false
    end,

    config = { extra = { spectral_odds = 8, tarot_odds = 4 } },

    abn_artist_credits = {
        artist = "Dogg-Fly"
    },

    loc_txt = {
        name = "Cue Ball",
        text = {
            "Each scored {C:attention}Number{} card has a",
            "{C:green}#1# in #2#{} chance to create a {C:spectral}Spectral{} card",
            "Each scored {C:attention}8{} has a",
            "{C:green}#3# in #4#{} chance to create a {C:tarot}Tarot{} card",
            "{C:inactive}(Must have room)"
        }
    },

    loc_vars = function(self, info_queue, card)
        local spectral_numerator, spectral_denominator = SMODS.get_probability_vars(
            card, 1, card.ability.extra.spectral_odds, 'abn_cue_ball_spectral')
        local tarot_numerator, tarot_denominator = SMODS.get_probability_vars(
            card, 1, card.ability.extra.tarot_odds, 'abn_cue_ball_tarot')
        return {
            vars = {
                spectral_numerator,
                spectral_denominator,
                tarot_numerator,
                tarot_denominator,
            }
        }
    end,

    calculate = function(self, card, context)
        if not (context.individual and context.cardarea == G.play) then return end

        local other_card = context.other_card
        if not ABN_is_number(other_card) then return end
        local rank_id = other_card:get_id()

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

        local function has_room()
            return #G.consumeables.cards + G.GAME.consumeable_buffer < G.consumeables.config.card_limit
        end

        local function create(set, key_append)
            G.GAME.consumeable_buffer = G.GAME.consumeable_buffer + 1
            G.E_MANAGER:add_event(Event({
                trigger = 'before',
                delay = 0.0,
                func = function()
                    SMODS.add_card { set = set, key_append = key_append }
                    G.GAME.consumeable_buffer = math.max(0, G.GAME.consumeable_buffer - 1)
                    return true
                end,
            }))
        end

        if rank_id == 8 and has_room()
            and SMODS.pseudorandom_probability(card, 'abn_cue_ball_tarot', 1, card.ability.extra.tarot_odds, 'abn_cue_ball_tarot') then
            create('Tarot', 'abn_cue_ball_tarot')
            add_message(localize('k_plus_tarot'), G.C.SECONDARY_SET.Tarot)
        end

        if has_room()
            and SMODS.pseudorandom_probability(card, 'abn_cue_ball_spectral', 1, card.ability.extra.spectral_odds, 'abn_cue_ball_spectral') then
            create('Spectral', 'abn_cue_ball_spectral')
            add_message(localize('k_plus_spectral'), G.C.SECONDARY_SET.Spectral)
        end

        return ret
    end,
}
