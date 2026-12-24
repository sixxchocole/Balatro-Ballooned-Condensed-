-- MINIMISED BUILD: 45 Jokers, 4 Editions, Alpha/Omega Seals, 4 Vouchers,
-- Sealed Deck, Palindrome hands and Planets, Tags, Prismatic Stake.
-- Joker art keeps its original cells in Jokers.png.

SMODS.Atlas{
  key = 'dan_jokers',
  path = 'Jokers.png',
  px = 71, py = 95
}

-- STEPCHILD (cell 0)
SMODS.Joker{
  key = 'stepchild',
  atlas = 'dan_jokers',
  pos = { x = 0, y = 0 },
  loc_txt = { name = 'Stepchild',
    text = { '{X:mult,C:white}X#1#{} Mult if exactly', '4 of 5 played cards share a suit' } },
  config = { extra = { xmult = 3 } },
  rarity = 2, cost = 6,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.xmult } }
  end,
  calculate = function(self, card, context)
    if context.joker_main and #context.full_hand == 5 then
      for _, suit in ipairs({'Hearts','Diamonds','Clubs','Spades'}) do
        local n = 0
        for _, c in ipairs(context.full_hand) do
          if c:is_suit(suit) then n = n + 1 end
        end
        if n == 4 then return { xmult = card.ability.extra.xmult } end
      end
    end
  end
}

-- BLACK CAT (cell 1)
local function dj_rank_value(c)
  if c.ability.effect == 'Stone Card'
     or (SMODS.has_no_rank and SMODS.has_no_rank(c)) then return 0 end
  local id = c:get_id()
  if id == 14 then return 11 end   -- Ace counts as 11
  if id >= 11 then return 10 end   -- J, Q, K count as 10
  return id
end

SMODS.Joker{
  key = 'black_cat',
  atlas = 'dan_jokers',
  pos = { x = 1, y = 0 },
  loc_txt = { name = 'Black Cat',
    text = { '{X:mult,C:white}X#1#{} Mult if total rank of', 'played cards is exactly {C:attention}13{}',
             '{C:inactive}(Aces = 11, face cards = 10){}' } },
  config = { extra = { xmult = 3, target = 13 } },
  rarity = 2, cost = 6,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.xmult } }
  end,
  calculate = function(self, card, context)
    if context.joker_main then
      local total = 0
      for _, c in ipairs(context.full_hand) do
        total = total + dj_rank_value(c)
      end
      if total == card.ability.extra.target then
        return { xmult = card.ability.extra.xmult }
      end
    end
  end
}

-- YEAH MAN! (cell 9)
SMODS.Joker{
  key = 'yeah_man',
  atlas = 'dan_jokers',
  pos = { x = 9, y = 0 },
  loc_txt = { name = 'Yeah Man!',
    text = { 'This Joker gains {X:mult,C:white}X#2#{} Mult',
             'for every {C:attention}Queen{} discarded this round',
             '{C:inactive}(Currently {X:mult,C:white}X#1#{C:inactive} Mult){}' } },
  config = { extra = { xmult = 1, xmult_gain = 0.5 } },
  rarity = 3, cost = 8,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.xmult, card.ability.extra.xmult_gain } }
  end,
  calculate = function(self, card, context)
    local ex = card.ability.extra

    -- Reset when the round ends, same timing as Hit the Road
    if context.end_of_round and not context.individual and not context.repetition
       and not context.blueprint and not context.game_over then
      if ex.xmult > 1 then
        ex.xmult = 1
        return { message = localize('k_reset') }
      end
    end

    -- Gain for every Queen discarded
    if context.discard and not context.blueprint
       and context.other_card:get_id() == 12 then
      ex.xmult = ex.xmult + ex.xmult_gain
      return {
        message = localize{ type = 'variable', key = 'a_xmult', vars = { ex.xmult } },
        colour = G.C.MULT,
        delay = 0.45
      }
    end

    -- Apply when scoring
    if context.joker_main and ex.xmult > 1 then
      return { xmult = ex.xmult }
    end
  end
}

-- BLOCK CHORD (cell 11)
SMODS.Joker{
  key = 'block_chord',
  atlas = 'dan_jokers',
  pos = { x = 11, y = 0 },
  loc_txt = { name = 'Block Chord',
    text = { 'First {C:attention}Two Pair{} each Blind gives {X:mult,C:white}X#1#{} Mult,',
             'plus {C:money}${} equal to the value of',
             'the {C:attention}unscored fifth card{}',
             '{C:inactive}(Aces = 11, face cards = 10){}' } },
  config = { extra = { xmult = 2 } },
  rarity = 2, cost = 6,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.xmult } }
  end,
  calculate = function(self, card, context)
    local ex = card.ability.extra
    -- A new Blind re-arms it
    if (context.setting_blind or (context.end_of_round and not context.individual
        and not context.repetition)) and not context.blueprint then
      ex.spent = false
    end
    -- Used up once the first Two Pair has finished scoring (so copies share it)
    if context.after and context.scoring_name == 'Two Pair' and not context.blueprint then
      ex.spent = true
    end
    if context.joker_main and context.scoring_name == 'Two Pair' and not ex.spent then
      -- Palindrome hands are their own hand type and score all five cards,
      -- so this never fires for them. This is an extra guard in case a hand
      -- ever counts as Two Pair while also containing a Palindrome.
      local pal = context.poker_hands and context.poker_hands['dj_palindrome']
      if pal and next(pal) then return end

      local scoring = {}
      for _, c in ipairs(context.scoring_hand) do scoring[c] = true end
      local bonus = 0
      for _, c in ipairs(context.full_hand) do
        if not scoring[c] then bonus = bonus + dj_rank_value(c) end
      end
      local ret = { xmult = card.ability.extra.xmult }
      if bonus > 0 then ret.dollars = bonus end
      return ret
    end
  end
}

-- UNION REP (cell 13)
SMODS.Joker{
  key = 'union_rep',
  atlas = 'dan_jokers',
  pos = { x = 13, y = 0 },
  loc_txt = { name = 'Union Rep',
    text = { '{C:chips}+#1#{} Chips, {C:mult}+#2#{} Mult, and',
             '{X:mult,C:white}X#3#{} Mult for every {C:attention}Common{} Joker',
             '{C:inactive}(Currently {X:mult,C:white}X#4#{C:inactive} Mult){}' } },
  config = { extra = { chips = 30, mult = 3, xmult_gain = 0.3 } },
  rarity = 2, cost = 6,
  loc_vars = function(self, info_queue, card)
    local ex = card.ability.extra
    local n = 0
    for _, j in ipairs(G.jokers and G.jokers.cards or {}) do
      if j.config.center.rarity == 1 then n = n + 1 end
    end
    return { vars = { ex.chips, ex.mult, ex.xmult_gain, 1 + n * ex.xmult_gain } }
  end,
  calculate = function(self, card, context)
    if context.joker_main then
      local ex = card.ability.extra
      local n = 0
      for _, j in ipairs(G.jokers.cards) do
        if j.config.center.rarity == 1 then n = n + 1 end
      end
      local ret = { chips = ex.chips, mult = ex.mult }
      if n > 0 then ret.xmult = 1 + n * ex.xmult_gain end
      return ret
    end
  end
}

-- NEWTON'S CRADLE (cell 15)
local function dj_is_rankless(c)
  return (SMODS.has_no_rank and SMODS.has_no_rank(c))
      or c.ability.effect == 'Stone Card'
end

-- Returns a set of the lowest and highest cards of the straight
local function dj_cradle_ends(scoring_hand)
  local ranked, max_non_ace = {}, 0
  for _, c in ipairs(scoring_hand) do
    if not dj_is_rankless(c) then
      local id = c:get_id()
      ranked[#ranked + 1] = { card = c, id = id }
      if id ~= 14 and id > max_non_ace then max_non_ace = id end
    end
  end
  -- An Ace counts as low when the rest of the straight is low
  local ace_low = max_non_ace > 0 and max_non_ace <= 9
  local lo, hi
  for _, r in ipairs(ranked) do
    local v = (r.id == 14 and ace_low) and 1 or r.id
    r.v = v
    if not lo or v < lo then lo = v end
    if not hi or v > hi then hi = v end
  end
  local ends = {}
  for _, r in ipairs(ranked) do
    if r.v == lo or r.v == hi then ends[r.card] = true end
  end
  return ends
end

SMODS.Joker{
  key = 'newtons_cradle',
  atlas = 'dan_jokers',
  pos = { x = 15, y = 0 },
  loc_txt = { name = "Newton's Cradle",
    text = { 'Retrigger the {C:attention}highest{} and {C:attention}lowest{}',
             'cards of a {C:attention}Straight{} or {C:attention}Straight Flush{}',
             '{C:attention}#1#{} additional times' } },
  config = { extra = { repetitions = 2 } },
  rarity = 2, cost = 6,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.repetitions } }
  end,
  calculate = function(self, card, context)
    if context.repetition and context.cardarea == G.play
       and (context.scoring_name == 'Straight'
            or context.scoring_name == 'Straight Flush') then
      local ends = dj_cradle_ends(context.scoring_hand)
      if ends[context.other_card] then
        return { repetitions = card.ability.extra.repetitions }
      end
    end
  end
}

-- OBMIJ (cell 17)
SMODS.Joker{
  key = 'obmij',
  atlas = 'dan_jokers',
  pos = { x = 17, y = 0 },
  loc_txt = { name = 'Obmij',
    text = { '{C:chips}+#1#{} Chips',
             '{C:mult}-#2#{} Mult' } },
  config = { extra = { chips = 75, mult = 1 } },
  rarity = 1, cost = 4,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.chips, card.ability.extra.mult } }
  end,
  calculate = function(self, card, context)
    if context.joker_main then
      return {
        chips = card.ability.extra.chips,
        mult = -card.ability.extra.mult
      }
    end
  end
}

-- HATCHBACK (cell 18)
SMODS.Joker{
  key = 'hatchback',
  atlas = 'dan_jokers',
  pos = { x = 18, y = 0 },
  loc_txt = { name = 'Hatchback',
    text = { '{C:chips}+#1#{} Chips if you have',
             'less than {C:money}$#2#{}' } },
  config = { extra = { chips = 78, limit = 10 } },
  rarity = 1, cost = 4,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.chips, card.ability.extra.limit } }
  end,
  calculate = function(self, card, context)
    if context.joker_main and G.GAME.dollars < card.ability.extra.limit then
      return { chips = card.ability.extra.chips }
    end
  end
}

-- Re-check every playing card's debuff status
local function dj_recalc_debuffs()
  G.E_MANAGER:add_event(Event({
    func = function()
      if G.playing_cards then
        for _, c in ipairs(G.playing_cards) do
          if SMODS.recalc_debuff then
            SMODS.recalc_debuff(c)
          elseif G.GAME and G.GAME.blind then
            G.GAME.blind:debuff_card(c)
          end
        end
      end
      return true
    end
  }))
end

-- RACEWALKER (cell 20)
SMODS.Joker{
  key = 'racewalker',
  atlas = 'dan_jokers',
  pos = { x = 20, y = 0 },
  loc_txt = { name = 'Racewalker',
    text = { '{C:attention}+#1#{} hand size',
             'All cards ranked {C:attention}8{} through',
             '{C:attention}King{} are disabled' } },
  config = { extra = { hand_size = 3 } },
  rarity = 2, cost = 7,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.hand_size } }
  end,
  add_to_deck = function(self, card, from_debuff)
    if G.hand then G.hand:change_size(card.ability.extra.hand_size) end
    dj_recalc_debuffs()
  end,
  remove_from_deck = function(self, card, from_debuff)
    if G.hand then G.hand:change_size(-card.ability.extra.hand_size) end
    dj_recalc_debuffs()
  end,
  calculate = function(self, card, context)
    local c = context.debuff_card
    if c and c.playing_card
       and not (SMODS.has_no_rank and SMODS.has_no_rank(c))
       and c.ability.effect ~= 'Stone Card' then
      local id = c:get_id()
      if id >= 8 and id <= 13 then
        return { debuff = true }
      end
    end
  end
}

-- RED ROOM (cell 21)
SMODS.Joker{
  key = 'red_room',
  atlas = 'dan_jokers',
  pos = { x = 21, y = 0 },
  loc_txt = { name = 'Red Room',
    text = { '{X:mult,C:white}X#1#{} Mult if all cards',
             'held in hand are',
             '{C:hearts}Hearts{} or {C:diamonds}Diamonds{}' } },
  config = { extra = { xmult = 3 } },
  rarity = 2, cost = 7,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.xmult } }
  end,
  calculate = function(self, card, context)
    if context.joker_main and G.hand then
      for _, c in ipairs(G.hand.cards) do
        if not (c:is_suit('Hearts', true) or c:is_suit('Diamonds', true)) then
          return
        end
      end
      return { xmult = card.ability.extra.xmult }
    end
  end
}

-- EXORCIST (cell 22)
SMODS.Joker{
  key = 'exorcist',
  atlas = 'dan_jokers',
  pos = { x = 22, y = 0 },
  loc_txt = { name = 'Exorcist',
    text = { 'Gains {X:mult,C:white}X#2#{} Mult for every',
             '{C:spectral}Spectral{} card used',
             '{C:inactive}(Currently {X:mult,C:white}X#1#{C:inactive} Mult){}' } },
  config = { extra = { xmult = 1, xmult_gain = 0.5 } },
  rarity = 2, cost = 6,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.xmult, card.ability.extra.xmult_gain } }
  end,
  calculate = function(self, card, context)
    local ex = card.ability.extra
    if context.using_consumeable and not context.blueprint
       and context.consumeable and context.consumeable.ability.set == 'Spectral' then
      ex.xmult = ex.xmult + ex.xmult_gain
      return {
        message = localize{ type = 'variable', key = 'a_xmult', vars = { ex.xmult } },
        colour = G.C.MULT
      }
    end
    if context.joker_main and ex.xmult > 1 then
      return { xmult = ex.xmult }
    end
  end
}

-- PUNK (cell 24)
local function dj_count_wilds()
  local n = 0
  if G.playing_cards then
    for _, c in ipairs(G.playing_cards) do
      if DJ_is_wildlike(c) then n = n + 1 end
    end
  end
  return n
end

