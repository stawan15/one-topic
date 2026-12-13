// Shared Tinder-style deck used by /swipe (briefs) and /news (headlines).
//
// The server renders a stack of cards. This hook only handles the gesture:
// swipe left = next, swipe right = previous, tap = open.
const SwipeDeck = {
  mounted() {
    this.animating = false
    this.dragged = false
    this.card = null
    this.pointerId = null
    this.startX = 0
    this.startY = 0
    this.dx = 0
    this.dy = 0

    this.onDown = (event) => {
      if (this.animating) return

      const card = event.target.closest("[data-card][data-top='true']")
      if (!card) return

      this.card = card
      this.pointerId = event.pointerId
      this.startX = event.clientX
      this.startY = event.clientY
      this.dx = 0
      this.dy = 0
      this.dragged = false
      card.style.transition = "none"
      card.setPointerCapture?.(event.pointerId)
    }

    this.onMove = (event) => {
      if (!this.card || event.pointerId !== this.pointerId) return

      const dx = event.clientX - this.startX
      const dy = event.clientY - this.startY

      if (Math.abs(dx) > 8 || Math.abs(dy) > 8) this.dragged = true

      // Let vertical gestures scroll the page.
      if (Math.abs(dx) <= Math.abs(dy)) return

      this.dx = dx
      this.dy = dy
      this.card.style.transform = `translate(${dx}px, ${dy * 0.2}px) rotate(${dx / 22}deg)`
      this.card.style.opacity = String(1 - Math.min(Math.abs(dx) / 600, 0.45))
    }

    this.onUp = (event) => {
      if (!this.card) return
      if (event.pointerId !== this.pointerId) return

      const card = this.card
      const dx = this.dx
      this.card = null

      if (Math.abs(dx) > 80) {
        this.animating = true
        const direction = dx < 0 ? -1 : 1

        card.style.transition = "transform 220ms ease, opacity 220ms ease"
        card.style.transform = `translate(${direction * (window.innerWidth + 120)}px, 0) rotate(${direction * 18}deg)`
        card.style.opacity = "0"

        setTimeout(() => {
          this.pushEvent(direction < 0 ? "next" : "prev")
        }, 160)
      } else {
        card.style.transition = ""
        card.style.transform = ""
        card.style.opacity = ""
      }

      this.dx = 0
      this.dy = 0
      this.pointerId = null
    }

    this.onClick = (event) => {
      if (this.dragged) {
        this.dragged = false
        return
      }

      if (this.animating) return
      if (event.target.closest("a, button, input, textarea, select")) return

      const card = event.target.closest("[data-card][data-top='true']")
      if (!card) return

      const key = card.dataset.openKey
      if (key) this.pushEvent("open", {key})
    }

    this.onKey = (event) => {
      if (event.target.matches("input, textarea, select")) return

      if (event.key === "ArrowLeft") {
        event.preventDefault()
        this.pushEvent("next")
      }

      if (event.key === "ArrowRight") {
        event.preventDefault()
        this.pushEvent("prev")
      }
    }

    this.showImageFallback = (img) => {
      img.style.display = "none"
      const fallback = img.parentElement.querySelector("[data-image-fallback]")
      if (fallback) fallback.classList.remove("hidden")
    }

    this.onImageError = (event) => {
      const img = event.target
      if (!(img instanceof HTMLImageElement) || !img.matches("img[data-news-image]")) return
      this.showImageFallback(img)
    }

    this.el.addEventListener("pointerdown", this.onDown)
    this.el.addEventListener("pointermove", this.onMove)
    this.el.addEventListener("pointerup", this.onUp)
    this.el.addEventListener("pointercancel", this.onUp)
    this.el.addEventListener("click", this.onClick)
    this.el.addEventListener("error", this.onImageError, true)
    window.addEventListener("keydown", this.onKey)

    this.el.querySelectorAll("img[data-news-image]").forEach((img) => {
      if (img.complete && img.naturalWidth === 0) this.showImageFallback(img)
    })
  },

  updated() {
    this.animating = false
    this.dragged = false
    this.card = null
    this.pointerId = null

    this.el.querySelectorAll("[data-card]").forEach((card) => {
      card.style.transition = ""
      card.style.transform = ""
      card.style.opacity = ""
    })

    this.el.querySelectorAll("img[data-news-image]").forEach((img) => {
      if (img.complete && img.naturalWidth === 0) this.showImageFallback(img)
    })
  },

  destroyed() {
    window.removeEventListener("keydown", this.onKey)
    this.el.removeEventListener("error", this.onImageError, true)
  }
}

export default SwipeDeck
