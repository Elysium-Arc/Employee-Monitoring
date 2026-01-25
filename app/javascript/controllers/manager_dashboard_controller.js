import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

export default class extends Controller {
  static targets = ["teamList", "activityFeed", "onlineCount", "idleCount", "awayCount", "offlineCount"]
  static values = {
    departmentId: Number,
    isAdmin: Boolean
  }

  connect() {
    this.teamMembers = new Map()
    this.subscribeToChannel()
  }

  disconnect() {
    if (this.subscription) {
      this.subscription.unsubscribe()
    }
  }

  subscribeToChannel() {
    this.consumer = createConsumer()
    this.subscription = this.consumer.subscriptions.create("ManagerChannel", {
      connected: () => {
        console.log("Connected to ManagerChannel")
      },
      disconnected: () => {
        console.log("Disconnected from ManagerChannel")
      },
      received: (data) => {
        this.handleMessage(data)
      }
    })
  }

  handleMessage(data) {
    if (data.type === "status_update") {
      this.updateTeamMemberStatus(data.data)
    } else if (data.type === "session_event") {
      this.handleSessionEvent(data.data)
    }
  }

  updateTeamMemberStatus(data) {
    const userId = data.user_id
    const userName = data.user_name
    const status = data.status
    const timestamp = data.timestamp
    const sessionDuration = data.session_duration
    
    this.teamMembers.set(userId, { user_name: userName, status: status, timestamp: timestamp, session_duration: sessionDuration })
    
    this.updateMemberCard(userId, data)
    this.updateStatusCounts()
    this.addActivityItem(userName + " is now " + status, timestamp)
  }

  handleSessionEvent(data) {
    const userName = data.user_name
    const event = data.event
    const timestamp = data.timestamp
    const formattedDuration = data.formatted_duration
    
    let message = ""
    switch (event) {
      case "shift_started":
        message = userName + " started their shift"
        break
      case "shift_paused":
        message = userName + " took a break"
        break
      case "shift_resumed":
        message = userName + " resumed working"
        break
      case "shift_ended":
        message = userName + " ended their shift"
        if (formattedDuration) {
          message += " (" + formattedDuration + ")"
        }
        break
    }
    
    if (message) {
      this.addActivityItem(message, timestamp)
    }
  }

  updateMemberCard(userId, data) {
    const card = this.element.querySelector("[data-user-id='" + userId + "']")
    if (!card) return

    const statusBadge = card.querySelector("[data-status-badge]")
    if (statusBadge) {
      statusBadge.dataset.status = data.status
      statusBadge.textContent = this.capitalizeFirst(data.status)
    }

    const durationEl = card.querySelector("[data-session-duration]")
    if (durationEl && data.formatted_duration) {
      durationEl.textContent = data.formatted_duration
    }
  }

  updateStatusCounts() {
    let counts = { online: 0, idle: 0, away: 0, offline: 0 }
    
    this.teamMembers.forEach(function(member) {
      if (counts.hasOwnProperty(member.status)) {
        counts[member.status]++
      }
    })

    if (this.hasOnlineCountTarget) this.onlineCountTarget.textContent = counts.online
    if (this.hasIdleCountTarget) this.idleCountTarget.textContent = counts.idle
    if (this.hasAwayCountTarget) this.awayCountTarget.textContent = counts.away
    if (this.hasOfflineCountTarget) this.offlineCountTarget.textContent = counts.offline
  }

  addActivityItem(message, timestamp) {
    if (!this.hasActivityFeedTarget) return

    const time = new Date(timestamp).toLocaleTimeString()
    const item = document.createElement("div")
    item.className = "activity-item flex items-center gap-2 py-2 border-b border-gray-100 animate-fade-in"
    item.innerHTML = "<span class='text-xs text-gray-400'>" + time + "</span><span class='text-sm text-gray-700'>" + message + "</span>"

    this.activityFeedTarget.prepend(item)

    const items = this.activityFeedTarget.querySelectorAll(".activity-item")
    if (items.length > 50) {
      items[items.length - 1].remove()
    }
  }

  capitalizeFirst(str) {
    return str.charAt(0).toUpperCase() + str.slice(1)
  }
}
