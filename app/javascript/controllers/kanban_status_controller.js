import { Controller } from "@hotwired/stimulus"

// Auto-submits the parent form when its select changes. Used by the
// application status pickers on the job show page and the Kanban cards.
export default class extends Controller {
  submit() {
    this.element.requestSubmit()
  }
}
