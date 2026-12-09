# BLACK SOULS randomizer
# Rolled in game from the seed and options set on the title screen

module Rando
  VERSION = "2.0.0"
end

class RandoRng
  def initialize(seed, stream)
    @state = seed.to_i & 0xFFFFFFFF
    stream.to_s.each_byte { |b| @state = (@state * 31 + b) & 0xFFFFFFFF }
    8.times { step }
  end

  def step
    @state = (@state * 1664525 + 1013904223) & 0xFFFFFFFF
  end

  def below(n)
    (step >> 8) % n
  end

  def shuffle(list)
    out = list.dup
    (out.size - 1).downto(1) do |i|
      j = below(i + 1)
      out[i], out[j] = out[j], out[i]
    end
    out
  end

  def pick(list)
    list[below(list.size)]
  end
end

module Rando
  DIR = "Randomizer"
  SETTINGS = DIR + "/settings.txt"
  INVITATION = 52
  ASHES_ITEM = 55
  MASTER_KEY = 47
  # Alice's present when you make your character, the four choices in the order she lists them
  GIFT_EVENT = [97, 1]
  GIFTS = [[0, 47], [2, 79], [0, 49], [0, 8]]
  # the game shows what you pick up only while this switch is on
  INFO_SWITCH = 22
  # the crow behind Red Hood's House takes Candy, so Candy stays in the item shop with the Master Key
  CANDY = 49
  UNSHUFFLED_GOODS = [[0, MASTER_KEY], [0, CANDY]]
  JEANNE_ACTOR = 12
  RAPUNZEL_DEAD_SWITCH = 178
  # set when each princess dies, in the order Frog, Rapunzel, Snow White, Little Mermaid
  # their Favor rings in the same order
  PRINCESS_RINGS = [105, 108, 107, 106]
  PRINCESS_DEAD_SWITCHES = [179, 178, 176, 177]
  PRINCESS_COUNT_VARIABLE = 34
  FROG = 0
  RAPUNZEL = 1
  SNOW_WHITE = 2
  MERMAID = 3
  MERMAID_HOME_MAP = 72
  SNOW_SCENE_EVENTS = [7, 21, 22]
  BEHEMOTH_RETURN_EVENT = 12
  SECOND_PHASE_SWITCHES = [58, 59]
  SECOND_PHASE_TROOPS = [159, 200]
  SLOT_FIGHT_BASE = 10000
  HANSEL_TROOP = 136
  # the same fight reached from the other choice at the witch's house
  HANSEL_TWIN_TROOP = 310
  WITCH_FLAME_KEY = "22:21:"
  # the brother and sister also ambush you alone in the forest, those fights go to whoever took the house
  HANSEL_SOLO_TROOPS = [317, 318]
  # the tortoise and hare knights are rivals met again and again, the fight with both stands for all of them
  KNIGHTS_TROOP = 189
  KNIGHTS_OTHER_TROOPS = [72, 73, 186, 187]
  # their book is the flame where they stand in the garden, it lights once the chest in the next room is open
  KNIGHTS_BOOK = 289
  GARDEN_FLAME_KEY = "81:9:"
  # the Mimic waits in four chests
  MIMIC_TROOP = 119
  # the second Cinderella fight follows the first when the final bosses are shuffled
  CINDERELLA_TROOP = 161
  CINDERELLA_TWIN_TROOP = 315
  BEAUTY_TROOP = 150
  # the prologue dragon is the Fort Ivern dragon met early, whoever takes Fort Ivern plays both
  DRAGON_TROOP = 135
  PROLOGUE_DRAGON_TROOP = 134
  BEAUTY_BOOK = 288
  # her arena and the two places the other choices pay out her book
  BEAUTY_BOOK_EVENTS = [[95, 102], [88, 92], [114, 35]]
  # the Hyena of Hunger is the wolf of the Three Little Pigs, his book is the flame past his arena
  HYENA_TROOP = 137
  PIGS_BOOK = 274
  PIGS_FLAME_EVENT = [38, 15]
  # the White Rabbit groups, Wonderland sets its own fight music for every fight there
  RABBIT_TROOPS = [89, 90, 91, 118]
  WONDERLAND_MUSIC = ["不思議の国の戦い", 100, 100]
  ROUTE_SET_GRAPHIC = 41
  RECRUITED_BASE = 3100
  LOST_BASE = 3200
  LOST_STRIDE = 2
  LEAF_ACTOR = 13
  LEAF_MET_SWITCH = 16
  NEW_GAME_PLUS_SWITCH = 15
  FLAG_QUEST = 1
  FLAG_PROLOGUE = 4
  FLAG_BOOK = 8
  FLAG_COVENANT = 16
  FLAG_QUEST_ITEM = 32

  # [key, name, help, on by default], items first, then the world, then the fights
  OPTIONS = [
    [:enabled, "Randomizer", "Turn this off to play the normal game.", true],
    [:loot, "Shuffle loot", "Shuffles chests and pickups. The Invitation is always placed where you can reach it.", true],
    [:books, "Fairytale books in chests", "Off means books only come from fairytale bosses and story events. On also hides some in chests.", false],
    [:covenants, "Covenant rings in chests", "Off means a Favor ring only comes from its covenant. On can hide two of them in chests.", false],
    [:quest_items, "Quest items in chests", "Shuffles items an event asks for, like Jeanne's Ashes. Never onto a spot you can miss.", true],
    [:dlc_safe, "Key items outside DLC areas", "Quest items and the Invitation stay out of the DLC areas unless they start there.", true],
    [:gifts, "Shuffle starting gifts", "Alice offers four random items in place of the Master Key, Life Ring, Candy and Divine Blessing.", true],
    [:drops, "Shuffle drops", "Shuffles what enemies drop, boss gear included. Fairytale books stay with their bosses.", true],
    [:shops, "Shuffle shops", "Shuffles what shops and the Candy crow sell. The Master Key and Candy stay where they are.", false],
    [:princess_rings, "Shuffle princess rings", "Each princess covenant gives one of the four princess Favor rings at random.", false],
    [:entrances, "Shuffle area entrances", "The paths between areas lead to other areas, the way into Atlantica too. Locked doors and story paths stay.", false],
    [:smithy, "Shuffle Rops' Smithy", "The Holy Forest's way down to Lops the smith leads somewhere else, so he can be anywhere.", false],
    [:area_scaling, "Scale shuffled areas", "Areas get harder the farther they are from the Holy Forest, like in the normal game.", true],
    [:princesses, "Shuffle princess rooms", "The four demonic princesses swap rooms. Each one keeps her own fight and covenant.", true],
    [:companions, "Shuffle companions", "Where you would meet one companion you get another. She then waits at her usual Holy Forest spot.", true],
    [:bosses, "Shuffle bosses", "Fairytale bosses trade arenas with each other, the rest likewise. Story flags stay put.", true],
    [:special, "Shuffle final bosses", "Final bosses and mimics join the fairytale bosses, books drop where they normally do. Best left off.", false],
    [:scaling, "Scale bosses", "Scales a shuffled boss, princess or companion fight to the fight it replaces.", true],
    [:enemies, "Shuffle enemies", "Swaps enemy groups. White Rabbits and whatever takes their spots pay rabbit souls.", true],
    [:enemy_scaling, "Scale enemies", "Scales shuffled enemies to the group they replace. Off keeps their own strength and souls.", true],
    [:prologue, "Shuffle the prologue", "Includes the prologue pigs and dragon in the shuffles above.", true]
  ]
  DEFAULTS = Hash[OPTIONS.map { |o| [o[0], o[3]] }]
  # the help box under the options, in lines and characters per line
  HELP_LINES = 3
  HELP_WIDTH = 54
  # an option only does something while one of these is on, the options screen grays it out otherwise
  OPTION_PARENTS = {
    :books => [:loot], :covenants => [:loot], :quest_items => [:loot, :drops], :dlc_safe => [:loot, :drops],
    :smithy => [:entrances], :area_scaling => [:entrances], :special => [:bosses], :scaling => [:bosses, :princesses, :companions],
    :enemy_scaling => [:enemies], :prologue => [:bosses, :enemies]
  }

  def self.settings
    @settings ||= load_settings
  end

  def self.load_settings
    out = DEFAULTS.dup
    out[:seed] = fresh_seed
    begin
      if File.exist?(SETTINGS)
        File.open(SETTINGS, "rb") { |f| f.read }.split(/\r?\n/).each do |line|
          k, v = line.split("=", 2)
          next if k.nil? || v.nil?
          if k == "seed"
            out[:seed] = v.to_i
          elsif DEFAULTS.key?(k.to_sym)
            out[k.to_sym] = v == "true"
          end
        end
      end
    rescue StandardError
      nil
    end
    out
  end

  def self.save_settings
    Dir.mkdir(DIR) unless File.directory?(DIR)
    body = settings.keys.map { |k| k.to_s + "=" + settings[k].to_s }.join("\n") + "\n"
    File.open(SETTINGS, "wb") { |f| f.write(body) }
  rescue StandardError
    nil
  end

  def self.fresh_seed
    rand(100000000)
  end

  def self.option_live?(key, opts)
    return true if key == :enabled
    return false unless opts[:enabled]
    parents = OPTION_PARENTS[key]
    return true unless parents
    parents.any? { |p| opts[p] }
  end

  # the names of the options that would turn this one on, for the help line
  def self.option_needs(key, opts)
    parents = opts[:enabled] ? OPTION_PARENTS[key] : [:enabled]
    names = parents.map { |p| OPTIONS.find { |o| o[0] == p }[1] }
    return names[0] if names.size == 1
    names[0..-2].join(", ") + " or " + names[-1]
  end

  # a grayed out option counts as off, so the world and its spoiler only carry what applies
  def self.live_options(opts)
    out = opts.dup
    OPTIONS.each do |o|
      out[o[0]] = false if out[o[0]] && !option_live?(o[0], opts)
    end
    out
  end

  def self.wrap(text, width)
    lines = [""]
    text.split(" ").each do |word|
      lines << "" if lines.last.size + word.size + 1 > width
      lines[-1] = (lines.last + " " + word).strip
    end
    lines.join("\n")
  end

  def self.seed_text(seed)
    sprintf("%08d", seed.to_i)
  end

  def self.data
    $game_system && $game_system.rando
  end

  # rolling

  def self.roll(opts)
    opts = live_options(opts)
    out = { :version => VERSION, :seed => opts[:seed], :opts => opts.dup, :place => {}, :spoiler => [], :deadlines_repaired => true }
    # saves rolled before this keep paying her book at her own arena
    out[:beauty_carries] = !opts[:books] && !(opts[:special] && opts[:bosses])
    out[:rooms] = roll_rooms(opts)
    out[:doors] = opts[:entrances] ? roll_doors(opts) : nil
    out[:area_scale] = opts[:area_scaling] && out[:doors] ? roll_area_scale(out[:doors], RandoData::REGION_POWER) : nil
    out[:boss_scale] = opts[:area_scaling] && out[:doors] ? roll_area_scale(out[:doors], RandoData::BOSS_POWER) : nil
    out[:persona] = roll_persona(opts)
    out[:swaps] = roll_swaps(opts, out[:rooms], out[:persona])
    assign = opts[:loot] ? roll_loot(opts, out) : nil
    out[:drops] = opts[:drops] ? roll_drops(opts, out, assign) : []
    out[:shops] = opts[:shops] ? roll_shops(opts) : {}
    out[:rings] = opts[:princess_rings] ? roll_rings(opts) : {}
    out[:gifts] = opts[:gifts] ? roll_gifts(opts) : nil
    place_witch_flame(out)
    place_garden_flame(out)
    out
  end

  def self.witch_flame?(row)
    row[0][0].start_with?(WITCH_FLAME_KEY)
  end

  def self.garden_flame?(row)
    row[0][0].start_with?(GARDEN_FLAME_KEY)
  end

  # the garden can be passed by fighting one knight, both or neither, so whoever took the garden pays its book at
  # the flame rather than in a fight, and the tortoise and hare pair bring their own book wherever they went
  def self.place_garden_flame(out)
    swap = out[:swaps][KNIGHTS_TROOP]
    return unless swap && swap[6]
    swap[6] = nil
    book = carried_book(swap[0], out[:opts])
    out[:knights_carry] = book ? true : false
    pay_flame(out, GARDEN_FLAME_KEY, book) if book
  end

  # the flame at key hands out book in place of its own
  def self.pay_flame(out, key, book)
    RandoData::LOCATIONS.each do |l|
      next unless l[0][0].start_with?(key)
      l[0].each { |k| out[:place][k] = [0, book, 1] }
      out[:spoiler] << [l[6], [0, book, 1]]
    end
  end

  # the witch's house can pay its book without the fight, it pays the book of whoever moved in
  def self.place_witch_flame(out)
    swap = out[:swaps][HANSEL_TROOP]
    # a boss that brings its book pays that book here, otherwise the house keeps paying its own
    book = swap && (swap[6] ? carried_book(swap[0], out[:opts]) : RandoData::FAIRY_BOOKS[HANSEL_TROOP])
    pay_flame(out, WITCH_FLAME_KEY, book) if book
  end

  # Beauty pays her book in dialogue and the wolf's book is a flame past his arena, rather than drops
  # with books in chests those two are chest items instead
  def self.carried_book(troop, opts)
    return RandoData::FAIRY_BOOKS[troop] if RandoData::FAIRY_BOOKS[troop]
    # the garden flame is never a chest spot, so the pair keep their book with books in chests too
    return KNIGHTS_BOOK if troop == KNIGHTS_TROOP
    return nil if opts[:books]
    return BEAUTY_BOOK if troop == BEAUTY_TROOP
    return PIGS_BOOK if troop == HYENA_TROOP
    nil
  end

  # the wolf fights somewhere else and brings the Three Little Pigs book, so the flame in his village goes out
  def self.wolf_away?
    r = data
    swap = r && r[:swaps][HYENA_TROOP]
    return false unless swap && swap[6] && swap[0] != HYENA_TROOP
    !r[:opts][:books]
  end

  def self.beauty_away?
    r = data
    r && r[:beauty_carries] && r[:swaps][BEAUTY_TROOP] ? true : false
  end

  # the book a boss that pays it outside its fight at home drops wherever it fights now
  def self.brought_book(troop)
    return BEAUTY_BOOK if troop == BEAUTY_TROOP && beauty_away?
    return PIGS_BOOK if troop == HYENA_TROOP && wolf_away?
    return KNIGHTS_BOOK if troop == KNIGHTS_TROOP && data && data[:knights_carry]
    nil
  end

  def self.roll_rooms(opts)
    order = [0, 1, 2, 3]
    return order unless opts[:princesses]
    RandoRng.new(opts[:seed], "princesses").shuffle(order)
  end

  # four different items from the plain loot of the world, never a quest item, book, Favor ring or the Invitation
  def self.roll_gifts(opts)
    pool = []
    RandoData::LOCATIONS.each do |l|
      item = [l[2], l[3]]
      next unless l[5] == 0 && !pool.include?(item) && !(item[0] == 0 && item[1] == INVITATION)
      pool << item
    end
    RandoRng.new(opts[:seed], "gifts").shuffle(pool).first(GIFTS.size)
  end

  # Alice's choices name and hand out the shuffled gifts
  def self.rewrite_gifts(map, gifts)
    ev = map.events[GIFT_EVENT[1]]
    return unless ev
    tables = [$data_items, $data_weapons, $data_armors]
    ev.pages.each do |page|
      list = page.list
      list.each_with_index do |c, i|
        next unless c.code == 102 && c.parameters[0].size == GIFTS.size
        branches = []
        given = []
        (i + 1...list.size).each do |j|
          d = list[j]
          break if d.indent < c.indent || (d.indent == c.indent && d.code == 404)
          branches << d if d.code == 402 && d.indent == c.indent
          branch = branches.size - 1
          given << [branch, j] if [126, 127, 128].include?(d.code) && GIFTS[branch] == [d.code - 126, d.parameters[0]]
        end
        next unless given.size == GIFTS.size
        names = gifts.map { |g| tables[g[0]][g[1]].name }
        c.parameters = [names] + c.parameters[1..-1]
        given.each do |b, j|
          gift = gifts[b]
          old = list[j]
          params = [gift[1], 0, 0, 1]
          params << false if gift[0] > 0
          list[j] = RPG::EventCommand.new(126 + gift[0], old.indent, params)
        end
        branches.each { |d| d.parameters = [d.parameters[0], names[d.parameters[0]]] }
      end
    end
  end

  # each princess covenant hands out the Favor ring of a random princess, her own included
  def self.roll_rings(opts)
    placed = RandoRng.new(opts[:seed], "rings").shuffle(PRINCESS_RINGS)
    out = {}
    PRINCESS_RINGS.each_with_index { |ring, i| out[ring] = placed[i] }
    out
  end

  # the ring a covenant gives in place of its own
  def self.princess_ring(params)
    r = data
    return nil unless r && r[:rings] && params[1] == 0 && params[2] == 0
    r[:rings][params[0]]
  end

  def self.roll_persona(opts)
    actors = RandoData::COMPANIONS.map { |c| c[:actor] }
    placed = actors
    if opts[:companions]
      rng = RandoRng.new(opts[:seed], "companions")
      # nobody keeps her own spot, otherwise a shuffled seed can look like the normal game
      loop do
        placed = rng.shuffle(actors)
        break if (0...actors.size).none? { |i| placed[i] == actors[i] }
      end
    end
    out = {}
    actors.each_with_index { |a, i| out[a] = placed[i] }
    out
  end

  # slot and fought are [troop, hp, atk, def, agi, gold, visible members]
  def self.scale(slot, fought, on)
    return [fought[0], 1.0, 1.0, 1.0, 1.0, 1.0] unless on
    crowd = Math.sqrt(slot[6].to_f / fought[6])
    gold = fought[5] > 0 ? slot[5].to_f / fought[5] : 1.0
    [fought[0], slot[1].to_f / fought[1], crowd * slot[2] / fought[2], slot[3].to_f / fought[3],
     slot[4].to_f / fought[4], gold]
  end

  def self.boss_row(troop)
    RandoData::BOSSES.find { |b| b[0] == troop } || RandoData::SPECIAL_BOSSES.find { |b| b[0] == troop }
  end

  def self.roll_swaps(opts, rooms, persona)
    swaps = {}
    skip = opts[:prologue] ? [] : RandoData::PROLOGUE_TROOPS
    if opts[:bosses]
      pool = RandoData::BOSSES.reject do |b|
        skip.include?(b[0]) || b[0] == HANSEL_TWIN_TROOP || HANSEL_SOLO_TROOPS.include?(b[0]) || KNIGHTS_OTHER_TROOPS.include?(b[0]) ||
          b[0] == PROLOGUE_DRAGON_TROOP
      end
      fairy = pool.select { |b| RandoData::FAIRY_BOSSES.include?(b[0]) }
      shuffle_group(pool - fairy, "bosses", opts, swaps, opts[:scaling], true)
      # final bosses and the Mimic join the fairytale bosses, a book could then end up behind a final arena,
      # so every book stays with its home arena and whoever fights there pays it
      special = opts[:special] ? RandoData::SPECIAL_BOSSES.reject { |b| b[0] == CINDERELLA_TWIN_TROOP } : []
      shuffle_group(fairy + special, "fairy", opts, swaps, opts[:scaling], true)
      one_knight_arena(fairy + special, swaps, opts)
      # otherwise a fairytale boss brings its own book, everything else pays out what its fight paid out
      fairy.each { |b| swaps[b[0]] << true if swaps[b[0]] } if special.empty?
      if swaps[HANSEL_TROOP]
        swaps[HANSEL_TWIN_TROOP] = swaps[HANSEL_TROOP].dup
        house = boss_row(swaps[HANSEL_TROOP][0])
        # these fights pay their own shuffled drops so no book comes twice
        HANSEL_SOLO_TROOPS.each do |t|
          slot = boss_row(t)
          swaps[t] = scale(slot, house, opts[:scaling]) if slot && house
        end
      end
      # every knight fight gets whoever took the fight with both, so the knights turn up in one arena only
      if swaps[KNIGHTS_TROOP]
        rival = boss_row(swaps[KNIGHTS_TROOP][0])
        KNIGHTS_OTHER_TROOPS.each do |t|
          slot = boss_row(t)
          swaps[t] = scale(slot, rival, opts[:scaling]) if slot && rival
        end
      end
      if swaps[DRAGON_TROOP] && !skip.include?(PROLOGUE_DRAGON_TROOP)
        early = boss_row(PROLOGUE_DRAGON_TROOP)
        dragon = boss_row(swaps[DRAGON_TROOP][0])
        swaps[PROLOGUE_DRAGON_TROOP] = scale(early, dragon, opts[:scaling]) if early && dragon
      end
      if swaps[CINDERELLA_TROOP]
        twin = boss_row(CINDERELLA_TWIN_TROOP)
        queen = boss_row(swaps[CINDERELLA_TROOP][0])
        swaps[CINDERELLA_TWIN_TROOP] = scale(twin, queen, opts[:scaling]) if twin && queen
      end
    end
    if opts[:enemies]
      pool = RandoData::ENEMIES.reject { |e| skip.include?(e[0]) }
      shuffle_enemies(pool, opts, swaps)
      keep_rabbit_payout(swaps)
    end
    rooms.each_with_index do |who, room|
      next if who == room
      own = RandoData::PRINCESSES[who]
      swaps[own[:troop]] = scale(RandoData::PRINCESSES[room][:stats], own[:stats], opts[:scaling])
    end
    # a recruit encounter with a fight has you fight whoever you recruit there
    RandoData::COMPANIONS.each do |c|
      next if persona[c[:actor]] == c[:actor] || !c[:fight]
      swaps[SLOT_FIGHT_BASE + c[:fight]] = scale(c[:fight_stats], companion(persona[c[:actor]])[:main_stats], opts[:scaling])
    end
    swaps
  end

  # a moved group never leaves a fight looking the same, two troops of one boss count as the same
  def self.shuffle_group(pool, stream, opts, swaps, scaled, moved = false)
    rng = RandoRng.new(opts[:seed], stream)
    placed = rng.shuffle(pool)
    while moved && pool.size > 1 && (0...pool.size).any? { |i| placed[i][8] == pool[i][8] }
      placed = rng.shuffle(pool)
    end
    pool.each_with_index do |slot, i|
      next if slot[0] == placed[i][0]
      swaps[slot[0]] = scale(slot, placed[i], scaled)
    end
  end

  # whoever takes the witch's house also ambushes you twice in the forest and the Mimic waits in four chests,
  # the tortoise and hare pair are met once only, so they trade places with whoever took a single arena
  def self.one_knight_arena(pool, swaps, opts)
    crowded = [HANSEL_TROOP, MIMIC_TROOP]
    from = crowded.find { |t| swaps[t] && swaps[t][0] == KNIGHTS_TROOP }
    return unless from
    to = pool.map { |b| b[0] }.find do |t|
      who = swaps[t] && swaps[t][0]
      who && !crowded.include?(t) && t != KNIGHTS_TROOP && who != from
    end
    return unless to
    swaps[from] = scale(boss_row(from), boss_row(swaps[to][0]), opts[:scaling])
    swaps[to] = scale(boss_row(to), boss_row(KNIGHTS_TROOP), opts[:scaling])
  end

  # regular enemies keep their shape, a lone enemy only trades with a lone enemy and a group with a group
  def self.shuffle_enemies(pool, opts, swaps)
    solo = pool.select { |t| t[7] == 1 }
    shuffle_group(solo, "enemies solo", opts, swaps, opts[:enemy_scaling])
    shuffle_group(pool - solo, "enemies group", opts, swaps, opts[:enemy_scaling])
  end

  # White Rabbits pay their own souls and drops wherever they go, and whatever takes a rabbit's spot pays that
  # spot's rabbit souls and drops too, scaled or not
  def self.keep_rabbit_payout(swaps)
    swaps.each do |slot, swap|
      spot = enemy_row(slot)
      fought = enemy_row(swap[0])
      if RABBIT_TROOPS.include?(swap[0])
        swap[5] = 1.0
        swap[6] = true
      elsif RABBIT_TROOPS.include?(slot) && spot && fought && fought[5] > 0
        swap[5] = spot[5].to_f / fought[5]
        swap[6] = nil
      end
    end
  end

  # the row of a regular enemy group, nil for a boss, princess or companion fight
  def self.enemy_row(troop)
    @enemy_rows ||= Hash[RandoData::ENEMIES.map { |row| [row[0], row] }]
    @enemy_rows[troop]
  end

  # the area links the entrance shuffle moves, as [region, region]
  def self.shuffled_links
    @shuffled_links ||= (0...RandoData::DOORS.size / 2).map { |k| [RandoData::DOORS[2 * k][0], RandoData::DOORS[2 * k + 1][0]] }
  end

  # [from, to, rule] for every way between regions, a fixed link works both ways and its rule guards the way in
  def self.region_edges(doors)
    moved = doors ? shuffled_links : []
    edges = []
    RandoData::REGIONS.each_with_index do |r, i|
      next if r[1] < 0 || moved.include?([r[1], i])
      edges << [r[1], i, r[2]]
      # a drop only goes down
      edges << [i, r[1], nil] unless r[2] == "drop"
    end
    (doors || {}).each { |a, b| edges << [RandoData::DOORS[a][0], RandoData::DOORS[b][0], nil] }
    edges
  end

  # regions reachable with or without the Invitation, doors are the shuffled area links or nil
  def self.reachable(invitation, doors = nil)
    edges = region_edges(doors)
    seen = { 0 => true }
    changed = true
    while changed
      changed = false
      edges.each do |from, to, rule|
        next if seen[to] || !seen[from]
        ok = case rule
             when nil, "drop" then true
             when "invitation" then invitation
             when "ivern" then seen[RandoData::IVERN_REGION]
             when "princesses" then RandoData::PRINCESS_REGIONS.all? { |p| seen[p] }
             end
        next unless ok
        seen[to] = true
        changed = true
      end
    end
    seen
  end

  # how many links away from the Holy Forest each region is, doors are the shuffled area links or nil
  def self.region_depths(doors)
    edges = region_edges(doors)
    depth = { 0 => 0 }
    frontier = [0]
    until frontier.empty?
      found = []
      frontier.each do |from|
        edges.each do |a, b, _|
          next unless a == from && !depth.key?(b)
          depth[b] = depth[from] + 1
          found << b
        end
      end
      frontier = found
    end
    depth
  end

  # hp, attack, defense, agility and souls
  POWER_STATS = 5

  # the normal game's difficulty at each distance, the strongest typical enemies met so far, so it never drops
  def self.difficulty_curve(table)
    before = region_depths(nil)
    by_depth = {}
    table.each do |region, power|
      (by_depth[before[region]] ||= []) << power if before[region]
    end
    levels = []
    strongest = nil
    (0..by_depth.keys.max).each do |d|
      if by_depth[d]
        middle = (0...POWER_STATS).map { |i| by_depth[d].map { |p| p[i] }.sort[by_depth[d].size / 2] }
        strongest = strongest ? (0...POWER_STATS).map { |i| [strongest[i], middle[i]].max } : middle
      end
      levels << strongest
    end
    first = levels.compact.first
    levels.map { |l| l || first }
  end

  # how hard a region's fights are, a region without any counts like the normal game at its distance
  def self.region_power(region, table, levels, before)
    table[region] || levels[[before[region] || 0, levels.size - 1].min]
  end

  # the normal game's typical fights from easiest to hardest, each stat sorted on its own
  def self.difficulty_order(table)
    powers = table.values
    (0...POWER_STATS).map { |i| powers.map { |p| p[i] }.sort }.transpose
  end

  # how hard a region should fight, areas are lined up by how many links they are from the Holy Forest and the
  # closest fights like the normal game's easiest area, the farthest like its hardest, so it only gets harder
  def self.area_targets(doors, table)
    after = region_depths(doors)
    order = difficulty_order(table)
    regions = after.keys - [0]
    targets = {}
    regions.each do |r|
      closer = regions.count { |x| after[x] < after[r] }
      same = regions.count { |x| after[x] == after[r] }
      place = (closer + (same - 1) / 2.0) / [regions.size - 1, 1].max
      targets[r] = order[(place * (order.size - 1)).round]
    end
    targets
  end

  # each region's fights scale from how hard they normally are to how hard their place in the seed should be,
  # table is the regular enemies or the bosses, each climbs at its own pace in the normal game
  def self.roll_area_scale(doors, table)
    levels = difficulty_curve(table)
    before = region_depths(nil)
    factor = {}
    area_targets(doors, table).each do |r, to|
      own = region_power(r, table, levels, before)
      factor[r] = (0...POWER_STATS).map { |i| own[i] > 0 ? to[i].to_f / own[i] : 1.0 }
    end
    factor.reject { |_, f| f.all? { |x| (x - 1).abs <= 0.02 } }
  end

  # the scale of this fight, its swap scale times the scale of the area it is fought in, a boss goes by the
  # boss curve, saves rolled before it scale bosses like regular enemies
  def self.fight_scale
    swap = $game_temp && $game_temp.rando_scale
    r = data
    areas = r && r[:area_scale]
    areas = r[:boss_scale] if areas && $game_temp && $game_temp.rando_boss && r[:boss_scale]
    region = areas && $game_map && RandoData::MAP_REGIONS[$game_map.map_id]
    area = region && areas[region]
    return swap unless area
    base = swap || [0, 1.0, 1.0, 1.0, 1.0, 1.0]
    souls = area[4] || 1.0
    [base[0], base[1] * area[0], base[2] * area[1], base[3] * area[2], base[4] * area[3], base[5] * souls] + base[6..-1].to_a
  end

  # every area link leads somewhere else, all areas stay reachable and the Invitation always has a place
  def self.roll_doors(opts)
    rng = RandoRng.new(opts[:seed], "doors")
    fixed = fixed_links(opts)
    200.times do
      pairs = try_doors(rng, fixed)
      return pairs if pairs && doors_beatable?(pairs, opts)
    end
    nil
  end

  # the Holy Forest's way down only moves with its own option
  SMITHY_AREA = "Rops' Smithy"

  # shuffled links that keep their normal pairing, the Holy Forest's way down to Rops' Smithy unless its option is on
  def self.fixed_links(opts)
    return [] if opts[:smithy]
    (0...RandoData::DOORS.size / 2).select { |k| RandoData::REGIONS[RandoData::DOORS[2 * k + 1][0]][0] == SMITHY_AREA }
  end

  # the regions the fixed links join into one group
  def self.door_groups(fixed = [])
    group = (0...RandoData::REGIONS.size).to_a
    find = lambda do |i|
      i = group[i] while group[i] != i
      i
    end
    edges = region_edges({}) + fixed.map { |k| [RandoData::DOORS[2 * k][0], RandoData::DOORS[2 * k + 1][0], nil] }
    edges.each { |a, b, _| group[find.call(a)] = find.call(b) }
    (0...group.size).map { |i| find.call(i) }
  end

  # the even ends are the ways out of an area toward the next one and the odd ends the ways in, a way out always
  # leads to another area's way in, so walking forward you arrive where the normal game has you arrive and the far
  # side of an area, past its bosses and locked doors, is only ever reached by walking through it
  def self.try_doors(rng, fixed = [])
    group = door_groups(fixed)
    outs = Hash.new { |h, k| h[k] = [] }
    ins = Hash.new { |h, k| h[k] = [] }
    pairs = {}
    fixed.each do |k|
      pairs[2 * k] = 2 * k + 1
      pairs[2 * k + 1] = 2 * k
    end
    (0...RandoData::DOORS.size).each do |e|
      next if pairs[e]
      if e.even?
        outs[group[RandoData::DOORS[e][0]]] << e
      else
        ins[group[RandoData::DOORS[e][0]]] << e
      end
    end
    start = group[0]
    open = outs[start].dup
    spare = ins[start].dup
    waiting = (outs.keys + ins.keys).uniq - [start]
    until waiting.empty?
      # a group with no way out must not take the last open way out while other groups still wait
      choices = waiting.select { |g| !ins[g].empty? && (open.size > 1 || !outs[g].empty? || waiting.size == 1) }
      return nil if open.empty? || choices.empty?
      g = rng.pick(choices)
      a = open.delete_at(rng.below(open.size))
      b = rng.pick(ins[g])
      pairs[a] = b
      pairs[b] = a
      open.concat(outs[g])
      spare.concat(ins[g] - [b])
      waiting.delete(g)
    end
    spare = rng.shuffle(spare)
    open.each do |a|
      index = spare.index { |b| RandoData::DOORS[b][0] != RandoData::DOORS[a][0] }
      return nil unless index
      b = spare.delete_at(index)
      pairs[a] = b
      pairs[b] = a
    end
    pairs
  end

  def self.doors_beatable?(pairs, opts)
    early = reachable(false, pairs)
    return false unless reachable(true, pairs).size == RandoData::REGIONS.size
    if opts[:loot]
      safe_spots(loot_rows(opts), early).any? { |l| key_spot?(opts, l, [0, INVITATION]) }
    else
      RandoData::LOCATIONS.any? { |l| l[2] == 0 && l[3] == INVITATION && early[l[1]] }
    end
  end

  # the beach turns into the shore once the Invitation is used, the game's own way back does the same
  BEACH_MAP = 71
  SHORE_MAP = 74
  INVITATION_USED_SWITCH = 55

  # where a door paired with this end lands you, on the shore once the Invitation turned the beach into it
  def self.landing(partner)
    land = RandoData::DOORS[partner][2]
    return land unless land[0] == BEACH_MAP && $game_switches && $game_switches[INVITATION_USED_SWITCH]
    [SHORE_MAP] + land[1..-1]
  end

  # remembers the areas you entered and the links you walked between them, the maps only ever show these
  def self.note_area(r, map_id)
    region = RandoData::MAP_REGIONS[map_id]
    return unless region
    seen = (r[:seen_areas] ||= [0])
    seen << region unless seen.include?(region)
    last = r[:last_area]
    r[:last_area] = region
    return unless last && last != region && region_edges(r[:doors]).any? { |a, b, _| [a, b] == [last, region] || [b, a] == [last, region] }
    walked = (r[:walked] ||= [])
    walked << [last, region] unless walked.include?([last, region]) || walked.include?([region, last])
  end

  # small rooms the maps draw as part of the area around them
  MAP_MERGED = {
    "Valley Checkpoint" => "Jacob's Disused Mine", "Rotten Burg Locked Rooms" => "Rotten Burg",
    "Elixir Locked House" => "Graveyard Town Elixir", "Atlantica Locked House" => "Atlantica",
    "Hotel Poseidon Locked Room" => "Hotel Poseidon"
  }
  # the way each Holy Forest exit points on the game's own map, by the area it normally leads to
  MAP_SIDES = { "Forest of the Abandoned" => "N", "Behemoth Ranch" => "E", "Rops' Smithy" => "S", "Watched River" => "W" }

  # the name a region has on the maps
  def self.map_name(region)
    name = RandoData::REGIONS[region][0]
    MAP_MERGED[name] || name
  end

  # the Holy Forest exit a region normally hangs off, nil for the Holy Forest itself
  def self.home_side(region)
    region = RandoData::REGIONS[region][1] while region > 0 && RandoData::REGIONS[region][1] > 0
    region > 0 ? MAP_SIDES[RandoData::REGIONS[region][0]] : nil
  end

  # the world's links between areas by map name, each once and with the rule of its way in, the way each Holy
  # Forest exit points by the side of the area it normally leads to, and the side every area normally hangs off
  def self.map_graph(r)
    links = []
    region_edges(r[:doors]).each do |a, b, rule|
      pair = [map_name(a), map_name(b)]
      next if pair[0] == pair[1] || links.any? { |l| l[0, 2].sort == pair.sort }
      links << pair + [rule]
    end
    exits = {}
    RandoData::REGIONS.each_with_index do |x, i|
      exits[map_name(i)] = home_side(i) if x[1] == 0 && !shuffled_links.include?([0, i])
    end
    RandoData::DOORS.each_with_index do |d, e|
      exits[map_name(RandoData::DOORS[r[:doors][e]][0])] = home_side(RandoData::DOORS[e ^ 1][0]) if d[0] == 0
    end
    sides = {}
    (1...RandoData::REGIONS.size).each { |i| sides[map_name(i)] ||= home_side(i) }
    { :links => links, :exits => exits, :sides => sides }
  end

  # a shuffled door walks you to where the end it is paired with lands you
  def self.rewrite_doors(map, map_id, pairs)
    pairs.each do |e, partner|
      land = landing(partner)
      RandoData::DOORS[e][1].each do |m, id, dest|
        ev = m == map_id && map.events[id]
        next unless ev
        ev.pages.each do |page|
          at = page.list.index { |c| c.code == 201 && c.parameters[0] == 0 && c.parameters[1] == dest }
          next unless at
          move = page.list[at]
          move.parameters = [0, land[0], land[1], land[2], land[3], move.parameters[5]]
          # the door set the weather of where it used to go, it sets the weather of where it goes now
          next unless land[4]
          page.list = page.list.reject { |c| c.code == 236 }
          at = page.list.index(move)
          page.list.insert(at + 1, RPG::EventCommand.new(236, move.indent, [land[4][0].to_sym, land[4][1], 0, false]))
        end
      end
    end
  end

  def self.safe_spots(locs, seen)
    locs.select { |l| l[5] & (FLAG_QUEST | FLAG_PROLOGUE) == 0 && seen[l[1]] }
  end

  # rows left out here keep their normal item in their normal place
  def self.loot_rows(opts)
    RandoData::LOCATIONS.reject do |l|
      witch_flame?(l) || garden_flame?(l) || (!opts[:books] && l[5] & FLAG_BOOK != 0) || (!opts[:covenants] && l[5] & FLAG_COVENANT != 0) ||
        (!opts[:quest_items] && l[5] & FLAG_QUEST_ITEM != 0)
    end
  end

  # the DLC areas and every region you only reach through them
  def self.dlc_region?(index)
    while index && index >= 0
      return true if RandoData::DLC_REGIONS.include?(index)
      index = RandoData::REGIONS[index][1]
    end
    false
  end

  # with the option on a key item only lands in a DLC area where the normal game already puts it
  def self.key_spot?(opts, spot, item)
    return true unless opts[:dlc_safe] && dlc_region?(spot[1])
    spot[2] == item[0] && spot[3] == item[1]
  end

  # a quest item drops from an enemy you meet outside the DLC areas, unless that enemy drops it normally
  def self.drop_ok?(row, item)
    return true unless quest_item?(item)
    return true if row[2] == item[0] && row[3] == item[1]
    row[6].any? { |r| !dlc_region?(r) }
  end

  def self.keep_drops_outside_dlc(rng, rows, items)
    rows.each_with_index do |d, i|
      next if drop_ok?(d, items[i])
      others = (0...rows.size).select { |k| !quest_item?(items[k]) && drop_ok?(rows[k], items[i]) }
      j = rng.pick(others)
      items[i], items[j] = items[j], items[i]
    end
  end

  def self.quest_item?(item)
    RandoData::QUEST_ITEMS.include?([item[0], item[1]])
  end

  # books and quest items only go where you cannot miss them
  def self.careful?(item)
    (item[0] == 0 && book?(item[1])) || quest_item?(item)
  end

  def self.roll_loot(opts, out)
    rng = RandoRng.new(opts[:seed], "loot")
    locs = loot_rows(opts)
    pool = locs.map { |l| [l[2], l[3], l[4]] }
    assign = {}
    # the Invitation goes somewhere reachable without it
    index = pool.index { |p| p[0] == 0 && p[1] == INVITATION }
    if index
      item = pool.delete_at(index)
      assign[rng.pick(safe_spots(locs, reachable(false, out[:doors])).select { |l| key_spot?(opts, l, item) })] = item
    end
    careful = pool.select { |p| careful?(p) }
    pool -= careful
    free = rng.shuffle(locs.reject { |l| assign[l] })
    safe = free.select { |l| l[5] & (FLAG_QUEST | FLAG_PROLOGUE) == 0 }
    careful.each do |item|
      spot = safe.delete_at(safe.index { |l| !quest_item?(item) || key_spot?(opts, l, item) })
      assign[spot] = item
      free.delete(spot)
    end
    rng.shuffle(pool).each_with_index { |item, i| assign[free[i]] = item }
    locs.each do |l|
      item = assign[l]
      next unless item
      l[0].each { |k| out[:place][k] = item }
      out[:spoiler] << [l[6], item]
    end
    assign
  end

  # rows are [enemy, slot, kind, id, guaranteed, boss], kinds trade within their own group
  def self.roll_drops(opts, out, assign)
    rng = RandoRng.new(opts[:seed], "drops")
    groups = {}
    RandoData::DROPS.each do |d|
      next if !opts[:quest_items] && quest_item?([d[2], d[3]])
      key = [d[5], d[2] == 0 ? 0 : 1, d[4]]
      (groups[key] ||= []) << d
    end
    result = []
    groups.keys.sort.each do |key|
      rows = groups[key]
      items = rng.shuffle(rows.map { |d| [d[2], d[3]] })
      keep_drops_outside_dlc(rng, rows, items) if opts[:dlc_safe]
      rows.each_with_index { |d, i| result << [d[0], d[1], items[i][0], items[i][1]] }
    end
    trade_boss_gear(rng, result, out, assign) if assign
    result
  end

  # boss gear also trades with gear found in the world
  def self.trade_boss_gear(rng, result, out, assign)
    boss_slots = {}
    RandoData::DROPS.each { |d| boss_slots[[d[0], d[1]]] = true if d[5] == 1 && d[2] != 0 }
    # quest rings stay on the safe spots they were given
    spots = assign.keys.select { |l| assign[l][0] != 0 && !quest_item?(assign[l]) }
    result.each do |row|
      next unless boss_slots[[row[0], row[1]]]
      next if spots.empty?
      spot = rng.pick(spots)
      given = assign[spot]
      moved = [row[2], row[3], 1]
      row[2], row[3] = given[0], given[1]
      assign[spot] = moved
      spot[0].each { |k| out[:place][k] = moved }
      entry = out[:spoiler].find { |e| e[0] == spot[6] }
      entry[1] = moved if entry
    end
  end

  # every good a shop or the crow sells trades places with another, a shop's price comes along with its good
  def self.roll_shops(opts)
    goods = RandoData::SHOP_GOODS.map { |g| g.dup }
    RandoData::SYNTHESIS_GOODS.each do |g|
      goods << [g[0], g[1], 0] unless goods.any? { |x| x[0] == g[0] && x[1] == g[1] }
    end
    goods = goods.reject { |g| UNSHUFFLED_GOODS.include?([g[0], g[1]]) }
    placed = RandoRng.new(opts[:seed], "shops").shuffle(goods)
    out = {}
    goods.each_with_index { |g, i| out[[g[0], g[1]]] = placed[i] }
    out
  end

  # a shop sells what its goods were traded for, at the price that good has in its own shop
  def self.shop_goods(goods)
    r = data
    return goods unless r && r[:shops] && !r[:shops].empty?
    goods.map do |g|
      to = r[:shops][[g[0], g[1]]]
      to ? [to[0], to[1], to[2] > 0 ? 1 : 0, to[2]] : g
    end
  end

  # the crow makes what its goods were traded for, still for its own amount of Candy
  def self.synthesis_goods(goods)
    r = data
    return goods unless r && r[:shops] && !r[:shops].empty?
    goods.map do |g|
      to = r[:shops][[g[0], g[1]]]
      to ? [to[0], to[1], g[2]] : g
    end
  end

  def self.book?(id)
    @book_ids ||= RandoData::LOCATIONS.select { |l| l[5] & FLAG_BOOK != 0 }.map { |l| l[3] }.uniq
    @book_ids.include?(id)
  end

  # data edits

  def self.companion(actor)
    RandoData::COMPANIONS.find { |c| c[:actor] == actor }
  end

  def self.pristine
    @pristine ||= begin
      drops = {}
      RandoData::DROPS.each do |d|
        di = $data_enemies[d[0]].drop_items[d[1]]
        drops[[d[0], d[1]]] = [di.kind, di.data_id]
      end
      { :ashes => $data_items[ASHES_ITEM].name, :drops => drops }
    end
  end

  def self.apply_data
    base = pristine
    r = data
    base[:drops].each do |slot, value|
      di = $data_enemies[slot[0]].drop_items[slot[1]]
      di.kind = value[0]
      di.data_id = value[1]
    end
    (r ? r[:drops] : []).each do |row|
      di = $data_enemies[row[0]].drop_items[row[1]]
      di.kind = row[2] + 1
      di.data_id = row[3]
    end
    jeanne = r ? r[:persona][JEANNE_ACTOR] : JEANNE_ACTOR
    $data_items[ASHES_ITEM].name = base[:ashes]
    $data_items[ASHES_ITEM].name = $data_actors[jeanne].name + "'s Ashes" if jeanne != JEANNE_ACTOR
    restore_info_popup
  end

  # the companion summons turn the pickup popup off and leave without turning it back on,
  # so every common event that only turns it off turns it on again wherever it ends
  def self.restore_info_popup
    $data_common_events.each do |ce|
      next unless ce
      sets = ce.list.select { |c| c.code == 121 && c.parameters[0] <= INFO_SWITCH && INFO_SWITCH <= c.parameters[1] }
      next unless sets.any? { |c| c.parameters[2] == 1 } && sets.none? { |c| c.parameters[2] == 0 }
      list = []
      ce.list.each_with_index do |c, i|
        if c.code == 115 || i == ce.list.size - 1
          list << RPG::EventCommand.new(121, c.indent, [INFO_SWITCH, INFO_SWITCH, 0])
        end
        list << c
      end
      ce.list = list
    end
  end

  def self.moved?(princess)
    r = data
    r && r[:rooms][princess] != princess
  end

  # the room a princess ended up in
  def self.room_of(princess)
    data[:rooms].index(princess)
  end

  BOOKS_ALL = 32
  INNER_BOOKS = 8
  BOOKS_ROOM = 24
  BOOK_VARIABLE = 46
  LIBRARY_MAPS = [101, 104]

  def self.books_needed
    r = data
    n = r && r[:opts] && r[:opts][:books_needed]
    n ? [[n.to_i, 1].max, BOOKS_ALL].min : BOOKS_ALL
  end

  # the inner room opens once the books that belong outside it are on their shelves
  def self.patch_library(map, map_id)
    return unless LIBRARY_MAPS.include?(map_id)
    need = books_needed
    return if need >= BOOKS_ALL
    room = [[need - INNER_BOOKS, 0].max, BOOKS_ROOM].min
    wanted = { BOOKS_ROOM => room, BOOKS_ALL => need }
    map.events.each_value do |ev|
      ev.pages.each do |page|
        c = page.condition
        if c.variable_valid && c.variable_id == BOOK_VARIABLE && wanted[c.variable_value]
          c.variable_value = wanted[c.variable_value]
        end
        page.list.each do |cmd|
          p = cmd.parameters
          next unless cmd.code == 111 && p[0] == 1 && p[1] == BOOK_VARIABLE && p[2] == 0 && wanted[p[3]]
          cmd.parameters = p.dup
          cmd.parameters[3] = wanted[p[3]]
        end
      end
    end
  end

  def self.prepare_map(map, map_id)
    r = data
    return unless r
    note_area(r, map_id)
    patch_library(map, map_id)
    rewrite_doors(map, map_id, r[:doors]) if r[:doors]
    rewrite_gifts(map, r[:gifts]) if r[:gifts] && map_id == GIFT_EVENT[0]
    map.events.delete(PIGS_FLAME_EVENT[1]) if map_id == PIGS_FLAME_EVENT[0] && wolf_away?
    rooms = r[:rooms]
    RandoData::PRINCESSES.each_with_index do |room, i|
      next unless room[:map] == map_id && rooms[i] != i
      map.events[room[:ev]] = moved_princess(rooms[i], room, map.events[room[:ev]])
    end
    if map_id == RandoData::PRINCESSES[SNOW_WHITE][:map] && moved?(SNOW_WHITE)
      SNOW_SCENE_EVENTS.each { |id| map.events[id].pages[0].list = [RPG::EventCommand.new] if map.events[id] }
    end
    if map_id == RandoData::PRINCESSES[RAPUNZEL][:map] && moved?(RAPUNZEL)
      retarget_behemoth_kill(map.events[BEHEMOTH_RETURN_EVENT])
    end
    sprites = {}
    RandoData::COMPANIONS.each do |c|
      who = r[:persona][c[:actor]]
      other = companion(who)
      # a save from an older build can name someone who is no longer in the table
      next if who == c[:actor] || !other
      c[:chars].each { |ch| sprites[ch] = other[:chars][0] } if c[:sprite_maps].include?(map_id)
      rewrite_encounter(map, c, other, r) if c[:slot_map] == map_id
      rewrite_deadline(map, map_id, c) if c[:deadline]
    end
    # one pass over the map, two spots on one map must not swap the same sprite twice
    swap_sprites(map, sprites) unless sprites.empty?
    hide_unrecruited_leaf(map) if map_id == companion(LEAF_ACTOR)[:hub_event][0] && companion(r[:persona][LEAF_ACTOR]) && r[:persona][LEAF_ACTOR] != LEAF_ACTOR
  end

  # only walking sprites change, the portraits in dialogue stay as they are
  def self.swap_sprites(map, sprites)
    map.events.each_value do |ev|
      ev.pages.each do |page|
        g = page.graphic
        wanted = g && sprites[[g.character_name, g.character_index]]
        if wanted
          g.character_name = wanted[0]
          g.character_index = wanted[1]
        end
        swap_route(page.move_route, sprites)
        page.list.each do |c|
          swap_route(c.parameters[1], sprites) if c.code == 205
          swap_move(c.parameters[0], sprites) if c.code == 505
        end
      end
    end
  end

  def self.swap_route(route, sprites)
    return unless route && route.list
    route.list.each { |m| swap_move(m, sprites) }
  end

  def self.swap_move(move, sprites)
    return unless move && move.code == ROUTE_SET_GRAPHIC
    wanted = sprites[[move.parameters[0], move.parameters[1]]]
    move.parameters = [wanted[0], wanted[1]] if wanted
  end

  # her death and capture switches inside a spot that holds someone else, so the real one is never touched
  def self.lost_switch(slot, id)
    LOST_BASE + slot[:actor] * LOST_STRIDE + slot[:lost].index(id)
  end

  # commands are replaced one for one, pickups are found by their position in the page
  def self.rewrite_encounter(map, slot, other, r)
    script = recruit_script(slot, other)
    lost = slot[:lost] || []
    moved = {}
    moved[slot[:cond]] = RECRUITED_BASE + slot[:actor] if slot[:cond]
    # she waits on the encounter of the one she needs, never on the real one, so a spot cannot wait on itself
    need = slot[:needs] && companion(slot[:needs])
    moved[need[:hub][0]] = RECRUITED_BASE + need[:actor] if need
    lost.each { |id| moved[id] = lost_switch(slot, id) }
    slot[:slot_events].each do |id|
      ev = map.events[id]
      next unless ev
      ev.pages.each do |page|
        cond = page.condition
        cond.switch1_id = moved[cond.switch1_id] if cond.switch1_valid && moved[cond.switch1_id]
        cond.switch2_id = moved[cond.switch2_id] if cond.switch2_valid && moved[cond.switch2_id]
        page.list.each do |c|
          if c.code == 121 && c.parameters[0] == c.parameters[1] && lost.include?(c.parameters[0])
            p = c.parameters.dup
            p[0] = p[1] = moved[p[0]]
            c.parameters = p
          elsif c.code == 111 && c.parameters[0] == 0 && lost.include?(c.parameters[1])
            p = c.parameters.dup
            p[1] = moved[p[1]]
            c.parameters = p
          elsif c.code == 121 && c.parameters[2] == 0 && c.parameters[0] == c.parameters[1] && slot[:triggers].include?(c.parameters[0])
            c.code = 355
            c.parameters = [script]
          elsif c.code == 117 && c.parameters[0] == slot[:learn]
            c.code = 355
            c.parameters = [script]
          elsif c.code == 301 && c.parameters[0] == 0 && c.parameters[1] == slot[:fight]
            key = SLOT_FIGHT_BASE + slot[:fight]
            next unless r[:swaps][key]
            p = c.parameters.dup
            p[1] = key
            c.parameters = p
          end
        end
      end
    end
  end

  # Victoria's deadline checks and marks her House of Truth encounter, never the real Victoria recruited at another encounter
  def self.rewrite_deadline(map, map_id, slot)
    moved = {}
    moved[slot[:cond]] = RECRUITED_BASE + slot[:actor] if slot[:cond]
    slot[:lost].each { |id| moved[id] = lost_switch(slot, id) }
    slot[:deadline].each do |m, id|
      ev = m == map_id && map.events[id]
      next unless ev
      ev.pages.each do |page|
        page.list.each do |c|
          p = c.parameters
          if c.code == 121 && p[0] == p[1] && slot[:lost].include?(p[0])
            c.parameters = [moved[p[0]], moved[p[0]], p[2]]
          elsif c.code == 111 && p[0] == 0 && moved[p[1]]
            q = p.dup
            q[1] = moved[p[1]]
            c.parameters = q
          end
        end
      end
    end
  end

  # saves rolled before 1.0.7 can have Victoria hidden by her deadline after she was recruited at another encounter,
  # only the deadline sets taken along with her lost switch, so that case is undone once per save
  def self.repair_deadlines
    r = data
    return if !r || r[:deadlines_repaired]
    r[:deadlines_repaired] = true
    RandoData::COMPANIONS.each do |c|
      next unless c[:deadline] && r[:persona][c[:actor]] != c[:actor]
      next unless $game_switches[c[:taken]] && c[:hub].all? { |id| $game_switches[id] }
      next if (c[:dead] || []).any? { |id| $game_switches[id] }
      c[:lost].each { |id| $game_switches[id] = false }
    end
  end

  def self.recruit_script(slot, other)
    text = "Rando.recruit(#{slot[:actor]})"
    text += "\n@params = [#{other[:learn]}]\ncommand_117" if other[:learn]
    text
  end

  # the encounter is used up and the real character takes her vanilla place
  def self.recruit(slot_actor)
    r = data
    return unless r
    $game_switches[RECRUITED_BASE + slot_actor] = true
    own = companion(slot_actor)
    (own[:after] || []).each { |id| $game_switches[id] = true } if own
    other = companion(r[:persona][slot_actor])
    other[:hub].each { |id| $game_switches[id] = true } if other
  end

  # meeting her also opens other hub events so that switch stays, only her own hub spot waits for the recruit
  def self.hide_unrecruited_leaf(map)
    leaf = companion(LEAF_ACTOR)
    ev = map.events[leaf[:hub_event][1]]
    return unless ev
    ev.pages.each do |page|
      cond = page.condition
      cond.switch1_id = leaf[:hub][0] if cond.switch1_valid && cond.switch1_id == LEAF_MET_SWITCH
      cond.switch2_id = leaf[:hub][0] if cond.switch2_valid && cond.switch2_id == LEAF_MET_SWITCH
    end
  end

  # a new playthrough opens the encounters again
  def self.reset_recruits
    return unless data
    RandoData::COMPANIONS.each do |c|
      $game_switches[RECRUITED_BASE + c[:actor]] = false
      $game_switches[c[:hub][0]] = false if c[:hub][0] > RECRUITED_BASE - 200
      (c[:lost] || []).each { |id| $game_switches[lost_switch(c, id)] = false }
    end
  end

  def self.deep_copy(value)
    Marshal.load(Marshal.dump(value))
  end

  def self.source_event(princess)
    home = RandoData::PRINCESSES[princess]
    deep_copy(load_data(sprintf("Data/Map%03d.rvdata2", home[:map])).events[home[:ev]])
  end

  def self.moved_princess(who, room, old)
    home = RandoData::PRINCESSES[who]
    ev = source_event(who)
    ev.id = old.id
    ev.x = old.x
    ev.y = old.y
    add_snow_scene(ev) if who == SNOW_WHITE
    ev.pages.each do |page|
      page.list.each do |c|
        retarget(c, home[:ev])
        retarget_transfer(c, room) if who == MERMAID
      end
    end
    ev
  end

  def self.retarget(command, old_id)
    return unless [205, 212, 213].include?(command.code)
    command.parameters = command.parameters.dup
    command.parameters[0] = 0 if command.parameters[0] == old_id
  end

  # her send you to the entrance choice goes to the room she is in now
  def self.retarget_transfer(command, room)
    return unless command.code == 201 && command.parameters[1] == MERMAID_HOME_MAP
    p = command.parameters.dup
    p[1], p[2], p[3] = room[:ret][0], room[:ret][1], room[:ret][2]
    command.parameters = p
  end

  # her scene after Cinderella normally starts from floor tiles in her own room
  def self.add_snow_scene(ev)
    home = RandoData::PRINCESSES[SNOW_WHITE]
    src = load_data(sprintf("Data/Map%03d.rvdata2", home[:map])).events[SNOW_SCENE_EVENTS[0]].pages[0]
    copy = deep_copy(src)
    copy.list = copy.list.reject { |c| c.code == 201 }
    base = ev.pages[3]
    page = deep_copy(base)
    page.condition = copy.condition
    page.list = copy.list
    page.trigger = 0
    after = ev.pages.index { |p| p.condition.switch1_valid && p.condition.switch1_id == 502 }
    ev.pages.insert(after || 4, page)
  end

  # Behemoth's attack on the tower kills whoever lives there now, not Rapunzel in her new room
  def self.retarget_behemoth_kill(ev)
    return unless ev
    page = ev.pages[0]
    list = []
    page.list.each do |c|
      if c.code == 122 && c.parameters[0] == PRINCESS_COUNT_VARIABLE
        list << RPG::EventCommand.new(355, c.indent, ["Rando.behemoth_kill"])
      elsif !(c.code == 121 && c.parameters[0] == RAPUNZEL_DEAD_SWITCH)
        list << c
      end
    end
    page.list = list
  end

  def self.behemoth_kill
    switch = PRINCESS_DEAD_SWITCHES[data[:rooms][RAPUNZEL]]
    return if $game_switches[switch]
    $game_switches[switch] = true
    $game_variables[PRINCESS_COUNT_VARIABLE] += 1
  end

  # a moved boss brings the music and background of its own fight, some bosses are drawn in the background
  # a moved White Rabbit brings the Wonderland music
  def self.dress_battle(arena, fought)
    return if arena == fought || !$game_system || !$game_map
    music = RandoData::BATTLE_MUSIC[fought]
    music ||= WONDERLAND_MUSIC if RABBIT_TROOPS.include?(fought)
    back = RandoData::BATTLE_BACKS[fought]
    return unless music || back || RandoData::BATTLE_BACKS[arena]
    $game_temp.rando_look = [$game_system.battle_bgm, $game_map.battleback1_name, $game_map.battleback2_name]
    $game_system.battle_bgm = RPG::BGM.new(music[0], music[1], music[2]) if music
    # a room drawn around its own boss falls back to the plain view for anyone else
    set_battleback(back ? back[0] : nil, back ? back[1] : nil) if back || RandoData::BATTLE_BACKS[arena]
  end

  # stored straight on the map, the game's own change command would redraw a battle that is ending
  def self.set_battleback(floor, wall)
    $game_map.instance_variable_set(:@battleback1_name, floor)
    $game_map.instance_variable_set(:@battleback2_name, wall)
  end

  # the room's own music and background are put back once the fight is over
  def self.undress_battle
    look = $game_temp && $game_temp.rando_look
    return unless look
    $game_temp.rando_look = nil
    $game_system.battle_bgm = look[0]
    set_battleback(look[1], look[2])
  end

  # what a fight paid out in the normal game, forms it changes into included
  def self.slot_enemies(slot)
    troop = $data_troops[slot]
    ids = troop.members.map { |m| m.enemy_id }
    troop.pages.each do |page|
      page.list.each { |c| ids << c.parameters[1] if c.code == 336 }
    end
    ids.uniq
  end

  def self.slot_drops(slot, rate)
    out = []
    slot_enemies(slot).each do |id|
      $data_enemies[id].drop_items.each do |di|
        next unless di.kind > 0 && rand * di.denominator < rate
        table = [nil, $data_items, $data_weapons, $data_armors][di.kind]
        item = table[di.data_id]
        out << item if item && !out.include?(item)
      end
    end
    out
  end

  # spoiler

  def self.item_name(item)
    table = [$data_items, $data_weapons, $data_armors][item[0]]
    name = table[item[1]] ? table[item[1]].name : "?"
    item[2] > 1 ? name + " x" + item[2].to_s : name
  end

  def self.troop_name(id)
    names = $data_troops[id].members.map { |m| $data_enemies[m.enemy_id].name }
    names.uniq.join(", ")
  end

  def self.write_spoiler(r)
    Dir.mkdir(DIR) unless File.directory?(DIR)
    lines = ["BLACK SOULS randomizer spoiler", "Version " + (r[:version] || "unknown"), "Seed " + seed_text(r[:seed]), ""]
    OPTIONS.each { |o| lines << o[1] + ": " + (r[:opts][o[0]] ? "on" : "off") }
    lines << "" << "[Princess rooms]"
    r[:rooms].each_with_index do |who, room|
      lines << RandoData::PRINCESSES[room][:name] + "'s room: " + RandoData::PRINCESSES[who][:name]
    end
    unless (r[:rings] || {}).empty?
      lines << "" << "[Princess rings]"
      PRINCESS_RINGS.each_with_index do |ring, i|
        lines << RandoData::PRINCESSES[i][:name] + "'s covenant: " + $data_armors[r[:rings][ring]].name
      end
    end
    if r[:gifts]
      lines << "" << "[Starting gifts]"
      r[:gifts].each { |g| lines << item_name([g[0], g[1], 1]) }
    end
    if r[:doors]
      lines << "" << "[Area entrances]"
      names = RandoData::REGIONS.map { |x| x[0] }
      (0...RandoData::DOORS.size).step(2) do |e|
        p = r[:doors][e]
        lines << names[RandoData::DOORS[e][0]] + " way to " + names[RandoData::DOORS[e ^ 1][0]] + " -> " +
                 names[RandoData::DOORS[p][0]] + " at its way to " + names[RandoData::DOORS[p ^ 1][0]]
      end
    end
    lines << "" << "[Companions]"
    r[:persona].each { |slot, who| lines << "Where you meet " + $data_actors[slot].name + ": " + $data_actors[who].name }
    lines << "" << "[Fights]"
    r[:swaps].keys.sort.each do |t|
      next if r[:swaps][t][0] == t
      lines << troop_name(t % SLOT_FIGHT_BASE) + " -> " + troop_name(r[:swaps][t][0])
    end
    lines << "" << "[Boss drops]"
    (r[:drops] || []).each do |row|
      next unless RandoData::DROPS.any? { |d| d[0] == row[0] && d[1] == row[1] && d[5] == 1 }
      lines << $data_enemies[row[0]].name + ": " + item_name([row[2], row[3], 1])
    end
    lines << "" << "[Shops]"
    (r[:shops] || {}).each { |from, to| lines << item_name([from[0], from[1], 1]) + " -> " + item_name([to[0], to[1], 1]) }
    lines << "" << "[Loot]"
    r[:spoiler].each { |row| lines << row[0] + ": " + item_name(row[1]) }
    File.open(DIR + "/spoiler_" + seed_text(r[:seed]) + ".txt", "wb") { |f| f.write(lines.join("\r\n") + "\r\n") }
  rescue StandardError
    nil
  end
