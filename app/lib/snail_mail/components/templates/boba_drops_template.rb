#                       __
#                     _/  \__,
#        /\          / o     >~~~~  *fwoosh*
#       /  \    _.--'  ____-'
#      / /\ \  /      /
#     / /  \ \/  /\  /____
#    /_/    \___/  \______\__
#          /_/  \_\     `--._>
#
#   HERE THERE BE DRAGONS
#
#   this template is a one-time experiment and NOT a pattern to copy. it
#   generates its own background art at render time: procedural waves, a
#   distance field from the layout, a rasterizer and a hand-rolled bayer
#   dither, all inside the template. no other template
#   does this and none should. if you're building a new label (human or
#   agent), start from dino_waving_template.rb instead.

module SnailMail
  module Components
    module Templates
      class BobaDropsTemplate < TemplateBase
        def self.template_name = "Boba Drops"

        def self.show_on_single? = true

        WIDTH = 432
        HEIGHT = 288
        DPI = 203
        PX = DPI / 72.0
        CANVAS_W = (WIDTH * PX).round
        CANVAS_H = (HEIGHT * PX).round

        FADE_NEAR = 7.0
        FADE_FAR = 34.0
        STRIPE = 6.0
        STRIPE_PITCH = 12.0
        INK = 1 - 0xBD / 255.0
        EDGE_CORE = 0.6
        EDGE_MIN = 0.25
        SEGMENT_STEP = 3
        WIGGLE = 6.0
        WIGGLE_WAVELENGTH = 105.0..150.0
        ITEM_GAP = 5

        BAYER = [
          0, 32, 8, 40, 2, 34, 10, 42, 48, 16, 56, 24, 50, 18, 58, 26,
          12, 44, 4, 36, 14, 46, 6, 38, 60, 28, 52, 20, 62, 30, 54, 22,
          3, 35, 11, 43, 1, 33, 9, 41, 51, 19, 59, 27, 49, 17, 57, 25,
          15, 47, 7, 39, 13, 45, 5, 37, 63, 31, 55, 23, 61, 29, 53, 21
        ].map { ((_1 + 0.5) / 64 * 255).round }.freeze

        SWEEPS = [
          [ [ [ -40, 170 ], [ 50, 70 ], [ 190, 35 ], [ 320, 45 ], [ 395, 110 ], [ 440, 230 ] ], (-4..4) ],
          [ [ [ 120, 330 ], [ 175, 250 ], [ 250, 210 ], [ 330, 195 ], [ 470, 205 ] ], (-4..4) ]
        ].freeze

        ART = { at: [ 324, 205 ], width: 106 }.freeze
        ART_HEIGHT = ART[:width] * 152.0 / 216

        DANGER_ZONES = [
          [ 210, 232, 310, 288 ],
          [ 296, 196, 432, 288 ],
          [ 88, 95, 324, 166 ],
          [ 234, 0, 432, 34 ],
          [ 0, 0, 72, 160 ],
          [ ART[:at][0], ART[:at][1] - ART_HEIGHT, ART[:at][0] + ART[:width], ART[:at][1] ]
        ].freeze

        SPARKLES = { 1 => [ 138, 210 ], 2 => [ 94, 78 ], 3 => [ 103, 124 ], 4 => [ 137, 185 ], 5 => [ 73, 60 ], 6 => [ 81, 96 ] }.freeze
        SPARKLE_SCALE = 0.136

        def view_template
          image(StringIO.new(waves_png), at: [ 0, HEIGHT ], width: WIDTH, height: HEIGHT)
          draw_foreground
          r = rng("pearls")
          placed = []
          draw_sparkles(r, placed)
          draw_pearls(r, placed)
        end

        private

        def register_fonts
          super
          font_families.update("fraunces" => { normal: font_path("fraunces italic.ttf"), bold: font_path("fraunces semibold italic.ttf") })
        end

        def draw_foreground
          image(image_path("boba/nudge.png"), **ART)

          render_return_address(10, 278, 260, 70, size: 10)

          font("fraunces") do
            text_box(
              flavor_line,
              at: [ 10, 238 ],
              width: 200,
              height: 16,
              size: 11,
              inline_format: true,
              overflow: :shrink_to_fit,
              min_font_size: 6
            )
          end

          render_destination_address(
            88,
            166,
            236,
            71,
            size: 16, valign: :bottom, align: :left
          )

          render_imb(240, 24, 183)
          render_qr_code(5, 65, 60)
          render_letter_id(10, 19, 10)
          render_postage
        end

        def flavor = @flavor ||= Faker::Drink.boba(random: rng("flavor"))

        def flavor_line = "have #{flavor.match?(/\A[aeiou]/i) ? "an" : "a"} <b>#{flavor}</b> with friends"

        def rng(salt) = Random.new(Digest::SHA256.hexdigest("#{letter.public_id}/#{salt}").to_i(16))

        def keep_out = @keep_out ||= DANGER_ZONES + [ return_address_box, flavor_box ]

        def return_address_box
          ret = letter.return_address
          lines = [ letter.return_address_name_line, ret&.line_1, ret&.line_2, "#{ret&.city}, #{ret&.state} #{ret&.postal_code}" ].compact_blank
          w = 0
          font("arial") { w = lines.map { width_of(_1.to_s, size: 10) }.max.to_f }
          [ 10, 278 - lines.size * 11.5, 10 + w, 278 ]
        end

        def flavor_box
          w = 0
          font("fraunces") { w = width_of(flavor_line, size: 11, inline_format: true) }
          [ 10, 224, 10 + w, 238 ]
        end

        def distance(x, y) = keep_out.map { |x0, y0, x1, y1| Math.hypot(x - x.clamp(x0, x1), y - y.clamp(y0, y1)) }.min

        def fade(x, y)
          t = ((distance(x, y) - FADE_NEAR) / (FADE_FAR - FADE_NEAR)).clamp(0.0, 1.0)
          t * t * (3 - 2 * t)
        end

        def stripes
          @stripes ||= begin
            r = rng("waves")
            SWEEPS.flat_map { |controls, offsets| sweep(controls, offsets, r) }
          end
        end

        def sweep(controls, offsets, r)
          spine = catmull_rom(controls.map { |x, y| [ x + r.rand(-12.0..12.0), y + r.rand(-12.0..12.0) ] })
          normals = normals_of(spine)
          arc = arc_lengths(spine)
          freq = 2 * Math::PI / r.rand(WIGGLE_WAVELENGTH)
          phase = r.rand * Math::PI * 2
          offsets.map do |k|
            spine.each_index.map do |i|
              d = k * STRIPE_PITCH + WIGGLE * Math.sin(freq * arc[i] + phase)
              x = spine[i][0] + normals[i][0] * d
              y = spine[i][1] + normals[i][1] * d
              [ x, y, fade(x, y) ]
            end
          end
        end

        def catmull_rom(points)
          padded = [ points.first, *points, points.last ]
          padded.each_cons(4).flat_map do |p0, p1, p2, p3|
            steps = (Math.hypot(p2[0] - p1[0], p2[1] - p1[1]) / 1.5).ceil
            (0...steps).map do |s|
              t = s.to_f / steps
              [ 0, 1 ].map do |d|
                0.5 * ((2 * p1[d]) + (-p0[d] + p2[d]) * t + (2 * p0[d] - 5 * p1[d] + 4 * p2[d] - p3[d]) * t**2 + (-p0[d] + 3 * p1[d] - 3 * p2[d] + p3[d]) * t**3)
              end
            end
          end
        end

        def normals_of(spine)
          spine.each_index.map do |i|
            (ax, ay), (bx, by) = spine[[ i - 1, 0 ].max], spine[[ i + 1, spine.size - 1 ].min]
            len = Math.hypot(bx - ax, by - ay)
            [ -(by - ay) / len, (bx - ax) / len ]
          end
        end

        def arc_lengths(spine) = spine.each_cons(2).inject([ 0.0 ]) { |acc, ((ax, ay), (bx, by))| acc << acc.last + Math.hypot(bx - ax, by - ay) }

        def waves_png = dither(coverage).to_blob(color_mode: ChunkyPNG::COLOR_GRAYSCALE, bit_depth: 1)

        def coverage
          buf = "\0".b * (CANVAS_W * CANVAS_H)
          stripes.each do |pts|
            pts.each_slice(SEGMENT_STEP).map(&:first).push(pts.last).each_cons(2) { |a, b| stamp(buf, a, b) unless a[2].zero? && b[2].zero? }
          end
          buf
        end

        def stamp(buf, (ax, ay, ai), (bx, by, bi))
          ax *= PX
          bx *= PX
          ay = (HEIGHT - ay) * PX
          by = (HEIGHT - by) * PX
          half = STRIPE / 2 * PX
          half2 = half * half
          dx = bx - ax
          dy = by - ay
          len2 = dx * dx + dy * dy
          x0 = ([ ax, bx ].min - half).floor.clamp(0, CANVAS_W - 1)
          x1 = ([ ax, bx ].max + half).ceil.clamp(0, CANVAS_W - 1)
          y0 = ([ ay, by ].min - half).floor.clamp(0, CANVAS_H - 1)
          y1 = ([ ay, by ].max + half).ceil.clamp(0, CANVAS_H - 1)
          (y0..y1).each do |py|
            row = py * CANVAS_W
            (x0..x1).each do |px|
              t = len2.zero? ? 0.0 : (((px - ax) * dx + (py - ay) * dy) / len2).clamp(0.0, 1.0)
              ex = px - ax - t * dx
              ey = py - ay - t * dy
              d2 = ex * ex + ey * ey
              next if d2 >= half2
              v = (255 * INK * (ai + (bi - ai) * t) * edge(Math.sqrt(d2) / half)).round
              buf.setbyte(row + px, v) if v > buf.getbyte(row + px)
            end
          end
        end

        def edge(d) = d <= EDGE_CORE ? 1.0 : 1 - (1 - EDGE_MIN) * (d - EDGE_CORE) / (1 - EDGE_CORE)

        def dither(buf)
          pixels = Array.new(CANVAS_W * CANVAS_H) do |i|
            y, x = i.divmod(CANVAS_W)
            buf.getbyte(i) > BAYER[(y & 7) * 8 + (x & 7)] ? ChunkyPNG::Color::BLACK : ChunkyPNG::Color::WHITE
          end
          ChunkyPNG::Image.new(CANVAS_W, CANVAS_H, pixels)
        end

        def find_spot(r, placed, size)
          200.times do
            x = r.rand(ITEM_GAP + size..WIDTH - ITEM_GAP - size)
            y = r.rand(ITEM_GAP + size..HEIGHT - ITEM_GAP - size)
            next if distance(x, y) < size + ITEM_GAP + 4
            next if placed.any? { |px, py, ps| Math.hypot(px - x, py - y) < ps + size + 14 }
            placed << [ x, y, size ]
            return [ x, y ]
          end
          nil
        end

        def draw_sparkles(r, placed)
          r.rand(4..6).times do
            n, (w, h) = SPARKLES.to_a.sample(random: r)
            scale = SPARKLE_SCALE * r.rand(0.8..1.15)
            x, y = find_spot(r, placed, [ w, h ].max * scale / 2)
            next unless x
            image(image_path("boba/sparkle-#{n}.png"), at: [ x - w * scale / 2, y + h * scale / 2 ], width: w * scale)
          end
        end

        def draw_pearls(r, placed)
          r.rand(6..9).times do
            size = r.rand(3.5..6.0)
            x, y = find_spot(r, placed, size + 2)
            draw_pearl(x, y, size) if x
          end
        end

        def draw_pearl(x, y, size)
          fill_color "FFFFFF"
          fill_circle [ x, y ], size + 2
          fill_color "000000"
          fill_circle [ x, y ], size
          fill_color "FFFFFF"
          fill_circle [ x - size * 0.39, y + size * 0.43 ], size * 0.18
          fill_circle [ x - size * 0.16, y + size * 0.12 ], size * 0.1
          fill_color "000000"
        end
      end
    end
  end
end
