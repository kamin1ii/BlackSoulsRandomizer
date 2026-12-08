# Draws the whole area map of a world with shuffled area entrances into Randomizer/map.png when a new game starts.
# A new game overwrites it and a world without shuffled entrances removes it, so only the current map is there.
# Lines go straight into a pixel buffer, names are drawn with the game's own Bitmap text and copied in,
# then the buffer is written as a PNG with Zlib, so nothing outside the game is needed.
module RandoMap
  FILE = Rando::DIR + "/map.png"
  FONTS = ["Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman"]
  SIZE = 26
  LABEL = {
    "Forest of the Abandoned" => "Forest of Abandoned", "Dust Sea" => "Sea of Trash", "Watched River" => "Observed River",
    "Wilhelm Bridge" => "Great Wilhelm Bridge", "Atlantica" => "Underwater City|Atlantica", "Kun-Yan" => "Ending D Dungeon",
    "Graveyard Town Elixir" => "Graveyard Town|Elixir", "Jacob's Disused Mine" => "Jacob's Disused|Mine",
    "Atlantica Shore" => "Beach after|the Invitation", "Red Hood's House" => "Red Hood's|House"
  }
  NORTH = [226, 30, 30]
  WEST = [160, 20, 60]
  EAST = [20, 30, 235]
  SOUTH = [12, 120, 22]
  HOME = [40, 40, 40]
  GREY = [110, 110, 110]
  BLACK = [0, 0, 0]
  WHITE = [255, 255, 255]
  COLOR = { "Holy Forest" => HOME, "Red Hood's House" => WEST, "Watched River" => WEST }
  ["Lost Empire", "Fort Ivern", "Old Rotten Burg", "Rotten Burg", "Sewers", "Forest of Sabbath", "Forest of the Abandoned",
   "Dust Sea"].each { |n| COLOR[n] = NORTH }
  ["Gothel's Tower", "Jacob's Disused Mine", "Behemoth Ranch", "Helsa Desert", "Garden of Snow", "Rabbit Hole", "Wonderland",
   "Alice's Library"].each { |n| COLOR[n] = EAST }
  ["Rops' Smithy", "Secret Garden", "Wilhelm Bridge", "Graveyard Town Elixir", "Skeleton Maze", "Atlantica", "Hotel Poseidon", "Tainted Bog",
   "Kun-Yan", "Abandoned Beach", "Atlantica Shore"].each { |n| COLOR[n] = SOUTH }
  # small rooms drawn as part of the area around them
  MERGED = {
    "Valley Checkpoint" => "Jacob's Disused Mine", "Rotten Burg Locked Rooms" => "Rotten Burg",
    "Elixir Locked House" => "Graveyard Town Elixir", "Atlantica Locked House" => "Atlantica",
    "Hotel Poseidon Locked Room" => "Hotel Poseidon"
  }
  RULE = { "invitation" => "Invitation", "princesses" => "all 4 princesses", "ivern" => "after Fort Ivern", "drop" => "drop" }
  # which way each Holy Forest exit points, by the area it normally leads to
  HEADING = { "Forest of the Abandoned" => :n, "Behemoth Ranch" => :e, "Rops' Smithy" => :s }

  def self.write(r)
    unless r && r[:doors]
      File.delete(FILE) if File.exist?(FILE)
      return
    end
    Dir.mkdir(Rando::DIR) unless File.directory?(Rando::DIR)
    data = render(Rando.map_graph(r), Rando.seed_text(r[:seed]))
    File.open(FILE, "wb") { |f| f.write(data) }
  rescue StandardError
    nil
  end

  # drawing the picture takes a moment in the game's Ruby, so a new game starts at once and the picture is drawn a
  # few milliseconds each frame while you play
  def self.write_later(r)
    @job_done = false
    @job = Fiber.new do
      @in_job = true
      write(r)
      @in_job = false
      @job_done = true
    end
  end

  def self.step
    return unless @job
    started = Time.now
    while @job && Time.now - started < 0.004
      @job.resume
      @job = nil if @job_done
    end
  end

  # lets the game draw a frame between two names when the picture is being drawn in the background
  def self.pause
    Fiber.yield if @in_job
  end

  def self.label(n)
    (LABEL[n] || n).split("|")
  end

  # links between drawn areas, a link inside one merged area disappears
  def self.edges(graph)
    out = []
    graph[:links].each do |a, b, rule|
      a = MERGED[a] || a
      b = MERGED[b] || b
      next if a == b || out.any? { |x| [x[0], x[1]] == [a, b] || [x[0], x[1]] == [b, a] }
      out << [a, b, rule]
    end
    out
  end

  def self.render(graph, seed)
    @rng = Random.new(seed.to_i)
    links = edges(graph)
    adj = Hash.new { |h, k| h[k] = [] }
    links.each do |a, b, rule|
      adj[a] << b
      adj[b] << a unless rule == "drop"
    end
    heading = { "Watched River" => :w }
    graph[:exits].each { |normal, now| heading[now] = HEADING[normal] }
    parent, children = tree(adj, heading)
    sizes = {}
    parent.keys.each { |n| sizes[n] = measure(n) }
    pos = layout(children, heading, sizes)
    draw(pos, sizes, parent, links, seed)
  end

  # first way in from the Holy Forest, each area keeps the branch it was reached from
  def self.tree(adj, heading)
    parent = { "Holy Forest" => nil }
    children = { "Holy Forest" => [] }
    queue = ["Holy Forest"]
    until queue.empty?
      cur = queue.shift
      kids = adj[cur]
      if cur == "Holy Forest"
        kids = kids.select { |n| heading[n] }.sort_by { |n| [:n, :e, :s, :w].index(heading[n]) }
      end
      kids.each do |n|
        next if parent.key?(n)
        parent[n] = cur
        children[n] = []
        children[cur] << n
        queue << n
      end
    end
    [parent, children]
  end

  def self.font(size, color)
    f = Font.new(FONTS, size)
    f.color = Color.new(color[0], color[1], color[2])
    f.bold = false
    f.italic = false
    f.shadow = false
    f.outline = false if f.respond_to?(:outline=)
    f
  end

  def self.measure(n)
    probe = Bitmap.new(8, 8)
    probe.font = font(SIZE, BLACK)
    lines = label(n)
    width = lines.map { |l| probe.text_size(l).width }.max
    probe.dispose
    [width + 20, lines.size * (SIZE + 4) + 12]
  end

  def self.leaves(n, children)
    [children[n].inject(0) { |sum, c| sum + leaves(c, children) }, 1].max
  end

  def self.layers(n, depth, children, out)
    (out[depth] ||= []) << n
    children[n].each { |c| layers(c, depth + 1, children, out) }
    out
  end

  def self.layout(children, heading, sizes)
    pos = { "Holy Forest" => [0, 0] }
    home = sizes["Holy Forest"]
    children["Holy Forest"].each do |root|
      side = heading[root]
      wide = side == :e || side == :w
      rows = layers(root, 0, children, {})
      along = {}
      edge = wide ? home[0] / 2 + 90 : home[1] / 2 + 70
      rows.keys.sort.each do |d|
        biggest = rows[d].map { |n| wide ? sizes[n][0] : sizes[n][1] }.max
        along[d] = edge + biggest / 2
        edge += biggest + (wide ? 90 : 56)
      end
      spread = wide ? 96 : 270
      dx = { :n => 0, :s => 0, :e => 1, :w => -1 }[side]
      dy = { :n => -1, :s => 1, :e => 0, :w => 0 }[side]
      place = lambda do |n, depth, start|
        across = (start + leaves(n, children) / 2.0 - 0.5) * spread
        pos[n] = [dx * along[depth] + (dx == 0 ? across : 0), dy * along[depth] + (dy == 0 ? across : 0)]
        cursor = start
        children[n].sort_by { |c| -leaves(c, children) }.each do |c|
          place.call(c, depth + 1, cursor)
          cursor += leaves(c, children)
        end
      end
      place.call(root, 0, -leaves(root, children) / 2.0 + 0.5)
    end
    pos
  end

  def self.draw(pos, sizes, parent, links, seed)
    xs = pos.map { |n, p| [p[0] - sizes[n][0] / 2, p[0] + sizes[n][0] / 2] }.flatten
    ys = pos.map { |n, p| [p[1] - sizes[n][1] / 2, p[1] + sizes[n][1] / 2] }.flatten
    left = xs.min - 60
    top = ys.min - 150
    @w = (xs.max - left + 60).to_i
    @h = (ys.max - top + 120).to_i
    @data = [255].pack("C") * (@w * @h * 3)
    at = {}
    pos.each { |n, p| at[n] = [p[0] - left, p[1] - top] }
    boxes = {}
    at.each { |n, p| boxes[n] = [p[0] - sizes[n][0] / 2.0, p[1] - sizes[n][1] / 2.0, p[0] + sizes[n][0] / 2.0, p[1] + sizes[n][1] / 2.0] }
    notes = []
    links.each do |a, b, rule|
      next unless at[a] && at[b]
      tree = parent[b] == a || parent[a] == b
      pa = border(boxes[a], at[b])
      pb = border(boxes[b], at[a])
      sketch(pa, pb, tree ? 5 : 3, !tree, tree ? BLACK : GREY)
      arrow(pa, pb) if rule == "drop"
      notes << [RULE[rule], (pa[0] + pb[0]) / 2, (pa[1] + pb[1]) / 2] if rule
      pause
    end
    at.each do |n, p|
      b = boxes[n]
      if n == "Holy Forest"
        cloud(b)
      else
        rect(b[0] + 2, b[1] + 2, b[2] - b[0] - 4, b[3] - b[1] - 4, WHITE)
        bracket(b)
      end
      lines = label(n)
      lines.each_with_index do |line, i|
        y = p[1] - (lines.size - 1) * (SIZE + 4) / 2.0 + i * (SIZE + 4)
        text(line, p[0], y, SIZE, COLOR[n] || BLACK)
      end
    end
    notes.each do |words, x, y|
      tw = words.size * 9 + 12
      rect(x - tw / 2, y - 12, tw, 24, WHITE)
      text(words, x, y, 18, GREY)
    end
    text("Map", 90, 60, 72, BLACK)
    text("Seed " + seed + "  version " + Rando::VERSION, 330, 72, 18, GREY, false)
    ["Names keep the color of where the area normally is",
     "Solid lines are the first way in from the Holy Forest, dashed lines are other ways between areas"].each_with_index do |line, i|
      text(line, 30, @h - 70 + i * 26, 18, GREY, false)
    end
    png
  end

  # where the line from the middle of a box toward a point leaves the box
  def self.border(b, toward)
    cx = (b[0] + b[2]) / 2.0
    cy = (b[1] + b[3]) / 2.0
    dx = toward[0] - cx
    dy = toward[1] - cy
    return [cx, cy] if dx == 0 && dy == 0
    sx = dx == 0 ? 1e9 : (b[2] - b[0]) / 2.0 / dx.abs
    sy = dy == 0 ? 1e9 : (b[3] - b[1]) / 2.0 / dy.abs
    s = [sx, sy].min
    [cx + dx * s, cy + dy * s]
  end

  # a slightly wobbly line like the hand drawn map, dashed for the ways that are not the first way in
  def self.sketch(a, b, width, dashed, color)
    length = Math.hypot(b[0] - a[0], b[1] - a[1])
    return if length < 1
    steps = [2, (length / 50).to_i].max
    nx = -(b[1] - a[1]) / length
    ny = (b[0] - a[0]) / length
    points = (0..steps).map do |i|
      f = i.to_f / steps
      j = (i == 0 || i == steps) ? 0 : @rng.rand * 4 - 2
      [a[0] + (b[0] - a[0]) * f + nx * j, a[1] + (b[1] - a[1]) * f + ny * j]
    end
    travelled = 0.0
    points.each_cons(2) do |p, q|
      seg = Math.hypot(q[0] - p[0], q[1] - p[1])
      (0..seg.ceil).each do |k|
        on = !dashed || ((travelled + k) % 24) < 13
        dot(p[0] + (q[0] - p[0]) * k / seg, p[1] + (q[1] - p[1]) * k / seg, width, color) if on
      end
      travelled += seg
    end
  end

  def self.arrow(a, b)
    angle = Math.atan2(b[1] - a[1], b[0] - a[0])
    [-0.5, 0.5].each do |turn|
      tip = [b[0] - 22 * Math.cos(angle + turn), b[1] - 22 * Math.sin(angle + turn)]
      sketch(tip, b, 5, false, BLACK)
    end
  end

  def self.cloud(b)
    cx = (b[0] + b[2]) / 2.0
    cy = (b[1] + b[3]) / 2.0
    14.times do |k|
      angle = k / 14.0 * 2 * Math::PI
      ellipse(cx + Math.cos(angle) * (b[2] - b[0]) / 2, cy + Math.sin(angle) * (b[3] - b[1]) / 1.6, 22, 18)
    end
    rect(b[0] + 8, b[1] + 6, b[2] - b[0] - 16, b[3] - b[1] - 12, WHITE)
  end

  def self.ellipse(cx, cy, rx, ry)
    (cy - ry).to_i.upto((cy + ry).to_i) do |y|
      half = rx * Math.sqrt([1 - ((y - cy) / ry.to_f)**2, 0].max)
      (cx - half).to_i.upto((cx + half).to_i) { |x| set(x, y, WHITE) }
    end
    steps = 60
    steps.times do |k|
      angle = k * 2 * Math::PI / steps
      dot(cx + rx * Math.cos(angle), cy + ry * Math.sin(angle), 3, BLACK)
    end
  end

  def self.bracket(b)
    low = b[3] + @rng.rand * 3 - 1.5
    sketch([b[0], b[3] - 10], [b[0], b[3]], 4, false, BLACK)
    sketch([b[0], b[3]], [b[2], low], 4, false, BLACK)
    sketch([b[2], low - 10], [b[2], low], 4, false, BLACK)
  end

  def self.dot(x, y, width, color)
    half = width / 2.0
    (y - half).round.upto((y + half).round - 1) do |py|
      (x - half).round.upto((x + half).round - 1) { |px| set(px, py, color) }
    end
  end

  def self.rect(x, y, w, h, color)
    y.round.upto((y + h).round - 1) do |py|
      x.round.upto((x + w).round - 1) { |px| set(px, py, color) }
    end
  end

  def self.set(x, y, color)
    return if x < 0 || y < 0 || x >= @w || y >= @h
    i = (y * @w + x) * 3
    @data.setbyte(i, color[0])
    @data.setbyte(i + 1, color[1])
    @data.setbyte(i + 2, color[2])
  end

  def self.blend(x, y, color, alpha)
    return if x < 0 || y < 0 || x >= @w || y >= @h || alpha <= 0
    i = (y * @w + x) * 3
    3.times do |c|
      old = @data.getbyte(i + c)
      @data.setbyte(i + c, (old + (color[c] - old) * alpha / 255.0).round)
    end
  end

  # the game draws the words, their pixels are blended into the picture
  def self.text(words, x, y, size, color, centred = true)
    probe = Bitmap.new(8, 8)
    probe.font = font(size, color)
    width = probe.text_size(words).width + 8
    probe.dispose
    height = size + 10
    bitmap = Bitmap.new(width, height)
    bitmap.font = font(size, color)
    bitmap.draw_text(0, 0, width, height, words, 1)
    left = (centred ? x - width / 2.0 : x).round
    top = (y - height / 2.0).round
    height.times do |by|
      width.times do |bx|
        pixel = bitmap.get_pixel(bx, by)
        blend(left + bx, top + by, color, pixel.alpha) if pixel.alpha > 0
      end
    end
    bitmap.dispose
    pause
  end

  def self.chunk(type, body)
    [body.bytesize].pack("N") + type + body + [Zlib.crc32(type + body)].pack("N")
  end

  def self.png
    rows = [].pack("C*")
    row_bytes = @w * 3
    filter = [0].pack("C")
    @h.times { |y| rows << filter << @data[y * row_bytes, row_bytes] }
    out = [137, 80, 78, 71, 13, 10, 26, 10].pack("C*")
    out << chunk("IHDR", [@w, @h, 8, 2, 0, 0, 0].pack("NNCCCCC"))
    out << chunk("IDAT", Zlib::Deflate.deflate(rows))
    out << chunk("IEND", "")
    @data = nil
    out
  end
end

class Scene_Map
  alias rando_map_update update
  def update
    rando_map_update
    RandoMap.step
  end
end
