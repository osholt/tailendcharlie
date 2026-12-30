// Keep the full-size image links usable even without dialog support.
const viewer = document.getElementById("viewer");
if (viewer.showModal) {
  const image = document.createElement("img");
  viewer.append(image);
  for (const link of document.querySelectorAll(".phones a")) {
    link.setAttribute("aria-haspopup", "dialog");
    link.addEventListener("click", (event) => {
      if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
      event.preventDefault();
      image.alt = link.querySelector("img").alt;
      image.src = link.href;
      // WebKit may leave the previous link focused after a pointer click.
      // Give the native dialog a reliable focus target to return to.
      link.focus({ preventScroll: true });
      viewer.showModal();
    });
  }
  viewer.addEventListener("click", (event) => {
    if (event.target !== image) viewer.close();
  });
}
