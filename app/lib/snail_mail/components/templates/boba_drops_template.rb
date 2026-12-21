require "open3"

module SnailMail
  module Components
    module Templates
      class BobaDropsTemplate < TemplateBase
        def self.template_name = "Boba Drops"

        def self.show_on_single? = true

        def self.magick = @magick ||= system("magick", "-version", out: File::NULL, err: File::NULL) ? "magick" : "convert"

        WIDTH = 432
        HEIGHT = 288
        FIELD_SCALE = 1
        FADE_NEAR = 7.0
        FADE_FAR = 34.0
        FADE_LEVELS = 32
        DITHER_DPI = 203
        STRIPE = 6.0
        STRIPE_PITCH = 12.0
        STRIPE_GREY = 0xBD
        WIGGLE = 6.0
        WIGGLE_WAVELENGTH = 105.0..150.0
        EDGE_PROFILE = [ [ 1.0, 0.25 ], [ 0.87, 0.55 ], [ 0.74, 0.82 ], [ 0.6, 1.0 ] ].freeze
        ITEM_GAP = 5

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
          case options[:boba_layer]
          when :mask
            draw_foreground
            draw_danger_zones
          when :waves
            draw_waves
          else
            image(waves_png, at: [ 0, HEIGHT ], width: WIDTH, height: HEIGHT)
            draw_foreground
            draw_pearls_and_sparkles
          end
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

        def draw_danger_zones
          fill_color "000000"
          DANGER_ZONES.each { |x0, y0, x1, y1| fill_rectangle [ x0, y1 ], x1 - x0, y1 - y0 }
        end

        def flavor = @flavor ||= Faker::Drink.boba(random: rng("flavor"))

        def flavor_line = "have #{flavor.match?(/\A[aeiou]/i) ? "an" : "a"} <b>#{flavor}</b> with friends"

        def rng(salt) = Random.new(Digest::SHA256.hexdigest("#{letter.public_id}/#{salt}").to_i(16))

        def layer_png(layer, dpi)
          Dir.mktmpdir do |dir|
            pdf = SnailMail::PhlexService.generate_label(letter, options.merge(template: self.class.template_name, boba_layer: layer, boba_field: (layer == :waves ? field : nil), preview_mode: false))
            File.binwrite("#{dir}/#{layer}.pdf", pdf.render)
            system("gs", "-q", "-dSAFER", "-dBATCH", "-dNOPAUSE", "-sDEVICE=pnggray", "-r#{dpi}", "-o", "#{dir}/#{layer}.png", "#{dir}/#{layer}.pdf", exception: true)
            yield "#{dir}/#{layer}.png"
          end
        end

        def magick(*args)
          out, status = Open3.capture2(self.class.magick, *args, binmode: true)
          raise "#{self.class.magick} failed" unless status.success?
          out
        end

        def field
          @field ||= options[:boba_field] || layer_png(:mask, 72 * FIELD_SCALE) do |png|
            magick(png, "-threshold", "90%", "-morphology", "Distance", "Euclidean:4,1", "-depth", "16", "-endian", "LSB", "gray:-").unpack("v*")
          end
        end

        def waves_png
          layer_png(:waves, DITHER_DPI) do |png|
            StringIO.new(magick(png, "-ordered-dither", "o8x8", "-transparent", "white", "png:-"))
          end
        end

        def distance(x, y)
          col = (x * FIELD_SCALE).round.clamp(0, WIDTH * FIELD_SCALE - 1)
          row = ((HEIGHT - y) * FIELD_SCALE).round.clamp(0, HEIGHT * FIELD_SCALE - 1)
          field[row * WIDTH * FIELD_SCALE + col].to_f / FIELD_SCALE
        end

        def fade(x, y)
          t = ((distance(x, y) - FADE_NEAR) / (FADE_FAR - FADE_NEAR)).clamp(0.0, 1.0)
          t * t * (3 - 2 * t)
        end

        def draw_waves
          r = rng("waves")
          cap_style :butt
          join_style :round
          SWEEPS.each do |controls, offsets|
            spine = catmull_rom(controls.map { |x, y| [ x + r.rand(-12.0..12.0), y + r.rand(-12.0..12.0) ] })
            normals = spine.each_index.map do |i|
              (ax, ay), (bx, by) = spine[[ i - 1, 0 ].max], spine[[ i + 1, spine.size - 1 ].min]
              len = Math.hypot(bx - ax, by - ay)
              [ -(by - ay) / len, (bx - ax) / len ]
            end
            arc = spine.each_cons(2).inject([ 0.0 ]) { |acc, ((ax, ay), (bx, by))| acc << acc.last + Math.hypot(bx - ax, by - ay) }
            freq = 2 * Math::PI / r.rand(WIGGLE_WAVELENGTH)
            phase = r.rand * Math::PI * 2
            offsets.each do |k|
              pts = spine.each_index.map do |i|
                d = k * STRIPE_PITCH + WIGGLE * Math.sin(freq * arc[i] + phase)
                [ spine[i][0] + normals[i][0] * d, spine[i][1] + normals[i][1] * d ]
              end
              levels = pts.map { |x, y| (fade(x, y) * FADE_LEVELS).round }
              chunks = pts.each_index.chunk_while { |a, b| levels[a] == levels[b] }.to_a
              EDGE_PROFILE.each do |width_frac, tone_frac|
                chunks.each do |idx|
                  level = levels[idx.first]
                  next if level.zero?
                  run = pts[idx.first..[ idx.last + 1, pts.size - 1 ].min]
                  next if run.size < 2
                  stroke_color (255 - ((255 - STRIPE_GREY) * level * tone_frac / FADE_LEVELS).round).to_s(16).rjust(2, "0") * 3
                  line_width STRIPE * width_frac
                  stroke do
                    move_to(*run.first)
                    run.drop(1).each { line_to(*_1) }
                  end
                end
              end
            end
          end
          stroke_color "000000"
          line_width 1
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

        def draw_pearls_and_sparkles
          r = rng("pearls")
          placed = []
          place = lambda do |size|
            found = 200.times do
              x = r.rand(ITEM_GAP + size..WIDTH - ITEM_GAP - size)
              y = r.rand(ITEM_GAP + size..HEIGHT - ITEM_GAP - size)
              next if distance(x, y) < size + ITEM_GAP + 4
              next if placed.any? { |px, py, ps| Math.hypot(px - x, py - y) < ps + size + 14 }
              placed << [ x, y, size ]
              break [ x, y ]
            end
            found.is_a?(Array) ? found : nil
          end

          r.rand(4..6).times do
            n, (w, h) = SPARKLES.to_a.sample(random: r)
            scale = SPARKLE_SCALE * r.rand(0.8..1.15)
            x, y = place.([ w, h ].max * scale / 2)
            next unless x
            image(image_path("boba/sparkle-#{n}.png"), at: [ x - w * scale / 2, y + h * scale / 2 ], width: w * scale)
          end

          r.rand(6..9).times do
            size = r.rand(3.5..6.0)
            x, y = place.(size + 2)
            next unless x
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
end
