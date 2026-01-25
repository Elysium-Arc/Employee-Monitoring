import { Controller } from "@hotwired/stimulus"

// Handles notification settings form interactions
export default class extends Controller {
  static targets = ["form"]

  connect() {
    // Auto-save settings on change (optional enhancement)
  }

  // Could add methods for real-time validation or auto-save
  // For now, the form uses standard Rails form submission
}
