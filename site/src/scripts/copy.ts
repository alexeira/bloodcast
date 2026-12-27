export function copyButtons() {
  for (const button of document.querySelectorAll<HTMLButtonElement>("[data-copy]")) {
    const word = button.querySelector<HTMLElement>("[data-word]")!;
    const asked = word.textContent!;
    let back = 0;
    button.addEventListener("click", async () => {
      try {
        await navigator.clipboard.writeText(button.dataset.copy!);
        word.textContent = "Copied";
      } catch {
        word.textContent = "Select it";
      }
      clearTimeout(back);
      back = window.setTimeout(() => (word.textContent = asked), 1500);
    });
  }
}
