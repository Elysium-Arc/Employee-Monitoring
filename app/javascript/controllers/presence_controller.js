import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

export default class extends Controller {
  static targets = ["status", "timer", "idleTime"]
  static values = {
    userId: Number,
    sessionId: Number,
    heartbeatInterval: { type: Number, default: 30000 },
    idleThreshold: { type: Number, default: 120 },
    awayThreshold: { type: Number, default: 300 }
  }

  connect() {
    this.lastActivity = Date.now()
    this.idleSeconds = 0
    this.currentStatus = "online"
    
    this.setupActivityListeners()
    this.setupVisibilityListener()
    this.startHeartbeat()
    this.startIdleTracker()
    this.subscribeToChannel()
  }

  disconnect() {
    this.stopHeartbeat()
    this.stopIdleTracker()
    this.removeActivityListeners()
    if (this.subscription) {
      this.subscription.unsubscribe()
    }
  }

  setupActivityListeners() {
    this.activityHandler = this.recordActivity.bind(this)
    document.addEventListener("mousemove", this.activityHandler)
    document.addEventListener("keydown", this.activityHandler)
    document.addEventListener("click", this.activityHandler)
    document.addEventListener("scroll", this.activityHandler)
    document.addEventListener("touchstart", this.activityHandler)
  }

  removeActivityListeners() {
    document.removeEventListener("mousemove", this.activityHandler)
    document.removeEventListener("keydown", this.activityHandler)
    document.removeEventListener("click", this.activityHandler)
    document.removeEventListener("scroll", this.activityHandler)
    document.removeEventListener("touchstart", this.activityHandler)
  }

  setupVisibilityListener() {
    document.addEventListener("visibilitychange", () => {
      if (document.hidden) {
        this.updateStatus("away")
      } else {
        this.recordActivity()
      }
    })
  }

  recordActivity() {
    this.lastActivity = Date.now()
    this.idleSeconds = 0
    if (this.currentStatus !== "online") {
      this.updateStatus("online")
    }
  }

  startHeartbeat() {
    this.heartbeatTimer = setInterval(() => {
      this.sendHeartbeat()
    }, this.heartbeatIntervalValue)
  }

  stopHeartbeat() {
    if (this.heartbeatTimer) {
      clearInterval(this.heartbeatTimer)
    }
  }

  startIdleTracker() {
    this.idleTimer = setInterval(() => {
      this.idleSeconds = Math.floor((Date.now() - this.lastActivity) / 1000)
      this.updateIdleDisplay()
      this.checkIdleStatus()
    }, 1000)
  }

  stopIdleTracker() {
    if (this.idleTimer) {
      clearInterval(this.idleTimer)
    }
  }

  checkIdleStatus() {
    let newStatus = "online"
    
    if (document.hidden || this.idleSeconds >= this.awayThresholdValue) {
      newStatus = "away"
    } else if (this.idleSeconds >= this.idleThresholdValue) {
      newStatus = "idle"
    }

    if (newStatus !== this.currentStatus) {
      this.updateStatus(newStatus)
    }
  }

  updateStatus(status) {
    this.currentStatus = status
    
    if (this.hasStatusTarget) {
      this.statusTarget.dataset.status = status
      this.statusTarget.textContent = this.statusLabel(status)
    }

    if (this.subscription) {
      this.subscription.perform("update_status", { status: status })
    }

    this.dispatch("statusChanged", { detail: { status: status } })
  }

  sendHeartbeat() {
    if (this.subscription) {
      this.subscription.perform("heartbeat", { 
        idle_seconds: this.idleSeconds,
        status: this.currentStatus
      })
    }
  }

  updateIdleDisplay() {
    if (this.hasIdleTimeTarget && this.idleSeconds > 0) {
      this.idleTimeTarget.textContent = this.formatDuration(this.idleSeconds)
    }
  }

  subscribeToChannel() {
    this.consumer = createConsumer()
    this.subscription = this.consumer.subscriptions.create("PresenceChannel", {
      connected: () => {
        console.log("Connected to PresenceChannel")
      },
      disconnected: () => {
        console.log("Disconnected from PresenceChannel")
      },
      received: (data) => {
        this.handleMessage(data)
      }
    })
  }

  handleMessage(data) {
    this.dispatch("presenceUpdate", { detail: data })
  }

  statusLabel(status) {
    const labels = {
      online: "Online",
      idle: "Idle",
      away: "Away",
      offline: "Offline"
    }
    return labels[status] || status
  }

  formatDuration(seconds) {
    const mins = Math.floor(seconds / 60)
    const secs = seconds % 60
    return mins + ":" + secs.toString().padStart(2, "0")
  }
}
