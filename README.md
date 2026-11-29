# F1 Speed Feed Read

A [Command Palette](https://learn.microsoft.com/windows/powertoys/command-palette/overview) extension that pulls Formula 1 news from your favorite RSS feeds and shows it right inside Command Palette — no browser tab required.

Repo: [github.com/dah007/f1speed-rss-read](https://github.com/dah007/f1speed-rss-read)

## What it does

- Aggregates headlines from several F1 RSS feeds into one scrollable, Markdown-rendered news page.
- Comes pre-configured with four feeds (BBC Sport F1, Autosport, Motorsport.com, Formula1.com Official) — add, remove, or replace them with whatever sources you trust.
- Adds a **F1 News** item to Command Palette's dock band, so the latest headlines are one click away.
- Click a headline to open the full article in your default browser.
- Everything is stored locally; nothing but the feed requests themselves leaves your machine.

## Requirements

- Windows 10 (build 19041+) or Windows 11.
- [Command Palette](https://learn.microsoft.com/windows/powertoys/command-palette/overview) (ships with recent [PowerToys](https://aka.ms/PowerToys) releases, or standalone from the Microsoft Store).
- No separate .NET install needed — the release installer ships a self-contained build.

## Installing

### Option 1 — Installer (recommended)

1. Grab the latest installer for your CPU architecture from the [Releases](https://github.com/dah007/f1speed-rss-read/releases) page:
   - `F1Speed Feed Read_<version>_x64compatible.exe` — Intel/AMD 64-bit
   - `F1Speed Feed Read_<version>_arm64.exe` — ARM64 (Surface Pro X, etc.)
2. Run it. It installs per-user (no admin rights needed) to `%LOCALAPPDATA%\Programs\F1Speed Feed Read` and registers the extension with Windows.
3. Open Command Palette, run **Reload** → **Reload Command Palette extensions**.
4. Search for **F1 News** or **Manage F1 Feeds**.

### Option 2 — Build and deploy from source

1. Install [Visual Studio](https://visualstudio.microsoft.com/) with the **.NET desktop development** and **Windows App SDK** workloads, plus the [.NET 10 SDK](https://dotnet.microsoft.com/download).
2. Clone the repo and open `F1RssFeedRead/F1RssFeedRead.sln`.
3. Set the launch profile to **F1RssFeedRead (Package)**.
4. **Build > Deploy** (not just Build) — this registers the MSIX package locally.
5. In Command Palette, run **Reload** → **Reload Command Palette extensions**.

## Using it

- **F1 News** — opens the aggregated feed. Each entry shows its source, publish time, and a short summary; click the title to read the full article.
- **Manage F1 Feeds** — lists your configured feeds. From here you can:
  - **Add feed** — enter a name and the feed's RSS/Atom URL.
  - **Remove** a feed — open its context menu (the `...` on a feed item) and choose the delete action.
- Feed data is stored locally in `feeds.json` under your Command Palette extension settings folder. Deleting the extension's settings resets you back to the four default feeds.

## Uninstalling

If you installed via the EXE installer:

- **Settings → Apps → Installed apps**, find **F1Speed Feed Read**, and uninstall — or run the installer again and choose uninstall.
- This removes the installed files and the registry entries that registered the extension, so it disappears from Command Palette. Run **Reload** in Command Palette afterward if it's still listed.

If you deployed from Visual Studio, remove it the same way you'd remove any sideloaded MSIX app (**Settings → Apps**), or use **Build > Clean**.

## Building the installer yourself

The `F1RssFeedRead/installer/` folder has everything needed to produce the same EXE installers published in Releases:

```powershell
# Requires Inno Setup 6: https://jrsoftware.org/isdl.php
cd F1RssFeedRead/installer
.\build-exe.ps1 -Version "0.1.0"
```

<<<<<<< Updated upstream
This publishes the app unpackaged and self-contained for both `x64` and `arm64` (via `-p:WindowsPackageType=None` on the command line only — your `.csproj` and the Visual Studio **(Package)** dev workflow are untouched), then runs Inno Setup against `setup.iss` to produce the installers in `F1RssFeedRead\installer\Installer\`.

`setup.iss` registers the extension's out-of-process COM server (`HKCU\...\CLSID\{20d1b788-ddd1-4b84-a5fa-df3b61a47939}\LocalServer32`) so Command Palette can activate it without an MSIX package — the same CLSID used by `Package.appxmanifest` for the Store/sideload path. Uninstalling removes those registry entries along with the files.
=======
`Package.appxmanifest` carries this app's real [Partner Center](https://partner.microsoft.com/dashboard/home) identity (`Name="dah.apps.F1RssFeed"`, `Publisher="CN=2ECBB341-0C61-4E7A-A655-648FB35C8AEA"`). By default the script produces the **unsigned** package Partner Center expects for a Store submission — the Store signs it for you. Pass `-TestSign` to instead get a self-signed package you can install locally to try changes before submitting: it finds or creates a matching self-signed certificate, then publishes and packages the app as a sideload-only MSIX for both `x64` and `ARM64`, plus exports the certificate's public half. Output lands in `F1RssFeedRead\installer\Release\`:

```text
Release/
├── x64/.../F1RssFeedRead_<version>_x64.msix
├── ARM64/.../F1RssFeedRead_<version>_arm64.msix
└── F1SpeedFeedRead.cer
```

**Why not a plain EXE installer?** Command Palette discovers extensions through Windows' `AppExtensionCatalog` API, which only enumerates *installed packages* that declare the `com.microsoft.commandpalette` app extension in their manifest (see `Package.appxmanifest`) — it never scans COM registry entries directly. A registry-only registration (what an Inno Setup–style EXE installer would produce) is enough for *activating* the extension once Command Palette has found it, but not for being found in the first place. So the extension has to ship as a real package — MSIX here, rather than a Store listing — and installing it means trusting the signing certificate once, the same as for any other self-signed sideloaded app.

If you ever need a *different* signing certificate (e.g. a paid one from a CA), update `Publisher` in `Package.appxmanifest` to match its Subject exactly, and pass `-CertSubject` to `build-msix.ps1`. Never commit the `.pfx`/private key to the repo — only the exported `.cer` (public key) is meant to be distributed.

### Publishing to the Microsoft Store

Submitting to the Store is the only way to drop the self-signed-certificate step for end users entirely — Microsoft signs the package for you, so there's nothing for a downloader to trust first. The app identity is already reserved in [Partner Center](https://partner.microsoft.com/dashboard/home) and wired into `Package.appxmanifest`, so publishing a build is just:

1. Run `build-msix.ps1` *without* `-TestSign` to get the unsigned packages Partner Center expects.
2. Upload them through a new submission in Partner Center.

Full step-by-step is in [`.github/skills/publish-extension/references/store-publishing.md`](F1RssFeedRead/.github/skills/publish-extension/references/store-publishing.md). Note its caveat: Command Palette's own "browse extensions" catalog is driven by WinGet tags, not the Store, so a Store-only listing needs a direct link shared by you (or also publishing to WinGet) to be discoverable from inside Command Palette.
>>>>>>> Stashed changes

## Project structure

```text
F1RssFeedRead/
├── F1RssFeedRead.sln
└── F1RssFeedRead/
    ├── Program.cs                     # COM server entry point
    ├── F1RssFeedRead.cs               # IExtension implementation
    ├── F1RssFeedReadCommandsProvider.cs
    ├── Pages/
    │   ├── F1RssFeedReadPage.cs        # "F1 News" — renders the aggregated feed
    │   ├── ManageFeedsPage.cs          # "Manage F1 Feeds" — list of configured feeds
    │   └── AddFeedPage.cs              # "Add feed" form
    ├── Commands/RemoveFeedCommand.cs
    ├── Services/RssFetcher.cs          # Fetches + parses RSS/Atom feeds
    ├── Helpers/FeedsManager.cs         # Loads/saves feeds.json
    ├── Models/                         # FeedSource, RssArticle, FeedFormResult
    └── Persistence/                    # feeds.json (de)serialization
└── installer/
    ├── setup.iss                      # Inno Setup installer/uninstaller script
    └── build-exe.ps1                  # Publishes + builds the installer EXEs
```

## Tech stack

- C# / .NET 10, targeting `net10.0-windows10.0.26100.0`
- [Microsoft.CommandPalette.Extensions](https://learn.microsoft.com/windows/powertoys/command-palette/extensibility-overview) for the extension APIs
- [Shmuelie.WinRTServer](https://github.com/Shmuelie/Shmuelie.WinRTServer) for the out-of-process COM server
- Trimmed, AOT-friendly, self-contained single-file publish for the installer build

## Development notes

- Always use **Build > Deploy**, not just Build, when testing in Command Palette — Deploy registers the MSIX package.
- After deploying, run **Reload** in Command Palette to pick up changes.
- Debug output goes to **Ctrl+Alt+O** (Output window, "Debug" source) when running under the **(Package)** launch profile with F5.

## License

[MIT](LICENSE)

## Contributing

Issues and pull requests are welcome at [github.com/dah007/f1speed-rss-read](https://github.com/dah007/f1speed-rss-read).