end

class Game_System
  attr_accessor :rando
end

class Game_Temp
  attr_accessor :rando_scale, :rando_slot, :rando_look, :rando_boss
end

class Game_Switches
  alias rando_set []=
  def []=(switch_id, value)
    rando_set(switch_id, value)
    Rando.reset_recruits if switch_id == Rando::NEW_GAME_PLUS_SWITCH && !value
  end
end

module DataManager
  class << self
    alias rando_setup_new_game setup_new_game
    def setup_new_game
      @rando_new_game = true
      rando_setup_new_game
    end

    alias rando_create_game_objects create_game_objects
    def create_game_objects
      rando_create_game_objects
      return unless @rando_new_game
      @rando_new_game = false
      if Rando.settings[:enabled]
        Rando.save_settings
        $game_system.rando = Rando.roll(Rando.settings)
        Rando.write_spoiler($game_system.rando)
        RandoMap.write_later($game_system.rando) if defined?(RandoMap)
      end
      Rando.apply_data
    end

    alias rando_extract_save_contents extract_save_contents
    def extract_save_contents(contents)
      rando_extract_save_contents(contents)
      Rando.apply_data
      Rando.repair_deadlines
    end
  end
end

class Game_Map
  alias rando_setup_events setup_events
  def setup_events
    Rando.prepare_map(@map, @map_id)
    rando_setup_events
  end
