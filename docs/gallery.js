'use strict';
const gallery = document.getElementById('gallery');
for (const button of document.querySelectorAll('[data-gallery]')) {
  button.addEventListener('click', () => {
    const next = button.dataset.gallery === 'next';
    const distance = gallery.querySelector('figure').getBoundingClientRect().width + 28;
    gallery.scrollBy({
      left: next ? -distance : distance,
      behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'instant' : 'smooth',
    });
  });
}
