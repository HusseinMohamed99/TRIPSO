(() => {
  const params = new URLSearchParams(window.location.search);
  const city = params.get('city');
  const place = params.get('place');
  const open = params.get('open');
  if (!city && !place && !open) return;
  const banner = document.getElementById('deep-link-banner');
  if (!banner) return;
  const label = place
    ? 'مكان مشترك من TRIPSO'
    : city
      ? 'وجهة مشتركة من TRIPSO'
      : open === 'passport'
        ? 'جواز سفر TRIPSO'
        : 'خطط TRIPSO';
  banner.querySelector('[data-deep-link-label]').textContent = label;
  const appLink = banner.querySelector('[data-deep-link-app]');
  const query = params.toString();
  appLink.href = `tripso://open?${query}`;
  banner.hidden = false;
})();
