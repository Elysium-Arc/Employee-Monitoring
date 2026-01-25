# frozen_string_literal: true

module NotificationsHelper
  def notification_icon_bg_class(notification)
    case notification.notification_type
    when "long_idle", "extended_break"
      "bg-yellow-100"
    when "missed_shift", "adjustment_rejected"
      "bg-red-100"
    when "session_auto_ended"
      "bg-gray-100"
    when "adjustment_approved"
      "bg-green-100"
    when "adjustment_requested"
      "bg-blue-100"
    else
      "bg-gray-100"
    end
  end

  def render_notification_icon(notification)
    icon_class = case notification.notification_type
    when "long_idle", "extended_break"
      "text-yellow-600"
    when "missed_shift", "adjustment_rejected"
      "text-red-600"
    when "session_auto_ended"
      "text-gray-600"
    when "adjustment_approved"
      "text-green-600"
    when "adjustment_requested"
      "text-blue-600"
    else
      "text-gray-600"
    end

    case notification.notification_type
    when "long_idle"
      content_tag(:svg, class: "h-4 w-4 #{icon_class}", fill: "none", viewBox: "0 0 24 24", "stroke-width": "1.5", stroke: "currentColor") do
        content_tag(:path, nil, "stroke-linecap": "round", "stroke-linejoin": "round", d: "M12 6v6h4.5m4.5 0a9 9 0 11-18 0 9 9 0 0118 0z")
      end
    when "missed_shift"
      content_tag(:svg, class: "h-4 w-4 #{icon_class}", fill: "none", viewBox: "0 0 24 24", "stroke-width": "1.5", stroke: "currentColor") do
        content_tag(:path, nil, "stroke-linecap": "round", "stroke-linejoin": "round", d: "M6.75 3v2.25M17.25 3v2.25M3 18.75V7.5a2.25 2.25 0 012.25-2.25h13.5A2.25 2.25 0 0121 7.5v11.25m-18 0A2.25 2.25 0 005.25 21h13.5A2.25 2.25 0 0021 18.75m-18 0v-7.5A2.25 2.25 0 015.25 9h13.5A2.25 2.25 0 0121 11.25v7.5m-9-6h.008v.008H12v-.008zM12 15h.008v.008H12V15zm0 2.25h.008v.008H12v-.008zM9.75 15h.008v.008H9.75V15zm0 2.25h.008v.008H9.75v-.008zM7.5 15h.008v.008H7.5V15zm0 2.25h.008v.008H7.5v-.008zm6.75-4.5h.008v.008h-.008v-.008zm0 2.25h.008v.008h-.008V15zm0 2.25h.008v.008h-.008v-.008zm2.25-4.5h.008v.008H16.5v-.008zm0 2.25h.008v.008H16.5V15z")
      end
    when "extended_break"
      content_tag(:svg, class: "h-4 w-4 #{icon_class}", fill: "none", viewBox: "0 0 24 24", "stroke-width": "1.5", stroke: "currentColor") do
        content_tag(:path, nil, "stroke-linecap": "round", "stroke-linejoin": "round", d: "M15.75 10.5V6a3.75 3.75 0 10-7.5 0v4.5m11.356-1.993l1.263 12c.07.665-.45 1.243-1.119 1.243H4.25a1.125 1.125 0 01-1.12-1.243l1.264-12A1.125 1.125 0 015.513 7.5h12.974c.576 0 1.059.435 1.119 1.007zM8.625 10.5a.375.375 0 11-.75 0 .375.375 0 01.75 0zm7.5 0a.375.375 0 11-.75 0 .375.375 0 01.75 0z")
      end
    when "session_auto_ended"
      content_tag(:svg, class: "h-4 w-4 #{icon_class}", fill: "none", viewBox: "0 0 24 24", "stroke-width": "1.5", stroke: "currentColor") do
        content_tag(:path, nil, "stroke-linecap": "round", "stroke-linejoin": "round", d: "M15.75 9V5.25A2.25 2.25 0 0013.5 3h-6a2.25 2.25 0 00-2.25 2.25v13.5A2.25 2.25 0 007.5 21h6a2.25 2.25 0 002.25-2.25V15m3 0l3-3m0 0l-3-3m3 3H9")
      end
    when "adjustment_requested"
      content_tag(:svg, class: "h-4 w-4 #{icon_class}", fill: "none", viewBox: "0 0 24 24", "stroke-width": "1.5", stroke: "currentColor") do
        content_tag(:path, nil, "stroke-linecap": "round", "stroke-linejoin": "round", d: "M16.862 4.487l1.687-1.688a1.875 1.875 0 112.652 2.652L10.582 16.07a4.5 4.5 0 01-1.897 1.13L6 18l.8-2.685a4.5 4.5 0 011.13-1.897l8.932-8.931zm0 0L19.5 7.125M18 14v4.75A2.25 2.25 0 0115.75 21H5.25A2.25 2.25 0 013 18.75V8.25A2.25 2.25 0 015.25 6H10")
      end
    when "adjustment_approved"
      content_tag(:svg, class: "h-4 w-4 #{icon_class}", fill: "none", viewBox: "0 0 24 24", "stroke-width": "1.5", stroke: "currentColor") do
        content_tag(:path, nil, "stroke-linecap": "round", "stroke-linejoin": "round", d: "M9 12.75L11.25 15 15 9.75M21 12a9 9 0 11-18 0 9 9 0 0118 0z")
      end
    when "adjustment_rejected"
      content_tag(:svg, class: "h-4 w-4 #{icon_class}", fill: "none", viewBox: "0 0 24 24", "stroke-width": "1.5", stroke: "currentColor") do
        content_tag(:path, nil, "stroke-linecap": "round", "stroke-linejoin": "round", d: "M9.75 9.75l4.5 4.5m0-4.5l-4.5 4.5M21 12a9 9 0 11-18 0 9 9 0 0118 0z")
      end
    else
      content_tag(:svg, class: "h-4 w-4 #{icon_class}", fill: "none", viewBox: "0 0 24 24", "stroke-width": "1.5", stroke: "currentColor") do
        content_tag(:path, nil, "stroke-linecap": "round", "stroke-linejoin": "round", d: "M14.857 17.082a23.848 23.848 0 005.454-1.31A8.967 8.967 0 0118 9.75v-.7V9A6 6 0 006 9v.75a8.967 8.967 0 01-2.312 6.022c1.733.64 3.56 1.085 5.455 1.31m5.714 0a24.255 24.255 0 01-5.714 0m5.714 0a3 3 0 11-5.714 0")
      end
    end
  end
end
