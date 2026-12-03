ABN = ABN or {}
ABN.evolutions = {} 
function ABN.add_evolution(key, evo, amount, opts)
    opts = opts or {}
    ABN.evolutions[key] = {
        key = key,
        evo = evo,
        amount = amount,
        progress = opts.progress,
        on_tag = opts.on_tag,
        carry = opts.carry,
        per_blind = opts.per_blind,
        on_evolve = opts.on_evolve,
        loc = opts.loc,
    }
end
 
function ABN.get_evolution(card)
    if not (card and card.config and card.config.center and card.ability) then return nil end
    if card.ability.set ~= 'Joker' then return nil end
    return ABN.evolutions[card.config.center.key]
end
 
function Card:abn_init_evo()
    if not self.ability.abn_evo and ABN.get_evolution(self) then
        self.ability.abn_evo = { progress = 0, ready = false }
    end
end
 
function Card:abn_add_progress(n)
    local evo = ABN.get_evolution(self)
    if not evo then return end
    self:abn_init_evo()
    local state = self.ability.abn_evo
    state.progress = state.progress + (n or 1)
    if state.progress >= evo.amount and not state.ready then
        state.ready = true
        card_eval_status_text(self, 'extra', nil, nil, nil,
            { message = localize('k_abn_evo_ready'), colour = G.C.GOLD })
    end
end
 
function Card:abn_can_evolve()
    local evo = ABN.get_evolution(self)
    if not evo or self.debuff or self.area ~= G.jokers then return false end
    if not G.P_CENTERS[evo.evo] then return false end
    local state = self.ability.abn_evo
    return (state and state.ready) and true or false
end
 
-- Feed every joker's contexts to its evolution's progress function
-- progress(card, context, ret): ret is what the joker itself returned for this context
local calculate_joker_ref = Card.calculate_joker
function Card:calculate_joker(context)
    local ret, post = calculate_joker_ref(self, context)
    if not (context.blueprint or context.retrigger_joker_check or context.retrigger_joker or self.debuff) then
        local evo = ABN.get_evolution(self)
        if evo then
            self:abn_init_evo()
            local state = self.ability.abn_evo
            if evo.per_blind and context.setting_blind and not state.ready then
                state.progress = 0
            end
            if evo.progress then
                local n = evo.progress(self, context, ret)
                if type(n) == 'number' and n > 0 then self:abn_add_progress(n) end
            end
        end
    end
    return ret, post
end
 
local add_to_deck_ref = Card.add_to_deck
function Card:add_to_deck(from_debuff)
    add_to_deck_ref(self, from_debuff)
    self:abn_init_evo()
end
 
