import { Controller } from "@hotwired/stimulus";
import { gsap } from "gsap";

export default class extends Controller {
  predictionTransitions = new Set();

  connect() {
    const matches = this.element.querySelectorAll(".match");
    console.log("matches-animation connected", this.element.querySelectorAll(".match").length);
    gsap.from(matches, {
        opacity: 0,
        x: 200,
        duration: 0.6,
        stagger: 0.2,
        ease: "back.inout"
    });
  }

  openPrediction(event) {
    const frame = event.target;
    const { newFrame, render } = event.detail;
    if (!this.animatePredictions || frame.parentElement !== this.element ||
        !frame.querySelector(".match-link") || !newFrame.querySelector(".pred-form")) return;

    event.detail.render = (currentFrame, nextFrame) => {
      const height = currentFrame.getBoundingClientRect().height;
      render(currentFrame, nextFrame);
      this.animatePrediction(currentFrame, height, ".pred-form");
    };
  }

  closePrediction(event) {
    if (!this.animatePredictions) return;

    const { newStream, render } = event.detail;
    const frame = document.getElementById(newStream.target);
    if (newStream.action !== "replace" || frame?.parentElement !== this.element ||
        !frame.querySelector(".pred-form") ||
        !newStream.templateElement.content.querySelector(".match-link")) return;

    event.detail.render = async (stream) => {
      const height = frame.getBoundingClientRect().height;
      await render(stream);
      this.animatePrediction(document.getElementById(frame.id), height, ".match-link");
    };
  }

  get animatePredictions() {
    return window.matchMedia("(max-width: 600px) and (prefers-reduced-motion: no-preference)").matches;
  }

  animatePrediction(frame, height, selector) {
    const content = frame?.querySelector(selector);
    if (!content) return;

    const timeline = gsap.timeline({
      defaults: { duration: 0.24, ease: "power2.out", overwrite: "auto" },
      onComplete: () => this.predictionTransitions.delete(timeline)
    });
    this.predictionTransitions.add(timeline);
    timeline.fromTo(frame, { height, overflow: "hidden" }, { height: "auto", clearProps: "height,overflow" }, 0);
    timeline.fromTo(content, { opacity: 0, y: 4 }, { opacity: 1, y: 0, clearProps: "opacity,transform" }, 0);
  }

  finishPredictionTransitions() {
    for (const timeline of this.predictionTransitions) timeline.progress(1);
  }
}
