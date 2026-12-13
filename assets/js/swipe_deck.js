// Shared Signal Print swipe deck used by /swipe (briefs) and /news (headlines).
//
// The server renders a stack of 3 cards. This hook handles gestures:
// swipe left = next, swipe right = previous, tap = open,
// plus rubber-stamp drag feedback, 8-degree clamped tilt, and threshold haptics.
const THRESHOLD = 80
const MAX_ROTATION = 8

const SwipeDeck = {
  mounted() {
    this.animating = false
    this.dragged = false
    this.hapticFired = false
    this.card = null
    this.pointerId = null
    this.startX = 0
    this.startY = 0
    this.dx = 0
    this.dy = 0

    this.setStamps = (card, dx) => {
      if (!card) return
      const nextStamp = card.querySelector("[data-stamp='next']")
      const prevStamp = card.querySelector("[data-stamp='prev']")
      const ratio = Math.min(1, Math.max(0, (Math.abs(dx) - 16) / (THRESHOLD - 16)))

      if (nextStamp) nextStamp.style.opacity = dx < -16 ? String(ratio) : "0"
      if (prevStamp) prevStamp.style.opacity = dx > 16 ? String(ratio) : "0"
    }

    this.resetStamps = (card) => {
      if (!card) return
      card.querySelectorAll("[data-stamp]").forEach((el) => {
        el.style.opacity = "0"
      })
    }

    this.onDown = (event) => {
      if (this.animating) return
      if (event.target.closest("a, button, input, textarea, select")) return

      const card = event.target.closest("[data-card][data-top='true']")
      if (!card) return

      this.card = card
      this.pointerId = event.pointerId
      this.startX = event.clientX
      this.startY = event.clientY
      this.dx = 0
      this.dy = 0
      this.dragged = false
      this.hapticFired = false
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

      const rot = Math.max(-MAX_ROTATION, Math.min(MAX_ROTATION, dx / 22))
      this.card.style.transform = `translate(${dx}px, ${dy * 0.16}px) rotate(${rot}deg)`
      this.card.style.opacity = String(1 - Math.min(Math.abs(dx) / 620, 0.35))
      this.setStamps(this.card, dx)

      if (Math.abs(dx) >= THRESHOLD && !this.hapticFired) {
        this.hapticFired = true
        if (typeof navigator.vibrate === "function") {
          try {
            navigator.vibrate(8)
          } catch (_e) {
            // Ignore blocked haptics
          }
        }
      } else if (Math.abs(dx) < THRESHOLD) {
        this.hapticFired = false
      }
    }

    this.onUp = (event) => {
      if (!this.card) return
      if (event.pointerId !== this.pointerId) return

      const card = this.card
      const dx = this.dx
      this.card = null

      if (Math.abs(dx) > THRESHOLD) {
        this.animating = true
        const direction = dx < 0 ? -1 : 1
        const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches

        if (reducedMotion) {
          this.resetStamps(card)
          this.pushEvent(direction < 0 ? "next" : "prev")
        } else {
          card.style.transition =
            "transform 220ms cubic-bezier(0.22, 1, 0.36, 1), opacity 220ms ease"
          card.style.transform = `translate(${direction * (window.innerWidth + 120)}px, 0) rotate(${direction * MAX_ROTATION}deg)`
          card.style.opacity = "0"

          setTimeout(() => {
            this.pushEvent(direction < 0 ? "next" : "prev")
          }, 160)
        }
      } else {
        card.style.transition = ""
        card.style.transform = ""
        card.style.opacity = ""
        this.resetStamps(card)
      }

      this.dx = 0
      this.dy = 0
      this.hapticFired = false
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
      const fallback = img.parentElement?.querySelector("[data-image-fallback]")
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
      img.style.display = ""
      if (img.complete && img.naturalWidth === 0) {
        this.showImageFallback(img)
      } else {
        const fallback = img.parentElement?.querySelector("[data-image-fallback]")
        if (fallback) fallback.classList.add("hidden")
      }
    })
  },

  updated() {
    this.animating = false
    this.dragged = false
    this.hapticFired = false
    this.card = null
    this.pointerId = null

    this.el.querySelectorAll("[data-card]").forEach((card) => {
      card.style.transition = ""
      card.style.transform = ""
      card.style.opacity = ""
      this.resetStamps(card)
    })

    this.el.querySelectorAll("img[data-news-image]").forEach((img) => {
      img.style.display = ""
      if (img.complete && img.naturalWidth === 0) {
        this.showImageFallback(img)
      } else {
        const fallback = img.parentElement?.querySelector("[data-image-fallback]")
        if (fallback) fallback.classList.add("hidden")
      }
    })
  },

  destroyed() {
    window.removeEventListener("keydown", this.onKey)
    this.el.removeEventListener("error", this.onImageError, true)
  }
}

export default SwipeDeck