function Card:abn_evolve()
    local evo = ABN.get_evolution(self)
    if not (evo and self:abn_can_evolve()) then return end
 
    local area = self.area
    stop_use()
    G.CONTROLLER.locks.abn_evolve = true
    if self.children.use_button then self.children.use_button:remove(); self.children.use_button = nil end
    if self.children.sell_button then self.children.sell_button:remove(); self.children.sell_button = nil end
 
    G.GAME.abn_evolution_total = (G.GAME.abn_evolution_total or 0) + 1
    SMODS.calculate_context({
        abn_evolution = true,
        abn_evolved_card = self,
        abn_evolved_from = evo.key,
        abn_evolved_to = evo.evo,
    })
 
    -- Snapshot what must survive set_ability
    local kept = {}
    for _, k in ipairs({ 'eternal', 'perishable', 'perish_tally', 'rental', 'pinned' }) do
        kept[k] = self.ability[k]
    end
    for k in pairs(SMODS.Stickers or {}) do kept[k] = self.ability[k] end
 
    local carried = {}
    for _, k in ipairs(evo.carry or {}) do
        carried[k] = {
            top = self.ability[k],
            extra = type(self.ability.extra) == 'table' and self.ability.extra[k] or nil,
        }
    end
 
    -- Old values handed to on_evolve
    local old = {
        x_mult = self.ability.x_mult,
        mult = self.ability.mult,
        t_mult = self.ability.t_mult,
        t_chips = self.ability.t_chips,
        extra = type(self.ability.extra) == 'table' and copy_table(self.ability.extra) or self.ability.extra,
    }
 
    G.E_MANAGER:add_event(Event({ trigger = 'after', delay = 0.2, func = function()
        play_sound('whoosh1')
        self:juice_up(0.3, 0.4)
        return true
    end }))
 
    G.E_MANAGER:add_event(Event({ trigger = 'after', delay = 0.3, func = function()
        self:start_materialize({ G.C.GOLD }, true)
        play_sound('explosion_release1')
        self:juice_up(0.3, 0.5)
 
        local was_in_deck = self.added_to_deck
        if was_in_deck then self:remove_from_deck(true) end
        self:set_ability(G.P_CENTERS[evo.evo], true)
 
        for k, v in pairs(kept) do
            if v ~= nil then self.ability[k] = v end
        end
        for k, v in pairs(carried) do
            if v.top ~= nil then self.ability[k] = v.top end
            if v.extra ~= nil and type(self.ability.extra) == 'table' then self.ability.extra[k] = v.extra end
        end
        self.ability.abn_evolved = true
        if evo.on_evolve then evo.on_evolve(self, old) end
        if was_in_deck and not self.added_to_deck then self:add_to_deck() end
 
        if area and area.remove_from_highlighted then area:remove_from_highlighted(self) end
        card_eval_status_text(self, 'extra', nil, nil, nil,
            { message = localize('k_abn_evolved'), colour = G.C.GOLD })
        return true
    end }))
 
    G.E_MANAGER:add_event(Event({ trigger = 'after', delay = 0.3, func = function()
        G.CONTROLLER.locks.abn_evolve = nil
        return true
    end }))
end
 
G.FUNCS.abn_evolve = function(e)
    e.config.ref_table:abn_evolve()
end
 
