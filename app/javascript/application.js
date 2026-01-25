// Entry point for the build script in your package.json
import "@hotwired/turbo-rails"
import TurboPower from "turbo_power"
import "@rails/actioncable"
import "./controllers"

TurboPower.initialize(Turbo.StreamActions)
