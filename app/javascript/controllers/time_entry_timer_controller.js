import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="time-entry-timer"
export default class extends Controller {
  static targets = ["display"]
  static values = { startedAt: String }

  connect() {
    this.startTimer()
  }

  disconnect() {
    this.stopTimer()
  }

  startTimer() {
    this.updateDisplay()
    this.interval = setInterval(() => {
      this.updateDisplay()
    }, 1000)
  }

  stopTimer() {
    if (this.interval) {
      clearInterval(this.interval)
    }
  }

  updateDisplay() {
    const startedAt = new Date(this.startedAtValue)
    const now = new Date()
    const diffSeconds = Math.floor((now - startedAt) / 1000)

    const hours = Math.floor(diffSeconds / 3600)
    const minutes = Math.floor((diffSeconds % 3600) / 60)
    const seconds = diffSeconds % 60

    const formatted = [
      hours.toString().padStart(2, '0'),
      minutes.toString().padStart(2, '0'),
      seconds.toString().padStart(2, '0')
    ].join(':')

    if (this.hasDisplayTarget) {
      this.displayTarget.textContent = formatted
    }
  }
}
