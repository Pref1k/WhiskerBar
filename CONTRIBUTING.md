# Contributing

Thanks for helping! Bug reports, ideas and pull requests are welcome.

## Reporting a bug

Open an issue and fill in the template. The most useful details: macOS version, Mac model, display setup (notch,
external screens) and which other apps have icons in your menu bar.

## Building

See [Build from source](README.md#build-from-source) in the README. You need macOS and the Xcode Command Line Tools.

```bash
./build.sh --app-only
```

## Ground rules

- **No network code and no telemetry.** The app's privacy promise is part of the project.
- **Keep undocumented Apple interfaces inside `Sources/WhiskerBar/PrivateAPI/`**, loaded at run time, failing soft
  (the feature turns off, nothing crashes).
- **Do not copy code, headers or class dumps** from Apple or from other projects. Describing how something behaves is
  fine; pasting code is not (some related projects use the GPL).
- Keep the app small and dependency-free. New settings belong in the Settings window and in `Prefs`.
- Write code comments and UI text in English.

## Pull requests

1. Describe what changes and why; link the issue.
2. Run the checklist in [docs/TESTING.md](docs/TESTING.md) for what you touched, on a real Mac.
3. Add a line to `CHANGELOG.md` under "Unreleased".

By contributing you agree that your code is released under the MIT License.