end

class Game_Interpreter
  def rando_key
    return nil if @event_id.nil? || @event_id <= 0 || @map_id != $game_map.map_id
    ev = $game_map.events[@event_id]
    return nil unless ev
    page = ev.rando_rpg_event.pages.index { |pg| pg.list.equal?(@list) }
    return nil unless page
    "#{@map_id}:#{@event_id}:#{page}:#{@index}"
  end

  # returns true when the pickup at this command was replaced
  def rando_grant
    r = Rando.data
    return false unless r && @params[1] == 0 && @params[2] == 0
    key = rando_key
    item = key && r[:place][key]
    return false unless item
    saved = @params
    @params = item[0] == 0 ? [item[1], 0, 0, item[2]] : [item[1], 0, 0, item[2], false]
    begin
      case item[0]
      when 0 then rando_command_126
      when 1 then rando_command_127
      when 2 then rando_command_128
      end
    ensure
      @params = saved
    end
    true
  end

  alias rando_command_126 command_126
  def command_126
    return true if rando_grant
    return true if @params[0] == Rando::BEAUTY_BOOK && @params[1] == 0 && Rando.beauty_away? &&
                   Rando::BEAUTY_BOOK_EVENTS.include?([@map_id, @event_id])
    rando_command_126
  end

  alias rando_command_127 command_127
  def command_127
    return true if rando_grant
    rando_command_127
  end

  alias rando_command_128 command_128
  def command_128
    return true if rando_grant
    ring = Rando.princess_ring(@params)
    return rando_command_128 unless ring
    saved = @params
    @params = saved.dup
    @params[0] = ring
    begin
      rando_command_128
    ensure
      @params = saved
    end
  end

  alias rando_command_301 command_301
  def command_301
    return rando_command_301 if $game_party.in_battle
    $game_temp.rando_scale = nil
    $game_temp.rando_slot = nil
    troop = @params[0] == 0 ? @params[1] : $game_variables[@params[1]]
    $game_temp.rando_boss = !Rando.enemy_row(troop % Rando::SLOT_FIGHT_BASE)
    r = Rando.data
    swap = r && @params[0] == 0 ? r[:swaps][@params[1]] : nil
    return rando_command_301 unless swap
    $game_temp.rando_scale = swap
    $game_temp.rando_slot = swap[6] ? nil : @params[1] % Rando::SLOT_FIGHT_BASE
    Rando::SECOND_PHASE_SWITCHES.each { |s| $game_switches[s] = false } if Rando::SECOND_PHASE_TROOPS.include?(swap[0])
    # a moved final boss gets the reset its own room gives it before the fight, so every phase plays
    (RandoData::PHASE_SWITCHES[swap[0]] || []).each { |s| $game_switches[s] = false }
    Rando.dress_battle(@params[1] % Rando::SLOT_FIGHT_BASE, swap[0])
    saved = @params
    @params = saved.dup
    @params[1] = swap[0]
    begin
      rando_command_301
    ensure
      @params = saved
    end
  end
