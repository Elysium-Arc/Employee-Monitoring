import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["status", "preview", "startButton", "stopButton"]
  static values = {
    interval: { type: Number, default: 60000 }, // 1 minute default
    active: { type: Boolean, default: false }
  }

  connect() {
    console.log("[ScreenCapture] Controller connected")
    this.mediaStream = null
    this.captureInterval = null
    this.trackMonitorInterval = null
    this.handlingStreamEnd = false
    this.canvas = document.createElement("canvas")
    this.ctx = this.canvas.getContext("2d")

    // Create persistent video element for capturing frames
    this.video = document.createElement("video")
    this.video.muted = true
    this.video.playsInline = true
    this.video.autoplay = true

    // Bind the stream ended handler
    this.boundHandleStreamEnded = this.handleStreamEnded.bind(this)

    this.updateButtonVisibility()

    // Auto-start screen capture when controller connects
    // (this section only renders when session is active)
    console.log("[ScreenCapture] Auto-starting screen capture...")
    this.startCapture()
  }

  disconnect() {
    console.log("[ScreenCapture] Controller disconnecting")
    this.stopCapture()
  }

  updateButtonVisibility() {
    if (this.hasStartButtonTarget) {
      this.startButtonTarget.classList.toggle("hidden", this.activeValue)
    }
    if (this.hasStopButtonTarget) {
      this.stopButtonTarget.classList.toggle("hidden", !this.activeValue)
    }
  }

  async startCapture() {
    console.log("[ScreenCapture] startCapture called, active:", this.activeValue)
    if (this.activeValue) {
      console.log("[ScreenCapture] Already active, skipping")
      return
    }

    try {
      // Check for shared stream from shift controller
      if (window.sharedScreenStream) {
        console.log("[ScreenCapture] Using shared stream from shift controller")
        this.mediaStream = window.sharedScreenStream
        window.sharedScreenStream = null // Clear it after use
      } else {
        console.log("[ScreenCapture] No shared stream, requesting new one...")
        this.mediaStream = await navigator.mediaDevices.getDisplayMedia({
          video: {
            cursor: "always",
            displaySurface: "monitor"
          },
          audio: false
        })
      }
      console.log("[ScreenCapture] Stream obtained")

      // Connect video element to stream
      this.video.srcObject = this.mediaStream

      // Wait for video to be ready
      await new Promise((resolve, reject) => {
        this.video.onloadedmetadata = () => {
          console.log("[ScreenCapture] Video metadata loaded")
          this.video.play().then(resolve).catch(reject)
        }
        this.video.onerror = reject
      })

      // Wait for video to have data
      await new Promise((resolve) => {
        if (this.video.readyState >= 2) {
          resolve()
        } else {
          this.video.oncanplay = resolve
        }
      })

      console.log("[ScreenCapture] Video ready, dimensions:", this.video.videoWidth, "x", this.video.videoHeight)

      // Handle when user stops sharing via browser UI
      const videoTrack = this.mediaStream.getVideoTracks()[0]

      // Use both the event listener and the onended property for better compatibility
      videoTrack.addEventListener("ended", this.boundHandleStreamEnded)
      videoTrack.onended = this.boundHandleStreamEnded

      // Also monitor the track's readyState in case the event doesn't fire
      this.trackMonitorInterval = setInterval(() => {
        if (videoTrack.readyState === "ended" && this.activeValue) {
          console.log("[ScreenCapture] Track ended detected via polling")
          clearInterval(this.trackMonitorInterval)
          this.handleStreamEnded()
        }
      }, 1000)

      this.activeValue = true
      this.updateStatus("Screen sharing active")
      this.updateButtonVisibility()

      // Small delay to ensure first frame is rendered
      await new Promise(resolve => setTimeout(resolve, 500))

      // Take first screenshot immediately
      console.log("[ScreenCapture] Taking first screenshot...")
      await this.captureScreenshot()

      // Start interval for regular captures
      console.log("[ScreenCapture] Starting interval captures every", this.intervalValue, "ms")
      this.captureInterval = setInterval(() => {
        this.captureScreenshot()
      }, this.intervalValue)

      // Dispatch event for other controllers to know
      this.dispatch("started")

    } catch (error) {
      if (error.name === "NotAllowedError") {
        console.log("[ScreenCapture] Permission denied by user")
        this.updateStatus("Screen sharing denied")
        this.dispatch("denied")
      } else {
        console.error("[ScreenCapture] Error:", error)
        this.updateStatus("Screen capture error")
        this.dispatch("error", { detail: { error } })
      }
    }
  }

  stopCapture() {
    console.log("[ScreenCapture] stopCapture called")
    if (this.captureInterval) {
      clearInterval(this.captureInterval)
      this.captureInterval = null
    }

    if (this.trackMonitorInterval) {
      clearInterval(this.trackMonitorInterval)
      this.trackMonitorInterval = null
    }

    if (this.video) {
      this.video.pause()
      this.video.srcObject = null
    }

    if (this.mediaStream) {
      this.mediaStream.getTracks().forEach(track => track.stop())
      this.mediaStream = null
    }

    this.activeValue = false
    this.updateStatus("Screen sharing stopped")
    this.updateButtonVisibility()
    this.dispatch("stopped")
    console.log("[ScreenCapture] Capture stopped")
  }

  async handleStreamEnded() {
    // Guard against multiple calls
    if (this.handlingStreamEnd) return
    this.handlingStreamEnd = true

    console.log("[ScreenCapture] Stream ended by user - ending shift automatically")
    // User clicked "Stop sharing" in the browser
    this.stopCapture()

    // Automatically end the shift
    await this.endShift()

    this.handlingStreamEnd = false
  }

  async endShift() {
    // Find the session ID from the shift controller's data attribute
    const shiftElement = document.querySelector('[data-shift-session-id-value]')
    const sessionId = shiftElement?.dataset.shiftSessionIdValue

    if (!sessionId) {
      console.log("[ScreenCapture] No session ID found, cannot end shift")
      return
    }

    try {
      const response = await fetch(`/work_sessions/${sessionId}/complete`, {
        method: "POST",
        credentials: "same-origin",
        headers: {
          "Accept": "text/vnd.turbo-stream.html, text/html, application/xhtml+xml",
          "X-CSRF-Token": this.csrfToken,
          "X-Requested-With": "XMLHttpRequest"
        }
      })

      const contentType = response.headers.get("content-type")
      if (contentType && contentType.includes("text/vnd.turbo-stream.html")) {
        const html = await response.text()
        const template = document.createElement('template')
        template.innerHTML = html
        document.body.appendChild(template.content)
      }

      console.log("[ScreenCapture] Shift ended automatically")
    } catch (error) {
      console.error("[ScreenCapture] Failed to end shift:", error)
    }
  }

  async captureScreenshot() {
    if (!this.mediaStream || !this.activeValue || !this.video) {
      console.log("[ScreenCapture] Cannot capture - no stream, video, or not active")
      return
    }

    try {
      console.log("[ScreenCapture] Capturing screenshot...")

      // Use video dimensions
      const width = this.video.videoWidth || 1920
      const height = this.video.videoHeight || 1080

      // Set canvas size to match video
      this.canvas.width = width
      this.canvas.height = height

      // Draw the current frame to canvas
      this.ctx.drawImage(this.video, 0, 0, width, height)

      // Convert canvas to blob
      const blob = await new Promise((resolve) => {
        this.canvas.toBlob(resolve, "image/jpeg", 0.8)
      })
      console.log("[ScreenCapture] Screenshot captured, blob size:", blob.size, "dimensions:", width, "x", height)

      // Upload to server
      await this.uploadScreenshot(blob)

      // Update preview if target exists
      if (this.hasPreviewTarget) {
        this.previewTarget.src = this.canvas.toDataURL("image/jpeg", 0.8)
      }

    } catch (error) {
      console.error("[ScreenCapture] Capture error:", error)
    }
  }

  async uploadScreenshot(blob) {
    console.log("[ScreenCapture] Uploading screenshot...")
    const formData = new FormData()
    formData.append("image", blob, `screenshot_${Date.now()}.jpg`)
    formData.append("window_title", document.title || "Browser Screen Capture")
    formData.append("app_name", "Web Browser")

    try {
      const response = await fetch("/screenshots", {
        method: "POST",
        body: formData,
        credentials: "same-origin",
        headers: {
          "X-CSRF-Token": this.csrfToken,
          "Accept": "application/json"
        }
      })

      if (response.ok) {
        const data = await response.json()
        console.log("[ScreenCapture] Upload successful, screenshot ID:", data.screenshot?.id)
        this.dispatch("uploaded", { detail: data })
      } else {
        const error = await response.json()
        console.error("[ScreenCapture] Upload failed:", error)
        this.dispatch("uploadFailed", { detail: error })
      }
    } catch (error) {
      console.error("[ScreenCapture] Upload error:", error)
      this.dispatch("uploadError", { detail: { error } })
    }
  }

  updateStatus(message) {
    if (this.hasStatusTarget) {
      this.statusTarget.textContent = message
    }
  }

  get csrfToken() {
    return document.querySelector('meta[name="csrf-token"]')?.content
  }

  // Action to manually trigger a screenshot
  capture() {
    this.captureScreenshot()
  }

  // Check if screen capture is supported
  get isSupported() {
    return !!(navigator.mediaDevices && navigator.mediaDevices.getDisplayMedia)
  }
}
