# frozen_string_literal: true

module SnailMail
  module Components
    module Templates
      class SnowglobeTemplate < TemplateBase
        def self.template_name
          "Snowglobe"
        end

        def self.show_on_single?
          true
        end

        def view_template
          # artwork exported from the Snowglobe postcard design in Canva (snowflakes, logo, Athena logo)
          image(
            image_path("snowglobe/postcard.png"),
            at: [ 0, bounds.top ],
            width: bounds.width,
          )

          render_return_address(10, 195, 180, 35, size: 8, font: "f25")

          render_destination_address(
            100,
            158,
            260,
            68,
            size: 14, valign: :center, align: :left
          )

          render_qr_code(10, 120, 45)
          render_imb(100, 70, 190)
          render_letter_id(3, 15, 8, rotate: 90)
          render_postage
        end
      end
    end
  end
end
