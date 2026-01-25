import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

// Manages the notification bell dropdown and real-time updates
export default class extends Controller {
  static targets = ["dropdown", "badge", "count", "list"]
  static values = { userId: Number }

  connect() {
    this.isOpen = false
    this.subscribeToChannel()

    // Close dropdown when clicking outside
    document.addEventListener("click", this.handleOutsideClick.bind(this))
  }

  disconnect() {
    document.removeEventListener("click", this.handleOutsideClick.bind(this))
    if (this.subscription) {
      this.subscription.unsubscribe()
    }
  }

  subscribeToChannel() {
    const consumer = createConsumer()
    this.subscription = consumer.subscriptions.create(
      { channel: "NotificationChannel" },
      {
        connected: () => {
          console.log("Connected to NotificationChannel")
        },
        disconnected: () => {
          console.log("Disconnected from NotificationChannel")
        },
        received: (data) => {
          this.handleMessage(data)
        }
      }
    )
  }

  handleMessage(data) {
    switch (data.type) {
      case "connected":
        this.updateBadge(data.unread_count)
        break
      case "new_notification":
        this.addNotification(data.notification)
        this.updateBadge(data.unread_count)
        this.showToast(data.notification)
        break
      case "notification_read":
        this.markNotificationRead(data.notification_id)
        this.updateBadge(data.unread_count)
        break
      case "unread_count_updated":
        this.updateBadge(data.unread_count)
        break
      case "recent_notifications":
        this.replaceNotifications(data.notifications)
        this.updateBadge(data.unread_count)
        break
    }
  }

  toggle(event) {
    event.stopPropagation()
    this.isOpen = !this.isOpen

    if (this.hasDropdownTarget) {
      this.dropdownTarget.classList.toggle("hidden", !this.isOpen)
    }

    // Fetch latest notifications when opening
    if (this.isOpen && this.subscription) {
      this.subscription.perform("fetch_recent", { limit: 10 })
    }
  }

  handleOutsideClick(event) {
    if (this.isOpen && !this.element.contains(event.target)) {
      this.isOpen = false
      if (this.hasDropdownTarget) {
        this.dropdownTarget.classList.add("hidden")
      }
    }
  }

  markAsRead(event) {
    const notificationId = event.currentTarget.dataset.notificationId
    if (notificationId && this.subscription) {
      this.subscription.perform("mark_as_read", { notification_id: notificationId })
    }
  }

  markAllAsRead() {
    if (this.subscription) {
      this.subscription.perform("mark_all_as_read", {})
    }
  }

  updateBadge(count) {
    if (this.hasBadgeTarget) {
      if (count > 0) {
        this.badgeTarget.classList.remove("hidden")
        if (this.hasCountTarget) {
          this.countTarget.textContent = count > 99 ? "99+" : count
        }
      } else {
        this.badgeTarget.classList.add("hidden")
      }
    }
  }

  addNotification(notification) {
    if (this.hasListTarget) {
      const html = this.buildNotificationHTML(notification)
      this.listTarget.insertAdjacentHTML("afterbegin", html)

      // Remove "no notifications" message if present
      const emptyState = this.listTarget.querySelector("[data-empty-state]")
      if (emptyState) {
        emptyState.remove()
      }
    }
  }

  markNotificationRead(notificationId) {
    const element = document.getElementById(`notification_${notificationId}`)
    if (element) {
      element.classList.remove("bg-indigo-50")
      const unreadIndicator = element.querySelector("[data-unread-indicator]")
      if (unreadIndicator) {
        unreadIndicator.remove()
      }
    }
  }