SMODS.Joker{
  key = 'punk',
  in_pool = function(self, args) return DJ_deck_has(function(c) return DJ_is_wildlike(c) end) end,
  atlas = 'dan_jokers',
  pos = { x = 24, y = 0 },
  loc_txt = { name = 'Punk',
    text = { '{X:mult,C:white}X#1#{} Mult for each',
             '{C:attention}Wild Card{} in your full deck',
             'Wild Cards cannot be {C:attention}disabled{}',
             '{C:inactive}(Currently {X:mult,C:white}X#2#{C:inactive} Mult){}' } },
  config = { extra = { xmult_gain = 0.25 } },
  rarity = 2, cost = 7,
  loc_vars = function(self, info_queue, card)
    local gain = card.ability.extra.xmult_gain
    info_queue[#info_queue + 1] = G.P_CENTERS.m_wild
    return { vars = { gain, 1 + dj_count_wilds() * gain } }
  end,
  add_to_deck = function(self, card, from_debuff)
    G.GAME.dj_punk = (G.GAME.dj_punk or 0) + 1
    dj_recalc_debuffs()
  end,
  remove_from_deck = function(self, card, from_debuff)
    G.GAME.dj_punk = math.max(0, (G.GAME.dj_punk or 1) - 1)
    dj_recalc_debuffs()
  end,
  calculate = function(self, card, context)
    if context.joker_main then
      local n = dj_count_wilds()
      if n > 0 then
        return { xmult = 1 + n * card.ability.extra.xmult_gain }
      end
    end
  end
}

-- Punk: Wild Cards can't be disabled by anything
if Card.set_debuff then
  local dj_set_debuff = Card.set_debuff
  function Card:set_debuff(should_debuff)
    if should_debuff and G.GAME and (G.GAME.dj_punk or 0) > 0
       and self.config and DJ_is_wildlike(self) then
      should_debuff = false
    end
    return dj_set_debuff(self, should_debuff)
  end
end


-- The mod prefix, captured at load time
local dj_prefix = (SMODS.current_mod and SMODS.current_mod.prefix) or 'dj'

-- What counts as "Wild" for Punk
function DJ_is_wildlike(c)
  return c.config and c.config.center == G.P_CENTERS.m_wild or false
end

SMODS.Atlas{
  key = 'dan_consumables',
  path = 'Consumables.png',
  px = 71, py = 95
}

local DJ_ALL_SEALS = { 'Gold', 'Red', 'Blue', 'Purple' }

-- The planet for your last played hand (nil picks a random one)
function DJ_last_hand_planet()
  local planet_key
  for _, v in pairs(G.P_CENTER_POOLS.Planet) do
    if v.config and v.config.hand_type == G.GAME.last_hand_played then
      planet_key = v.key
    end
  end
  return planet_key
end

-- Seals that make a Tarot or Planet (must have room)
function DJ_seal_spawn(set, key_append, key)
  if #G.consumeables.cards + G.GAME.consumeable_buffer
     >= G.consumeables.config.card_limit then return false end
  G.GAME.consumeable_buffer = G.GAME.consumeable_buffer + 1
  G.E_MANAGER:add_event(Event({
    trigger = 'before', delay = 0.0,
    func = function()
      SMODS.add_card({ set = set, key = key, key_append = key_append })
      G.GAME.consumeable_buffer = math.max(0, G.GAME.consumeable_buffer - 1)
      return true
    end
  }))
  return true
end

------------------------------------------------------------------
-- SEALS: ALPHA (Red + Purple) and OMEGA (Gold + Blue)
------------------------------------------------------------------
SMODS.Atlas{ key = 'dan_backs',    path = 'Backs.png',    px = 71, py = 95 }
SMODS.Atlas{ key = 'dan_vouchers', path = 'Vouchers.png', px = 71, py = 95 }
SMODS.Atlas{ key = 'dan_seals',    path = 'Seals.png',    px = 71, py = 95 }

local DJ_SEAL_MERGE = {
  Red = 'dj_alpha', Purple = 'dj_alpha',
  Gold = 'dj_omega', Blue = 'dj_omega',
}

local function dj_sealed_deal_active()
  return G.GAME and G.GAME.used_vouchers and G.GAME.used_vouchers['v_dj_sealed_deal']
end

-- With Revelation, any Red/Purple/Gold/Blue seal that gets applied becomes Alpha/Omega
local dj_set_seal = Card.set_seal
function Card:set_seal(_seal, silent, immediate)
  if _seal and dj_sealed_deal_active() and DJ_SEAL_MERGE[_seal] then
    _seal = DJ_SEAL_MERGE[_seal]
  end
  return dj_set_seal(self, _seal, silent, immediate)
end

-- Safety net: if a plain Red/Purple/Gold/Blue seal ever turns up while
-- Revelation is active, convert it. Runs at the start of every blind and shop.
local function dj_seal_sweep()
  if not dj_sealed_deal_active() then return end
  for _, c in ipairs(G.playing_cards or {}) do
    local merged = c.seal and DJ_SEAL_MERGE[c.seal]
    if merged then c:set_seal(merged, true, true) end
  end
end

if SMODS.current_mod then
  SMODS.current_mod.calculate = function(self, context)
    if context.setting_blind or context.starting_shop then dj_seal_sweep() end
  end
end

-- While Revelation is active the plain seals also drop out of random seal
-- generation (packs, Certificate, etc.), so only Alpha and Omega are rolled
for _, k in ipairs(DJ_ALL_SEALS) do
  SMODS.Seal:take_ownership(k, {
    in_pool = function(self, args) return not dj_sealed_deal_active() end,
  }, true)
end

SMODS.Seal{
  key = 'alpha',
  atlas = 'dan_seals',
  pos = { x = 0, y = 0 },
  badge_colour = HEX('FFFFFF'),   -- white badge
  text_colour = HEX('000000'),    -- black text
  loc_txt = {
    name = 'Alpha Seal',
    label = 'Alpha Seal',
    text = { 'Retrigger this card {C:attention}1{} time',
             'Creates a {C:tarot}Tarot{} card when',
             '{C:attention}discarded{} {C:inactive}(Must have room){}' }
  },
  in_pool = function(self, args)
    return dj_sealed_deal_active() and true or false
  end,
  calculate = function(self, card, context)
    -- Red Seal half
    if context.repetition then
      return { repetitions = 1 }
    end
    -- Purple Seal half
    if context.discard and context.other_card == card then
      if DJ_seal_spawn('Tarot', 'dj_alpha') then
        return { message = localize('k_plus_tarot'), colour = G.C.PURPLE }
      end
    end
  end
}

SMODS.Seal{
  key = 'omega',
  atlas = 'dan_seals',
  pos = { x = 1, y = 0 },
  badge_colour = HEX('000000'),   -- black badge
  text_colour = HEX('FFFFFF'),    -- white text
  loc_txt = {
    name = 'Omega Seal',
    label = 'Omega Seal',
    text = { 'Earn {C:money}$3{} when this card',
             'is played and scores',
             'Creates the {C:planet}Planet{} card for your last',
             'played {C:attention}poker hand{} if held in hand',
             'at end of round {C:inactive}(Must have room){}' }
  },
  in_pool = function(self, args)
    return dj_sealed_deal_active() and true or false
  end,
  calculate = function(self, card, context)
    -- Gold Seal half
    if context.cardarea == G.play and context.main_scoring then
      return { dollars = 3 }
    end
    -- Blue Seal half. Steamodded evaluates a held card's seal once at the end
    -- of the round with playing_card_end_of_round set and other_card NOT set,
    -- so waiting for other_card == card meant this never fired.
    if context.end_of_round and context.cardarea == G.hand and not context.repetition
       and (context.playing_card_end_of_round or context.other_card == card) then
      if DJ_seal_spawn('Planet', 'dj_omega', DJ_last_hand_planet()) then
        return { message = localize('k_plus_planet'), colour = G.C.SECONDARY_SET.Planet }
      end
    end
  end
}


------------------------------------------------------------------
-- VOUCHERS: SEALING FAN (tier 1) and REVELATION (tier 2)
------------------------------------------------------------------
local function dj_seal_choices()
  -- With Revelation, only Alpha and Omega can be handed out
  if dj_sealed_deal_active() then return { 'dj_alpha', 'dj_omega' } end
  return DJ_ALL_SEALS
end

local function dj_sealing_fan(n)
  -- Only cards without a seal are eligible
  local pool = {}
  for _, c in ipairs(G.playing_cards or {}) do
    if not c.seal then pool[#pool + 1] = c end
  end
  pseudoshuffle(pool, pseudoseed('dj_sealing_fan'))
  for i = 1, math.min(n, #pool) do
    local seal = pseudorandom_element(dj_seal_choices(), pseudoseed('dj_fan_seal' .. i))
    pool[i]:set_seal(seal, true, true)
  end
end

SMODS.Voucher{
  key = 'sealing_fan',
  atlas = 'dan_vouchers',
  pos = { x = 0, y = 0 },
  cost = 10,
  config = { extra = { cards = 10 } },
  loc_txt = { name = 'Sealing Fan',
    text = { '{C:attention}#1#{} random cards in your',
             'deck gain a random {C:attention}Seal{}' } },
  loc_vars = function(self, info_queue, card)
    local ex = (card and card.ability and card.ability.extra) or self.config.extra
    return { vars = { ex.cards } }
  end,
  redeem = function(self, card)
    local ex = (card and card.ability and card.ability.extra) or self.config.extra
    dj_sealing_fan(ex.cards)
  end
}

SMODS.Voucher{
  key = 'sealed_deal',
  atlas = 'dan_vouchers',
  pos = { x = 1, y = 0 },
  cost = 10,
  requires = { 'v_dj_sealing_fan' },
  loc_txt = { name = 'Revelation',
    text = { '{C:red}Red{} and {C:purple}Purple{} Seals combine',
             'into {C:attention}Alpha Seals{}',
             '{C:money}Gold{} and {C:blue}Blue{} Seals combine',
             'into {C:attention}Omega Seals{}',
             '{C:inactive}(Existing and future Seals){}' } },
  loc_vars = function(self, info_queue, card)
    info_queue[#info_queue + 1] = G.P_SEALS['dj_alpha']
    info_queue[#info_queue + 1] = G.P_SEALS['dj_omega']
    return {}
  end,
  redeem = function(self, card)
    for _, c in ipairs(G.playing_cards or {}) do
      local merged = c.seal and DJ_SEAL_MERGE[c.seal]
      if merged then c:set_seal(merged, true, true) end
    end
  end
}


------------------------------------------------------------------
-- SEALED DECK
------------------------------------------------------------------
-- For every rank, each card gets a different seal (one of each, shuffled per rank)
local function dj_deal_sealed_deck()
  local by_rank = {}
  for _, c in ipairs(G.playing_cards) do
    local r = c.base and c.base.value
    if r then
      by_rank[r] = by_rank[r] or {}
      table.insert(by_rank[r], c)
    end
  end

  -- Stable ordering so a given seed always deals the same deck
  local ranks = {}
  for r in pairs(by_rank) do ranks[#ranks + 1] = r end
  table.sort(ranks)

  for _, r in ipairs(ranks) do
    local cards = by_rank[r]
    table.sort(cards, function(a, b) return a.base.suit < b.base.suit end)
    local seals
    for i, c in ipairs(cards) do
      -- Fresh shuffle for every set of four, so no rank repeats a seal
      if (i - 1) % 4 == 0 then
        seals = { 'Gold', 'Red', 'Blue', 'Purple' }
        pseudoshuffle(seals, pseudoseed('dj_sealed_deck' .. r .. i))
      end
      c:set_seal(seals[(i - 1) % 4 + 1], true, true)
    end
  end
end

-- Never offered with the Sealed Deck
local DJ_SEALED_BANS = {
  'v_tarot_merchant', 'v_tarot_tycoon', 'v_planet_merchant',
  'v_planet_tycoon', 'v_telescope', 'tag_charm', 'tag_meteor', 'j_astronomer',
  'v_omen_globe',   -- nothing in this build opens Arcana Packs
}

-- Tarots and Planets now only come from Seals and Jokers
local function dj_sealed_restrictions()
  G.GAME.dj_sealed = true
  G.GAME.tarot_rate, G.GAME.planet_rate = 0, 0   -- no single cards in shop
  for _, key in ipairs(DJ_SEALED_BANS) do G.GAME.banned_keys[key] = true end
  for _, pack in ipairs(G.P_CENTER_POOLS.Booster) do
    if pack.kind == 'Arcana' or pack.kind == 'Celestial' then
      G.GAME.banned_keys[pack.key] = true
    end
  end
end

-- Observatory normally needs Telescope, which is banned here
local dj_sealed_pool = get_current_pool
function get_current_pool(_type, ...)
  if _type ~= 'Voucher' or not (G.GAME and G.GAME.dj_sealed) then
    return dj_sealed_pool(_type, ...)
  end
  local used = G.GAME.used_vouchers
  local had = used.v_telescope
  used.v_telescope = true
  local pool, pool_key = dj_sealed_pool(_type, ...)
  used.v_telescope = had
  return pool, pool_key
end

SMODS.Back{
  key = 'sealed',
  atlas = 'dan_backs',
  pos = { x = 0, y = 0 },
  config = { joker_slot = -1 },
  loc_txt = { name = 'Sealed Deck',
    text = { 'Every card has a {C:attention}Seal{}',
             '{C:red}-1{} Joker slot',
             'No {C:tarot}Tarot{} or {C:planet}Planet{} cards',
             'or packs in the shop' } },
  apply = function(self, back)
    dj_sealed_restrictions()
    G.E_MANAGER:add_event(Event({
      func = function()
        dj_deal_sealed_deck()
        return true
      end
    }))
  end
}


------------------------------------------------------------------
-- RESTAURANT MANAGER (cell 28)
------------------------------------------------------------------
-- Food Jokers that finish by themselves (detected by their end message)
local DJ_FOOD_EATEN = {
  j_gros_michel = true, j_cavendish = true,           -- extinct
  j_ice_cream = true, j_popcorn = true, j_ramen = true,
  j_turtle_bean = true, j_selzer = true,              -- run out
}
local function dj_food_messages()
  return {
    [localize('k_extinct_ex')] = true, [localize('k_melted_ex')] = true,
    [localize('k_eaten_ex')] = true,   [localize('k_drank_ex')] = true,
  }
end

local dj_calc_joker = Card.calculate_joker
function Card:calculate_joker(context)
  local ret, trig = dj_calc_joker(self, context)
  if type(ret) == 'table' and not self.dj_consumed and not context.blueprint
     and self.config and self.config.center and DJ_FOOD_EATEN[self.config.center.key] then
    local msg = ret.message or (ret.extra and ret.extra.message)
    if msg and dj_food_messages()[msg] then
      self.dj_consumed = true
      for _, rm in ipairs(SMODS.find_card('j_dj_restaurant_manager')) do
        rm.ability.extra.chips = rm.ability.extra.chips * 2
        card_eval_status_text(rm, 'extra', nil, nil, nil,
          { message = 'Sold out!', colour = G.C.CHIPS })
      end
    end
  end
  return ret, trig
end

SMODS.Joker{
  key = 'restaurant_manager',
  atlas = 'dan_jokers',
  pos = { x = 28, y = 0 },
  loc_txt = { name = 'Restaurant Manager',
    text = { '{C:chips}+#1#{} Chips, {C:attention}doubled{} every time a',
             'food Joker is fully consumed',
             '{C:inactive}(Gros Michel, Cavendish, Ice Cream, Popcorn,{}',
             '{C:inactive}Ramen, Turtle Bean, Seltzer run out){}' } },
  config = { extra = { chips = 56 } },
  rarity = 2, cost = 6,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.chips } }
  end,
  calculate = function(self, card, context)
    if context.joker_main then
      return { chips = card.ability.extra.chips }
    end
  end
}


------------------------------------------------------------------
-- SIXX CHOCOLE (cell 29)
------------------------------------------------------------------
-- Count every Booster Pack of any type that gets opened, from the shop or a tag
local dj_open = Card.open
function Card:open()
  local is_pack = self.ability and self.ability.set == 'Booster'
  local ret = dj_open(self)
  if is_pack then
    for _, sc in ipairs(SMODS.find_card('j_dj_sixx_chocole')) do
      local ex = sc.ability.extra
      if ex.xmult < ex.max then
        ex.packs = ex.packs + 1
        local msg, col
        if ex.packs >= ex.per then
          ex.packs = 0
          ex.xmult = math.min(ex.max, ex.xmult + ex.gain)
          msg = localize{ type = 'variable', key = 'a_xmult', vars = { ex.xmult } }
          col = G.C.MULT
        else
          msg = ex.packs .. '/' .. ex.per
          col = G.C.FILTER
        end
        G.E_MANAGER:add_event(Event({
          func = function()
            card_eval_status_text(sc, 'extra', nil, nil, nil, { message = msg, colour = col })
            return true
          end
        }))
      end
    end
  end
  return ret
end

SMODS.Joker{
  key = 'sixx_chocole',
  atlas = 'dan_jokers',
  pos = { x = 29, y = 0 },
  loc_txt = { name = 'Sixx Chocole',
    text = { 'Gains {X:mult,C:white}X#2#{} Mult for every {C:attention}#3#{}',
             '{C:attention}Booster Packs{} opened (including from tags)',
             '{C:attention}+1{} Booster Pack slot in the shop',
             '{C:inactive}(Max {X:mult,C:white}X#4#{C:inactive}){}',
             '{C:inactive}(Progress: #5#/#3#){}',
             '{C:inactive}(Currently {X:mult,C:white}X#1#{C:inactive} Mult){}' } },
  config = { extra = { xmult = 1, gain = 0.5, per = 6, max = 6, packs = 0 } },
  rarity = 2, cost = 6,
  loc_vars = function(self, info_queue, card)
    local ex = card.ability.extra
    return { vars = { ex.xmult, ex.gain, ex.per, ex.max, ex.packs } }
  end,
  -- One extra pack slot in every shop (see DJ_sixx_sync)
  add_to_deck = function(self, card, from_debuff)
    G.GAME.dj_sixx = (G.GAME.dj_sixx or 0) + 1
    DJ_sixx_sync()
  end,
  remove_from_deck = function(self, card, from_debuff)
    G.GAME.dj_sixx = math.max(0, (G.GAME.dj_sixx or 1) - 1)
    DJ_sixx_sync()
  end,
  calculate = function(self, card, context)
    if context.joker_main and card.ability.extra.xmult > 1 then
      return { xmult = card.ability.extra.xmult }
    end
  end
}

-- Sixx Chocole's extra pack slot: +1 while owned, but Gachapon overrides it
-- entirely (Gachapon sets the shop to its own four packs).
function DJ_sixx_sync()
  if not G.GAME then return end
  local want = ((G.GAME.dj_sixx or 0) > 0 and (G.GAME.dj_gachapon or 0) == 0) and 1 or 0
  local have = G.GAME.dj_sixx_slot or 0
  if want == have then return end
  G.GAME.dj_sixx_slot = want
  if SMODS.change_booster_limit then
    SMODS.change_booster_limit(want - have)   -- also stocks the open shop
  else
    G.GAME.starting_params.boosters_in_shop = G.GAME.starting_params.boosters_in_shop + (want - have)
  end
end


------------------------------------------------------------------
-- BONUS JONAS (cell 32)
------------------------------------------------------------------
local function dj_count_bonus()
  local n = 0
  for _, c in ipairs(G.playing_cards or {}) do
    if c.config.center == G.P_CENTERS.m_bonus then n = n + 1 end
  end
  return n
end

SMODS.Joker{
  key = 'bonus_jonas',
  in_pool = function(self, args) return DJ_deck_has(function(c) return c.config.center == G.P_CENTERS.m_bonus end) end,
  atlas = 'dan_jokers',
  pos = { x = 32, y = 0 },
  loc_txt = { name = 'Bonus Jonas',
    text = { 'Every {C:attention}Bonus Card{} gives an extra',
             '{C:chips}+#1#{} Chips for every {C:attention}Bonus Card{}',
             'in your full deck',
             '{C:inactive}(Currently {C:chips}+#2#{C:inactive} Chips each){}' } },
  config = { extra = { chips = 10 } },
  rarity = 2, cost = 6,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.chips, card.ability.extra.chips * dj_count_bonus() } }
  end,
  calculate = function(self, card, context)
    if context.individual and context.cardarea == G.play
       and not context.other_card.debuff
       and context.other_card.config.center == G.P_CENTERS.m_bonus then
      local bonus = card.ability.extra.chips * dj_count_bonus()
      if bonus > 0 then
        return { chips = bonus }
      end
    end
  end
}


------------------------------------------------------------------
-- COUNTERFEIT (edition)
-- Counterfeit, First Edition, Reprint and Promo are the four new editions
-- (see NEW EDITIONS further down)
------------------------------------------------------------------
-- Earns $3 at the end of the round, as its own row on the cash-out screen
-- (the same way Golden Joker pays). The payout is added in the
-- Card:calculate_dollar_bonus hook right below the edition.
SMODS.Shader{ key = 'counterfeit', path = 'counterfeit.fs' }

SMODS.Edition{
  key = 'counterfeit',
  shader = 'counterfeit',    -- assets/shaders/counterfeit.fs (set to false to turn the effect off)
  config = { counterfeit = 3 },
  in_shop = false,
  weight = 0,                -- stock roll ignores it; the combined Joker roll hands it out (see NEW EDITIONS)
  extra_cost = 4,
  sound = { sound = 'foil1', per = 1.2, vol = 0.4 },
  badge_colour = HEX('3A9A5B'),
  loc_txt = {
    name = 'Counterfeit',
    label = 'Counterfeit',
    text = { 'Earn {C:money}$#1#{} at end of round' }
  },
  loc_vars = function(self, info_queue, card)
    return { vars = { self.config.counterfeit } }
  end,
}

-- End-of-round payout for Counterfeit Jokers (shows on the cash-out screen)
local dj_cf_dollar_bonus = Card.calculate_dollar_bonus
function Card:calculate_dollar_bonus(...)
  local ret, opts = dj_cf_dollar_bonus(self, ...)
  if self.ability and self.ability.set == 'Joker' and not self.debuff
     and self.edition and (self.edition.dj_counterfeit or self.edition.key == 'e_dj_counterfeit') then
    ret = (ret or 0) + (self.edition.counterfeit or 3)
  end
  return ret, opts
end


------------------------------------------------------------------
-- PALINDROME (visible) and PALINDROME FLUSH (hidden hand)
-- Palindrome: exactly 5 cards, two pairs of ADJACENT ranks plus a
-- kicker that continues the run, with the kicker at one end of the run.
--   4-5-6-5-4   (pairs 4 and 5, kicker 6)
--   5-4-3-4-5   (pairs 4 and 5, kicker 3)
-- Aces count low or high (A-2-3 and Q-K-A work, K-A-2 does not).
-- All five cards score.
--
-- Palindrome Flush: a Palindrome where all five cards
-- share a suit (needs Wilds / Smeared Joker / duplicated cards).
--
-- Hand keys get the mod prefix, so these are 'dj_palindrome' and
-- 'dj_palindrome_flush'. Change 'dj_' below if your prefix differs.
------------------------------------------------------------------

local function dj_pal_rankless(c)
  return (SMODS.has_no_rank and SMODS.has_no_rank(c))
      or c.ability.effect == 'Stone Card'
end

-- Returns the list of scoring cards (all five) or nil
local function dj_palindrome_cards(hand)
  if #hand ~= 5 then return nil end

  -- Group the cards by rank
  local groups, n = {}, 0
  for _, c in ipairs(hand) do
    if dj_pal_rankless(c) then return nil end
    local id = c:get_id()
    if not groups[id] then groups[id] = {}; n = n + 1 end
    table.insert(groups[id], c)
  end
  if n ~= 3 then return nil end

  -- Rank values for run checking: an Ace counts as 1 and as 14
  local at = {}
  for id, g in pairs(groups) do
    at[id] = g
    if id == 14 then at[1] = g end
  end

  -- Three consecutive ranks where the MIDDLE rank is a pair. With 5 cards
  -- in 3 ranks that forces two pairs plus a kicker sitting at one end.
  for start = 1, 12 do
    local lo, mid, hi = at[start], at[start + 1], at[start + 2]
    if lo and mid and hi and #mid == 2 then
      local cards = {}
      for _, c in ipairs(hand) do cards[#cards + 1] = c end
      return cards
    end
  end
  return nil
end

SMODS.PokerHand{
  key = 'palindrome',
  visible = true,
  chips = 40, mult = 5,
  l_chips = 25, l_mult = 2,
  above_hand = 'Full House',
  example = {
    { 'S_4', true },
    { 'H_5', true },
    { 'D_6', true },
    { 'C_5', true },
    { 'D_4', true },
  },
  loc_txt = {
    name = 'Palindrome',
    description = { 'Two pairs of neighbouring ranks and a',
                    'kicker that continues the run' }
  },
  evaluate = function(parts, hand)
    local cards = dj_palindrome_cards(hand)
    if cards then return { cards } end
  end
}

SMODS.PokerHand{
  key = 'palindrome_flush',
  visible = false,
  chips = 130, mult = 12,
  l_chips = 35, l_mult = 3,
  above_hand = 'Five of a Kind',
  example = {
    { 'H_4', true },
    { 'H_5', true },
    { 'H_6', true },
    { 'H_5', true },
    { 'H_4', true },
  },
  loc_txt = {
    name = 'Palindrome Flush',
    description = { 'A Palindrome where',
                    'all five cards share a suit' }
  },
  evaluate = function(parts, hand)
    local cards = dj_palindrome_cards(hand)
    if cards and parts._flush and #parts._flush > 0
       and #parts._flush[1] == 5 then
      return { cards }
    end
  end
}


------------------------------------------------------------------
-- PLANETS: HAUMEA and SEDNA
-- Haumea is a normal Planet (Palindrome is a visible hand). Sedna is for a
-- hidden hand, so it only appears after a Palindrome Flush has been played
-- (softlock), same as Planet X, Ceres and Eris.
------------------------------------------------------------------
local function dj_planet_vars(card, fallback_chips, fallback_mult)
  local h = G.GAME and G.GAME.hands and G.GAME.hands[card.ability.hand_type]
  h = h or { level = 1, l_chips = fallback_chips, l_mult = fallback_mult }
  return { vars = {
    h.level,
    localize(card.ability.hand_type, 'poker_hands'),
    h.l_mult,
    h.l_chips,
    colours = { (h.level == 1 and G.C.UI.TEXT_DARK
                 or G.C.HAND_LEVELS[math.min(7, h.level)]) }
  } }
end

local DJ_PLANET_TEXT = {
  '{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} Level up',
  '{C:attention}#2#',
  '{C:mult}+#3#{} Mult and',
  '{C:chips}+#4#{} chips'
}

SMODS.Consumable{
  key = 'haumea',
  set = 'Planet',
  atlas = 'dan_consumables',
  pos = { x = 1, y = 0 },
  cost = 3,
  config = { hand_type = dj_prefix .. '_palindrome' },
  loc_txt = { name = 'Haumea', text = DJ_PLANET_TEXT },
  loc_vars = function(self, info_queue, card)
    return dj_planet_vars(card, 25, 2)
  end
}

SMODS.Consumable{
  key = 'sedna',
  set = 'Planet',
  atlas = 'dan_consumables',
  pos = { x = 2, y = 0 },
  cost = 3,
  config = { hand_type = dj_prefix .. '_palindrome_flush', softlock = true },
  loc_txt = { name = 'Sedna', text = DJ_PLANET_TEXT },
  loc_vars = function(self, info_queue, card)
    return dj_planet_vars(card, 35, 3)
  end
}


------------------------------------------------------------------
-- LYDIAN AUGMENTED (cell 34)
--
-- Triggers on a played hand of exactly five cards that are
--   A 3 5 7 9   or   2 4 6 8 10   (any suits, Ace low as 1)
-- i.e. five notes a whole step apart. Every played card scores
-- (the hand is a scale, so it all counts) and you get X Mult.
------------------------------------------------------------------
local DJ_WHOLE_TONE = {
  { 14, 3, 5, 7, 9 },    -- A 3 5 7 9
  { 2, 4, 6, 8, 10 },    -- 2 4 6 8 10
}

local function dj_is_whole_tone(hand)
  if not hand or #hand ~= 5 then return false end

  local seen = {}
  for _, c in ipairs(hand) do
    if (SMODS.has_no_rank and SMODS.has_no_rank(c))
       or c.ability.effect == 'Stone Card' then
      return false
    end
    seen[c:get_id()] = true
  end

  -- Five cards covering five distinct required ranks = exactly that scale
  for _, scale in ipairs(DJ_WHOLE_TONE) do
    local ok = true
    for _, id in ipairs(scale) do
      if not seen[id] then ok = false break end
    end
    if ok then return true end
  end
  return false
end

SMODS.Joker{
  key = 'lydian_augmented',
  atlas = 'dan_jokers',
  pos = { x = 34, y = 0 },
  loc_txt = { name = 'Lydian Augmented',
    text = { 'If played hand is exactly',
             '{C:attention}A 3 5 7 9{} or {C:attention}2 4 6 8 10{},',
             'all played cards score',
             'and gives {X:mult,C:white}X#1#{} Mult' } },
  config = { extra = { xmult = 5 } },
  rarity = 3, cost = 8,
  blueprint_compat = true,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.xmult } }
  end,
  calculate = function(self, card, context)
    -- Like Splash, but only for the scale
    if context.modify_scoring_hand and dj_is_whole_tone(context.full_hand) then
      return { add_to_hand = true }
    end
    if context.joker_main and dj_is_whole_tone(context.full_hand) then
      return { xmult = card.ability.extra.xmult }
    end
  end
}


------------------------------------------------------------------
-- TAGS: COUNTERFEIT TAG and SEAL TAG
-- Put your tag art in assets/1x/Tags.png (34x34 per tag) and assets/2x/Tags.png
-- (68x68): Counterfeit 0, Seal 1, Promo 2, Reprint 3, First Edition 4. Until that file
-- exists, the tags borrow the vanilla tag sheet so the mod still loads.
------------------------------------------------------------------
local dj_tag_atlas = 'tags'
if NFS and SMODS.current_mod and SMODS.current_mod.path
   and NFS.getInfo(SMODS.current_mod.path .. 'assets/1x/Tags.png') then
  SMODS.Atlas{ key = 'dan_tags', path = 'Tags.png', px = 34, py = 34 }
  dj_tag_atlas = 'dan_tags'
end
local dj_tag_prefix_cfg = (dj_tag_atlas == 'tags') and { atlas = false } or nil

-- COUNTERFEIT TAG: same behaviour as the Foil/Holographic/Polychrome tags
SMODS.Tag{
  key = 'counterfeit',
  atlas = dj_tag_atlas,
  prefix_config = dj_tag_prefix_cfg,
  pos = { x = 0, y = 0 },
  config = { type = 'store_joker_modify' },
  loc_txt = { name = 'Counterfeit Tag',
    text = { 'Next base edition shop Joker',
             'is free and becomes',
             '{C:dark_edition}Counterfeit{}' } },
  loc_vars = function(self, info_queue, tag)
    info_queue[#info_queue + 1] = G.P_CENTERS.e_dj_counterfeit
    return {}
  end,
  apply = function(self, tag, context)
    if context.type == 'store_joker_modify' then
      local applied = nil
      if not context.card.edition and not context.card.temp_edition
         and context.card.ability.set == 'Joker' then
        local lock = tag.ID
        G.CONTROLLER.locks[lock] = true
        context.card.temp_edition = true
        tag:yep('+', G.C.DARK_EDITION, function()
          context.card:set_edition('e_dj_counterfeit', true)
          context.card.ability.couponed = true
          context.card:set_cost()
          context.card.temp_edition = nil
          G.CONTROLLER.locks[lock] = nil
          return true
        end)
        applied = true
        tag.triggered = true
      end
      return applied
    end
  end
}

-- SEAL TAG: 3 random seals across the deck (Alpha/Omega only once Revelation
-- is redeemed). Only cards without a seal are picked, like Sealing Fan.
SMODS.Tag{
  key = 'seal',
  atlas = dj_tag_atlas,
  prefix_config = dj_tag_prefix_cfg,
  pos = { x = 1, y = 0 },
  config = { type = 'immediate', seals = 3 },
  loc_txt = { name = 'Seal Tag',
    text = { 'Distribute {C:attention}#1#{} random {C:attention}Seals{}',
             'throughout your deck' } },
  loc_vars = function(self, info_queue, tag)
    local n = (tag and tag.config and tag.config.seals) or self.config.seals
    return { vars = { n } }
  end,
  apply = function(self, tag, context)
    if context.type == 'immediate' then
      local lock = tag.ID
      G.CONTROLLER.locks[lock] = true
      tag:yep('+', G.C.PURPLE, function()
        dj_sealing_fan(tag.config.seals)
        G.CONTROLLER.locks[lock] = nil
        return true
      end)
      tag.triggered = true
      return true
    end
  end
}

local DJZ = {}

------------------------------------------------------------------
-- VOUCHERS: IDLE HANDS (tier 1) and DEAL WITH THE DEVIL (tier 2)
------------------------------------------------------------------
function DJZ.voucher(key)
  return G.GAME and G.GAME.used_vouchers and G.GAME.used_vouchers[key]
end

-- Idle Hands: damn the hand, level up the rest
-- Levels gained = the damned hand's level 1 Mult, halved and rounded up
-- (Flush 4 -> 2, Flush House 14 -> 7, Palindrome 5 -> 3)
function DJZ.damn_levels(name)
  local h = G.GAME.hands[name]
  local base_mult = (h and (h.s_mult or h.mult)) or 2
  return math.max(1, math.min(4, math.ceil(base_mult / 2)))
end

function DJZ.damn_and_level(name)
  G.GAME.dj_damned = G.GAME.dj_damned or {}
  G.GAME.dj_damned[name] = true
  local gain = DJZ.damn_levels(name)

  update_hand_text({ sound = 'button', volume = 0.7, pitch = 0.8, delay = 0.6 },
    { handname = localize(name, 'poker_hands'), chips = '---', mult = '---', level = '' })
  update_hand_text({ sound = 'button', volume = 0.7, pitch = 1.0, delay = 0.8 },
    { handname = localize('k_all_hands'), chips = '...', mult = '...', level = '+' .. gain })
  for k, _ in pairs(G.GAME.hands) do
    if not G.GAME.dj_damned[k] then level_up_hand(nil, k, true, gain) end
  end
  update_hand_text({ sound = 'button', volume = 0.7, pitch = 1.1, delay = 0 },
    { mult = 0, chips = 0, handname = '', level = '' })
end

-- Damned hands are refused outright (they score 0)
local dj_z_debuff_hand = Blind.debuff_hand
function Blind:debuff_hand(cards, hand, handname, check)
  if G.GAME and G.GAME.dj_damned and G.GAME.dj_damned[handname]
     and DJZ.voucher('v_dj_idle_hands') then
    if not check then self.triggered = true end
    return true
  end
  return dj_z_debuff_hand(self, cards, hand, handname, check)
end

-- Discard hook for Idle Hands
local dj_discard = G.FUNCS.discard_cards_from_highlighted
G.FUNCS.discard_cards_from_highlighted = function(e, hook)
  local damn
  if not hook and DJZ.voucher('v_dj_idle_hands') and #G.hand.highlighted > 0 then
    local text = G.FUNCS.get_poker_hand_info(G.hand.highlighted)
    local done = G.GAME.dj_damned or {}
    if text ~= 'High Card' and text ~= 'NULL' and G.GAME.hands[text] and not done[text] then
      damn = text
    end
  end

  local ret = dj_discard(e, hook)

  if damn then
    G.E_MANAGER:add_event(Event({
      trigger = 'after', delay = 0.3,
      func = function()
        DJZ.damn_and_level(damn)
        return true
      end
    }))
  end
  return ret
end

SMODS.Voucher{
  key = 'idle_hands',
  atlas = 'dan_vouchers',
  pos = { x = 2, y = 0 },
  cost = 10,
  loc_txt = { name = 'Idle Hands',
    text = { 'Discarding a {C:attention}poker hand{} {C:red}damns{} it',
             'for the rest of the run, and levels up',
             'all other hands based on its strength' } },
}

SMODS.Voucher{
  key = 'deal_with_the_devil',
  atlas = 'dan_vouchers',
  pos = { x = 3, y = 0 },
  cost = 10,
  requires = { 'v_dj_idle_hands' },
  loc_txt = { name = 'Deal with the Devil',
    text = { '{C:red}Rare{} Jokers are far',
             'more likely to appear',
             '{C:inactive}(The Devil always takes his cut...){}' } },
}

-- Joker rarity: no Commons. Shops: 70% Uncommon / 29% Rare / 1% Legendary.
-- Everywhere else: 70% Uncommon / 30% Rare.
local dj_z_get_current_pool = get_current_pool
function get_current_pool(_type, _rarity, _legendary, _append, ...)
  if _type == 'Joker' and not _legendary and DJZ.voucher('v_dj_deal_with_the_devil') then
    if type(_rarity) == 'number' then
      -- A forced roll that would have been Common becomes Uncommon
      if _rarity <= 0.7 then _rarity = 0.8 end
    elseif _rarity == nil then
      local r = pseudorandom('dj_devil' .. ((G.GAME.round_resets and G.GAME.round_resets.ante) or 1)
        .. (_append or ''))
      if _append == 'sho' and r > 0.99 then
        _legendary = true
      elseif r > 0.70 then
        _rarity = 0.99      -- Rare
      else
        _rarity = 0.8       -- Uncommon
      end
    end
  end
  return dj_z_get_current_pool(_type, _rarity, _legendary, _append, ...)
end

-- The Soul and Black Hole show up 5x as often inside booster packs (0.3% -> 1.5%)
local dj_z_pseudorandom = pseudorandom
function pseudorandom(seed, ...)
  local r = dj_z_pseudorandom(seed, ...)
  if type(seed) == 'string' and seed:sub(1, 5) == 'soul_' and G.pack_cards
     and select('#', ...) == 0 and r > 0.985 and DJZ.voucher('v_dj_deal_with_the_devil') then
    return 0.9999
  end
  return r
end



------------------------------------------------------------------
-- DAMNED HANDS: marker in Run Info > Poker Hands
------------------------------------------------------------------
local dj_z_hand_row = create_UIBox_current_hand_row
function create_UIBox_current_hand_row(handname, simple)
  local row = dj_z_hand_row(handname, simple)
  if row and G.GAME and G.GAME.dj_damned and G.GAME.dj_damned[handname] then
    local pretty = localize(handname, 'poker_hands')
    local tinted = false
    local function walk(node)
      if type(node) ~= 'table' then return end
      local cfg = node.config
      -- The hand's name label
      if cfg and node.n == G.UIT.T and type(cfg.text) == 'string'
         and cfg.text:find(pretty, 1, true) and not cfg.dj_marked then
        cfg.text = cfg.text .. ' (DAMNED)'
        cfg.colour = G.C.RED
        cfg.dj_marked = true
      end
      -- Tint the row itself a dark red
      if not tinted and cfg and node.n == G.UIT.R then
        cfg.colour = mix_colours(G.C.RED, G.C.BLACK, 0.25)
        tinted = true
      end
      for _, child in ipairs(node.nodes or {}) do walk(child) end
    end
    walk(row)
  end
  return row
end


function DJ_deck_has(pred)
  for _, c in ipairs(G.playing_cards or {}) do
    if pred(c) then return true end
  end
  return false
end

------------------------------------------------------------------
-- NEW EDITIONS: Counterfeit ($3 at end of round), First Edition (+1 hand size),
-- Reprint (+1 discard) and Promo (+1 hand). They are made for Jokers and are
-- never generated on playing cards, but the game itself lets any edition go on
-- any card (handy for debugging). First Edition / Reprint / Promo are active
-- while the Joker is owned.
------------------------------------------------------------------
local DJ_ED_EFFECTS = {
  dj_first_edition = {
    apply  = function() G.hand:change_size(1) end,
    remove = function() G.hand:change_size(-1) end,
  },
  dj_reprint = {
    apply  = function()
      G.GAME.round_resets.discards = G.GAME.round_resets.discards + 1
      ease_discard(1, nil, true)
    end,
    remove = function()
      G.GAME.round_resets.discards = G.GAME.round_resets.discards - 1
      ease_discard(-1, nil, true)
    end,
  },
  dj_promo = {
    apply  = function()
      G.GAME.round_resets.hands = G.GAME.round_resets.hands + 1
      ease_hands_played(1)
    end,
    remove = function()
      G.GAME.round_resets.hands = G.GAME.round_resets.hands - 1
      ease_hands_played(-1)
    end,
  },
}

-- Keep a Joker's passive edition effect in step with whether it is in play
local function dj_sync_edition(card)
  if G.in_delete_run or not G.hand or not G.GAME or not G.GAME.round_resets then return end
  if card.ability.set ~= 'Joker' then return end
  local want = nil
  if card.added_to_deck and card.edition and DJ_ED_EFFECTS[card.edition.type] then
    want = card.edition.type
  end
  local have = card.ability.dj_ed_applied
  if want == have then return end
  if have and DJ_ED_EFFECTS[have] then DJ_ED_EFFECTS[have].remove() end
  if want then DJ_ED_EFFECTS[want].apply() end
  card.ability.dj_ed_applied = want
end

local dj_ed_add = Card.add_to_deck
function Card:add_to_deck(...)
  local ret = dj_ed_add(self, ...)
  dj_sync_edition(self)
  return ret
end

local dj_ed_remove = Card.remove_from_deck
function Card:remove_from_deck(...)
  local ret = dj_ed_remove(self, ...)
  dj_sync_edition(self)
  return ret
end

-- Any edition can be put on any card on purpose; we only keep the effect in sync
local dj_ed_set = Card.set_edition
function Card:set_edition(edition, ...)
  local ret = dj_ed_set(self, edition, ...)
  dj_sync_edition(self)
  return ret
end

SMODS.Shader{ key = 'first_edition', path = 'first_edition.fs' }

SMODS.Edition{
  key = 'first_edition',
  shader = 'first_edition',   -- assets/shaders/first_edition.fs (the shader KEY, not the file name)
  in_shop = false, weight = 0, extra_cost = 4,   -- stock roll ignores it; combined Joker roll, see below
  sound = { sound = 'foil1', per = 1.2, vol = 0.4 },
  badge_colour = HEX('C9A227'),
  loc_txt = { name = 'First Edition', label = 'First Edition',
    text = { '{C:attention}+1{} hand size' } },
}

SMODS.Shader{ key = 'reprint', path = 'reprint.fs' }

SMODS.Edition{
  key = 'reprint',
  shader = 'reprint',   -- assets/shaders/reprint.fs (the shader KEY, not the file name)
  in_shop = false, weight = 0, extra_cost = 4,   -- stock roll ignores it; combined Joker roll, see below
  sound = { sound = 'foil1', per = 1.2, vol = 0.4 },
  badge_colour = HEX('B03A3A'),
  loc_txt = { name = 'Reprint', label = 'Reprint',
    text = { '{C:red}+1{} discard' } },
}

SMODS.Shader{ key = 'promo', path = 'promo.fs' }

SMODS.Edition{
  key = 'promo',
  shader = 'promo',   -- assets/shaders/promo.fs (the shader KEY, not the file name)
  in_shop = false, weight = 0, extra_cost = 4,   -- stock roll ignores it; combined Joker roll, see below
  sound = { sound = 'foil1', per = 1.2, vol = 0.4 },
  badge_colour = HEX('2F6FB0'),
  loc_txt = { name = 'Promo', label = 'Promo',
    text = { '{C:blue}+1{} hand' } },
}


------------------------------------------------------------------
-- NEW EDITIONS: where they come from (ONE combined roll with the vanilla ones)
--
-- Every Joker the game creates (shop, packs, Riff-Raff, The Soul, Judgement,
-- tags) goes through create_card,
-- which rolls the Joker edition once ('edi...' key). That single roll now
-- holds all eight editions, on the same scale vanilla uses (out of 1000 at
-- the base rate: Foil 20 = 2.0%).
--
--     Foil 2.0%   Holographic 1.4%   Polychrome 0.3%   Negative 0.3%
--     Counterfeit 1.5%   Reprint 0.8%   First Edition 0.4%   Promo 0.3%
--
-- Hone / Glow Up scale every edition except Negative, new ones included,
-- through G.GAME.edition_rate. (Their text is updated further down.)
--
-- Why these numbers: Promo (+1 hand) and First Edition (+1 hand size) are
-- worth about as much as a Joker slot and never go away, so they sit with
-- Polychrome / Negative. Reprint (+1 discard) is a real but smaller bonus.
-- Counterfeit ($3 a round) is the gentlest, so it is the most common.
--
-- Wheel of Fortune can also give the new editions (see below). Aura,
-- Illusion and Standard pack cards never do (their SMODS weight stays 0).
------------------------------------------------------------------
local DJ_NEW_EDITION_WEIGHTS = {
  e_dj_counterfeit   = 15,
  e_dj_reprint       = 8,
  e_dj_first_edition = 4,
  e_dj_promo         = 3,
}

local DJ_VANILLA_EDITIONS = { 'e_negative', 'e_polychrome', 'e_holo', 'e_foil' }  -- rolled top band first

local function dj_vanilla_edition_weight(key, rate)
  local c = G.P_CENTERS[key]
  if not c then return 0 end
  if c.get_weight then return c:get_weight() end
  -- fallback for a Steamodded without get_weight on the stock editions
  local w = c.weight or 0
  if key == 'e_negative' then return w end
  if key == 'e_polychrome' then
    return (rate - 1) * ((G.P_CENTERS.e_negative and G.P_CENTERS.e_negative.weight) or 3) + rate * w
  end
  return rate * w
end

local dj_poll_edition_base = poll_edition
function poll_edition(_key, _mod, _no_neg, _guaranteed, _options)
  -- Only the Joker roll is merged; every other roll is left exactly as it was
  if type(_key) ~= 'string' or _key:sub(1, 3) ~= 'edi' or _guaranteed or _options
     or not G.GAME or not G.P_CENTERS then
    return dj_poll_edition_base(_key, _mod, _no_neg, _guaranteed, _options)
  end

  local rate = G.GAME.edition_rate or 1
  local mod = _mod or 1
  local banned = G.GAME.banned_keys or {}
  local roll = pseudorandom(pseudoseed(_key))

  local entries = {}       -- { key, weight } in the order they are checked
  local base_total = 0     -- raw weights of the stock-style editions (1000 / 25 = 40 for vanilla)

  local is_vanilla = {}
  for _, key in ipairs(DJ_VANILLA_EDITIONS) do
    is_vanilla[key] = true
    local c = G.P_CENTERS[key]
    if c and not banned[key] then
      base_total = base_total + (c.weight or 0)
      entries[#entries + 1] = { key = key, weight = dj_vanilla_edition_weight(key, rate) }
    end
  end

  -- Editions from other mods keep rolling the way they always did
  for _, c in ipairs(G.P_CENTER_POOLS.Edition or {}) do
    if c.key and not is_vanilla[c.key] and not DJ_NEW_EDITION_WEIGHTS[c.key]
       and (c.weight or 0) > 0 and not banned[c.key] then
      local ok = true
      if c.in_pool then
        local success, res = pcall(c.in_pool, c, { source = _key })
        ok = success and res and true or false
      end
      if ok then
        base_total = base_total + c.weight
        entries[#entries + 1] = { key = c.key, weight = c.get_weight and c:get_weight() or c.weight }
      end
    end
  end

  -- The new editions: fixed odds on the same 1000 scale, scaled by Hone / Glow Up.
  -- They are not counted in base_total, so the stock editions keep their exact vanilla odds.
  for _, key in ipairs({ 'e_dj_counterfeit', 'e_dj_reprint', 'e_dj_first_edition', 'e_dj_promo' }) do
    if G.P_CENTERS[key] and not banned[key] then
      entries[#entries + 1] = { key = key, weight = DJ_NEW_EDITION_WEIGHTS[key] * rate }
    end
  end

  local total = base_total * 25    -- the 4% base chance, as in Steamodded's own roll
  local acc = 0
  for _, e in ipairs(entries) do
    acc = acc + e.weight * mod
    if roll > 1 - acc / total then
      if not (e.key == 'e_negative' and _no_neg) then return e.key end
    end
  end
  return nil
end


------------------------------------------------------------------
-- HONE and GLOW UP: now cover the new editions too
-- (they only ever set G.GAME.edition_rate, which the roll above uses for
-- every edition except Negative, so only their text needs to change)
------------------------------------------------------------------
SMODS.Voucher:take_ownership('hone', {
  loc_txt = {
    name = 'Hone',
    text = { 'Every {C:dark_edition}Edition{} except',
             '{C:dark_edition}Negative{} appears',
             '{C:attention}X2{} more often' }
  }
}, true)

SMODS.Voucher:take_ownership('glow_up', {
  loc_txt = {
    name = 'Glow Up',
    text = { 'Every {C:dark_edition}Edition{} except',
             '{C:dark_edition}Negative{} appears',
             '{C:attention}X4{} more often' }
  }
}, true)


------------------------------------------------------------------
-- WHEEL OF FORTUNE: same 1 in 4 to hit. On a hit it picks from seven
-- editions, weighted like the random Joker roll (no Negative, as vanilla).
--   Foil 30%  Counterfeit 22%  Holographic 21%  Reprint 12%
--   First Edition 6%  Polychrome 4.5%  Promo 4.5%
------------------------------------------------------------------
local DJ_WHEEL = {
  { 'e_foil', 20 }, { 'e_holo', 14 }, { 'e_polychrome', 3 },
  { 'e_dj_counterfeit', 15 }, { 'e_dj_reprint', 8 },
  { 'e_dj_first_edition', 4 }, { 'e_dj_promo', 3 },
}
local function dj_wheel_edition()
  local banned, total = G.GAME.banned_keys or {}, 0
  for _, w in ipairs(DJ_WHEEL) do
    if not banned[w[1]] then total = total + w[2] end
  end
  local roll = pseudorandom('dj_wheel_edition') * total
  for _, w in ipairs(DJ_WHEEL) do
    if not banned[w[1]] then
      roll = roll - w[2]
      if roll <= 0 then return w[1] end
    end
  end
end

local dj_wheel_poll = poll_edition
function poll_edition(_key, ...)
  if _key == 'wheel_of_fortune' then return dj_wheel_edition() end
  return dj_wheel_poll(_key, ...)
end
-- Newer Steamodded versions may poll through SMODS instead
if SMODS.poll_edition then
  local dj_smods_poll = SMODS.poll_edition
  function SMODS.poll_edition(args, ...)
    if type(args) == 'table' and args.key == 'wheel_of_fortune' then return dj_wheel_edition() end
    return dj_smods_poll(args, ...)
  end
end

SMODS.Consumable:take_ownership('wheel_of_fortune', {
  loc_txt = { name = 'The Wheel of Fortune',
    text = { '{C:green}#1# in #2#{} chance to add',
             'an {C:dark_edition}Edition{} to a random Joker',
             '{C:inactive}(Never Negative){}' } },
  loc_vars = function(self, info_queue, card)
    local n, d = G.GAME.probabilities.normal or 1, 4
    if SMODS.get_probability_vars then
      n, d = SMODS.get_probability_vars(card, 1, 4, 'wheel_of_fortune')
    end
    return { vars = { n, d } }
  end,
}, true)

-- TARGET MAN (cell 39)
SMODS.Joker{
  key = 'target_man',
  atlas = 'dan_jokers',
  pos = { x = 39, y = 0 },
  loc_txt = { name = 'Target Man',
    text = { '{C:mult}+#1#{} Mult if a',
             '{C:attention}non-scoring 9{} is played' } },
  config = { extra = { mult = 12 } },
  rarity = 1, cost = 4,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.mult } }
  end,
  calculate = function(self, card, context)
    if context.joker_main then
      local scoring = {}
      for _, c in ipairs(context.scoring_hand) do scoring[c] = true end
      for _, c in ipairs(context.full_hand) do
        if not scoring[c] and c:get_id() == 9 then
          return { mult = card.ability.extra.mult }
        end
      end
    end
  end
}

-- SPRY JOKER (cell 41) and SHREWD JOKER (cell 42)
local function dj_has_palindrome(context)
  local hands = context.poker_hands
  local pal = hands and hands[dj_prefix .. '_palindrome']
  return pal and next(pal) ~= nil
end

SMODS.Joker{
  key = 'spry_joker',
  atlas = 'dan_jokers',
  pos = { x = 41, y = 0 },
  loc_txt = { name = 'Spry Joker',
    text = { '{C:mult}+#1#{} Mult if played hand',
             'contains a {C:attention}Palindrome{}' } },
  config = { extra = { mult = 12 } },
  rarity = 1, cost = 4,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.mult } }
  end,
  calculate = function(self, card, context)
    if context.joker_main and dj_has_palindrome(context) then
      return { mult = card.ability.extra.mult }
    end
  end
}

SMODS.Joker{
  key = 'shrewd_joker',
  atlas = 'dan_jokers',
  pos = { x = 42, y = 0 },
  loc_txt = { name = 'Shrewd Joker',
    text = { '{C:chips}+#1#{} Chips if played hand',
             'contains a {C:attention}Palindrome{}' } },
  config = { extra = { chips = 140 } },
  rarity = 1, cost = 4,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.chips } }
  end,
  calculate = function(self, card, context)
    if context.joker_main and dj_has_palindrome(context) then
      return { chips = card.ability.extra.chips }
    end
  end
}

