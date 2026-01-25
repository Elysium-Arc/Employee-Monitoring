import { Controller } from "@hotwired/stimulus"

// Handles dynamic form fields based on adjustment type selection
export default class extends Controller {
  static targets = [
    "typeSelect",
    "dateField",
    "startTimeField",
    "endTimeField",
    "sessionField",
    "breakField",
    "sessionSelect",
    "breakSelect",
    "adjustableType"
  ]

  connect() {
    // Set initial field visibility based on current type
    this.typeChanged()
  }

  typeChanged() {
    const type = this.typeSelectTarget.value

    // Define which fields are visible for each type
    const fieldVisibility = {
      add_missed_time: { date: true, start: true, end: true, session: false, break: false },
      modify_session_start: { date: false, start: true, end: false, session: true, break: false },
      modify_session_end: { date: false, start: false, end: true, session: true, break: false },
      modify_break_duration: { date: false, start: false, end: true, session: false, break: true },
      add_manual_entry: { date: true, start: true, end: true, session: false, break: false }
    }

    const config = fieldVisibility[type] || { date: false, start: false, end: false, session: false, break: false }

    // Toggle field visibility
    if (this.hasDateFieldTarget) {
      this.dateFieldTarget.classList.toggle("hidden", !config.date)
    }
    if (this.hasStartTimeFieldTarget) {
      this.startTimeFieldTarget.classList.toggle("hidden", !config.start)
    }
    if (this.hasEndTimeFieldTarget) {
      this.endTimeFieldTarget.classList.toggle("hidden", !config.end)
    }
    if (this.hasSessionFieldTarget) {
      this.sessionFieldTarget.classList.toggle("hidden", !config.session)
    }
    if (this.hasBreakFieldTarget) {
      this.breakFieldTarget.classList.toggle("hidden", !config.break)
    }

    // Update adjustable type hidden field
    if (this.hasAdjustableTypeTarget) {
      if (config.session) {
        this.adjustableTypeTarget.value = "WorkSession"
      } else if (config.break) {
        this.adjustableTypeTarget.value = "WorkBreak"
      } else {
        this.adjustableTypeTarget.value = ""
      }
    }

    // Clear selectors when switching types
    if (!config.session && this.hasSessionSelectTarget) {
      this.sessionSelectTarget.value = ""
    }
    if (!config.break && this.hasBreakSelectTarget) {
      this.breakSelectTarget.value = ""
    }
  }

  sessionChanged() {
    // When a session is selected, could prefill original times
    // For now, just ensure the adjustable type is set
    if (this.hasAdjustableTypeTarget) {
      this.adjustableTypeTarget.value = "WorkSession"
    }
  }

  breakChanged() {
    // When a break is selected, update the hidden adjustable fields
    const breakId = this.breakSelectTarget.value
    if (breakId && this.hasAdjustableTypeTarget) {
      this.adjustableTypeTarget.value = "WorkBreak"
      // Update the adjustable_id field
      const sessionSelect = this.sessionSelectTarget
      if (sessionSelect) {
        sessionSelect.value = breakId
        sessionSelect.name = "time_adjustment[adjustable_id]"
      }
    }
  }
}
