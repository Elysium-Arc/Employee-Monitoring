import { Controller } from "@hotwired/stimulus"

// Updates the page title when navigating via Turbo Frames
export default class extends Controller {
  static values = {
    default: { type: String, default: "Employee Monitor" }
  }

  connect() {
    document.addEventListener("turbo:frame-load", this.handleFrameLoad)
  }

  disconnect() {
    document.removeEventListener("turbo:frame-load", this.handleFrameLoad)
  }

  handleFrameLoad = (event) => {
    if (event.target.id === "main_content") {
      this.updateTitle()
    }
  }

  updateTitle() {
    // Get title from loaded frame content if available
    const titleMeta = document.querySelector('meta[name="page-title"]')
    if (titleMeta) {
      document.title = titleMeta.content
      return
    }

    // Otherwise derive from URL
    const path = window.location.pathname
    const title = this.titleFromPath(path)
    document.title = title ? `${title} | ${this.defaultValue}` : this.defaultValue
  }

  titleFromPath(path) {
    const segments = path.split('/').filter(s => s)
    if (segments.length === 0) return 'Dashboard'

    // Convert first segment to title case
    const section = segments[0]
      .replace(/_/g, ' ')
      .replace(/-/g, ' ')
      .replace(/\b\w/g, c => c.toUpperCase())

    return section
  }
}