-- BIRBAL (cell 2) - Legendary
-- X1 Mult for every $10 you have (the base X1 is always there, so $0 = X1)
local function dj_birbal_mult(ex)
  local dollars = (G.GAME and G.GAME.dollars) or 0
  return 1 + ex.xmult * math.floor(math.max(0, dollars) / ex.per)
end

SMODS.Joker{
  key = 'birbal',
  atlas = 'dan_jokers',
  pos = { x = 2, y = 0 },
  loc_txt = { name = 'Birbal',
    text = { 'This Joker gives {X:mult,C:white}X#1#{} Mult',
             'for every {C:money}$#2#{} you have',
             '{C:inactive}(Currently {X:mult,C:white}X#3#{C:inactive} Mult){}' } },
  config = { extra = { xmult = 1.5, per = 20 } },
  rarity = 4, cost = 20,
  loc_vars = function(self, info_queue, card)
    local ex = card.ability.extra
    return { vars = { ex.xmult, ex.per, dj_birbal_mult(ex) } }
  end,
  calculate = function(self, card, context)
    if context.joker_main then
      local x = dj_birbal_mult(card.ability.extra)
      if x > 1 then return { xmult = x } end
    end
  end
}

-- STAŃCZYK (cell 4) - Legendary
SMODS.Joker{
  key = 'stanczyk',
  atlas = 'dan_jokers',
  pos = { x = 4, y = 0 },
  loc_txt = { name = 'Stańczyk',
    text = { 'Played hand {C:attention}upgrades{} by {C:attention}#1#{} levels',
             'All other hands {C:attention}downgrade{} by {C:attention}#2#{}' } },
  config = { extra = { up = 2, down = 1 } },
  rarity = 4, cost = 20,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.up, card.ability.extra.down } }
  end,
  calculate = function(self, card, context)
    if context.before then
      local src = context.blueprint_card or card
      local played = context.scoring_name
      for name, h in pairs(G.GAME.hands) do
        if name ~= played and h.level > 1 then
          level_up_hand(src, name, true, -card.ability.extra.down)
        end
      end
      level_up_hand(src, played, nil, card.ability.extra.up)
    end
  end
}