end

class Game_Event
  def rando_rpg_event
    @event
  end
end

class Game_Player
  alias rando_make_encounter_troop_id make_encounter_troop_id
  def make_encounter_troop_id
    troop_id = rando_make_encounter_troop_id
    $game_temp.rando_scale = nil
    $game_temp.rando_slot = nil
    $game_temp.rando_boss = false
    r = Rando.data
    swap = r && r[:swaps][troop_id]
    return troop_id unless swap
    $game_temp.rando_scale = swap
    $game_temp.rando_slot = swap[6] ? nil : troop_id
    Rando.dress_battle(troop_id, swap[0])
    swap[0]
  end
end

class Game_Enemy
  alias rando_param_base param_base
  def param_base(param_id)
    value = rando_param_base(param_id)
    scale = Rando.fight_scale
    return value unless scale
    case param_id
    when 0 then [(value * scale[1]).to_i, 1].max
    when 2, 4 then [(value * scale[2]).to_i, 1].max
    when 3, 5 then [(value * scale[3]).to_i, 1].max
    when 6 then [(value * scale[4]).to_i, 1].max
    else value
    end
  end

  alias rando_gold gold
  def gold
    value = rando_gold
    scale = Rando.fight_scale
    scale ? (value * scale[5]).to_i : value
  end
