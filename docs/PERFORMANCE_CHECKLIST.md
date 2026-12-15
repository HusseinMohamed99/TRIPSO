# Tripso performance and vector checklist

Verified for 2.6.0 on Flutter 3.47.7 unless a device-only item says otherwise.

## Vector identity

- [x] Atlas compass identity exists as source SVG at
  `assets/icons/compass_mark.svg`.
- [x] Flutter asset transformer compiles it at build time with
  `vector_graphics_compiler`; runtime loads `compass_mark.svg` through
  `AssetBytesLoader`, avoiding runtime SVG XML parsing.
- [x] Share-card rendering uses the compiled vector mark.
- [x] Existing compass/route/stamp marks remain CustomPainter vectors.
- [x] Font Awesome remains an icon font (already vector glyphs); replacing it
  with many SVGs would add assets without a measured benefit.
- [x] Bundled raster assets audited: app icon, plan image, and Group 92 only;
  no unused SVG dependency remains.

## Startup and work scheduling

- [x] Remote Config does not block first frame on failure.
- [x] Drive Workmanager initialization is unawaited and failure-tolerant.
- [x] Deep-link handling is asynchronous and deduplicated.
- [x] Backup creation is allowlisted and capped on import at 5 MB.
- [ ] Measure cold/warm start on a physical Android device and iPhone before
  store release; emulator timing is not a device claim.

## Search and rebuilds

- [x] Search typing is debounced for 350 ms.
- [x] Identical consecutive query/category/price signatures are suppressed.
- [x] Recent searches are saved on explicit submit, not every keystroke.
- [x] Riverpod state is the single app state source; no Bloc/Provider mix.
- [ ] Profile frame times for Home, City, Planner, and Passport on a physical
  device with DevTools before store release.

## Images, lists, and data

- [x] Network images use CachedNetworkImage, shimmer placeholders, HTTPS-only
  sources, `memCacheWidth: 1280`, offline-pack files, and compass fallback.
- [x] Wishlist uses `GridView.builder`; long catalog surfaces use builders or
  bounded curated sections.
- [x] Firestore persistence/cache is enabled; weather is same-day cached.
- [x] Skeleton loading is used for catalog/search surfaces.
- [ ] Re-run image decode/memory inspection on a low-memory physical device.

## Release gates

- [x] `flutter analyze` must report zero issues, including infos.
- [x] Arabic goal tests cover share/deep link, backup, passkey fail-closed,
  search debounce, and compiled vector loading.
- [x] CI `analyze-test` must be green on the exact PR head before merge.
- [ ] Signed APK/AAB install, launch, main-screen, permission dump, and store
  submission remain release-device/external gates.