-- SOMMERS (cell 5) - Legendary
SMODS.Joker{
  key = 'sommers',
  atlas = 'dan_jokers',
  pos = { x = 5, y = 0 },
  loc_txt = { name = 'Sommers',
    text = { 'All tags are {C:attention}tripled{}',
             '{C:inactive}(except Double Tag){}' } },
  rarity = 4, cost = 20
}

-- Sommers: triple every tag you gain (except Double Tag)
local dj_sommers_busy = false
local dj_add_tag = add_tag
function add_tag(tag)
  -- Is this the copy that a Double Tag is adding? If so, don't triple it.
  local is_double_copy = false
  for _, t in ipairs(G.GAME.tags) do
    if t.key == 'tag_double' and t.triggered then is_double_copy = true end
  end
  dj_add_tag(tag)
  if not dj_sommers_busy and not is_double_copy
     and tag.key ~= 'tag_double'
     and next(SMODS.find_card('j_dj_sommers')) then
    dj_sommers_busy = true
    for _ = 1, 2 do dj_add_tag(Tag(tag.key)) end
    dj_sommers_busy = false
  end
end

-- ROLAND (cell 6) - Legendary
SMODS.Joker{
  key = 'roland',
  atlas = 'dan_jokers',
  pos = { x = 6, y = 0 },
  loc_txt = { name = 'Roland',
    text = { 'Scored cards become', '{C:attention}Glass Cards{}',
             'Glass Cards have a {C:green}1 in 2{}',
             'chance to break' } },
  config = { extra = { extra_break = 1 / 3 } },
  rarity = 4, cost = 20,
  calculate = function(self, card, context)
    -- Turn scored cards into Glass
    if context.before and not context.blueprint then
      for _, c in ipairs(context.full_hand) do c.dj_roland_scored = false end
      for _, c in ipairs(context.scoring_hand) do
        c.dj_roland_scored = true
        if c.config.center ~= G.P_CENTERS.m_glass then
          c:set_ability(G.P_CENTERS.m_glass, nil, true)
          G.E_MANAGER:add_event(Event({
            func = function() c:juice_up() return true end
          }))
        end
      end
    end

    -- Extra break chance on top of Glass's normal 1 in 4 (4/4 -> 1 in 2 overall)
    local target = context.destroy_card or context.destroying_card
    if target and not context.blueprint and target.dj_roland_scored
       and target.config.center == G.P_CENTERS.m_glass then
      target.dj_roland_scored = false
      if pseudorandom('dj_roland') < G.GAME.probabilities.normal * card.ability.extra.extra_break then
        return { remove = true }
      end
    end
  end
}