G.FUNCS.abn_can_evolve = function(e)
    if (G.play and #G.play.cards > 0)
        or G.CONTROLLER.locked
        or (G.GAME.STOP_USE and G.GAME.STOP_USE > 0)
        or not e.config.ref_table:abn_can_evolve() then
        e.config.colour = G.C.UI.BACKGROUND_INACTIVE
        e.config.button = nil
    else
        e.config.colour = G.C.GOLD
        e.config.button = 'abn_evolve'
    end
end
 
local use_and_sell_buttons_ref = G.UIDEF.use_and_sell_buttons
function G.UIDEF.use_and_sell_buttons(card)
    local retval = use_and_sell_buttons_ref(card)
    if card.area and card.area == G.jokers and ABN.get_evolution(card) then
        local evolve = { n = G.UIT.C, config = { h = 0.6, align = "cr" }, nodes = {
            { n = G.UIT.C, config = { ref_table = card, align = "cr", maxw = 1.25, padding = 0.1, r = 0.08,
                minw = 1.25, hover = true, shadow = true, colour = G.C.GOLD, one_press = true,
                button = 'abn_evolve', func = 'abn_can_evolve' }, nodes = {
                { n = G.UIT.C, config = { align = "tm" }, nodes = {
                    { n = G.UIT.R, config = { align = "cm" }, nodes = {
                        { n = G.UIT.B, config = { w = 0.1, h = 0.6 } },
                        { n = G.UIT.T, config = { text = localize('b_abn_evolve'), colour = G.C.UI.TEXT_LIGHT,
                            scale = 0.35, shadow = true } },
                    } },
                } },
            } },
        } }
        local col = retval and retval.nodes and retval.nodes[1] and retval.nodes[1].nodes
            and retval.nodes[1].nodes[2]
        if col then
            col.nodes = col.nodes or {}
            table.insert(col.nodes, evolve)
        end
    end
    return retval
end
 
local card_update_ref = Card.update
function Card:update(dt)
    card_update_ref(self, dt)
    if G.STAGE == G.STAGES.RUN and ABN.get_evolution(self) then
        self:abn_init_evo()
        local ready = self:abn_can_evolve()
        if ready and not self.abn_evo_jiggle then
            juice_card_until(self, function(c) return c:abn_can_evolve() end, true)
            self.abn_evo_jiggle = true
        elseif not ready then
            self.abn_evo_jiggle = false
        end
    end
end
 
local gen_ability_table_ref = Card.generate_UIBox_ability_table
function Card:generate_UIBox_ability_table(vars_only)
    ABN.tooltip_card = self
    return gen_ability_table_ref(self, vars_only)
end
 
function ABN.evo_tooltip(_c)
    local evo = ABN.evolutions[_c.key]
    if not evo then return end
    local progress = 0
    local card = ABN.tooltip_card
    if card and card.config and card.config.center == _c and card.ability and card.ability.abn_evo then
        progress = card.ability.abn_evo.progress
    end
    return { key = 'abn_evo_' .. _c.key, set = 'Other', vars = { math.min(progress, evo.amount), evo.amount } }
end
 
 
local function abn_parse_lines(lines)
    local parsed = {}
    for _, line in ipairs(type(lines) == 'table' and lines or { lines }) do
        parsed[#parsed + 1] = loc_parse_string(line)
    end
    return parsed
end
 
local init_localization_ref = init_localization
function init_localization()
    init_localization_ref()
    local loc = G.localization
    loc.misc.dictionary.b_abn_evolve = "EVOLVE"
    loc.misc.dictionary.k_abn_evolved = "Evolved!"
    loc.misc.dictionary.k_abn_evo_ready = "Ready!"
    loc.descriptions.Other.abn_evolved_info = {
        name = "Evolved",
        text = {
            "This {C:attention}Joker{} has",
            "{C:attention}Evolved{}",
        },
        name_parsed = abn_parse_lines("Evolved"),
        text_parsed = abn_parse_lines({
            "This {C:attention}Joker{} has",
            "{C:attention}Evolved{}",
        }),
    }
    for key, evo in pairs(ABN.evolutions) do
        if evo.loc then
            loc.descriptions.Other['abn_evo_' .. key] = {
                name = evo.loc.name,
                text = evo.loc.text,
                name_parsed = abn_parse_lines(evo.loc.name),
                text_parsed = abn_parse_lines(evo.loc.text),
            }
        end
    end
end
 
-- Boxed "Evolved" tooltip shown next to the hover popup of Jokers that have evolved
local generate_card_ui_ref = generate_card_ui
function generate_card_ui(_c, full_UI_table, specific_vars, card_type, badges, hide_desc, main_start, main_end, card)
    local first_pass = full_UI_table == nil
    local ret = generate_card_ui_ref(_c, full_UI_table, specific_vars, card_type, badges, hide_desc, main_start, main_end, card)
    if first_pass and type(ret) == 'table' and ret.info and _c and _c.set == 'Joker' then
        local target = card
        if not target and ABN.tooltip_card and ABN.tooltip_card.config and ABN.tooltip_card.config.center == _c then
            target = ABN.tooltip_card
        end
        if target and target.ability and target.ability.abn_evolved then
            generate_card_ui_ref({ key = 'abn_evolved_info', set = 'Other', vars = {} }, ret)
        end
    end
    return ret
end

---------------------------------------------------------------------------
-- Evolutions
---------------------------------------------------------------------------

-- Glass Joker -> Reflective Joker: break 2 Glass Cards in the same blind
ABN.add_evolution('j_glass', 'j_cutout_reflective_joker', 2, {
    per_blind = true,
    loc = {
        name = "Evolution",
        text = {
            "Break {C:attention}#2#{} Glass Cards",
            "in the same blind",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        if context.remove_playing_cards then
            local n = 0
            for _, c in ipairs(context.removed or {}) do
                if c.shattered then n = n + 1 end
            end
            return n
        end
    end,
    on_evolve = function(card, old)
        card.ability.extra.xmult = old.x_mult or 1
    end,
})

-- Spare Trousers -> Improvise Outfit: score Two Pair 3 times in the same blind
ABN.add_evolution('j_trousers', 'j_cutout_improvise_outfit', 3, {
    per_blind = true,
    loc = {
        name = "Evolution",
        text = {
            "Score {C:attention}Two Pair{}",
			"{C:attention}#2#{} times in the same blind",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        if context.before and context.scoring_name == 'Two Pair' then
            return 1
        end
    end,
    on_evolve = function(card, old)
        card.ability.extra.mult = old.mult or 0
    end,
})

-- Steel Joker -> Iron Joker: score 5 Steel Cards
ABN.add_evolution('j_steel_joker', 'j_cutout_iron_joker', 5, {
    loc = {
        name = "Evolution",
        text = {
            "Play {C:attention}#2#{} {C:dark_edition}Steel Cards",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        if context.individual and context.cardarea == G.play
            and SMODS.has_enhancement(context.other_card, 'm_steel') then
            return 1
        end
    end,
})

-- Stone Joker -> Concrete Joker: score 5 Stone Cards
ABN.add_evolution('j_stone', 'j_cutout_concrete_joker', 5, {
    loc = {
        name = "Evolution",
        text = {
            "Score {C:attention}#2#{} {C:dark_edition}Stone Cards",
            "{C:inactive}Currently: {C:attention}#1#{C:inactive}/#2#",
        },
    },
    progress = function(card, context)
        if context.individual and context.cardarea == G.play
            and SMODS.has_enhancement(context.other_card, 'm_stone') then
            return 1
        end
    end,
})

-- Joker -> Improved Joker: defeat a Boss Blind when the score catches fire
ABN.add_evolution('j_joker', 'j_cutout_improved_joker', 1, {
    loc = {
        name = "Evolution",
        text = {
            "Defeat a {C:attention}Boss Blind{}",
            "when the score catches {C:red}fire{}",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        local state = card.ability.abn_evo
 
        if context.final_scoring_step and G.GAME.blind and G.GAME.blind.boss then
            local hand_score = SMODS.calculate_round_score and SMODS.calculate_round_score()
            if hand_score >= G.GAME.blind.chips then
                state.on_fire = true
            end
        end
 
        if context.end_of_round and context.main_eval and G.GAME.blind and G.GAME.blind.boss and state.on_fire then
            state.on_fire = false
            return 1
        end
    end,
})

-- Hanging Chad -> Clean Chad: retrigger a card with a Modded Rank
ABN.add_evolution('j_hanging_chad', 'j_cutout_clean_chad', 1, {
    loc = {
        name = "Evolution",
        text = {
            "Retrigger a card with a {C:attention}Modded Rank{}",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        if context.repetition and context.cardarea == G.play and context.scoring_hand
            and context.other_card == context.scoring_hand[1]
            and not SMODS.has_no_rank(context.other_card) then
            local vanilla_ranks = {
                ['2'] = true, ['3'] = true, ['4'] = true, ['5'] = true, ['6'] = true, ['7'] = true, ['8'] = true,
                ['9'] = true, ['10'] = true, Jack = true, Queen = true, King = true, Ace = true,
            }
            if not vanilla_ranks[context.other_card.base.value] then
                return 1
            end
        end
    end,
})

-- Hack -> Stand-Up: score a hand with a scoring 2, 3, 4 and 5
ABN.add_evolution('j_hack', 'j_cutout_stand_up', 1, {
    loc = {
        name = "Evolution",
        text = {
            "Score a hand with a scoring",
            "{C:attention}2{}, {C:attention}3{}, {C:attention}4{} and {C:attention}5{}",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        if context.before and context.scoring_hand then
            local found_ranks = {}
            for _, scored_card in ipairs(context.scoring_hand) do
                if not SMODS.has_no_rank(scored_card) then
                    found_ranks[scored_card:get_id()] = true
                end
            end
 
            if found_ranks[2] and found_ranks[3] and found_ranks[4] and found_ranks[5] then
                return 1
            end
        end
    end,
})

-- Gros Michel -> Musa Paradisiaca: clear the Ante
ABN.add_evolution('j_gros_michel', 'j_cutout_musa_paradisiaca', 1, {
    loc = {
        name = "Evolution",
        text = {
            "Clear the {C:attention}Ante{}",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        if context.end_of_round and context.main_eval and G.GAME.blind and G.GAME.blind.boss then
            return 1
        end
    end,
})

-- 8 Ball -> Cue Ball: 8 Ball creates 3 Tarot cards
-- Uses the third `ret` argument: the 8 Ball's own return value for this context,
-- which only carries the "+Tarot" message when a Tarot was actually created.
ABN.add_evolution('j_8_ball', 'j_cutout_cue_ball', 3, {
    loc = {
        name = "Evolution",
        text = {
            "Create {C:attention}#2#{} {C:tarot}Tarot{} cards",
            "with this Joker",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context, ret)
        if context.individual and context.cardarea == G.play and ret then
            local message = ret.message or (ret.extra and ret.extra.message)
            if message == localize('k_plus_tarot') then
                return 1
            end
        end
    end,
})

-- Flower Pot -> Display Flower: score 2 hands with all four suits in the same blind
ABN.add_evolution('j_flower_pot', 'j_cutout_display_flower', 2, {
    per_blind = true,
    loc = {
        name = "Evolution",
        text = {
            "Score a hand with all {C:attention}4{} suits",
            "{C:attention}#2#{} times in the same blind",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        if context.before and context.scoring_hand then
            local suits_found = 0
            for _, suit in ipairs({ 'Hearts', 'Diamonds', 'Spades', 'Clubs' }) do
                for _, scored_card in ipairs(context.scoring_hand) do
                    if scored_card:is_suit(suit, true) then
                        suits_found = suits_found + 1
                        break
                    end
                end
            end

            if suits_found == 4 then
                return 1
            end
        end
    end,
})

-- Shoot the Moon -> Rainbow Queen: play a hand with four different suit Queens
ABN.add_evolution('j_shoot_the_moon', 'j_cutout_rainbow_queen', 1, {
    loc = {
        name = "Evolution",
        text = {
            "Play a hand with {C:attention}4{} different",
            "suits of {C:attention}Queens{}",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        if context.before and context.full_hand then
            local queen_suits = {}
            local different_queen_suits = 0
            for _, played_card in ipairs(context.full_hand) do
                if played_card:get_id() == 12 and not SMODS.has_no_suit(played_card)
                    and not queen_suits[played_card.base.suit] then
                    queen_suits[played_card.base.suit] = true
                    different_queen_suits = different_queen_suits + 1
                end
            end

            if different_queen_suits >= 4 then
                return 1
            end
        end
    end,
})

-- Invisible Joker -> Tracing Paper: hold for 4 rounds
ABN.add_evolution('j_invisible', 'j_cutout_tracing_paper', 4, {
    loc = {
        name = "Evolution",
        text = {
            "Hold for {C:attention}#2#{} rounds",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        if context.end_of_round and context.main_eval then
            return 1
        end
    end,
})

-- Burnt Joker -> Fireproof Joker: level up 3 hands
-- Counts each time Burnt Joker triggers (first discard of the round), same condition as vanilla.
ABN.add_evolution('j_burnt', 'j_cutout_fireproof_joker', 3, {
    loc = {
        name = "Evolution",
        text = {
            "Level up {C:attention}#2#{} poker hands",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        if context.pre_discard and G.GAME.current_round.discards_used <= 0 and not context.hook then
            return 1
        end
    end,
})

-- Cloud 9 -> Dark Cloud: earn $9 from this Joker (total, across rounds)
-- Cloud 9 pays through calc_dollar_bonus, so the payout is recomputed here at end of round.
ABN.add_evolution('j_cloud_9', 'j_cutout_dark_cloud', 9, {
    loc = {
        name = "Evolution",
        text = {
            "Earn {C:money}$#2#{} from this Joker",
            "{C:inactive}(Currently {C:money}$#1#{C:inactive}/$#2#)",
        },
    },
    progress = function(card, context)
        if context.end_of_round and context.main_eval then
            local nine_tally = 0
            for _, playing_card in ipairs(G.playing_cards or {}) do
                if playing_card:get_id() == 9 then
                    nine_tally = nine_tally + 1
                end
            end
            local dollars_per_nine = type(card.ability.extra) == 'number' and card.ability.extra or 1
            return nine_tally * dollars_per_nine
        end
    end,
})

-- Reserved Parking -> Private Parking: play a hand with a modded face card held in hand
ABN.add_evolution('j_reserved_parking', 'j_cutout_private_parking', 1, {
    loc = {
        name = "Evolution",
        text = {
            "Play a hand with a {C:attention}Modded Rank{} or {C:attention}Modded Suit{}",
            "face card held in hand",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        if context.before then
            local vanilla_ranks = {
                ['2'] = true, ['3'] = true, ['4'] = true, ['5'] = true, ['6'] = true, ['7'] = true, ['8'] = true,
                ['9'] = true, ['10'] = true, Jack = true, Queen = true, King = true, Ace = true,
            }
            local vanilla_suits = { Hearts = true, Diamonds = true, Spades = true, Clubs = true }
            for _, held_card in ipairs(G.hand.cards) do
                if held_card:is_face() then
                    local modded_rank = not SMODS.has_no_rank(held_card)
                        and not vanilla_ranks[held_card.base.value]
                    local modded_suit = not SMODS.has_no_suit(held_card)
                        and not vanilla_suits[held_card.base.suit]
                    if modded_rank or modded_suit then
                        return 1
                    end
                end
            end
        end
    end,
})

-- Mail-In Rebate -> Return to Sender: earn $15 from this Joker (total, across rounds)
ABN.add_evolution('j_mail', 'j_cutout_return_to_sender', 15, {
    loc = {
        name = "Evolution",
        text = {
            "Earn {C:money}$#2#{} from this Joker",
            "{C:inactive}(Currently {C:money}$#1#{C:inactive}/$#2#)",
        },
    },
    progress = function(card, context)
        if context.discard and context.other_card and not context.other_card.debuff
            and context.other_card:get_id() == G.GAME.current_round.mail_card.id then
            return type(card.ability.extra) == 'number' and card.ability.extra or 5
        end
    end,
})

-- To the Moon -> Big Surge: have $30 or more
ABN.add_evolution('j_to_the_moon', 'j_cutout_big_surge', 1, {
    loc = {
        name = "Evolution",
        text = {
            "Have {C:money}$30{} or more",
        },
    },
    progress = function(card, context)
        if not card.ability.abn_evo.ready and G.GAME.dollars >= 30 then
            return 1
        end
    end,
})

-- Hallucination -> Hallucinogenic Joker: open 5 Booster Packs
ABN.add_evolution('j_hallucination', 'j_cutout_hallucinogenic_joker', 5, {
    loc = {
        name = "Evolution",
        text = {
            "Open {C:attention}#2#{} Booster Packs",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    progress = function(card, context)
        if context.open_booster then
            return 1
        end
    end,
})

do
    local original_add_tag = add_tag
    function add_tag(tag, immediate)
        local result = original_add_tag(tag, immediate)
        if tag and G.jokers and G.jokers.cards then
            for _, joker in ipairs(G.jokers.cards) do
                local evo = ABN.get_evolution(joker)
                if evo and evo.on_tag and not joker.debuff then
                    joker:abn_init_evo()
                    if not joker.ability.abn_evo.ready then
                        local n = evo.on_tag(joker, tag)
                        if type(n) == 'number' and n > 0 then joker:abn_add_progress(n) end
                    end
                end
            end
        end
        return result
    end
end

-- Diet Cola -> Cola Wine: obtain 2 Double Tags
ABN.add_evolution('j_diet_cola', 'j_cutout_cola_wine', 2, {
    loc = {
        name = "Evolution",
        text = {
            "Obtain {C:attention}#2#{} Double Tags",
            "{C:inactive}(Currently {C:attention}#1#{C:inactive}/#2#)",
        },
    },
    on_tag = function(card, tag)
        if tag.key == 'tag_double' or tag.name == 'Double Tag' then
            return 1
        end
    end,
})