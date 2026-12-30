# frozen_string_literal: true

require "rqrcode_core"

module SnailMail
  module Components
    module Templates
      # Advent label, from the "Advent Assets" Figma (frame 93:162, 1800x1200 at 300 px/in).
      # Figma positions are kept as pixel constants and turned into points with pt(), so the
      # layout can be checked against the design number for number.
      #
      # The stars and the QR tab (with its curved caption) are pre-rendered 1-bit, 600 dpi art,
      # so they print the same through QZ Tray at any station DPI.
      class AdventTemplate < TemplateBase
        def self.template_name = "Advent"

        def self.show_on_single? = true

        def self.template_description = "Advent by Hack Club: logo, stars and a QR code in a black corner tab"

        PX = 72.0 / 300 # Figma px to PDF points

        # The QR code's module area in the design, and its shapes in module units: data modules
        # round only their outside corners; the finder squares are a rounded ring and a rounded centre.
        QR_BOX = { x: 50, y: 933.6, size: 219.55 }.freeze
        QR_DOT_RADIUS = 0.315
        QR_FINDER_RADII = { outer: 2.2, hole: 1.55, centre: 1.0 }.freeze # rounder than the Figma (1.295 / 0.925 / 0.555)

        def view_template
          register_advent_fonts

          image image_path("advent/logo.png"), at: at(80, 84), width: pt(528) # logo with "by", cut from the Figma render
          image image_path("advent/stars.png"), at: at(1095.88, 613), width: pt(661.62) # 20 px above the design, to clear the barcode
          image image_path("advent/qr-tab.png"), at: at(0, 780), width: pt(470) # tab + caption, cut from the Figma render

          render_return_address(pt(544), top(98), pt(1400) - pt(544), pt(190), font: "plex", size: pt(32), min_font_size: 5) # room for a 4th line (the country, abroad)
          render_rubber_stamps

          render_address

          render_qr
          render_imb(pt(IMB_RIGHT) - IMB_WIDTH, top(IMB_TOP), IMB_WIDTH, size: IMB_SIZE)
          render_postage
        end

        private

        def pt(px) = px * PX
        def top(py) = bounds.top - py * PX
        def at(px, py) = [ pt(px), top(py) ]

        def register_advent_fonts
          font_families.update(
            "jua" => { normal: font_path("jua.ttf") },
            "plex" => { normal: font_path("ibm plex mono medium.ttf") }, # Medium: Regular breaks up at 203 dpi
          )
        end

        # The IMb font is 200 units a bar at 1024/em: at 16 pt the 65 bars are 2.82 x 0.147 in, inside
        # USPS's 2.667-3.225 in length and 0.125-0.165 in height. (A width of 183 pt, as most
        # templates use, shrinks it to ~2.54 in.) Right-aligned to the design's barcode box.
        IMB_SIZE = 16
        IMB_WIDTH = 65 * 200 * IMB_SIZE / 1024.0
        IMB_RIGHT = 1751
        IMB_TOP = 1098 # bars end 0.15 in above the label edge

        # Where the address may go (Figma px), best first: the design's box, out to the stars; two
        # taller boxes that step in around the stars and stop above the barcode clear zone (the
        # bottom 5/8 in); then the same, starting higher, just under the logo. The address keeps the
        # design's size when it fits and otherwise takes the box that lets it stay largest.
        ADDRESS_BOXES = [
          { x: 402, y: 474, w: 1040, h: 296 },
          { x: 402, y: 474, w: 760, h: 406 },
          { x: 402, y: 474, w: 670, h: 526 },
          { x: 402, y: 410, w: 1040, h: 360 },
          { x: 402, y: 410, w: 760, h: 470 },
          { x: 402, y: 410, w: 670, h: 590 },
        ].freeze
        ADDRESS_SIZE = 64 # Figma px
        ADDRESS_LINE_HEIGHT = 1.088
        ADDRESS_MIN_SIZE = 6 # pt; past this the component's own shrink_to_fit takes over
        ADDRESS_NO_WRAP_MIN = 0.7 # of the design size: shrink this far before wrapping any line
        ADDRESS_WIDE_BONUS = { 1040 => 1.0, 760 => 0.5 } # pt: when lines must wrap, prefer wide boxes

        def render_address
          text = letter.address.snailify(letter.return_address.country)
          face = address_font(text)
          box, size = address_layout(text, face)
          shift, leading = address_spacing(face, size)
          render_destination_address(
            pt(box[:x]), top(box[:y]) - shift, pt(box[:w]), pt(box[:h]) - shift,
            font: face, size:, valign: :top, leading:,
          )
        end

        # jua.ttf is Jua extended with Latin accents (é ü ß ł ș, Vietnamese...; see the font's name table),
        # but has no Cyrillic, Greek, CJK or Indic. Rather than mix fonts inside a word, set the whole
        # address in Noto Sans when Jua is missing any of its letters or digits; missing punctuation
        # just borrows the glyph from the fallback fonts.
        def address_font(text)
          covered = false
          font("jua") { covered = text.each_char.all? { |c| !c.match?(/[\p{L}\p{N}]/) || font.glyph_present?(c) } }
          covered ? "jua" : "noto"
        end

        # Figma centres each line's glyphs in a line box of ADDRESS_LINE_HEIGHT x size; Prawn puts the
        # first baseline one ascender below the box top and spaces lines by the font's height plus
        # leading. Returns how far to move the box down and the leading (negative for Jua) that match.
        def address_spacing(face, size)
          pitch = size * ADDRESS_LINE_HEIGHT
          content = height = nil
          font(face, size:) do
            content = font.ascender + font.descender.abs # Prawn reports TTF descenders as positive
            height = font.height
          end
          [ (pitch - content) / 2, pitch - height ]
        end

        # The box and size for the address, in order of preference: every line on one line at no less
        # than ADDRESS_NO_WRAP_MIN of the design size; else wrapping only between words (never inside
        # one, so a postcode stays whole), wide boxes favoured; else breaking inside a word if that's
        # the only way (a single enormous word).
        def address_layout(text, face)
          top = pt(ADDRESS_SIZE)
          sizes = ->(floor) { top.step(floor, -0.25) }
          sizes.(top * ADDRESS_NO_WRAP_MIN).each do |size|
            box = ADDRESS_BOXES.find { |b| address_fits?(text, face, size, b, :none) }
            return [ box, size ] if box
          end
          [ :words, :chars ].each do |wrap|
            best = ADDRESS_BOXES.filter_map do |b|
              size = sizes.(ADDRESS_MIN_SIZE).find { |s| address_fits?(text, face, s, b, wrap) }
              [ b, size ] if size
            end
            return best.max_by { |b, size| size + ADDRESS_WIDE_BONUS.fetch(b[:w], 0) } if best.any?
          end
          [ ADDRESS_BOXES.last, ADDRESS_MIN_SIZE ]
        end

        def address_fits?(text, face, size, box, wrap)
          shift, leading = address_spacing(face, size)
          needed = nil
          font(face, size:) do
            return false if wrap == :none && text.lines.any? { |l| width_of(l.chomp) > pt(box[:w]) }

            needed = height_of(text, width: pt(box[:w]), leading:, disable_wrap_by_char: wrap != :chars)
          end
          needed <= pt(box[:h]) - shift
        rescue Prawn::Errors::CannotFit # a word wider than the box that may not be broken
          false
        end

        def render_rubber_stamps
          return unless letter.rubber_stamps.present?

          font("plex") do
            text_box letter.rubber_stamps, at: at(60, 420), width: pt(320), height: pt(420),
                     size: 7, overflow: :shrink_to_fit, min_font_size: 4
          end
        end

        # White QR code on the black tab, styled like the one in the design.
        def render_qr
          qr = RQRCodeCore::QRCode.new("https://mail.hack.club/#{letter.public_id}?qr=1", level: :m)
          n = qr.modules.size
          m = pt(QR_BOX[:size]) / n
          x0, y0 = pt(QR_BOX[:x]), top(QR_BOX[:y])
          finder = ->(r, c) { (r < 7 && c < 7) || (r < 7 && c >= n - 7) || (r >= n - 7 && c < 7) }
          dark = ->(r, c) { r.between?(0, n - 1) && c.between?(0, n - 1) && !finder.(r, c) && qr.checked?(r, c) }

          fill_color "ffffff"
          n.times do |r|
            n.times do |c|
              next unless dark.(r, c)

              up, down, left, right = dark.(r - 1, c), dark.(r + 1, c), dark.(r, c - 1), dark.(r, c + 1)
              module_path(x0 + c * m, y0 - r * m, m, QR_DOT_RADIUS * m,
                          tl: !up && !left, tr: !up && !right, br: !down && !right, bl: !down && !left)
            end
          end
          fill # one fill for all modules, so touching modules merge without seams

          [ [ 0, 0 ], [ 0, n - 7 ], [ n - 7, 0 ] ].each do |r, c|
            fx, fy = x0 + c * m, y0 - r * m
            rounded_rectangle([ fx, fy ], 7 * m, 7 * m, QR_FINDER_RADII[:outer] * m)
            rounded_rectangle([ fx + m, fy - m ], 5 * m, 5 * m, QR_FINDER_RADII[:hole] * m)
            fill(fill_rule: :even_odd)
            fill_rounded_rectangle([ fx + 2 * m, fy - 2 * m ], 3 * m, 3 * m, QR_FINDER_RADII[:centre] * m)
          end
          fill_color "000000"
        end

        # Adds a module square (top-left x, y; side s) to the path, rounding only the corners
        # asked for. Prawn's rounded_rectangle rounds all four.
        def module_path(x, y, s, r, tl:, tr:, br:, bl:)
          k = r * 0.4477 # corner to bezier control point for a quarter circle: r * (1 - 0.5523)
          move_to [ x + (tl ? r : 0), y ]
          line_to [ x + s - (tr ? r : 0), y ]
          curve_to [ x + s, y - r ], bounds: [ [ x + s - k, y ], [ x + s, y - k ] ] if tr
          line_to [ x + s, y - s + (br ? r : 0) ]
          curve_to [ x + s - r, y - s ], bounds: [ [ x + s, y - s + k ], [ x + s - k, y - s ] ] if br
          line_to [ x + (bl ? r : 0), y - s ]
          curve_to [ x, y - s + r ], bounds: [ [ x + k, y - s ], [ x, y - s + k ] ] if bl
          line_to [ x, y - (tl ? r : 0) ]
          curve_to [ x + r, y ], bounds: [ [ x, y - k ], [ x + k, y ] ] if tl
          close_path
        end
      end
    end
  end
end