end

class Scene_Shop
  alias rando_prepare prepare
  def prepare(goods, purchase_only)
    rando_prepare(Rando.shop_goods(goods), purchase_only)
  end
end

class Window_ItemSynthesisList
  alias rando_make_item_list make_item_list
  def make_item_list
    @rando_goods ||= @shop_goods
    @shop_goods = Rando.synthesis_goods(@rando_goods)
    rando_make_item_list
  end
end

class Game_Troop
  alias rando_make_drop_items make_drop_items
  def make_drop_items
    slot = $game_temp && $game_temp.rando_slot
    scale = $game_temp && $game_temp.rando_scale
    book = !slot && scale && scale[6] && Rando.brought_book(scale[0])
    return rando_make_drop_items + [$data_items[book]] if book
    return rando_make_drop_items unless slot
    Rando.slot_drops(slot, members[0] ? members[0].drop_item_rate : 1)
  end
end

class RPG::UsableItem::Damage
  alias rando_eval eval unless method_defined?(:rando_eval)
  def eval(a, b, v)
    value = rando_eval(a, b, v)
    scale = Rando.fight_scale
    return value unless scale && a.enemy?
    # skills with a flat damage number ignore the attack stat
    formula =~ /\A\s*\d+\s*\z/ ? value * scale[2] : value
  end
