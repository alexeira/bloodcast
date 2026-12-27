import { animate, inView, stagger } from "motion";

const OUT = [0.23, 1, 0.32, 1] as const;

/** `data-reveal` brings an element in once; elements of one `data-reveal-group` come one after the other. */
export function reveal() {
  const html = document.documentElement;
  html.dataset.motion = "ready";
  if (!html.classList.contains("js-motion")) return;
  const enter = (what: Element[] | NodeListOf<Element>) =>
    animate(what, { opacity: [0, 1], transform: ["translateY(18px)", "translateY(0px)"] }, { duration: 0.7, ease: OUT, delay: stagger(0.06) });
  for (const group of document.querySelectorAll("[data-reveal-group]")) {
    inView(group, () => void enter(group.querySelectorAll("[data-reveal]")), { margin: "0px 0px -12% 0px" });
  }
  for (const one of document.querySelectorAll("[data-reveal]")) {
    if (!one.closest("[data-reveal-group]")) inView(one, () => void enter([one]), { margin: "0px 0px -12% 0px" });
  }
}
