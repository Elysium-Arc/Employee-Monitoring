# frozen_string_literal: true

module I18nHelper
  # Translates enum values for a given record and attribute
  # Example: enum_t(@task, :status) => "In Progress"
  def enum_t(record, attribute)
    model = record.class.model_name.singular
    value = record.send(attribute)
    return "" if value.blank?

    I18n.t("enums.#{model}.#{attribute}.#{value}", default: value.to_s.humanize)
  end

  # Translates flash messages for the current controller
  # Example: flash_t(:created) => "Task was successfully created."
  def flash_t(key, **options)
    controller_key = params[:controller].tr("/", ".")
    I18n.t("controllers.#{controller_key}.#{key}", **options)
  end

  # Returns available locales for selection
  def available_locales_for_select
    I18n.available_locales.map do |locale|
      [ I18n.t("locales.#{locale}"), locale ]
    end
  end

  # Translates model attribute names
  def model_attribute_t(model, attribute)
    I18n.t("activerecord.attributes.#{model}.#{attribute}", default: attribute.to_s.humanize)
  end

  # Translates view-specific text
  def view_t(key, **options)
    controller_key = params[:controller].tr("/", ".")
    I18n.t("views.#{controller_key}.#{key}", **options)
  end

  # Translates common terms
  def common_t(key, **options)
    I18n.t("common.#{key}", **options)
  end

  # Translates status-related terms
  def status_t(key)
    I18n.t("status.#{key}", default: key.to_s.humanize)
  end

  # Translates time-related terms
  def time_t(key)
    I18n.t("time.#{key}", default: key.to_s.humanize)
  end

  # Translates navigation items
  def nav_t(key)
    I18n.t("navigation.#{key}", default: key.to_s.humanize)
  end

  # Format hours for display with localized label
  def format_hours_with_label(hours)
    rounded = hours.round(1)
    label = rounded == 1 ? I18n.t("time.hour") : I18n.t("time.hours")
    "#{rounded} #{label}"
  end

  # Format duration in seconds to hours:minutes with localized labels
  def format_duration_localized(seconds)
    return "0 #{I18n.t('time.hours')}" if seconds.to_i.zero?

    hours = seconds / 3600
    minutes = (seconds % 3600) / 60

    parts = []
    parts << "#{hours} #{hours == 1 ? I18n.t('time.hour') : I18n.t('time.hours')}" if hours > 0
    parts << "#{minutes} #{minutes == 1 ? I18n.t('time.minute') : I18n.t('time.minutes')}" if minutes > 0

    parts.join(" ")
  end
end