end

module BattleManager
  class << self
    alias rando_battle_end battle_end
    def battle_end(result)
      rando_battle_end(result)
      $game_temp.rando_scale = nil
      $game_temp.rando_slot = nil
      $game_temp.rando_boss = nil
      Rando.undress_battle
    end
  end
end

module Rando
  # Dorothy's training counts a win at these three fights, whoever fights there, in the order her line names them
  DOROTHY_PREY = [169, 167, 168]
  DOROTHY_PREY_LINE = /The Scarecrow, Tin Woodman and Lion/
  MESSAGE_WIDTH = 40

  def self.prey_name(troop)
    $data_troops[troop].members.map { |m| $data_enemies[m.enemy_id].name }.uniq.join(" & ")
  end

  # her own line with whoever fights at the three spots in place of the three names
  def self.dorothy_prey_lines(text)
    r = data
    return nil unless r && text =~ DOROTHY_PREY_LINE
    return nil if DOROTHY_PREY.all? { |t| !r[:swaps][t] || r[:swaps][t][0] == t }
    names = DOROTHY_PREY.map { |t| prey_name(r[:swaps][t] ? r[:swaps][t][0] : t) }
    # a name never breaks across lines, a group too long for one line breaks only after one of its ampersands,
    # and every piece carries the colour in case the message runs onto a second page
    words = []
    [names[0] + ",", names[1], "and", names[2]].each do |w|
      pieces = w.size > MESSAGE_WIDTH - 1 ? w.split(/(?<= &) /) : [w]
      pieces.each { |piece| words << "\\c[2]#{piece}\\c[0]" }
    end
    words[-1] += "." + text[/\.([^.]*)\z/, 1].to_s
    lines = [""]
    words.each do |w|
      wide = (lines[-1] + " " + w).gsub(/\\c\[\d+\]/, "").size
      lines << "" if !lines[-1].empty? && wide > MESSAGE_WIDTH - 1
      lines[-1] = lines[-1].empty? ? w : lines[-1] + " " + w
    end
    lines.map { |l| "　" + l }
  end
