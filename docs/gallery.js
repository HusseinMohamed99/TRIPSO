'use strict';
const gallery = document.getElementById('gallery');
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
function step(next) {
  const figure = gallery.querySelector('figure');
  if (!figure) return;
  const distance = figure.getBoundingClientRect().width + 28;
  const max = gallery.scrollWidth - gallery.clientWidth;
  const atEnd = Math.abs(gallery.scrollLeft) >= max - 4;
  if (next && atEnd) {
    gallery.scrollTo({ left: 0, behavior: reducedMotion.matches ? 'instant' : 'smooth' });
  } else {
    gallery.scrollBy({
      left: next ? -distance : distance,
      behavior: reducedMotion.matches ? 'instant' : 'smooth',
    });
  }
}
for (const button of document.querySelectorAll('[data-gallery]')) {
  button.addEventListener('click', () => step(button.dataset.gallery === 'next'));
}
let timer = null;
function startAutoplay() {
  if (timer || reducedMotion.matches) return;
  timer = setInterval(() => step(true), 3000);
}
function stopAutoplay() {
  if (timer) clearInterval(timer);
  timer = null;
}
gallery.addEventListener('mouseenter', stopAutoplay);
gallery.addEventListener('mouseleave', startAutoplay);
gallery.addEventListener('touchstart', stopAutoplay, { passive: true });
gallery.addEventListener('touchend', () => setTimeout(startAutoplay, 4000), { passive: true });
gallery.addEventListener('focusin', stopAutoplay);
gallery.addEventListener('focusout', startAutoplay);
document.addEventListener('visibilitychange', () => {
  if (document.hidden) stopAutoplay(); else startAutoplay();
});
reducedMotion.addEventListener?.('change', () => {
  if (reducedMotion.matches) stopAutoplay(); else startAutoplay();
});
startAutoplay();
