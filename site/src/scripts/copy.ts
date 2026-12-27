export function copyButtons() {
  for (const button of document.querySelectorAll<HTMLButtonElement>("[data-copy]")) {
    const said = button.querySelector<HTMLElement>("[data-said]")!;
    const asked = button.title;
    let back = 0;
    button.addEventListener("click", async () => {
      try {
        await navigator.clipboard.writeText(button.dataset.copy!);
        button.dataset.state = "done";
        said.textContent = button.title = said.dataset.done!;
      } catch {
        said.textContent = button.title = said.dataset.failed!;
      }
      clearTimeout(back);
      back = window.setTimeout(() => {
        delete button.dataset.state;
        said.textContent = "";
        button.title = asked;
      }, 1500);
    });
  }
}
