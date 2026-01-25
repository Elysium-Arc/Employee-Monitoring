import { Controller } from "@hotwired/stimulus"

// Handles the expandable filter panel
export default class extends Controller {
  static targets = ["panel", "toggleButton", "toggleText", "toggleIcon"]

  connect() {
    // Check if there are active filters, if so expand the panel
    const hasActiveFilters = this.hasActiveFilters()
    if (hasActiveFilters) {
      this.expand()
    }
  }

  toggle() {
    if (this.panelTarget.classList.contains("hidden")) {
      this.expand()
    } else {
      this.collapse()
    }
  }

  expand() {
    this.panelTarget.classList.remove("hidden")
    this.toggleTextTarget.textContent = "Hide Filters"
    this.toggleIconTarget.classList.add("rotate-180")
  }

  collapse() {
    this.panelTarget.classList.add("hidden")
    this.toggleTextTarget.textContent = "Show Filters"
    this.toggleIconTarget.classList.remove("rotate-180")
  }

  hasActiveFilters() {
    const url = new URL(window.location.href)
    const qParams = url.searchParams.get("q")
    if (!qParams) {
      // Check for nested q[] parameters
      for (const [key, value] of url.searchParams.entries()) {
        if (key.startsWith("q[") && value) {
          return true
        }
      }
    }
    return false
  }
}
