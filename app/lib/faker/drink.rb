module Faker
  module Drink
    BOBA = {
      "milk tea" => {
        bases: [ "brown sugar", "taro", "thai", "jasmine", "oolong", "hojicha", "earl grey", "black sesame", "ube", "coconut", "honey", "rose", "winter melon", "matcha", "almond", "okinawa" ],
        toppings: [ "", "", "oat ", "cheese foam ", "crème brûlée " ]
      },
      "green tea" => {
        bases: [ "passionfruit", "lychee", "mango", "peach", "strawberry", "grapefruit", "kumquat", "honey lemon", "pineapple", "yuzu" ],
        toppings: [ "", "", "cheese foam " ]
      },
      "slush" => {
        bases: [ "honeydew", "mango", "strawberry", "taro", "watermelon", "lychee", "coconut", "avocado" ],
        toppings: [ "" ]
      },
      "latte" => {
        bases: [ "matcha", "ube", "hojicha", "brown sugar", "black sesame" ],
        toppings: [ "", "oat " ]
      }
    }.freeze

    CRISPY_BURGER = [
      "passion fruit double cannon tea",
      "peach lover tea",
      "black diamond milk tea",
      "black diamond milk green",
      "pudding milk green",
      "mango pomelo sago",
      "king taro",
      "coconut refresher",
      "pink lime tea",
      "grape jasmine green tea",
      "pink lychee jasmine green tea",
      "hand-brewed lemon black tea",
      "grapefruit jasmine tea",
      "jasmine & grapefruit yogurt",
      "snow peach yogurt slush",
      "snow yogurt grape slush",
      "snow lychee slush"
    ].freeze

    def self.boba(random: Random.new)
      pool = BOBA.flat_map { |d, spec| spec[:bases].map { [ d, _1 ] } } + CRISPY_BURGER.map { [ nil, _1 ] }
      drink, base = pool.sample(random:)
      return base unless drink
      "#{BOBA[drink][:toppings].sample(random:)}#{base} #{drink}"
    end

    def self.crispy_burger(random: Random.new) = CRISPY_BURGER.sample(random:)
  end
end
