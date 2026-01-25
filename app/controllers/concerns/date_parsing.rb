# frozen_string_literal: true

module DateParsing
  extend ActiveSupport::Concern

  private

  # Safely parse a date string with a fallback default
  # Returns the default if the string is blank or invalid
  def safe_parse_date(date_string, default = Date.current)
    return default if date_string.blank?

    Date.parse(date_string)
  rescue ArgumentError, TypeError
    default
  end

  # Safely parse a date range from params
  # Returns [start_date, end_date] with sensible defaults
  def safe_parse_date_range(start_param, end_param, default_start: Date.current.beginning_of_week, default_end: Date.current)
    start_date = safe_parse_date(start_param, default_start)
    end_date = safe_parse_date(end_param, default_end)

    # Ensure end_date is not before start_date
    end_date = start_date if end_date < start_date

    [ start_date, end_date ]
  end
end