end

class Game_Message
  alias rando_add add
  def add(text)
    lines = Rando.dorothy_prey_lines(text.to_s)
    return rando_add(text) unless lines
    lines.each { |l| rando_add(l) }
  end
end

# title screen

class Window_TitleCommand
  # the game's own labels carry leading spaces, the new one lines up by copying them
  def rando_label
    Vocab::new_game[/\A[\s　]*/].to_s + "Randomizer Options"
  end

  alias rando_make_command_list make_command_list
  def make_command_list
    rando_make_command_list
    index = @list.index { |c| c[:symbol] == :continue } || 1
    item = { :name => rando_label, :symbol => :randomizer, :enabled => true, :ext => nil }
    @list.insert(index + 1, item)
  end

  alias rando_window_width window_width
  def window_width
    measure = Bitmap.new(1, 1)
    text = measure.text_size(rando_label).width
    measure.dispose
    [rando_window_width, text + 8 + standard_padding * 2 + 8].max
  end
end

class Scene_Title
  alias rando_create_command_window create_command_window
  def create_command_window
    rando_create_command_window
    @command_window.set_handler(:randomizer, method(:command_randomizer))
    rando_create_version
  end

  def rando_create_version
    @rando_version = Sprite.new
    @rando_version.bitmap = Bitmap.new(240, 24)
    @rando_version.bitmap.font.size = 18
    @rando_version.bitmap.draw_text(0, 0, 240, 24, "Randomizer v" + Rando::VERSION, 2)
    @rando_version.x = Graphics.width - 248
    @rando_version.y = Graphics.height - 28
    @rando_version.z = 200
  end

  alias rando_terminate terminate
  def terminate
    rando_terminate
    return unless @rando_version
    @rando_version.bitmap.dispose
    @rando_version.dispose
  end

  def command_randomizer
    close_command_window
    SceneManager.goto(Scene_RandoSetup)
  end
