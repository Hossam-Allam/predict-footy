import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  closeOutside(event) {
    if (!this.element.contains(event.target)) this.close()
  }

  closeOnEscape() {
    if (!this.element.open) return

    this.close()
    this.element.querySelector("summary").focus()
  }

  close() {
    this.element.open = false
  }
}
