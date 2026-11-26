import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["source"]

    async copy({ currentTarget: button }) {
        const source = this.sourceTarget

        try {
            await navigator.clipboard.writeText(source.value)
            button.textContent = "Copied"
        } catch {
            button.textContent = "Copy"
            source.focus()
            source.select()
        }
    }
}