end

class Window_RandoOptions < Window_Command
  def initialize
    super((Graphics.width - window_width) / 2, 24)
    self.openness = 255
    activate
    select(0)
  end

  def window_width
    460
  end

  def make_command_list
    add_command("Seed", :seed)
    add_command("New random seed", :reroll)
    Rando::OPTIONS.each do |o|
      add_command(o[1], :option, Rando.option_live?(o[0], Rando.settings), o[0])
    end
    add_command("Done", :done)
  end

  # an option that hangs off another sits indented under it and grays out while it does nothing
  def draw_item(index)
    live = command_enabled?(index)
    change_color(normal_color, live)
    rect = item_rect_for_text(index)
    key = @list[index][:ext]
    if @list[index][:symbol] == :option && Rando::OPTION_PARENTS[key]
      rect.x += 20
      rect.width -= 20
    end
    draw_text(rect, command_name(index))
    case @list[index][:symbol]
    when :seed
      draw_text(rect, Rando.seed_text(Rando.settings[:seed]), 2)
    when :option
      on = Rando.settings[key]
      change_color(on ? power_up_color : power_down_color, live)
      draw_text(rect, on ? "ON" : "OFF", 2)
    end
  end

  # every row fits above the help box, the list scrolls when there are more
  def window_height
    [fitting_height(item_max), Graphics.height - 24 - fitting_height(Rando::HELP_LINES)].min
  end

  # the argument is true only on the first frame of a press, holding must not flip it back and forth
  def cursor_right(wrap = false)
    toggle_current if wrap
  end

  def cursor_left(wrap = false)
    toggle_current if wrap
  end

  def toggle_current
    return unless current_symbol == :option
    if current_item_enabled?
      call_handler(:option)
    else
      Sound.play_buzzer
    end
  end

  def description
    case current_symbol
    when :seed then "The same seed and options always make the same world. Press confirm to edit."
    when :reroll then "Picks a new seed."
    when :done then "Saves these settings. They apply to your next New Game. Saves keep their own world."
    else
      text = Rando::OPTIONS.find { |o| o[0] == current_ext }[2]
      current_item_enabled? ? text : "Needs " + Rando.option_needs(current_ext, Rando.settings) + " on. " + text
    end
  end
end

class Window_RandoSeed < Window_Base
  DIGITS = 8
  VK_TOP = 0x30
  VK_PAD = 0x60

  def initialize
    super((Graphics.width - 300) / 2, 170, 300, 96)
    self.openness = 0
    @key_state = Win32API.new("user32", "GetAsyncKeyState", "i", "i") rescue nil
    @held = {}
  end

  def start(seed)
    @text = Rando.seed_text(seed).split("")
    @pos = 0
    refresh
    open
  end

  def value
    @text.join.to_i
  end

  def update_input
    if Input.repeat?(:LEFT)
      @pos = (@pos - 1) % DIGITS
      moved
    elsif Input.repeat?(:RIGHT)
      @pos = (@pos + 1) % DIGITS
      moved
    elsif Input.repeat?(:UP)
      change_digit(1)
    elsif Input.repeat?(:DOWN)
      change_digit(-1)
    else
      typed = typed_digit
      if typed
        @text[@pos] = typed.to_s
        @pos = (@pos + 1) % DIGITS
        moved
      end
    end
  end

  def typed_digit
    return nil unless @key_state
    found = nil
    10.times do |d|
      down = @key_state.call(VK_TOP + d) & 0x8000 != 0 || @key_state.call(VK_PAD + d) & 0x8000 != 0
      found = d if down && !@held[d]
      @held[d] = down
    end
    found
  end

  def change_digit(by)
    @text[@pos] = ((@text[@pos].to_i + by) % 10).to_s
    moved
  end

  def moved
    Sound.play_cursor
    refresh
  end

  def refresh
    contents.clear
    draw_text(0, 0, contents.width, line_height, "Type or use the arrows", 1)
    cell = 24
    left = (contents.width - cell * DIGITS) / 2
    DIGITS.times do |i|
      change_color(i == @pos ? power_up_color : normal_color)
      draw_text(left + cell * i, line_height, cell, line_height, @text[i], 1)
    end
    change_color(normal_color)
    contents.fill_rect(left + cell * @pos + 2, line_height * 2 - 2, cell - 4, 2, normal_color)
  end
end

class Scene_RandoSetup < Scene_Base
  def start
    super
    @background = Sprite.new
    @background.bitmap = SceneManager.background_bitmap
    @background.color.set(16, 16, 16, 128)
    @list = Window_RandoOptions.new
    @list.set_handler(:seed, method(:edit_seed))
    @list.set_handler(:reroll, method(:reroll))
    @list.set_handler(:option, method(:toggle))
    @list.set_handler(:done, method(:finish))
    @list.set_handler(:cancel, method(:finish))
    @help = Window_Help.new(Rando::HELP_LINES)
    @help.y = Graphics.height - @help.height
    @seed = Window_RandoSeed.new
    @editing = false
  end

  def terminate
    super
    @background.dispose
  end

  def update
    super
    if @editing
      update_seed
    else
      @help.set_text(Rando.wrap(@list.description, Rando::HELP_WIDTH))
    end
  end

  def edit_seed
    @editing = true
    @seed.start(Rando.settings[:seed])
    @list.deactivate
    @help.set_text(Rando.wrap("Confirm to keep the new seed, cancel to go back.", Rando::HELP_WIDTH))
  end

  def update_seed
    return unless @seed.open?
    if Input.trigger?(:C)
      Sound.play_ok
      Rando.settings[:seed] = @seed.value
      end_seed
    elsif Input.trigger?(:B)
      Sound.play_cancel
      end_seed
    else
      @seed.update_input
    end
  end

  def end_seed
    @editing = false
    @seed.close
    @list.refresh
    @list.activate
  end

  def reroll
    Rando.settings[:seed] = Rando.fresh_seed
    @list.refresh
    @list.activate
  end

  def toggle
    key = @list.current_ext
    Rando.settings[key] = !Rando.settings[key]
    Sound.play_cursor
    @list.refresh
    @list.activate
  end

  def finish
    Rando.save_settings
    SceneManager.goto(Scene_Title)
  end
end
