# Plugins by Dom website

A static page that lists the plugins in this workspace, with a screenshot of each and its Windows and macOS installer links. No build step: open `index.html` in a browser, or publish the folder as-is, for example with GitHub Pages.

## Add or change a plugin

Each plugin is one `<article class="product">` in `index.html`. Copy an existing one and change its id, accent colour, text, image and links. The nav at the top links to each article's id.

Download links point at GitHub's latest-release URLs, such as `https://github.com/pluginsbydom/stemforge/releases/latest/download/StemForge-Setup.exe`. They work once a release with that exact asset name is published, and keep working for every later release. A platform without an installer yet is a `<span class="dl soon">` instead of a link.

The page puts the visitor's own platform first and highlights it.

## Screenshots and videos

`scripts/capture.ps1` starts each plugin's built standalone app, waits for it to draw, and saves its window to `media/<id>.png`. Build the plugins first. Run it from this folder:

```powershell
.\scripts\capture.ps1                 # every plugin
.\scripts\capture.ps1 -Only cratedig  # one plugin
.\scripts\capture.ps1 -Video          # also record 8 seconds of each window to media/<id>.mp4 (needs ffmpeg)
```

`scripts/cratedig-demo.ps1` re-shoots `media/cratedig.png` on generated demo sounds with neutral names, so the screenshot shows no real sample pack. It points Cratedig at the demo folder for the shot and restores your own Cratedig settings afterwards. Close Cratedig before running it.

`media/zoetrope.png` comes from Zoetrope's own snapshot tool instead (`zoetrope\build-ninja\ZoetropeSnapshot_artefacts\Release\ZoetropeSnapshot.exe <folder>`, file `keys-held.png`).

To show a video, replace the `<img>` in a product's `.media` with:

```html
<video src="media/toneshelf.mp4" poster="media/toneshelf.png" autoplay muted loop playsinline></video>
```

## Sizes and requirements

Each product has a table with what it needs, the installer download size and the installed size. Update these when a release changes them:

- **Download**: the size of the release asset (`gh release view <tag> --repo pluginsbydom/<plugin> --json assets`). Windows uses Explorer's units (1 MB = 1,048,576 bytes) and macOS uses Finder's (1 MB = 1,000,000 bytes).
- **Installed**: on Windows, the total size of the files the `.iss` script installs (the VST3 folder, the standalone app and, for StemForge and TrackLens, the worker folder). On macOS, the sum of `installKBytes` in the `.pkg`'s `Distribution` file (`tar -xf X-macOS.pkg Distribution`).
- **Needs**: Windows is `MinVersion` in the `.iss` script; macOS is `CMAKE_OSX_DEPLOYMENT_TARGET` and the architectures in `CMakeLists.txt`.
