import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["hours", "minutes", "seconds", "total", "break"]
  static values = {
    startedAt: String,
    completedBreakSeconds: { type: Number, default: 0 },
    paused: { type: Boolean, default: false },
    breakStartedAt: String
  }

  connect() {
    if (this.startedAtValue) {
      this.startTime = new Date(this.startedAtValue)
      this.completedBreakSeconds = this.completedBreakSecondsValue

      // Initialize break timer if on break
      if (this.breakStartedAtValue) {
        this.breakStartTime = new Date(this.breakStartedAtValue)
      }

      this.startTimer()
    }
  }

  disconnect() {
    this.stopTimer()
  }

  startTimer() {
    this.updateDisplay()
    this.timer = setInterval(() => {
      this.updateDisplay()
    }, 1000)
  }

  stopTimer() {
    if (this.timer) {
      clearInterval(this.timer)
    }
  }

  updateDisplay() {
    // Update main session timer (doesn't increment when paused)
    const workingSeconds = this.calculateWorkingSeconds()
    const hours = Math.floor(workingSeconds / 3600)
    const minutes = Math.floor((workingSeconds % 3600) / 60)
    const seconds = workingSeconds % 60

    if (this.hasHoursTarget) {
      this.hoursTarget.textContent = hours.toString().padStart(2, "0")
    }
    if (this.hasMinutesTarget) {
      this.minutesTarget.textContent = minutes.toString().padStart(2, "0")
    }
    if (this.hasSecondsTarget) {
      this.secondsTarget.textContent = seconds.toString().padStart(2, "0")
    }
    if (this.hasTotalTarget) {
      this.totalTarget.textContent = this.formatTime(hours, minutes, seconds)
    }

    // Update break timer if we're on break
    if (this.hasBreakTarget && this.breakStartTime) {
      const breakElapsed = this.calculateBreakElapsed()
      const breakHours = Math.floor(breakElapsed / 3600)
      const breakMinutes = Math.floor((breakElapsed % 3600) / 60)
      const breakSeconds = breakElapsed % 60
      this.breakTarget.textContent = this.formatTime(breakHours, breakMinutes, breakSeconds)
    }
  }

  formatTime(hours, minutes, seconds) {
    return hours.toString().padStart(2, "0") + ":" +
           minutes.toString().padStart(2, "0") + ":" +
           seconds.toString().padStart(2, "0")
  }

  calculateWorkingSeconds() {
    const now = new Date()

    if (this.pausedValue && this.breakStartTime) {
      // When paused, show time worked before the break started
      const totalBeforeBreak = Math.floor((this.breakStartTime - this.startTime) / 1000)
      return Math.max(0, totalBeforeBreak - this.completedBreakSeconds)
    }

    // When active, show total elapsed minus all break time
    const totalElapsed = Math.floor((now - this.startTime) / 1000)
    return Math.max(0, totalElapsed - this.completedBreakSeconds)
  }

  calculateBreakElapsed() {
    if (!this.breakStartTime) return 0
    const now = new Date()
    return Math.floor((now - this.breakStartTime) / 1000)
  }
}
