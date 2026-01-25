import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["menu", "overlay"]

  toggle() {
    const menu = document.querySelector("[data-sidebar-menu]")
    const overlay = document.querySelector("[data-sidebar-overlay]")

    if (menu) {
      menu.classList.toggle("translate-x-0")
      menu.classList.toggle("-translate-x-full")
    }

    if (overlay) {
      overlay.classList.toggle("hidden")
    }
  }

  close() {
    const menu = document.querySelector("[data-sidebar-menu]")
    const overlay = document.querySelector("[data-sidebar-overlay]")

    if (menu) {
      menu.classList.remove("translate-x-0")
      menu.classList.add("-translate-x-full")
    }

    if (overlay) {
      overlay.classList.add("hidden")
    }
  }
}
