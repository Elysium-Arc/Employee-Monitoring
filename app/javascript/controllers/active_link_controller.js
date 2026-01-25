import { Controller } from "@hotwired/stimulus"

// Handles active state for navigation links during Turbo Frame navigation
export default class extends Controller {
  static values = {
    activeClass: { type: String, default: "bg-gray-100 text-indigo-600" },
    inactiveClass: { type: String, default: "text-gray-700 hover:bg-gray-50 hover:text-indigo-600" }
  }

  connect() {
    this.updateActiveLinks()
    document.addEventListener("turbo:frame-load", this.handleFrameLoad)
  }

  disconnect() {
    document.removeEventListener("turbo:frame-load", this.handleFrameLoad)
  }

  handleFrameLoad = (event) => {
    // Only update if main_content frame was loaded
    if (event.target.id === "main_content") {
      this.updateActiveLinks()
    }
  }

  updateActiveLinks() {
    const currentPath = window.location.pathname
    const links = this.element.querySelectorAll("a[href]")

    links.forEach(link => {
      const href = link.getAttribute("href")
      if (!href || href.startsWith("http") || link.getAttribute("target") === "_blank") {
        return
      }

      const isActive = this.isLinkActive(href, currentPath)
      const activeClasses = this.activeClassValue.split(" ")
      const inactiveClasses = this.inactiveClassValue.split(" ")

      if (isActive) {
        link.classList.remove(...inactiveClasses)
        link.classList.add(...activeClasses)
      } else {
        link.classList.remove(...activeClasses)
        link.classList.add(...inactiveClasses)
      }
    })
  }

  isLinkActive(href, currentPath) {
    // Exact match for dashboard
    if (href === "/dashboard" || href === "/") {
      return currentPath === href || currentPath === "/dashboard"
    }

    // For other paths, check if current path starts with the link path
    return currentPath === href || currentPath.startsWith(href + "/")
  }
}