-- MINIMUS (cell 7) - Legendary
SMODS.Joker{
  key = 'minimus',
  atlas = 'dan_jokers',
  pos = { x = 7, y = 0 },
  loc_txt = { name = 'Minimus',
    text = { 'Each scored {C:attention}2{} or {C:attention}3{}',
             'gives {X:mult,C:white}X#1#{} Mult' } },
  config = { extra = { xmult = 2.3 } },
  rarity = 4, cost = 20,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.xmult } }
  end,
  calculate = function(self, card, context)
    if context.individual and context.cardarea == G.play then
      local id = context.other_card:get_id()
      if id == 2 or id == 3 then
        return { xmult = card.ability.extra.xmult }
      end
    end
  end
}

-- CAKETAKER (cell 8)
SMODS.Joker{
  key = 'caketaker',
  atlas = 'dan_jokers',
  pos = { x = 8, y = 0 },
  loc_txt = { name = 'Caketaker',
    text = { 'Buying a {C:attention}Joker{} or {C:attention}Consumable{} with',
             'no free slot {C:attention}eats{} it: permanently',
             'gain {C:mult}+#2#{} Mult',
             '{C:inactive}(Currently {C:mult}+#1#{C:inactive} Mult){}' } },
  config = { extra = { mult = 0, mult_gain = 3 } },
  rarity = 2, cost = 6,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.mult, card.ability.extra.mult_gain } }
  end,
  calculate = function(self, card, context)
    if context.joker_main and card.ability.extra.mult > 0 then
      return { mult = card.ability.extra.mult }
    end
  end
}

-- Are the slots for this shop item full?
local function dj_slots_full(card)
  local neg = (card.edition and card.edition.negative) and 1 or 0
  if card.ability.set == 'Joker' then
    return #G.jokers.cards >= G.jokers.config.card_limit + neg
  end
  if card.ability.consumeable then
    return #G.consumeables.cards >= G.consumeables.config.card_limit + neg
  end
  return false
end

-- Caketaker: let the purchase go through when full, and eat the item
local dj_buy_from_shop = G.FUNCS.buy_from_shop
G.FUNCS.buy_from_shop = function(e)
  local card = e.config.ref_table
  if card and card.is and card:is(Card) and e.config.id ~= 'buy_and_use'
     and G.shop and dj_slots_full(card) then
    local cakes = SMODS.find_card('j_dj_caketaker')
    if next(cakes) then
      if card.cost > G.GAME.dollars - G.GAME.bankrupt_at and card.cost > 0 then
        return false
      end
      local cake = cakes[1]
      ease_dollars(-card.cost)
      inc_career_stat('c_shop_dollars_spent', card.cost)
      play_sound('coin1')
      card:highlight(false)
      if card.area then card.area:remove_card(card) end
      card:start_dissolve({ G.C.MULT }, nil, 1.6)
      cake.ability.extra.mult = cake.ability.extra.mult + cake.ability.extra.mult_gain
      if DJ_ultimatum_fall then DJ_ultimatum_fall() end
      card_eval_status_text(cake, 'extra', nil, nil, nil,
        { message = 'MIAM!', colour = G.C.MULT })
      return true
    end
  end
  return dj_buy_from_shop(e)
end

-- GACHAPON (cell 14)
local dj_change_shop_size = change_shop_size

-- Set how many card slots the shop has
local function dj_shop_slots(target)
  if not G.GAME.shop then return end
  local cur = G.GAME.shop.joker_max
  if target < cur then
    G.GAME.shop.joker_max = target
    if G.shop_jokers and G.shop_jokers.cards then
      G.shop_jokers.config.card_limit = target
      for i = #G.shop_jokers.cards, target + 1, -1 do
        local c = G.shop_jokers.cards[i]
        G.shop_jokers:remove_card(c)
        c:remove()
      end
      G.shop:recalculate()
    end
  elseif target > cur then
    dj_change_shop_size(target - cur)
  end
end

local function dj_boosters(n)
  if SMODS.change_booster_limit then
    SMODS.change_booster_limit(n)
  else
    G.GAME.starting_params.boosters_in_shop = G.GAME.starting_params.boosters_in_shop + n
  end
end

-- Throw away the current packs and deal a fresh set
local function dj_refresh_packs()
  if not G.shop_booster then return end
  local n = G.GAME.starting_params.boosters_in_shop
          + (G.GAME.modifiers.extra_boosters or 0)
  G.shop_booster.config.card_limit = n
  G.GAME.current_round.used_packs = {}
  for i = #G.shop_booster.cards, 1, -1 do
    local c = G.shop_booster:remove_card(G.shop_booster.cards[i])
    c:remove()
  end
  for i = 1, n do
    local key = get_pack('shop_pack').key
    G.GAME.current_round.used_packs[i] = key
    local card = Card(G.shop_booster.T.x + G.shop_booster.T.w / 2,
      G.shop_booster.T.y, G.CARD_W * 1.27, G.CARD_H * 1.27,
      G.P_CARDS.empty, G.P_CENTERS[key],
      { bypass_discovery_center = true, bypass_discovery_ui = true })
    create_shop_card_ui(card, 'Booster', G.shop_booster)
    card.ability.booster_pos = i
    card:start_materialize()
    G.shop_booster:emplace(card)
  end
  G.shop:recalculate()
end

local function dj_refresh_pack_costs()
  if G.shop_booster and G.shop_booster.cards then
    for _, c in ipairs(G.shop_booster.cards) do c:set_cost() end
  end
end

