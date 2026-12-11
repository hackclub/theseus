# frozen_string_literal: true

module SnailMail
  module Components
    module Templates
      # Half Life's 4x6 label for 5x7 letters. The label is stuck in the center of the envelope, so the address,
      # barcode and return address are placed where DMM 202 wants them on the envelope, not just on the label.
      class HalfLifeTemplate < TemplateBase
        def self.template_name
          "Half Life"
        end

        def self.template_description
          "Half Life label for 5x7 letters"
        end

        def self.show_on_single?
          true
        end

        def view_template
          image(image_path("half_life/label.png"), at: [ 0, 288 ], width: 432)

          render_return_address(7, 281, 206, 70, size: 10)

          render_destination_address(
            163,
            162,
            260,
            84,
            size: 14, valign: :center, align: :left
          )

          render_imb(163, 76, 260)
          render_qr_code(7, 174, 50)
          render_letter_id(4, 28, 8)
          render_postage
        end
      end
    end
  end
end
