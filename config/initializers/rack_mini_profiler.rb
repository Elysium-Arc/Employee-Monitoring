# frozen_string_literal: true

if defined?(Rack::MiniProfiler)
  # Configure Rack Mini Profiler
  Rack::MiniProfiler.config.tap do |config|
    # Store results in memory (use :redis for production if needed)
    config.storage = Rack::MiniProfiler::MemoryStore

    # Position of the badge (top-left, top-right, bottom-left, bottom-right)
    config.position = "bottom-right"

    # Show the profiler badge by default (toggle with Alt+P)
    config.start_hidden = false

    # Enable flamegraph support (requires stackprof gem)
    config.enable_advanced_debugging_tools = true

    # Skip profiling for assets and certain paths
    config.skip_paths = [
      %r{/assets},
      %r{/cable},
      %r{/favicon\.ico},
      %r{/up}
    ]

    # Authorization - only show in development or for admins
    config.authorization_mode = :allow_all

    # Collapse results by default for cleaner display
    config.collapse_results = true

    # Show trivial timings
    config.show_trivial = false

    # Show total SQL count
    config.show_total_sql_count = true

    # Enable Hotwire/Turbo Drive support
    config.enable_hotwire_turbo_drive_support = true
  end
end