SMODS.Joker{
  key = 'gachapon',
  atlas = 'dan_jokers',
  pos = { x = 14, y = 0 },
  loc_txt = { name = 'Gachapon',
    text = { 'No cards available in shop',
             'Shop has one {C:attention}Buffoon{}, {C:tarot}Arcana{},',
             '{C:planet}Celestial{} and {C:spectral}Spectral{} pack',
             'Rerolling refreshes the packs',
             'Booster Packs cost {C:money}$1{} less' } },
  rarity = 3, cost = 8,
  add_to_deck = function(self, card, from_debuff)
    G.GAME.dj_gachapon = (G.GAME.dj_gachapon or 0) + 1
    DJ_sixx_sync()   -- Gachapon overrides Sixx Chocole's extra slot
    if G.GAME.dj_gachapon == 1 and G.GAME.shop then
      G.GAME.dj_gacha_saved = G.GAME.shop.joker_max
      dj_shop_slots(0)
    end
    dj_boosters(2)
    dj_refresh_packs()
  end,
  remove_from_deck = function(self, card, from_debuff)
    G.GAME.dj_gachapon = math.max(0, (G.GAME.dj_gachapon or 1) - 1)
    dj_boosters(-2)
    if G.GAME.dj_gachapon == 0 then
      dj_shop_slots(G.GAME.dj_gacha_saved or 2)
      G.GAME.dj_gacha_saved = 0
    end
    dj_refresh_pack_costs()
    DJ_sixx_sync()   -- Sixx Chocole's slot comes back once Gachapon is gone
  end
}

-- Overstock-style vouchers are banked while Gachapon is owned
function change_shop_size(mod)
  if (G.GAME.dj_gachapon or 0) > 0 and mod > 0 then
    G.GAME.dj_gacha_saved = (G.GAME.dj_gacha_saved or 0) + mod
    return
  end
  return dj_change_shop_size(mod)
end

-- Rerolling refreshes the packs
local dj_reroll_shop = G.FUNCS.reroll_shop
G.FUNCS.reroll_shop = function(e)
  dj_reroll_shop(e)
  if (G.GAME.dj_gachapon or 0) > 0 then
    G.E_MANAGER:add_event(Event({
      trigger = 'after', delay = 0.3,
      func = function()
        dj_refresh_packs()
        return true
      end
    }))
  end
end

-- Packs are $1 cheaper
local dj_set_cost = Card.set_cost
function Card:set_cost()
  dj_set_cost(self)
  if (G.GAME.dj_gachapon or 0) > 0 and self.ability.set == 'Booster' and self.cost > 0 then
    self.cost = math.max(0, self.cost - 1)
  end
end

-- One pack of each type, in slot order
local dj_get_pack = get_pack
function get_pack(_key, _type)
  if (G.GAME.dj_gachapon or 0) > 0 and _key == 'shop_pack' then
    local slot = 1
    for _ in pairs(G.GAME.current_round.used_packs or {}) do slot = slot + 1 end
    local kind = ({ 'Buffoon', 'Arcana', 'Spectral', 'Celestial' })[slot]
    if kind then
      local pool, total = {}, 0
      for _, v in ipairs(G.P_CENTER_POOLS.Booster) do
        if v.kind == kind and not G.GAME.banned_keys[v.key] then
          pool[#pool + 1] = v
          total = total + (v.weight or 1)
        end
      end
      if #pool > 0 then
        local roll = pseudorandom('dj_gacha' .. G.GAME.round_resets.ante
          .. G.GAME.current_round.reroll_cost) * total
        local acc = 0
        for _, v in ipairs(pool) do
          acc = acc + (v.weight or 1)
          if roll <= acc then return v end
        end
        return pool[#pool]
      end
    end
  end
  return dj_get_pack(_key, _type)
end

-- ULTIMATUM (cell 19)
-- Destroys every Ultimatum you own, except the card just bought
function DJ_ultimatum_fall(except)
  for _, j in ipairs(SMODS.find_card('j_dj_ultimatum')) do
    if j ~= except and not j.ability.eternal and not j.ability.extra.falling then
      j.ability.extra.falling = true
      G.E_MANAGER:add_event(Event({
        func = function()
          play_sound('tarot1')
          j.T.r = -0.2
          j:juice_up(0.3, 0.4)
          j.states.drag.is = true
          j.children.center.pinch.x = true
          G.E_MANAGER:add_event(Event({
            trigger = 'after', delay = 0.3, blockable = false,
            func = function()
              G.jokers:remove_card(j)
              j:remove()
              j = nil
              return true
            end
          }))
          return true
        end
      }))
      card_eval_status_text(j, 'extra', nil, nil, nil,
        { message = 'Ultimatum!', colour = G.C.RED })
    end
  end
end

SMODS.Joker{
  key = 'ultimatum',
  atlas = 'dan_jokers',
  pos = { x = 19, y = 0 },
  loc_txt = { name = 'Ultimatum',
    text = { '{X:mult,C:white}X#1#{} Mult',
             'Buying anything from the',
             'shop {C:red}destroys{} this Joker' } },
  config = { extra = { xmult = 4, falling = false } },
  eternal_compat = false,   -- destroys itself or has to be sold for its effect
  rarity = 3, cost = 8,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.xmult } }
  end,
  calculate = function(self, card, context)
    if context.joker_main then
      return { xmult = card.ability.extra.xmult }
    end
    -- Jokers, consumables and playing cards bought from the shop
    if context.buying_card and not context.blueprint and context.card ~= card then
      DJ_ultimatum_fall(context.card)
    end
  end
}

-- Packs and vouchers are bought through use_card
local dj_use_card = G.FUNCS.use_card
G.FUNCS.use_card = function(e, mute, nosave)
  local c = e.config and e.config.ref_table
  local from_shop = c and c.area
    and (c.area == G.shop_vouchers or c.area == G.shop_booster)
  dj_use_card(e, mute, nosave)
  if from_shop then DJ_ultimatum_fall() end
end

------------------------------------------------------------------
-- FIRST TIME LUCKY (cell 27)
------------------------------------------------------------------
SMODS.Joker{
  key = 'first_time_lucky',
  atlas = 'dan_jokers',
  pos = { x = 27, y = 0 },
  loc_txt = { name = 'First Time Lucky',
    text = { '{X:mult,C:white}X#1#{} Mult if played hand is a',
             '{C:attention}hand type{} you have not',
             'played yet this run' } },
  config = { extra = { xmult = 4 } },
  rarity = 2, cost = 5,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.xmult } }
  end,
  calculate = function(self, card, context)
    if context.joker_main then
      -- The game bumps 'played' before jokers score, so a first-ever play reads 1
      local h = G.GAME.hands[context.scoring_name]
      if h and h.played == 1 then
        return { xmult = card.ability.extra.xmult }
      end
    end
  end
}

