# frozen_string_literal: true

# Pagy Configuration
# https://ddnexus.github.io/pagy/

require "pagy/extras/overflow"
require "pagy/extras/metadata"

# Default items per page
Pagy::DEFAULT[:limit] = 20

# Overflow handling
Pagy::DEFAULT[:overflow] = :last_page

# Enable count caching for better performance
Pagy::DEFAULT[:count_args] = [ :all ]

# Navigation size: [initial, before, after, final]
# Shows: 1 ... 4 5 [6] 7 8 ... 20
Pagy::DEFAULT[:size] = [ 1, 2, 2, 1 ]
