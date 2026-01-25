import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["display"]
  static values = {
    start: Number,
    refreshInterval: { type: Number, default: 1000 }
  }

  connect() {
    this.startTimer()
  }

  disconnect() {
    this.stopTimer()
  }

  startTimer() {
    this.updateDisplay()
    this.intervalId = setInterval(() => {
      this.updateDisplay()
    }, this.refreshIntervalValue)
  }

  stopTimer() {
    if (this.intervalId) {
      clearInterval(this.intervalId)
    }
  }

  updateDisplay() {
    const now = Math.floor(Date.now() / 1000)
    const elapsed = now - this.startValue
    this.displayTarget.textContent = this.formatDuration(elapsed)
  }

  formatDuration(seconds) {
    const hours = Math.floor(seconds / 3600)
    const minutes = Math.floor((seconds % 3600) / 60)
    const secs = seconds % 60

    const pad = (num) => num.toString().padStart(2, '0')
    return `${pad(hours)}:${pad(minutes)}:${pad(secs)}`
  }
}
