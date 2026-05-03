import { Controller } from "@hotwired/stimulus"

// Toggles <html data-theme="dark|light"> and persists the choice to
// localStorage. The initial theme is set by an inline script in the layout
// head (before this controller loads) to avoid a flash of the wrong theme.
export default class extends Controller {
  toggle() {
    const root = document.documentElement
    const next = root.dataset.theme === "light" ? "dark" : "light"
    root.dataset.theme = next
    try { localStorage.setItem("theme", next) } catch (_) {}
  }
}
