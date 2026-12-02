# frozen_string_literal: true

require "stringio"
require "uri"

module SnailMail
  module Components
    module Templates
      # ShaderGator's postcard. The front is a PNG or JPEG that ShaderGator renders
      # from a shader and serves over https. The letter's metadata carries:
      #
      #   front_url    https URL of the front image (host must be in ALLOWED_FRONT_HOSTS)
      #   shader_name  name of the shader, drawn on the fallback front
      #   maker_name   optional, unused on the card (the front already shows the shader)
      #   gallery_url  optional, unused on the card
      #   back_shaders optional, up to four other people's shaders, stacked in a column at the left of the
      #                back: an array of { image_url, name, maker_name }. image_url follows the rules of
      #                front_url. A tile whose image cannot be fetched is skipped.
      class ShadergatorPostcardTemplate < HalfLetterComponent
        # Hosts that may serve front images. Theseus never fetches any other host.
        # TODO: confirm with ShaderGator whether front images also come from another host.
        ALLOWED_FRONT_HOSTS = %w[shadergator.hackclub.com].freeze
        FETCH_TIMEOUT_SECONDS = 10
        MAX_FRONT_BYTES = 5 * 1024 * 1024
        FALLBACK_IMAGE = "shadergator/fallback-front.png"
        MAX_TEXT_LENGTH = 80
        MAX_BACK_SHADERS = 4
        # The tiles stop fetching once this much time has passed, so a slow host cannot hold up the print.
        BACK_FETCH_BUDGET_SECONDS = 25

        # The back follows ShaderGator's approved October layout (points from the bottom left of the page):
        # a column of four tiles at the left, a thin divider, the address on the right half, the letter id
        # under the address, the postage at the top right and the barcode at the bottom right.
        TILE_LEFT = 18
        TILE_FIRST_TOP = 345
        TILE_PITCH = 76
        TILE_IMAGE_WIDTH = 100.0
        TILE_TEXT_LEFT = 130
        TILE_TEXT_WIDTH = 143
        TILE_NAME_LENGTH = 26
        DIVIDER_X = 285
        # The QR code sits under the address box (which ends at 140) and above the barcode (which starts at 49).
        # Its caption goes under it, inside the QR's own column, so it never touches the address.
        QR_LEFT = 522
        QR_TOP = 130
        QR_SIZE = 55
        QR_CAPTION_TOP = 72
        QR_CAPTION_SIZE = 5.6
        # Points. 14 is about 5 mm. PostageComponent already leaves 5 points, so these add to about 5 mm in total.
        POSTAGE_SAFE_RIGHT = 9
        POSTAGE_SAFE_TOP = 9

        class FrontTooLarge < StandardError; end

        def self.abstract? = false

        def self.template_name = "shadergator_postcard"

        def self.template_size = :half_letter

        def self.show_on_single? = false

        def self.template_description = "ShaderGator postcard: the front is the person's shader"

        def render_front
          io = fetch_front_image
          if io
            begin
              draw_cover(io, 0, bounds.top, bounds.width, bounds.height)
              return
            rescue StandardError => e
              Rails.logger.warn("shadergator_postcard: could not draw front image: #{e.class}")
            end
          end

          render_fallback_front
        end

        def render_back
          render_postage_inside_safe_area
          render_return_address(18, bounds.top - 15, 210, 48, size: 8, font: "arial")
          render_destination_address(310, 270, 260, 130, size: 14, font: "arial")
          render_imb(bounds.right - 217, 25, 207)
          render_divider
          render_back_shaders
          render_letter_id_text
          # Theseus's QR code (a queue option) sits at the right, under the address and clear of the barcode.
          render_qr_code(QR_LEFT, QR_TOP, QR_SIZE, caption: false)
          render_qr_caption
        end

        private

        # The printer trims about 2 mm and scales the card up by 1 to 2 percent, so the stamp text must sit well
        # inside the edge. PostageComponent puts it 5 points from the right and top edges. For stamps and the generic
        # note, draw it inside a box moved in by the safe margin. An indicium keeps its USPS position.
        def render_postage_inside_safe_area
          if letter.postage_type == "indicia"
            render_postage
          else
            bounding_box([ 0, bounds.top - POSTAGE_SAFE_TOP ], width: bounds.width - POSTAGE_SAFE_RIGHT, height: bounds.height - POSTAGE_SAFE_TOP) do
              render_postage
            end
          end
        end

        def meta
          letter.metadata.is_a?(Hash) ? letter.metadata : {}
        end

        def clean_text(value)
          value.to_s.gsub(/[[:cntrl:]]+/, " ").squish.truncate(MAX_TEXT_LENGTH)
        end

        # The postage is already bought when this runs, so it must never raise.
        def fetch_front_image
          fetch_image(meta["front_url"], "front")
        end

        # Fetches one image from an allowed host. Answers a StringIO, or nil for any failure.
        def fetch_image(url, label)
          uri = allowed_front_uri(url)
          return nil unless uri

          body = +"".b
          response = Faraday.new(request: { timeout: FETCH_TIMEOUT_SECONDS, open_timeout: FETCH_TIMEOUT_SECONDS }) do |f|
            f.headers["User-Agent"] = "Theseus-ShaderGatorPostcard"
          end.get(uri.to_s) do |req|
            req.options.on_data = proc do |chunk, _received|
              body << chunk
              raise FrontTooLarge if body.bytesize > MAX_FRONT_BYTES
            end
          end

          return nil unless response.status == 200 # redirects are not followed
          return nil unless response.headers["content-type"].to_s.downcase.start_with?("image/png", "image/jpeg")
          return nil unless image_signature?(body)

          StringIO.new(body)
        rescue StandardError => e
          Rails.logger.warn("shadergator_postcard: #{label} fetch failed: #{e.class}")
          nil
        end

        def allowed_front_uri(value)
          return nil unless value.is_a?(String)

          uri = URI.parse(value.strip)
          return nil unless uri.is_a?(URI::HTTPS)
          return nil if uri.userinfo || uri.port != 443
          return nil unless ALLOWED_FRONT_HOSTS.include?(uri.host.to_s.downcase)

          uri
        rescue URI::InvalidURIError
          nil
        end

        def image_signature?(body)
          body.start_with?("\x89PNG\r\n\x1A\n".b) || body.start_with?("\xFF\xD8\xFF".b)
        end

        def render_fallback_front
          image(image_path(FALLBACK_IMAGE), at: [ 0, bounds.top ], width: bounds.width, height: bounds.height)

          name = clean_text(meta["shader_name"])
          fill_color "FFFFFF"
          font("arial") do
            text_box("ShaderGator", at: [ 40, bounds.top - 40 ], width: bounds.width - 80, size: 22)
            if name.present?
              text_box(name, at: [ 40, 190 ], width: bounds.width - 80, height: 110, size: 44, valign: :bottom, overflow: :shrink_to_fit)
            end
          end
          fill_color "000000"
        end

        def render_divider
          stroke_color "DDDDDD"
          stroke_line [ DIVIDER_X, 340 ], [ DIVIDER_X, 55 ]
          stroke_color "000000"
        end

        # The same words as Theseus's own QR caption, drawn here so that they fit the QR's column (the shared
        # caption sits over the address box at the longest address and runs past the QR on the right).
        def render_qr_caption
          return unless options[:include_qr_code]

          font("f25") do
            text_box("scan this so we know you got it!", at: [ QR_LEFT, QR_CAPTION_TOP ], width: QR_SIZE, height: 14,
                     size: QR_CAPTION_SIZE, align: :center, overflow: :shrink_to_fit, min_font_size: 4)
          end
        rescue StandardError => e
          Rails.logger.warn("shadergator_postcard: could not draw QR caption: #{e.class}")
        end

        # Prawn drops a single word that is wider than its box instead of cutting it. Shorten the text, character by
        # character, until it fits on one line. Call it inside the font block, with the size that will be drawn.
        def fit_to_width(text, width, size)
          text = text.to_s
          return text if text.empty? || width_of(text, size: size) <= width

          text = text.chop while text.length > 1 && width_of("#{text.rstrip}...", size: size) > width
          "#{text.rstrip}..."
        end

        def render_letter_id_text
          font("arial", size: 7) do
            fill_color "777777"
            text_box(letter.public_id.to_s, at: [ 310, 53 ], width: 260)
            fill_color "000000"
          end
        end

        # Up to four tiles stacked at the left: the picture, the shader's name and "by <name>". This runs
        # after the postage is bought, so it never raises: a bad entry or a failed fetch drops that tile
        # and the next one moves up.
        def render_back_shaders
          deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + BACK_FETCH_BUDGET_SECONDS
          slot = 0
          back_shader_entries.each do |entry|
            break if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

            io = fetch_image(entry["image_url"], "tile")
            next unless io

            begin
              draw_back_tile(io, TILE_FIRST_TOP - (slot * TILE_PITCH), clean_text(entry["name"]), clean_text(entry["maker_name"]))
              slot += 1
            rescue StandardError => e
              Rails.logger.warn("shadergator_postcard: could not draw tile: #{e.class}")
            end
          end
        rescue StandardError => e
          Rails.logger.warn("shadergator_postcard: back shaders failed: #{e.class}")
        end

        def back_shader_entries
          list = meta["back_shaders"]
          return [] unless list.is_a?(Array)

          list.select { |entry| entry.is_a?(Hash) }.first(MAX_BACK_SHADERS)
        end

        def draw_back_tile(io, top, name, maker)
          height = TILE_IMAGE_WIDTH * bounds.height / bounds.width
          draw_cover(io, TILE_LEFT, top, TILE_IMAGE_WIDTH, height)
          font("arial") do
            if name.present?
              fill_color "000000"
              text_rendering_mode(:fill_stroke) do
                self.line_width = 0.3
                stroke_color "000000"
                text_box(fit_to_width(name.truncate(TILE_NAME_LENGTH), TILE_TEXT_WIDTH, 11), at: [ TILE_TEXT_LEFT, top - 17 ], width: TILE_TEXT_WIDTH, height: 14, size: 11, single_line: true)
              end
            end
            if maker.present?
              fill_color "555555"
              text_box(fit_to_width("by #{maker}".truncate(TILE_NAME_LENGTH + 3), TILE_TEXT_WIDTH, 9), at: [ TILE_TEXT_LEFT, top - 34 ], width: TILE_TEXT_WIDTH, height: 12, size: 9, single_line: true)
              fill_color "000000"
            end
          end
        end

        # Draws the picture to fill the box, centered and cropped (CSS "cover"). The box's top left is (x, top).
        def draw_cover(io, x, top, width, height)
          dims = io.string.start_with?("\x89PNG".b) ? Prawn::Images::PNG.new(io.string) : Prawn::Images::JPG.new(io.string)
          scale = [ width / dims.width.to_f, height / dims.height.to_f ].max
          w = dims.width * scale
          h = dims.height * scale
          io.rewind
          save_graphics_state do
            document.add_content "#{x} #{top - height} #{width} #{height} re W n"
            image(io, at: [ x + ((width - w) / 2), top + ((h - height) / 2) ], width: w, height: h)
          end
        end
      end
    end
  end
end
