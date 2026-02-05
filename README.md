# MacShot

MacShot is a macOS 14+ SwiftUI app for compositing images with refined studio backgrounds, soft shadows, and crisp PNG export at 1x/2x/3x.

## Features
- Import via file picker or drag & drop
- Presets: Dark Gradient, Light Studio, Blur Glass
- Adjustable padding, corner radius, shadow controls
- Background modes: Solid, Gradient, Blur
- Export scale: 1x / 2x / 3x
- Copy to Clipboard or Export PNG

## Build & Run
1. Open `/Users/giovanni/Record Demo Product/MacShot.xcodeproj` in Xcode 15+.
2. Select the `MacShot` scheme and a macOS destination.
3. Build and run (`⌘R`).

Notes:
- Code signing is disabled in the project settings for easy local builds.
- Set a team in Signing & Capabilities if you want a signed app bundle.

## Clipboard Test Mode (DEBUG)
In Debug builds the right panel includes a `Clipboard Debug` section for reliability checks.

Default clipboard strategy:
- `Write (Both)` = PNG + NSImage (this is the default used by **Copy to Clipboard**).

Debug controls:
- `Write (PNG only)` for PNG-only pasteboard data.
- `Write (NSImage only)` for NSImage-only pasteboard data.

The debug section also shows:
- Pasteboard types written
- Image size in pixels
- PNG data size in bytes

## Clipboard Testing (Notes / Telegram / Notion / Figma)
Use the output size label in the app to confirm expected pixel dimensions before copying.

1. Notes
   - Create a new note and paste (`⌘V`).
   - Verify the image renders sharply and matches expected size.
2. Telegram
   - Open a chat, paste (`⌘V`) into the message field.
   - Ensure the image is visible and not downscaled unexpectedly.
3. Notion
   - Create a new page, paste (`⌘V`).
   - Check that the image appears and looks crisp.
4. Figma
   - Open a file and paste (`⌘V`) onto the canvas.
   - Verify the layer dimensions match the output size label.
