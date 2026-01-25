import { Controller } from "@hotwired/stimulus"
import { Chart, registerables } from "chart.js"

// Register all Chart.js components
Chart.register(...registerables)

export default class extends Controller {
  static values = {
    type: { type: String, default: "bar" },
    data: Object,
    options: { type: Object, default: {} }
  }

  connect() {
    this.createChart()
  }

  disconnect() {
    if (this.chart) {
      this.chart.destroy()
      this.chart = null
    }
  }

  createChart() {
    const ctx = this.element.getContext("2d")

    this.chart = new Chart(ctx, {
      type: this.typeValue,
      data: this.dataValue,
      options: this.mergedOptions()
    })
  }

  mergedOptions() {
    const defaults = {
      responsive: true,
      maintainAspectRatio: false,
      plugins: {
        legend: {
          position: "bottom",
          labels: {
            padding: 20,
            usePointStyle: true
          }
        },
        tooltip: {
          backgroundColor: "rgba(0, 0, 0, 0.8)",
          titleColor: "#fff",
          bodyColor: "#fff",
          padding: 12,
          cornerRadius: 8
        }
      },
      scales: this.getScalesConfig()
    }

    return this.deepMerge(defaults, this.optionsValue)
  }

  getScalesConfig() {
    // Only add scales for chart types that support them
    const chartTypesWithScales = ["bar", "line", "scatter", "bubble"]

    if (!chartTypesWithScales.includes(this.typeValue)) {
      return {}
    }

    return {
      x: {
        grid: {
          display: false
        },
        ticks: {
          font: {
            size: 12
          }
        }
      },
      y: {
        beginAtZero: true,
        grid: {
          color: "rgba(0, 0, 0, 0.05)"
        },
        ticks: {
          font: {
            size: 12
          }
        }
      }
    }
  }

  deepMerge(target, source) {
    const output = Object.assign({}, target)

    if (this.isObject(target) && this.isObject(source)) {
      Object.keys(source).forEach(key => {
        if (this.isObject(source[key])) {
          if (!(key in target)) {
            Object.assign(output, { [key]: source[key] })
          } else {
            output[key] = this.deepMerge(target[key], source[key])
          }
        } else {
          Object.assign(output, { [key]: source[key] })
        }
      })
    }

    return output
  }

  isObject(item) {
    return item && typeof item === "object" && !Array.isArray(item)
  }

  // Allow external updates to chart data
  updateData(newData) {
    if (this.chart) {
      this.chart.data = newData
      this.chart.update()
    }
  }

  // Refresh chart with current data
  refresh() {
    if (this.chart) {
      this.chart.update()
    }
  }
}