  replaceNotifications(notifications) {
    if (this.hasListTarget) {
      if (notifications.length === 0) {
        this.listTarget.innerHTML = `
          <div data-empty-state class="px-4 py-8 text-center text-gray-500">
            <svg class="mx-auto h-8 w-8 text-gray-300" fill="none" viewBox="0 0 24 24" stroke-width="1.5" stroke="currentColor">
              <path stroke-linecap="round" stroke-linejoin="round" d="M14.857 17.082a23.848 23.848 0 005.454-1.31A8.967 8.967 0 0118 9.75v-.7V9A6 6 0 006 9v.75a8.967 8.967 0 01-2.312 6.022c1.733.64 3.56 1.085 5.455 1.31m5.714 0a24.255 24.255 0 01-5.714 0m5.714 0a3 3 0 11-5.714 0" />
            </svg>
            <p class="mt-2 text-sm">No notifications yet</p>
          </div>
        `
      } else {
        this.listTarget.innerHTML = notifications.map(n => this.buildNotificationHTML(n)).join("")
      }
    }
  }

  buildNotificationHTML(notification) {
    const bgClass = notification.read ? "" : "bg-indigo-50"
    const unreadDot = notification.read ? "" : `
      <div class="flex-shrink-0" data-unread-indicator>
        <span class="inline-block h-2 w-2 rounded-full bg-indigo-600"></span>
      </div>
    `
    const actionPath = notification.action_path || "/notifications"

    return `
      <div id="notification_${notification.id}"
           class="px-4 py-3 hover:bg-gray-50 border-b border-gray-100 last:border-b-0 ${bgClass}"
           data-notification-id="${notification.id}"
           data-action="click->notification#markAsRead">
        <a href="${actionPath}" class="block">
          <div class="flex items-start gap-3">
            <div class="flex-1 min-w-0">
              <p class="text-sm font-medium text-gray-900 truncate">${this.escapeHTML(notification.title)}</p>
              ${notification.message ? `<p class="text-sm text-gray-500 line-clamp-2">${this.escapeHTML(notification.message)}</p>` : ""}
              <p class="text-xs text-gray-400 mt-1">${notification.time_ago}</p>
            </div>
            ${unreadDot}
          </div>
        </a>
      </div>
    `
  }

  showToast(notification) {
    // Create a toast notification
    const toast = document.createElement("div")
    toast.className = "fixed bottom-4 right-4 z-50 bg-white rounded-lg shadow-lg border border-gray-200 p-4 max-w-sm animate-slide-up"
    toast.innerHTML = `
      <div class="flex items-start gap-3">
        <div class="flex-shrink-0">
          <svg class="h-6 w-6 text-indigo-600" fill="none" viewBox="0 0 24 24" stroke-width="1.5" stroke="currentColor">
            <path stroke-linecap="round" stroke-linejoin="round" d="M14.857 17.082a23.848 23.848 0 005.454-1.31A8.967 8.967 0 0118 9.75v-.7V9A6 6 0 006 9v.75a8.967 8.967 0 01-2.312 6.022c1.733.64 3.56 1.085 5.455 1.31m5.714 0a24.255 24.255 0 01-5.714 0m5.714 0a3 3 0 11-5.714 0" />
          </svg>
        </div>
        <div class="flex-1">
          <p class="text-sm font-medium text-gray-900">${this.escapeHTML(notification.title)}</p>
          ${notification.message ? `<p class="text-sm text-gray-500 mt-1">${this.escapeHTML(notification.message)}</p>` : ""}
        </div>
        <button type="button" class="flex-shrink-0 text-gray-400 hover:text-gray-500" onclick="this.parentElement.parentElement.remove()">
          <svg class="h-5 w-5" viewBox="0 0 20 20" fill="currentColor">
            <path d="M6.28 5.22a.75.75 0 00-1.06 1.06L8.94 10l-3.72 3.72a.75.75 0 101.06 1.06L10 11.06l3.72 3.72a.75.75 0 101.06-1.06L11.06 10l3.72-3.72a.75.75 0 00-1.06-1.06L10 8.94 6.28 5.22z" />
          </svg>
        </button>
      </div>
    `
    document.body.appendChild(toast)

    // Auto-remove after 5 seconds
    setTimeout(() => {
      toast.classList.add("animate-fade-out")
      setTimeout(() => toast.remove(), 300)
    }, 5000)
  }

  escapeHTML(str) {
    if (!str) return ""
    const div = document.createElement("div")
    div.textContent = str
    return div.innerHTML
  }
}
