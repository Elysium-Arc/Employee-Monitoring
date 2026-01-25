import { Controller } from "@hotwired/stimulus"

// Handles the approval/reject modals for time adjustments
export default class extends Controller {
  static targets = ["approveModal", "rejectModal", "approveForm", "rejectForm"]
  static values = {
    redirectUrl: { type: String, default: "/time_adjustments/pending" }
  }

  connect() {
    this.currentAdjustmentId = null
    // Check if we're on the pending page (has the adjustment list)
    this.isOnPendingPage = document.querySelector('[id^="adjustment_"]') !== null
  }

  showApproveModal(event) {
    this.currentAdjustmentId = event.currentTarget.dataset.adjustmentId
    if (this.hasApproveModalTarget) {
      this.approveModalTarget.classList.remove("hidden")
      // Reset form
      if (this.hasApproveFormTarget) {
        this.approveFormTarget.reset()
      }
    }
  }

  showRejectModal(event) {
    this.currentAdjustmentId = event.currentTarget.dataset.adjustmentId
    if (this.hasRejectModalTarget) {
      this.rejectModalTarget.classList.remove("hidden")
      // Reset form
      if (this.hasRejectFormTarget) {
        this.rejectFormTarget.reset()
      }
    }
  }

  hideModal() {
    if (this.hasApproveModalTarget) {
      this.approveModalTarget.classList.add("hidden")
    }
    if (this.hasRejectModalTarget) {
      this.rejectModalTarget.classList.add("hidden")
    }
    this.currentAdjustmentId = null
  }

  // Handle form submissions
  approveFormTargetConnected(element) {
    element.addEventListener("submit", (event) => {
      event.preventDefault()
      this.submitApproval(element)
    })
  }

  rejectFormTargetConnected(element) {
    element.addEventListener("submit", (event) => {
      event.preventDefault()
      this.submitRejection(element)
    })
  }

  async submitApproval(form) {
    if (!this.currentAdjustmentId) return

    const formData = new FormData(form)
    const notes = formData.get("notes")

    try {
      const response = await fetch(`/time_adjustments/${this.currentAdjustmentId}/approve`, {
        method: "POST",
        headers: {
          "Content-Type": "application/x-www-form-urlencoded",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]').content,
          "Accept": "text/vnd.turbo-stream.html"
        },
        body: new URLSearchParams({ notes: notes || "" })
      })

      if (response.ok) {
        this.hideModal()

        if (this.isOnPendingPage) {
          // On pending page - use turbo stream to remove the item
          const turboStreamResponse = await response.text()
          Turbo.renderStreamMessage(turboStreamResponse)
        } else {
          // On show page or elsewhere - redirect to pending page
          Turbo.visit(this.redirectUrlValue, { action: "replace" })
        }
      } else {
        alert("Failed to approve adjustment. Please try again.")
      }
    } catch (error) {
      console.error("Error approving adjustment:", error)
      alert("An error occurred. Please try again.")
    }
  }

  async submitRejection(form) {
    if (!this.currentAdjustmentId) return

    const formData = new FormData(form)
    const notes = formData.get("notes")

    if (!notes || notes.trim() === "") {
      alert("Please provide a reason for rejection.")
      return
    }

    try {
      const response = await fetch(`/time_adjustments/${this.currentAdjustmentId}/reject`, {
        method: "POST",
        headers: {
          "Content-Type": "application/x-www-form-urlencoded",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]').content,
          "Accept": "text/vnd.turbo-stream.html"
        },
        body: new URLSearchParams({ notes: notes })
      })

      if (response.ok) {
        this.hideModal()

        if (this.isOnPendingPage) {
          // On pending page - use turbo stream to remove the item
          const turboStreamResponse = await response.text()
          Turbo.renderStreamMessage(turboStreamResponse)
        } else {
          // On show page or elsewhere - redirect to pending page
          Turbo.visit(this.redirectUrlValue, { action: "replace" })
        }
      } else {
        alert("Failed to reject adjustment. Please try again.")
      }
    } catch (error) {
      console.error("Error rejecting adjustment:", error)
      alert("An error occurred. Please try again.")
    }
  }
}
