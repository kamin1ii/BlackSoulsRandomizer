// The game writes state.js in this folder, loading it as a script works from a local file in OBS and in a browser
(function () {
  var POLL_MS = 400;
  var STALE_SECONDS = 6;
  var listeners = [];
  var sheets = {};
  var trims = {};
  var pending = false;

  window.RandoOverlay = {
    onState: function (fn) { listeners.push(fn); },
    clock: clock,
    drawSprite: drawSprite,
    drawAreaMap: drawAreaMap,
    staleSeconds: STALE_SECONDS
  };

  window.__randoState = function (state) {
    listeners.forEach(function (fn) { fn(state); });
  };

  function poll() {
    if (pending) return;
    pending = true;
    var tag = document.createElement("script");
    tag.src = "state.js?t=" + Date.now();
    tag.onload = tag.onerror = function () {
      pending = false;
      tag.remove();
    };
    document.head.appendChild(tag);
  }

  function pad(n) { return n < 10 ? "0" + n : String(n); }

  function clock(seconds) {
    var s = Math.max(0, Math.floor(seconds));
    var h = Math.floor(s / 3600);
    var m = Math.floor((s % 3600) / 60);
    return (h > 0 ? h + ":" + pad(m) : String(m)) + ":" + pad(s % 60);
  }

  // a $ sheet holds one character, any other sheet holds eight, the front facing row is drawn
  function drawSprite(canvas, who, step, maxHeight, grow) {
    var info = (window.RANDO_SPRITES || {})[who];
    if (!info) {
      canvas.width = canvas.height = 0;
      return;
    }
    var img = sheets[info.file];
    if (!img) {
      img = sheets[info.file] = new Image();
      img.onload = function () { drawSprite(canvas, who, step, maxHeight, grow); };
      img.src = "img/" + info.file;
    }
    if (!img.complete || !img.naturalWidth) return;
    var fw = img.naturalWidth / (info.big ? 3 : 12);
    var fh = img.naturalHeight / (info.big ? 4 : 8);
    var col = (info.big ? 0 : (info.index % 4) * 3) + [0, 1, 2, 1][step % 4];
    var row = info.big ? 0 : (info.index >= 4 ? 4 : 0);
    var ctx;
    if (grow) {
      // only the drawn pixels count, a sheet with empty space around the character still fills the card
      var t = trimOf(info, img, fw, fh, row, col - [0, 1, 2, 1][step % 4]);
      var room = canvas.parentNode.clientWidth || t[2] * grow;
      var z = Math.min(grow, maxHeight / t[3], room / t[2]);
      canvas.width = t[2];
      canvas.height = t[3];
      ctx = canvas.getContext("2d");
      ctx.imageSmoothingEnabled = false;
      ctx.drawImage(img, col * fw + t[0], row * fh + t[1], t[2], t[3], 0, 0, t[2], t[3]);
      canvas.style.width = t[2] * z + "px";
      canvas.style.height = t[3] * z + "px";
      return;
    }
    var zoom = Math.max(1, Math.floor(maxHeight / fh));
    canvas.width = fw * zoom;
    canvas.height = fh * zoom;
    ctx = canvas.getContext("2d");
    ctx.imageSmoothingEnabled = false;
    ctx.drawImage(img, col * fw, row * fh, fw, fh, 0, 0, canvas.width, canvas.height);
    canvas.style.width = canvas.style.height = "";
  }

  // the box around every pixel of the three walking frames, so the character does not shift between steps
  function trimOf(info, img, fw, fh, row, col0) {
    var key = info.file + ":" + row + ":" + col0;
    if (trims[key]) return trims[key];
    var box = [0, 0, fw, fh];
    try {
      var c = document.createElement("canvas");
      c.width = fw * 3;
      c.height = fh;
      var x = c.getContext("2d");
      x.drawImage(img, col0 * fw, row * fh, fw * 3, fh, 0, 0, fw * 3, fh);
      var d = x.getImageData(0, 0, fw * 3, fh).data;
      var x0 = fw, y0 = fh, x1 = -1, y1 = -1;
      for (var y = 0; y < fh; y++) {
        for (var i = 0; i < fw * 3; i++) {
          if (!d[(y * fw * 3 + i) * 4 + 3]) continue;
          var px = i % fw;
          if (px < x0) x0 = px;
          if (px > x1) x1 = px;
          if (y < y0) y0 = y;
          if (y > y1) y1 = y;
        }
      }
      if (x1 >= 0) box = [x0, y0, x1 - x0 + 1, y1 - y0 + 1];
    } catch (e) {
      // a browser that will not read the pixels of a local file draws the whole frame
    }
    trims[key] = box;
    return box;
  }

  // the areas you have been to as a little tree out of the Holy Forest, each exit of the Holy Forest points the
  // way it does on the game's own map, names keep the color of where the area normally is
  var SVG_NS = "http://www.w3.org/2000/svg";
  var SHORT = {
    "Forest of the Abandoned": "Abandoned Forest", "Dust Sea": "Sea of Trash", "Forest of Sabbath": "Sabbath",
    "Old Rotten Burg": "Old Burg", "Watched River": "River", "Red Hood's House": "Red Hood", "Behemoth Ranch": "Ranch",
    "Jacob's Disused Mine": "Mine", "Gothel's Tower": "Gothel", "Helsa Desert": "Desert", "Garden of Snow": "Snow Garden",
    "Alice's Library": "Library", "Graveyard Town Elixir": "Elixir", "Skeleton Maze": "Maze", "Abandoned Beach": "Beach",
    "Atlantica Shore": "Shore", "Hotel Poseidon": "Hotel", "Wilhelm Bridge": "Wilhelm", "Tainted Bog": "Bog", "Kun-Yan": "Ending D",
    "Rops' Smithy": "Smithy"
  };
  var AREA_COLOR = { "Holy Forest": "#ffffff", "Watched River": "#ff8fc4", "Red Hood's House": "#ff8fc4" };
  ["Lost Empire", "Fort Ivern", "Old Rotten Burg", "Rotten Burg", "Sewers", "Forest of Sabbath", "Forest of the Abandoned", "Dust Sea"]
    .forEach(function (n) { AREA_COLOR[n] = "#ff6b6b"; });
  ["Gothel's Tower", "Jacob's Disused Mine", "Behemoth Ranch", "Helsa Desert", "Garden of Snow", "Rabbit Hole", "Wonderland", "Alice's Library"]
    .forEach(function (n) { AREA_COLOR[n] = "#82a8ff"; });
  ["Rops' Smithy", "Secret Garden", "Wilhelm Bridge", "Graveyard Town Elixir", "Skeleton Maze", "Atlantica", "Hotel Poseidon", "Tainted Bog", "Kun-Yan",
   "Abandoned Beach", "Atlantica Shore"].forEach(function (n) { AREA_COLOR[n] = "#6fdc7f"; });
  var MERGED = { "Valley Checkpoint": "Jacob's Disused Mine", "Rotten Burg Locked Rooms": "Rotten Burg", "Elixir Locked House": "Graveyard Town Elixir",
                 "Atlantica Locked House": "Atlantica", "Hotel Poseidon Locked Room": "Hotel Poseidon" };
  var GATE = { invitation: "Invitation", princesses: "4 princesses", ivern: "Fort Ivern", drop: "drop" };
  var SIDE = { "Forest of the Abandoned": "N", "Behemoth Ranch": "E", "Rops' Smithy": "S" };

  function drawAreaMap(svg, map) {
    while (svg.firstChild) svg.removeChild(svg.firstChild);
    function el(name, attrs, parent) {
      var node = document.createElementNS(SVG_NS, name);
      for (var k in attrs) node.setAttribute(k, attrs[k]);
      (parent || svg).appendChild(node);
      return node;
    }
    function shown(n) { return MERGED[n] || n; }
    var edges = [];
    map.links.forEach(function (l) {
      var a = shown(l[0]), b = shown(l[1]);
      if (a === b || edges.some(function (e) { return (e.a === a && e.b === b) || (e.a === b && e.b === a); })) return;
      edges.push({ a: a, b: b, gate: l[2] });
    });
    var adj = {};
    edges.forEach(function (e) {
      (adj[e.a] = adj[e.a] || []).push(e.b);
      adj[e.b] = adj[e.b] || [];
      if (e.gate !== "drop") adj[e.b].push(e.a);
    });
    var side = { "Watched River": "W" };
    map.exits.forEach(function (x) { side[x[1]] = SIDE[x[0]]; });
    var parent = { "Holy Forest": null };
    var kids = { "Holy Forest": [] };
    var queue = ["Holy Forest"];
    while (queue.length) {
      var cur = queue.shift();
      var next = adj[cur] || [];
      if (cur === "Holy Forest") next = next.filter(function (n) { return side[n]; });
      next.forEach(function (n) {
        if (n in parent) return;
        parent[n] = cur;
        kids[n] = [];
        kids[cur].push(n);
        queue.push(n);
      });
    }
    function leaves(n) {
      var sum = 0;
      kids[n].forEach(function (c) { sum += leaves(c); });
      return Math.max(1, sum);
    }
    var size = {};
    Object.keys(parent).forEach(function (n) {
      var t = el("text", { "font-size": 13 });
      t.textContent = SHORT[n] || n;
      var b = t.getBBox();
      size[n] = [b.width + 10, 20];
      svg.removeChild(t);
    });
    var pos = { "Holy Forest": [0, 0] };
    var STEP = { N: [0, -1], S: [0, 1], E: [1, 0], W: [-1, 0] };
    kids["Holy Forest"].forEach(function (root) {
      var s = side[root];
      var wide = s === "E" || s === "W";
      var rows = {};
      (function layer(n, d) {
        (rows[d] = rows[d] || []).push(n);
        kids[n].forEach(function (c) { layer(c, d + 1); });
      })(root, 0);
      var along = {};
      var edge = wide ? size["Holy Forest"][0] / 2 + 18 : 26;
      Object.keys(rows).sort(function (p, q) { return p - q; }).forEach(function (d) {
        var big = 0;
        rows[d].forEach(function (n) { big = Math.max(big, wide ? size[n][0] : size[n][1]); });
        along[d] = edge + big / 2;
        edge += big + (wide ? 18 : 14);
      });
      var spread = wide ? 24 : 110;
      (function place(n, d, start) {
        var across = (start + leaves(n) / 2 - 0.5) * spread;
        pos[n] = [STEP[s][0] * along[d] + (STEP[s][0] ? 0 : across), STEP[s][1] * along[d] + (STEP[s][1] ? 0 : across)];
        var cursor = start;
        kids[n].forEach(function (c) {
          place(c, d + 1, cursor);
          cursor += leaves(c);
        });
      })(root, 0, -leaves(root) / 2 + 0.5);
    });
    // where a line toward a point leaves the box around a name
    function border(n, to) {
      var p = pos[n], dx = to[0] - p[0], dy = to[1] - p[1];
      if (!dx && !dy) return p;
      var k = Math.min(dx ? size[n][0] / 2 / Math.abs(dx) : 1e9, dy ? (size[n][1] / 2 + 2) / Math.abs(dy) : 1e9);
      return [p[0] + dx * k, p[1] + dy * k];
    }
    var lines = el("g", {});
    var names = el("g", {});
    edges.forEach(function (e) {
      if (!pos[e.a] || !pos[e.b]) return;
      var first = parent[e.b] === e.a || parent[e.a] === e.b;
      var pa = border(e.a, pos[e.b]), pb = border(e.b, pos[e.a]);
      el("line", { x1: pa[0], y1: pa[1], x2: pb[0], y2: pb[1], stroke: "rgba(255,255,255,0.7)",
                   "stroke-width": first ? 2 : 1.5, "stroke-dasharray": first ? "" : "4 3" }, lines);
      if (e.gate) {
        var t = el("text", { x: (pa[0] + pb[0]) / 2, y: (pa[1] + pb[1]) / 2 + 3, "font-size": 9,
                             fill: "#a8a8a8", "text-anchor": "middle", stroke: "rgba(0,0,0,0.55)", "stroke-width": 3, "paint-order": "stroke" }, names);
        t.textContent = GATE[e.gate];
      }
    });
    Object.keys(pos).forEach(function (n) {
      var p = pos[n];
      var here = shown(map.here || "") === n;
      if (here) el("rect", { x: p[0] - size[n][0] / 2, y: p[1] - 10, width: size[n][0], height: 20, fill: "none", stroke: "#ffffff", "stroke-width": 1.5 }, names);
      var t = el("text", { x: p[0], y: p[1] + 4.5, "font-size": 13, "font-weight": here ? 700 : 400, fill: AREA_COLOR[n] || "#ffffff",
                           "text-anchor": "middle", stroke: "rgba(0,0,0,0.55)", "stroke-width": 3, "paint-order": "stroke" }, names);
      t.textContent = SHORT[n] || n;
    });
    // the names stay at full size, a map bigger than the box shows the part around where you are now
    var box = svg.getBBox();
    var w = svg.clientWidth || 360, h = svg.clientHeight || 290;
    var focus = pos[shown(map.here || "")] || pos["Holy Forest"];
    function frame(start, length, span, centre) {
      if (length + 8 <= span) return start - (span - length) / 2;
      return Math.min(Math.max(centre - span / 2, start - 4), start + length + 4 - span);
    }
    svg.setAttribute("viewBox", frame(box.x, box.width, w, focus[0]) + " " + frame(box.y, box.height, h, focus[1]) + " " + w + " " + h);
    svg.setAttribute("preserveAspectRatio", "xMidYMid meet");
  }

  poll();
  setInterval(poll, POLL_MS);
})();
