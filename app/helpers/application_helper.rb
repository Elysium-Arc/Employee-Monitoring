module ApplicationHelper
  include Pagy::Frontend

  def format_duration(seconds)
    return "0:00" if seconds.nil? || seconds.zero?

    hours = seconds / 3600
    minutes = (seconds % 3600) / 60

    if hours > 0
      format("%d:%02d", hours, minutes)
    else
      format("0:%02d", minutes)
    end
  end

  def format_duration_long(seconds)
    return "0 minutes" if seconds.nil? || seconds.zero?

    hours = seconds / 3600
    minutes = (seconds % 3600) / 60

    parts = []
    parts << "#{hours} #{hours == 1 ? 'hour' : 'hours'}" if hours > 0
    parts << "#{minutes} #{minutes == 1 ? 'minute' : 'minutes'}" if minutes > 0 || hours == 0

    parts.join(" ")
  end

  def format_duration_hm(seconds)
    return "0h 0m" if seconds.nil? || seconds.zero?

    hours = seconds / 3600
    minutes = (seconds % 3600) / 60

    "#{hours}h #{minutes}m"
  end

  def status_badge(status, type = :default)
    colors = case type
    when :session
      { active: "bg-green-100 text-green-800", paused: "bg-yellow-100 text-yellow-800", completed: "bg-gray-100 text-gray-800" }
    when :task
      { pending: "bg-gray-100 text-gray-800", in_progress: "bg-blue-100 text-blue-800", completed: "bg-green-100 text-green-800", blocked: "bg-red-100 text-red-800" }
    when :project
      { active: "bg-green-100 text-green-800", completed: "bg-gray-100 text-gray-800", archived: "bg-yellow-100 text-yellow-800" }
    when :priority
      { low: "bg-gray-100 text-gray-800", medium: "bg-blue-100 text-blue-800", high: "bg-orange-100 text-orange-800", urgent: "bg-red-100 text-red-800" }
    else
      { default: "bg-gray-100 text-gray-800" }
    end

    color = colors[status.to_sym] || colors[:default] || "bg-gray-100 text-gray-800"
    content_tag(:span, status.to_s.humanize, class: "inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium #{color}")
  end

  def role_badge(role)
    colors = { employee: "bg-gray-100 text-gray-800", manager: "bg-blue-100 text-blue-800", admin: "bg-purple-100 text-purple-800" }
    color = colors[role.to_sym] || colors[:employee]
    content_tag(:span, role.to_s.humanize, class: "inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium #{color}")
  end

  def activity_indicator(user)
    if user.working?
      content_tag(:span, "", class: "inline-block w-2 h-2 rounded-full bg-green-500 animate-pulse", title: "Working")
    else
      content_tag(:span, "", class: "inline-block w-2 h-2 rounded-full bg-gray-300", title: "Offline")
    end
  end

  def time_ago_short(time)
    return "Never" unless time

    seconds = (Time.current - time).to_i

    if seconds < 60
      "Just now"
    elsif seconds < 3600
      "#{seconds / 60}m ago"
    elsif seconds < 86400
      "#{seconds / 3600}h ago"
    else
      "#{seconds / 86400}d ago"
    end
  end

  def nav_link(text, path, icon: nil, badge: nil)
    active = current_page?(path)
    base_classes = "flex items-center px-4 py-2 text-sm font-medium rounded-md transition-colors"
    active_classes = active ? "bg-gray-100 text-gray-900" : "text-gray-600 hover:bg-gray-50 hover:text-gray-900"

    link_to path, class: "#{base_classes} #{active_classes}" do
      concat(content_tag(:span, icon, class: "mr-3")) if icon
      concat(text)
      concat(content_tag(:span, badge, class: "ml-auto bg-gray-200 text-gray-600 rounded-full px-2 py-0.5 text-xs")) if badge
    end
  end
end
