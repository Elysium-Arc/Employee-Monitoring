import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

export default class extends Controller {
  static targets = ["startButton", "pauseButton", "resumeButton", "endButton"]
  static outlets = ["screen-capture"]
  static values = {
    sessionId: Number,
    status: String,
    startedAt: String
  }

  connect() {
    console.log("Shift controller connected", {
      sessionId: this.sessionIdValue,
      status: this.statusValue
    })
    this.subscribeToChannel()

    // Auto-start screen capture if session is already active
    if (this.statusValue === "active" && this.hasScreenCaptureOutlet) {
      this.promptScreenCapture()
    }
  }

  disconnect() {
    if (this.subscription) {
      this.subscription.unsubscribe()
    }
    if (this.consumer) {
      this.consumer.disconnect()
    }
  }

  subscribeToChannel() {
    this.consumer = createConsumer()
    this.subscription = this.consumer.subscriptions.create("SessionChannel", {
      connected: () => {
        console.log("Connected to SessionChannel")
      },
      disconnected: () => {
        console.log("Disconnected from SessionChannel")
      },
      received: (data) => {
        console.log("Received from SessionChannel:", data)
        this.handleMessage(data)
      }
    })
  }

  handleMessage(data) {
    if (data.event) {
      console.log("Session event received:", data.event)
    }
  }

  async startShift(event) {
    event.preventDefault()

    // First, request screen share permission
    const stream = await this.requestScreenShare()
    if (!stream) {
      this.showError("Screen sharing is required to start your shift.")
      return
    }

    this.setLoading(true)

    try {
      const response = await this.performRequest("/work_sessions/start_new", "POST")
      // 422 is handled by turbo stream (either validation error or already has session)
      if (!response.ok && response.status !== 422) {
        this.stopStream(stream)
        this.showError("Failed to start shift. Please try again.")
      } else if (response.ok) {
        // Store stream globally for screen-capture controller to use
        window.sharedScreenStream = stream
      }
    } catch (error) {
      console.error("Start shift error:", error)
      this.stopStream(stream)
      this.showError("Network error. Please try again.")
    } finally {
      this.setLoading(false)
    }
  }

  async requestScreenShare() {
    // Check if screen capture is supported
    if (!navigator.mediaDevices || !navigator.mediaDevices.getDisplayMedia) {
      console.log("Screen capture not supported in this browser")
      return null
    }

    try {
      const stream = await navigator.mediaDevices.getDisplayMedia({
        video: {
          cursor: "always",
          displaySurface: "monitor"
        },
        audio: false
      })
      console.log("Screen share permission granted")
      return stream
    } catch (error) {
      if (error.name === "NotAllowedError") {
        console.log("Screen share permission denied")
      } else {
        console.error("Screen share error:", error)
      }
      return null
    }
  }

  stopStream(stream) {
    if (stream) {
      stream.getTracks().forEach(track => track.stop())
    }
  }

  async pauseShift(event) {
    event.preventDefault()
    if (!this.sessionIdValue) return
    this.setLoading(true)

    try {
      const response = await this.performRequest(`/work_sessions/${this.sessionIdValue}/pause`, "POST")
      if (!response.ok && response.status !== 422) {
        this.showError("Failed to pause shift")
      }
    } catch (error) {
      console.error("Pause shift error:", error)
      this.showError("Network error. Please try again.")
    } finally {
      this.setLoading(false)
    }
  }

  async resumeShift(event) {
    event.preventDefault()
    if (!this.sessionIdValue) return

    // First, request screen share permission
    const stream = await this.requestScreenShare()
    if (!stream) {
      this.showError("Screen sharing is required to resume your shift.")
      return
    }

    this.setLoading(true)

    try {
      const response = await this.performRequest(`/work_sessions/${this.sessionIdValue}/resume`, "POST")
      if (!response.ok && response.status !== 422) {
        this.stopStream(stream)
        this.showError("Failed to resume shift")
      } else if (response.ok) {
        // Store stream globally for screen-capture controller to use
        window.sharedScreenStream = stream
      }
    } catch (error) {
      console.error("Resume shift error:", error)
      this.stopStream(stream)
      this.showError("Network error. Please try again.")
    } finally {
      this.setLoading(false)
    }
  }

  async endShift(event) {
    event.preventDefault()
    if (!this.sessionIdValue) return

    if (!confirm("Are you sure you want to end your shift?")) {
      return
    }

    this.setLoading(true)

    try {
      const response = await this.performRequest(`/work_sessions/${this.sessionIdValue}/complete`, "POST")
      if (!response.ok && response.status !== 422) {
        this.showError("Failed to end shift")
      } else if (response.ok) {
        // Shift ended, stop screen capture
        this.stopScreenCapture()
      }
    } catch (error) {
      console.error("End shift error:", error)
      this.showError("Network error. Please try again.")
    } finally {
      this.setLoading(false)
    }
  }

  async performRequest(url, method) {
    const response = await fetch(url, {
      method: method,
      credentials: "same-origin",
      headers: {
        "Accept": "text/vnd.turbo-stream.html, text/html, application/xhtml+xml",
        "X-CSRF-Token": this.csrfToken,
        "X-Requested-With": "XMLHttpRequest"
      }
    })

    // Process turbo stream responses for both success and error status codes
    const contentType = response.headers.get("content-type")
    if (contentType && contentType.includes("text/vnd.turbo-stream.html")) {
      const html = await response.text()
      // Turbo stream elements auto-execute when inserted into DOM
      const template = document.createElement('template')
      template.innerHTML = html
      document.body.appendChild(template.content)
    }

    return response
  }

  get csrfToken() {
    const meta = document.querySelector("meta[name='csrf-token']")
    return meta ? meta.content : ""
  }

  setLoading(loading) {
    const buttons = [
      this.hasStartButtonTarget ? this.startButtonTarget : null,
      this.hasPauseButtonTarget ? this.pauseButtonTarget : null,
      this.hasResumeButtonTarget ? this.resumeButtonTarget : null,
      this.hasEndButtonTarget ? this.endButtonTarget : null
    ].filter(Boolean)

    buttons.forEach(btn => {
      btn.disabled = loading
      if (loading) {
        btn.classList.add("opacity-50", "cursor-not-allowed")
      } else {
        btn.classList.remove("opacity-50", "cursor-not-allowed")
      }
    })
  }

  showError(message) {
    const flashContainer = document.querySelector("[data-flash-target='container']")
    if (flashContainer) {
      const flash = document.createElement("div")
      flash.className = "rounded-md bg-red-50 p-4 mb-4"
      flash.innerHTML = `
        <div class="flex">
          <div class="flex-shrink-0">
            <svg class="h-5 w-5 text-red-400" viewBox="0 0 20 20" fill="currentColor">
              <path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zM8.707 7.293a1 1 0 00-1.414 1.414L8.586 10l-1.293 1.293a1 1 0 101.414 1.414L10 11.414l1.293 1.293a1 1 0 001.414-1.414L11.414 10l1.293-1.293a1 1 0 00-1.414-1.414L10 8.586 8.707 7.293z" clip-rule="evenodd" />
            </svg>
          </div>
          <div class="ml-3">
            <p class="text-sm font-medium text-red-800">${message}</p>
          </div>
        </div>
      `
      flashContainer.prepend(flash)
      setTimeout(() => flash.remove(), 5000)
    } else {
      alert(message)
    }
  }
}