-- FILM LAB (cell 40)
SMODS.Joker{
  key = 'film_lab',
  atlas = 'dan_jokers',
  pos = { x = 40, y = 0 },
  loc_txt = { name = 'Film Lab',
    text = { 'After {C:attention}#1#{} rounds, sell this to',
             'make another {C:attention}Joker{} {C:dark_edition}Negative{}',
             '{C:money}$2{} upkeep each round, sells for {C:money}$0{}',
             '{C:inactive}(#2#){}' } },
  config = { extra = { rounds = 3, rounds_left = 3 } },
  eternal_compat = false,   -- destroys itself or has to be sold for its effect
  rarity = 3, cost = 8,
  blueprint_compat = false,
  loc_vars = function(self, info_queue, card)
    local ex = card.ability.extra
    info_queue[#info_queue + 1] = G.P_CENTERS.e_negative
    return { vars = { ex.rounds,
      ex.rounds_left > 0 and (ex.rounds_left .. ' rounds left') or 'Ready!' } }
  end,
  calculate = function(self, card, context)
    local ex = card.ability.extra
    if context.end_of_round and not context.individual and not context.repetition
       and not context.blueprint then
      -- Upkeep is charged every round, developed or not
      local ret = { dollars = -2 }
      if ex.rounds_left > 0 then
        ex.rounds_left = ex.rounds_left - 1
        ret.extra = ex.rounds_left <= 0
          and { message = 'Developed!', colour = G.C.DARK_EDITION }
          or { message = (ex.rounds - ex.rounds_left) .. '/' .. ex.rounds, colour = G.C.FILTER }
      end
      return ret
    end
    if context.selling_self and not context.blueprint and ex.rounds_left <= 0 then
      local pool = {}
      for _, j in ipairs(G.jokers.cards) do
        if j ~= card and not (j.edition and j.edition.negative) then
          pool[#pool + 1] = j
        end
      end
      if #pool > 0 then
        local target = pseudorandom_element(pool, pseudoseed('dj_film_lab'))
        target:set_edition({ negative = true }, true)
        target:juice_up(0.5, 0.5)
        play_sound('negative', 1.5, 0.4)
      end
    end
  end
}

-- IOU (cell 43)
local function dj_rare_jokers()
  local list = {}
  for _, j in ipairs(G.jokers.cards) do
    if j.config.center.rarity == 3 then list[#list + 1] = j end
  end
  return list
end

local function dj_destroy_rares()
  for _, j in ipairs(dj_rare_jokers()) do
    G.E_MANAGER:add_event(Event({
      trigger = 'after', delay = 0.2,
      func = function()
        if not j.removed then
          j.getting_sliced = true
          j:start_dissolve(nil, true)
        end
        return true
      end
    }))
  end
end

-- While IOU is held, Rare Jokers sell for $0
local function dj_iou_owned()
  for _, j in ipairs(G.jokers and G.jokers.cards or {}) do
    if j.config.center.key == 'j_dj_iou' and not j.getting_sliced and not j.removed then
      return true
    end
  end
  return false
end

local dj_iou_set_cost = Card.set_cost
function Card:set_cost(...)
  local ret = dj_iou_set_cost(self, ...)
  if self.ability and self.ability.set == 'Joker' and self.config
     and self.config.center and self.config.center.rarity == 3 and dj_iou_owned() then
    self.sell_cost = 0
    self.sell_cost_label = self.facing == 'back' and '?' or 0
  end
  return ret
end

-- Rare Jokers that arrive while IOU is held are priced at $0 as they join
local dj_iou_add_to_deck = Card.add_to_deck
function Card:add_to_deck(...)
  local ret = dj_iou_add_to_deck(self, ...)
  if self.ability and self.ability.set == 'Joker' and self.config
     and self.config.center and self.config.center.rarity == 3 and dj_iou_owned() then
    self:set_cost()
  end
  return ret
end

local function dj_iou_refresh()
  for _, j in ipairs(G.jokers and G.jokers.cards or {}) do
    if j.config.center.rarity == 3 then j:set_cost() end
  end
end

SMODS.Joker{
  key = 'iou',
  atlas = 'dan_jokers',
  pos = { x = 43, y = 0 },
  loc_txt = { name = 'IOU',
    text = { 'If you have no {C:red}Rare{} Jokers, create {C:attention}2{}',
             'At the end of each {C:attention}Blind{},',
             'destroy all {C:red}Rare{} Jokers. If this Joker',
             'is sold or destroyed, destroy them too',
             '{C:red}Rare{} Jokers are worth {C:money}$0{}' } },
  rarity = 2, cost = 7,
  blueprint_compat = false,
  add_to_deck = function(self, card, from_debuff)
    -- Re-price the Rares you already own (IOU is not in the area yet, so wait)
    G.E_MANAGER:add_event(Event({
      func = function() dj_iou_refresh() return true end
    }))
  end,
  calculate = function(self, card, context)
    if context.setting_blind and not context.blueprint and #dj_rare_jokers() == 0 then
      local made = 0
      for _ = 1, 2 do
        if #G.jokers.cards + G.GAME.joker_buffer < G.jokers.config.card_limit then
          G.GAME.joker_buffer = G.GAME.joker_buffer + 1
          made = made + 1
          G.E_MANAGER:add_event(Event({
            func = function()
              local c = create_card('Joker', G.jokers, nil, 0.99, nil, nil, nil, 'dj_iou')
              c:add_to_deck()
              G.jokers:emplace(c)
              c:start_materialize()
              G.GAME.joker_buffer = math.max(0, G.GAME.joker_buffer - 1)
              return true
            end
          }))
        end
      end
      if made > 0 then return { message = 'IOU!', colour = G.C.RED } end
    end
    if context.end_of_round and not context.individual and not context.repetition
       and not context.blueprint
       and #dj_rare_jokers() > 0 then
      dj_destroy_rares()
      return { message = 'Paid up!', colour = G.C.RED }
    end
  end,
  remove_from_deck = function(self, card, from_debuff)
    if not from_debuff and not G.in_delete_run then dj_destroy_rares() end
  end
}

------------------------------------------------------------------
-- BOGO THE CLOWN (cell 44)
-- Vouchers cost $5. Once per Ante, if the shop has no Voucher when it opens
-- after a blind, a fresh one is restocked.
------------------------------------------------------------------
local function dj_bogo_owned()
  for _, j in ipairs(G.jokers and G.jokers.cards or {}) do
    if j.config.center.key == 'j_dj_bogo_the_clown'
       and not j.debuff and not j.removed and not j.getting_sliced then
      return true
    end
  end
  return false
end

-- Every Voucher, shop-bought or restocked, is capped at $5 while Bogo is active
local dj_bogo_set_cost = Card.set_cost
function Card:set_cost(...)
  local ret = dj_bogo_set_cost(self, ...)
  if self.ability and self.ability.set == 'Voucher' and self.cost and self.cost > 5
     and dj_bogo_owned() then
    self.cost = 5
  end
  return ret
end

-- Re-price the Vouchers already sitting in the shop when Bogo arrives or leaves
local function dj_bogo_reprice()
  G.E_MANAGER:add_event(Event({
    trigger = 'after', delay = 0.2,
    func = function()
      for _, c in ipairs(G.shop_vouchers and G.shop_vouchers.cards or {}) do
        c:set_cost()
      end
      return true
    end
  }))
end

local function dj_bogo_restock()
  if SMODS.add_voucher_to_shop then
    local ok, c = pcall(SMODS.add_voucher_to_shop)
    if ok and c then return c end
  end
  local key = get_next_voucher_key()
  if not (key and G.P_CENTERS[key]) then return end
  local c = Card(G.shop_vouchers.T.x + G.shop_vouchers.T.w / 2, G.shop_vouchers.T.y,
    G.CARD_W, G.CARD_H, G.P_CARDS.empty, G.P_CENTERS[key],
    { bypass_discovery_center = true, bypass_discovery_ui = true })
  c.shop_voucher = true
  create_shop_card_ui(c, 'Voucher', G.shop_vouchers)
  c:start_materialize()
  G.shop_vouchers:emplace(c)
  return c
end

SMODS.Joker{
  key = 'bogo_the_clown',
  atlas = 'dan_jokers',
  pos = { x = 44, y = 0 },
  loc_txt = { name = 'Bogo the Clown',
    text = { '{C:attention}Vouchers{} cost {C:money}$5{}',
             'Once per {C:attention}Ante{}, if the shop has no',
             '{C:attention}Voucher{}, restocks a new one after',
             'defeating a {C:attention}Blind{}',
             '{C:inactive}(Currently {C:attention}#1#{C:inactive}){}' } },
  config = { extra = { used_ante = 0 } },
  rarity = 2, cost = 6,
  blueprint_compat = false,
  loc_vars = function(self, info_queue, card)
    local ante = G.GAME and G.GAME.round_resets and G.GAME.round_resets.ante
    local used = ante and card.ability.extra.used_ante == ante
    return { vars = { used and 'Inactive' or 'Active' } }
  end,
  add_to_deck = function(self, card, from_debuff) dj_bogo_reprice() end,
  remove_from_deck = function(self, card, from_debuff) dj_bogo_reprice() end,
  calculate = function(self, card, context)
    if context.starting_shop and not context.blueprint then
      local ante = G.GAME.round_resets.ante
      if card.ability.extra.used_ante ~= ante then
        -- Wait for the shop to finish stocking before deciding the slot is empty
        G.E_MANAGER:add_event(Event({
          trigger = 'after', delay = 0.8,
          func = function()
            if not card.removed and card.ability.extra.used_ante ~= ante
               and G.shop_vouchers and #G.shop_vouchers.cards == 0 then
              card.ability.extra.used_ante = ante
              dj_bogo_restock()
              card_eval_status_text(card, 'extra', nil, nil, nil,
                { message = 'Restocked!', colour = G.C.SECONDARY_SET.Voucher })
            end
            return true
          end
        }))
      end
    end
  end
}

------------------------------------------------------------------
-- SHADER SAFETY NET
-- A custom edition shader whose uniform name does not match its key makes
-- LÖVE throw "Shader uniform '...' does not exist" the moment a card with that
-- edition is drawn. Swallow that one error (the shader still draws, it just
-- loses its animation) and print which shader to fix instead of crashing.
------------------------------------------------------------------
do
  local ok, probe = pcall(love.graphics.newShader,
    'extern number dj_probe; vec4 effect(vec4 c, Image t, vec2 tc, vec2 sc){ return c * dj_probe; }')
  local meta = ok and getmetatable(probe)
  local methods = meta and meta.__index
  if type(methods) == 'table' and type(methods.send) == 'function' then
    local original_send = methods.send
    local warned = {}
    methods.send = function(self, name, ...)
      local good, err = pcall(original_send, self, name, ...)
      if not good then
        if tostring(err):find('does not exist', 1, true) then
          if not warned[name] then
            warned[name] = true
            print('[DanJokers] shader uniform "' .. tostring(name) ..
                  '" not found: the uniform inside the .fs must be named after the shader key')
          end
        else
          error(err, 0)
        end
      end
    end
  end
end



------------------------------------------------------------------
-- NO DUPLICATE JOKERS
-- A Joker you already hold can't turn up in the shop or in packs unless you
-- have Showman. (Belt and braces on top of the base game's own check.)
------------------------------------------------------------------
local dj_nodupe_get_current_pool = get_current_pool
function get_current_pool(_type, ...)
  local pool, pool_key = dj_nodupe_get_current_pool(_type, ...)
  if _type == 'Joker' and type(pool) == 'table' and G.jokers and G.jokers.cards then
    local owned = {}
    for _, j in ipairs(G.jokers.cards) do
      local k = j.config and j.config.center and j.config.center.key
      if k then owned[k] = true end
    end
    if next(owned) then
      local showman = next(SMODS.find_card('j_ring_master')) and true or false
      for i, k in ipairs(pool) do
        if type(k) == 'string' and owned[k] and not showman
           and not (SMODS.showman and SMODS.showman(k)) then
          pool[i] = 'UNAVAILABLE'   -- the game simply rolls again
        end
      end
    end
  end
  return pool, pool_key
end

------------------------------------------------------------------
-- ROOKIE (cell 52) - Common
-- A bit of everything: +25 Chips, +2 Mult and X1.1 Mult.
------------------------------------------------------------------
SMODS.Joker{
  key = 'rookie',
  atlas = 'dan_jokers',
  pos = { x = 52, y = 0 },
  loc_txt = { name = 'Rookie',
    text = { '{C:chips}+#1#{} Chips',
             '{C:mult}+#2#{} Mult',
             '{X:mult,C:white}X#3#{} Mult' } },
  config = { extra = { chips = 25, mult = 2, xmult = 1.1 } },
  rarity = 1, cost = 5,
  loc_vars = function(self, info_queue, card)
    local ex = card.ability.extra
    return { vars = { ex.chips, ex.mult, ex.xmult } }
  end,
  calculate = function(self, card, context)
    if context.joker_main then
      local ex = card.ability.extra
      return { chips = ex.chips, mult = ex.mult, xmult = ex.xmult }
    end
  end
}

------------------------------------------------------------------
-- VOLATILE (Sticker) and the PRISMATIC STAKE (above Gold)
--
-- Prismatic Stake: Volatile Jokers can appear in the shop (and in packs).
-- Volatile: at the end of every Blind, each Volatile Joker has a 1 in 6
-- chance to destroy itself and the Jokers immediately next to it.
--
-- Rules:
--   * Eternal Jokers can never be Volatile, and are never destroyed by a
--     neighbour's blast. Perishable and Rental can also be Volatile.
--   * Every Volatile Joker rolls on its own, all at once, against the board
--     as it stands when the Blind ends. The blast zones are merged, so a card
--     caught by two explosions is destroyed once, and Jokers that are
--     destroyed do not set off any further explosions.
--   * The roll happens when you press Cash Out, after the Blind has been
--     scored and every reward has been counted, so a Joker always gets to
--     work for the Blind it has just helped to beat.
------------------------------------------------------------------
SMODS.Atlas{ key = 'dan_stickers', path = 'Stickers.png', px = 71, py = 95 }
SMODS.Atlas{ key = 'dan_stakes',   path = 'Stakes.png',   px = 29, py = 29 }

local DJ_VOLATILE_DENOM = 6

SMODS.Sticker{
  key = 'volatile',
  atlas = 'dan_stickers',
  pos = { x = 0, y = 0 },
  badge_colour = HEX('E8590C'),
  rate = 0.3,                       -- chance a Joker is Volatile once the Stake allows it
  sets = { Joker = true },
  needs_enable_flag = true,         -- only exists once G.GAME.modifiers.enable_dj_volatile is set
  loc_txt = {
    name = 'Volatile',
    label = 'Volatile',
    text = { '{C:green}#1# in #2#{} chance to destroy this',
             'Joker and the Jokers next to it',
             'at the end of each {C:attention}Blind{}' },
  },
  loc_vars = function(self, info_queue, card)
    local n, d = 1, DJ_VOLATILE_DENOM
    if SMODS.get_probability_vars and card and card.ability then
      local ok, a, b = pcall(SMODS.get_probability_vars, card, 1, DJ_VOLATILE_DENOM, 'dj_volatile')
      if ok and a then n, d = a, b end
    end
    return { vars = { n, d } }
  end,
  -- Eternal Jokers can never be Volatile (Perishable and Rental can)
  should_apply = function(self, card, center, area, bypass_roll)
    if card and card.ability and card.ability.eternal then return false end
    return SMODS.Sticker.should_apply(self, card, center, area, bypass_roll)
  end,
}

-- ...and a Volatile Joker can't be made Eternal afterwards either
if Card.set_eternal then
  local dj_vol_set_eternal = Card.set_eternal
  function Card:set_eternal(_eternal, ...)
    if _eternal and self.ability and self.ability.dj_volatile then
      self.ability.eternal = nil
      return
    end
    return dj_vol_set_eternal(self, _eternal, ...)
  end
end

SMODS.Stake{
  key = 'prismatic',
  name = 'Prismatic Stake',   -- vanilla stakes carry a name field too
  atlas = 'dan_stakes',
  pos = { x = 0, y = 0 },
  sticker_atlas = 'dan_stickers',
  sticker_pos = { x = 1, y = 0 },
  applied_stakes = { 'gold' },
  above_stake = 'gold',
  prefix_config = { applied_stakes = { mod = false }, above_stake = { mod = false } },
  -- Not 'unlocked': Steamodded then requires a Gold Stake win on that deck first
  colour = HEX('C07CFF'),
  shiny = true,
  modifiers = function()
    G.GAME.modifiers.enable_dj_volatile = true
  end,
  loc_txt = {
    name = 'Prismatic Stake',
    text = { '{C:attention}Volatile{} Jokers can appear in the shop' },
    sticker = {
      name = 'Prismatic Sticker',
      text = { 'Used this Joker to win on',
               '{C:attention}Prismatic Stake{} difficulty' },
    },
  },
  loc_vars = function(self, info_queue, card)
    if info_queue then
      info_queue[#info_queue + 1] = { set = 'Other', key = 'dj_volatile', vars = { 1, DJ_VOLATILE_DENOM } }
    end
    return {}
  end,
}

-- Does this Joker's blast happen? (Oops! All 6s and friends apply, like Gros Michel)
function DJ_volatile_roll(card)
  if SMODS.pseudorandom_probability then
    return SMODS.pseudorandom_probability(card, 'dj_volatile', 1, DJ_VOLATILE_DENOM, 'dj_volatile')
  end
  return pseudorandom('dj_volatile') < (G.GAME.probabilities.normal or 1) / DJ_VOLATILE_DENOM
end

-- Resolve every Volatile Joker at once and destroy the merged blast zones
function DJ_volatile_resolve()
  if not (G.jokers and G.jokers.cards) then return end

  local cards = {}
  for i, j in ipairs(G.jokers.cards) do cards[i] = j end

  local doomed, any = {}, false
  local function mark(j)
    if j and j.ability and not j.ability.eternal and not j.getting_sliced and not j.removed then
      doomed[j] = true
    end
  end

  for i, j in ipairs(cards) do
    if j.ability and j.ability.dj_volatile and not j.getting_sliced and not j.removed
       and DJ_volatile_roll(j) then
      any = true
      mark(j)
      mark(cards[i - 1])
      mark(cards[i + 1])
      card_eval_status_text(j, 'extra', nil, nil, nil,
        { message = 'Volatile!', colour = G.C.RED })
    end
  end
  if not any then return end

  local list = {}
  for _, j in ipairs(cards) do
    if doomed[j] then list[#list + 1] = j end
  end
  if #list == 0 then return end

  G.E_MANAGER:add_event(Event({
    trigger = 'after', delay = 0.4,
    func = function()
      play_sound('tarot1')
      if G.ROOM then G.ROOM.jiggle = (G.ROOM.jiggle or 0) + 1 end
      if SMODS.destroy_cards then
        SMODS.destroy_cards(list)
      else
        for _, j in ipairs(list) do
          j.getting_sliced = true
          j:start_dissolve({ G.C.RED }, nil, 1.6)
        end
      end
      return true
    end
  }))
end

-- After the Blind is scored and the cash-out has paid, the explosions go off
local dj_vol_cash_out = G.FUNCS.cash_out
G.FUNCS.cash_out = function(e)
  local ret = dj_vol_cash_out(e)
  DJ_volatile_resolve()
  return ret
end

------------------------------------------------------------------
-- ONE-TRICK PONY (cell 55) and DISCARDIGAN (cell 58)
------------------------------------------------------------------
-- Is this your most-played hand type? (ties count)
function DJ_is_top_hand(name, skip_high_card)
  local h = G.GAME.hands[name]
  if not h or (h.played or 0) <= 0 then return false end
  if skip_high_card and name == 'High Card' then return false end
  for other, v in pairs(G.GAME.hands) do
    if not (skip_high_card and other == 'High Card') and (v.played or 0) > h.played then
      return false
    end
  end
  return true
end

SMODS.Joker{
  key = 'one_trick_pony',
  atlas = 'dan_jokers',
  pos = { x = 55, y = 0 },
  loc_txt = { name = 'One-Trick Pony',
    text = { 'Earn {C:money}$1{} when you play your',
             '{C:attention}most played{} poker hand',
             'Earn {C:money}$2{} more if it was the only',
             'hand type played this Blind' } },
  rarity = 1, cost = 4,
  calculate = function(self, card, context)
    if context.joker_main and DJ_is_top_hand(context.scoring_name) then
      return { dollars = 1 }
    end
    if context.end_of_round and not context.individual and not context.repetition then
      local types, only = 0, nil
      for name, v in pairs(G.GAME.hands) do
        if (v.played_this_round or 0) > 0 then types, only = types + 1, name end
      end
      if types == 1 and DJ_is_top_hand(only) then return { dollars = 2 } end
    end
  end
}

SMODS.Joker{
  key = 'discardigan',
  atlas = 'dan_jokers',
  pos = { x = 58, y = 0 },
  loc_txt = { name = 'Discardigan',
    text = { 'Earn {C:money}$4{} when you discard your',
             '{C:attention}most played{} poker hand',
             '{C:inactive}(High Card does not count){}' } },
  rarity = 1, cost = 4,
  calculate = function(self, card, context)
    if context.pre_discard and not context.hook then
      local name = G.FUNCS.get_poker_hand_info(context.full_hand)
      if DJ_is_top_hand(name, true) then return { dollars = 4 } end
    end
  end
}


------------------------------------------------------------------
-- COUPON CUTTER (cell 57)
------------------------------------------------------------------
function DJ_voucher_count()
  local n = 0
  for _, owned in pairs(G.GAME and G.GAME.used_vouchers or {}) do
    if owned then n = n + 1 end
  end
  return n
end

SMODS.Joker{
  key = 'coupon_cutter',
  atlas = 'dan_jokers',
  pos = { x = 57, y = 0 },
  loc_txt = { name = 'Coupon Cutter',
    text = { '{C:mult}+#1#{} Mult for every',
             '{C:attention}Voucher{} you own',
             '{C:inactive}(Currently {C:mult}+#2#{C:inactive} Mult){}' } },
  config = { extra = { mult = 5 } },
  rarity = 1, cost = 5,
  loc_vars = function(self, info_queue, card)
    local m = card.ability.extra.mult
    return { vars = { m, m * DJ_voucher_count() } }
  end,
  calculate = function(self, card, context)
    if context.joker_main then
      local n = DJ_voucher_count()
      if n > 0 then return { mult = card.ability.extra.mult * n } end
    end
  end
}


------------------------------------------------------------------
-- FOOD CHAIN, extra Jokers, Edition Tags and Restaurant Manager
-- Wrapped in a function so it doesn't add to main's 200-local limit.
------------------------------------------------------------------
;(function()

-- Joker art is in Jokers.png, cells 59-69.
-- Tag art is in Tags.png, cells 2-4.
local function round_end(context)
  return context.end_of_round and not context.individual
    and not context.repetition and not context.blueprint and not context.game_over
end

------------------------------------------------------------------
-- RESTAURANT MANAGER update
------------------------------------------------------------------
local function food_eaten(card)
  if card.dj_consumed then return end
  card.dj_consumed = true
  for _, rm in ipairs(SMODS.find_card('j_dj_restaurant_manager')) do
    rm.ability.extra.chips = rm.ability.extra.chips * 2
    card_eval_status_text(rm, 'extra', nil, nil, nil,
      { message = 'Sold out!', colour = G.C.CHIPS })
  end
end

-- Egg and Diet Cola are consumed by selling them
local SOLD_FOOD = { j_egg = true, j_diet_cola = true }
local calc_joker = Card.calculate_joker
function Card:calculate_joker(context)
  local ret, trig = calc_joker(self, context)
  if context.selling_self and not context.blueprint and self.config
     and self.config.center and SOLD_FOOD[self.config.center.key] then
    food_eaten(self)
  end
  return ret, trig
end

local rm = SMODS.Centers and SMODS.Centers['j_dj_restaurant_manager']
if rm then
  rm.loc_txt = { name = 'Restaurant Manager',
    text = { '{C:chips}+#1#{} Chips, {C:attention}doubled{} every time',
             'a {C:attention}Food Joker{} is fully consumed' } }
end

------------------------------------------------------------------
-- THREE CARD MONTE (cell 59)
------------------------------------------------------------------
SMODS.Joker{
  key = 'three_card_monte',
  atlas = 'dan_jokers',
  pos = { x = 59, y = 0 },
  loc_txt = { name = 'Three Card Monte',
    text = { 'Playing a {C:attention}Three of a Kind{} adds a',
             '{C:money}Gold Seal{} to a random scored card' } },
  rarity = 2, cost = 6, blueprint_compat = true,
  loc_vars = function(self, info_queue, card)
    info_queue[#info_queue + 1] = G.P_SEALS.Gold
    return { vars = {} }
  end,
  calculate = function(self, card, context)
    if context.before and context.scoring_name == 'Three of a Kind' then
      local pool = {}
      for _, c in ipairs(context.scoring_hand) do
        if not c.seal then pool[#pool + 1] = c end
      end
      if #pool == 0 then return end
      local target = pseudorandom_element(pool, pseudoseed('dj_monte'))
      target:set_seal('Gold', nil, true)
      G.E_MANAGER:add_event(Event({
        func = function() target:juice_up() return true end }))
      return { message = 'Find the lady!', colour = G.C.MONEY }
    end
  end
}

------------------------------------------------------------------
-- THE MAGIC NUMBER (cell 60)
------------------------------------------------------------------
SMODS.Joker{
  key = 'magic_number',
  atlas = 'dan_jokers',
  pos = { x = 60, y = 0 },
  loc_txt = { name = 'The Magic Number',
    text = { 'One {C:attention}hidden{} numbered card in your',
             'starting hand creates {C:attention}2{} {C:tarot}Fools{}',
             'when scored',
             '{C:inactive}(Extras are Negative if no room){}' } },
  rarity = 2, cost = 6, blueprint_compat = false,
  loc_vars = function(self, info_queue, card)
    info_queue[#info_queue + 1] = G.P_CENTERS.c_fool
    return { vars = {} }
  end,
  calculate = function(self, card, context)
    if context.first_hand_drawn and not context.blueprint then
      local pool = {}
      for _, c in ipairs(G.hand.cards) do
        local id = c:get_id()
        if id >= 2 and id <= 10 and not c.ability.dj_magic then pool[#pool + 1] = c end
      end
      if #pool > 0 then
        pseudorandom_element(pool, pseudoseed('dj_magic')).ability.dj_magic = true
      end
    end

    if context.individual and context.cardarea == G.play
       and context.other_card.ability.dj_magic and not context.blueprint then
      context.other_card.ability.dj_magic = nil   -- once only, even with retriggers
      for _ = 1, 2 do
        local room = #G.consumeables.cards + G.GAME.consumeable_buffer
          < G.consumeables.config.card_limit
        if room then G.GAME.consumeable_buffer = G.GAME.consumeable_buffer + 1 end
        G.E_MANAGER:add_event(Event({
          func = function()
            SMODS.add_card({ key = 'c_fool', edition = (not room) and 'e_negative' or nil })
            if room then
              G.GAME.consumeable_buffer = math.max(0, G.GAME.consumeable_buffer - 1)
            end
            return true
          end
        }))
      end
      return { message = 'Magic!', colour = G.C.SECONDARY_SET.Tarot, card = card }
    end

    if round_end(context) then
      for _, c in ipairs(G.playing_cards) do c.ability.dj_magic = nil end
    end
  end
}

------------------------------------------------------------------
------------------------------------------------------------------
-- BLIND LUCK (cell 61)
------------------------------------------------------------------
SMODS.Joker{
  key = 'blind_luck',
  atlas = 'dan_jokers',
  pos = { x = 61, y = 0 },
  loc_txt = { name = 'Blind Luck',
    text = { 'Beating a {C:attention}Small{} or {C:attention}Big Blind{}',
             'earns between {C:money}$0{} and {C:money}$10{}' } },
  config = { extra = { payout = 0 } },
  rarity = 1, cost = 5, blueprint_compat = false,
  calculate = function(self, card, context)
    if round_end(context) then
      card.ability.extra.payout = 0
      if G.GAME.blind:get_type() ~= 'Boss' then
        card.ability.extra.payout = pseudorandom('dj_blind_luck', 0, 10)
      end
    end
  end,
  calc_dollar_bonus = function(self, card)
    local n = card.ability.extra.payout
    card.ability.extra.payout = 0
    if n > 0 then return n end
  end
}

------------------------------------------------------------------
-- MULTED MILK (cell 62) - Food
------------------------------------------------------------------
SMODS.Joker{
  key = 'multed_milk',
  atlas = 'dan_jokers',
  pos = { x = 62, y = 0 },
  loc_txt = { name = 'Multed Milk',
    text = { '{C:mult}+#1#{} Mult per {C:red}discard{} remaining',
             'Lasts {C:attention}#2#{} more rounds',
             '{C:inactive}(Currently {C:mult}+#3#{C:inactive} Mult){}' } },
  config = { extra = { mult = 3, rounds = 3 } },
  rarity = 1, cost = 5, blueprint_compat = true, eternal_compat = false,
  loc_vars = function(self, info_queue, card)
    local ex = card.ability.extra
    local d = G.GAME and G.GAME.current_round and G.GAME.current_round.discards_left or 0
    return { vars = { ex.mult, ex.rounds, ex.mult * d } }
  end,
  calculate = function(self, card, context)
    local ex = card.ability.extra
    if context.joker_main then
      local m = ex.mult * G.GAME.current_round.discards_left
      if m > 0 then return { mult = m } end
    end
    if round_end(context) then
      ex.rounds = ex.rounds - 1
      if ex.rounds > 0 then
        return { message = ex.rounds .. ' left', colour = G.C.FILTER }
      end
      food_eaten(card)
      G.E_MANAGER:add_event(Event({
        func = function() card:start_dissolve() return true end }))
      return { message = localize('k_drank_ex'), colour = G.C.RED }
    end
  end
}

------------------------------------------------------------------
-- THE FOUR COURSES (cells 4-7) - Food
------------------------------------------------------------------
local BLINDS_NEEDED = 3

-- Replace one course with the next (or a Legendary after Digestif)
local function serve(card, next_key)
  local negative = card.edition and card.edition.negative
  G.E_MANAGER:add_event(Event({
    trigger = 'after', delay = 0.4,
    func = function()
      local args = { set = 'Joker', edition = negative and 'e_negative' or nil }
      if next_key then args.key = next_key else args.legendary = true end
      SMODS.add_card(args)
      return true
    end
  }))
end

-- Shared by the four courses. next_key = nil creates a Legendary.
local function course_calc(card, context, next_key, auto)
  local ex = card.ability.extra
  if context.blueprint then return end

  if round_end(context) and ex.blinds < BLINDS_NEEDED
     and G.jokers.config.card_limit - #G.jokers.cards >= 2 then
    ex.blinds = ex.blinds + 1
    if ex.blinds < BLINDS_NEEDED then
      return { message = ex.blinds .. '/3', colour = G.C.FILTER }
    end
    if not auto then return { message = 'Ready!', colour = G.C.GREEN } end
    food_eaten(card)
    serve(card, next_key)
    G.E_MANAGER:add_event(Event({
      func = function() card:start_dissolve() return true end }))
    return { message = localize('k_eaten_ex'), colour = G.C.RED }
  end

  if context.selling_self and not auto and ex.blinds >= BLINDS_NEEDED then
    food_eaten(card)
    serve(card, next_key)
  end
end

-- HORS D'OEUVRE (cell 63) - Food
SMODS.Joker{
  key = 'hors_doeuvre',
  atlas = 'dan_jokers',
  pos = { x = 63, y = 0 },
  loc_txt = { name = 'Hors d’oeuvre',
    text = { 'After {C:attention}3{} Blinds with {C:attention}2+{} open Joker slots,',
             'this is eaten and creates {C:attention}Beef Bourguignon{}',
             '{C:inactive}(Progress: #1#/3){}' } },
  config = { extra = { blinds = 0 } },
  rarity = 1, cost = 5, blueprint_compat = false, eternal_compat = false,
  in_pool = function(self, args) return true end,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.blinds } }
  end,
  calculate = function(self, card, context)
    return course_calc(card, context, 'j_dj_beef_bourguignon', true)
  end
}

-- BEEF BOURGUIGNON (cell 64) - Food
SMODS.Joker{
  key = 'beef_bourguignon',
  atlas = 'dan_jokers',
  pos = { x = 64, y = 0 },
  loc_txt = { name = 'Beef Bourguignon',
    text = { '{C:blue}Common{} Jokers always have an {C:dark_edition}Edition{}',
             'After {C:attention}3{} Blinds with {C:attention}2+{} open Joker slots,',
             'sell this to create {C:attention}Crème Brûlée{}',
             '{C:inactive}(Progress: #1#/3){}' } },
  config = { extra = { blinds = 0 } },
  rarity = 2, cost = 6, blueprint_compat = false, eternal_compat = false,
  in_pool = function(self, args) return false end,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.blinds } }
  end,
  calculate = function(self, card, context)
    return course_calc(card, context, 'j_dj_creme_brulee', false)
  end
}

-- CREME BRULEE (cell 65) - Food
SMODS.Joker{
  key = 'creme_brulee',
  atlas = 'dan_jokers',
  pos = { x = 65, y = 0 },
  loc_txt = { name = 'Crème Brûlée',
    text = { '{C:green}Uncommon{} Jokers always have an {C:dark_edition}Edition{}',
             'After {C:attention}3{} Blinds with {C:attention}2+{} open Joker slots,',
             'sell this to create a {C:attention}Digestif{}',
             '{C:inactive}(Progress: #1#/3){}' } },
  config = { extra = { blinds = 0 } },
  rarity = 2, cost = 7, blueprint_compat = false, eternal_compat = false,
  in_pool = function(self, args) return false end,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.blinds } }
  end,
  calculate = function(self, card, context)
    return course_calc(card, context, 'j_dj_digestif', false)
  end
}

-- DIGESTIF (cell 66) - Food
SMODS.Joker{
  key = 'digestif',
  atlas = 'dan_jokers',
  pos = { x = 66, y = 0 },
  loc_txt = { name = 'Digestif',
    text = { '{C:red}Rare{} Jokers always have an {C:dark_edition}Edition{}',
             'After {C:attention}3{} Blinds with {C:attention}2+{} open Joker slots,',
             'sell this to create a {C:legendary}Legendary{} Joker',
             '{C:inactive}(Progress: #1#/3){}' } },
  config = { extra = { blinds = 0 } },
  rarity = 3, cost = 8, blueprint_compat = false, eternal_compat = false,
  in_pool = function(self, args) return false end,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.blinds } }
  end,
  calculate = function(self, card, context)
    return course_calc(card, context, nil, false)
  end
}

-- Guaranteed editions, weighted like your combined edition roll
local EDITIONS = {
  { 'e_foil', 20 }, { 'e_holo', 14 }, { 'e_polychrome', 3 }, { 'e_negative', 3 },
  { 'e_dj_counterfeit', 15 }, { 'e_dj_reprint', 8 },
  { 'e_dj_first_edition', 4 }, { 'e_dj_promo', 3 },
}
local function random_edition()
  local banned, total = G.GAME.banned_keys or {}, 0
  for _, e in ipairs(EDITIONS) do
    if not banned[e[1]] then total = total + e[2] end
  end
  local roll = pseudorandom('dj_course_edition') * total
  for _, e in ipairs(EDITIONS) do
    if not banned[e[1]] then
      roll = roll - e[2]
      if roll <= 0 then return e[1] end
    end
  end
end

local GUARANTEE = { [1] = 'j_dj_beef_bourguignon', [2] = 'j_dj_creme_brulee',
                    [3] = 'j_dj_digestif' }
local make_card = create_card
function create_card(...)
  local card = make_card(...)
  if G.STAGE == G.STAGES.RUN and G.jokers and card and card.ability
     and card.ability.set == 'Joker' and not card.edition then
    local key = GUARANTEE[card.config.center.rarity]
    if key and next(SMODS.find_card(key)) then
      local ed = random_edition()
      if ed then card:set_edition(ed, true, true) end
    end
  end
  return card
end

------------------------------------------------------------------
-- FRIED PRIME (cell 68)
------------------------------------------------------------------
local PRIMES = {}
for _, p in ipairs({ 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53 }) do
  PRIMES[p] = true
end

SMODS.Joker{
  key = 'fried_prime',
  atlas = 'dan_jokers',
  pos = { x = 68, y = 0 },
  loc_txt = { name = 'Fried Prime',
    text = { '{C:chips}+#1#{} Chips if the total rank of',
             'played cards is a {C:attention}prime number{}',
             '{C:inactive}(Aces = 11, face cards = 10){}' } },
  config = { extra = { chips = 200 } },
  rarity = 2, cost = 6, blueprint_compat = true,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.chips } }
  end,
  calculate = function(self, card, context)
    if context.joker_main then
      local total = 0
      for _, c in ipairs(context.full_hand) do
        if c.config.center ~= G.P_CENTERS.m_stone
           and not (SMODS.has_no_rank and SMODS.has_no_rank(c)) then
          local id = c:get_id()
          total = total + (id == 14 and 11 or math.min(id, 10))
        end
      end
      if PRIMES[total] then return { chips = card.ability.extra.chips } end
    end
  end
}

------------------------------------------------------------------
-- PRETTY PENNY (cell 69)
------------------------------------------------------------------
SMODS.Joker{
  key = 'pretty_penny',
  atlas = 'dan_jokers',
  pos = { x = 69, y = 0 },
  loc_txt = { name = 'Pretty Penny',
    text = { '{C:mult}+#1#{} Mult if you have', 'exactly {C:money}$1{}' } },
  config = { extra = { mult = 30 } },
  rarity = 1, cost = 4, blueprint_compat = true,
  loc_vars = function(self, info_queue, card)
    return { vars = { card.ability.extra.mult } }
  end,
  calculate = function(self, card, context)
    if context.joker_main and G.GAME.dollars == 1 then
      return { mult = card.ability.extra.mult }
    end
  end
}

------------------------------------------------------------------
-- TAGS: PROMO, REPRINT, FIRST EDITION
------------------------------------------------------------------
-- Shared by the three tags below
local function apply_edition(tag, context, edition)
  if context.type == 'store_joker_modify' and not context.card.edition
     and not context.card.temp_edition and context.card.ability.set == 'Joker' then
    local lock = tag.ID
    G.CONTROLLER.locks[lock] = true
    context.card.temp_edition = true
    tag:yep('+', G.C.DARK_EDITION, function()
      context.card:set_edition(edition, true)
      context.card.ability.couponed = true
      context.card:set_cost()
      context.card.temp_edition = nil
      G.CONTROLLER.locks[lock] = nil
      return true
    end)
    tag.triggered = true
    return true
  end
end

-- PROMO TAG (cell 2)
SMODS.Tag{
  key = 'promo',
  atlas = dj_tag_atlas,
  prefix_config = dj_tag_prefix_cfg,
  pos = { x = dj_tag_atlas == 'tags' and 0 or 2, y = 0 },
  config = { type = 'store_joker_modify' },
  loc_txt = { name = 'Promo Tag',
    text = { 'Next base edition shop Joker', 'is free and becomes',
             '{C:dark_edition}Promo{}' } },
  loc_vars = function(self, info_queue, tag)
    info_queue[#info_queue + 1] = G.P_CENTERS['e_dj_promo']
    return {}
  end,
  apply = function(self, tag, context)
    return apply_edition(tag, context, 'e_dj_promo')
  end
}

-- REPRINT TAG (cell 3)
SMODS.Tag{
  key = 'reprint',
  atlas = dj_tag_atlas,
  prefix_config = dj_tag_prefix_cfg,
  pos = { x = dj_tag_atlas == 'tags' and 0 or 3, y = 0 },
  config = { type = 'store_joker_modify' },
  loc_txt = { name = 'Reprint Tag',
    text = { 'Next base edition shop Joker', 'is free and becomes',
             '{C:dark_edition}Reprint{}' } },
  loc_vars = function(self, info_queue, tag)
    info_queue[#info_queue + 1] = G.P_CENTERS['e_dj_reprint']
    return {}
  end,
  apply = function(self, tag, context)
    return apply_edition(tag, context, 'e_dj_reprint')
  end
}

-- FIRST EDITION TAG (cell 4)
SMODS.Tag{
  key = 'first_edition',
  atlas = dj_tag_atlas,
  prefix_config = dj_tag_prefix_cfg,
  pos = { x = dj_tag_atlas == 'tags' and 0 or 4, y = 0 },
  config = { type = 'store_joker_modify' },
  loc_txt = { name = 'First Edition Tag',
    text = { 'Next base edition shop Joker', 'is free and becomes',
             '{C:dark_edition}First Edition{}' } },
  loc_vars = function(self, info_queue, tag)
    info_queue[#info_queue + 1] = G.P_CENTERS['e_dj_first_edition']
    return {}
  end,
  apply = function(self, tag, context)
    return apply_edition(tag, context, 'e_dj_first_edition')
  end
}

end)()