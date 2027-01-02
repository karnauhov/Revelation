# Changelog

All notable changes to this application will be documented here.

## [1.0.9](https://github.com/karnauhov/Revelation/releases/tag/v1.0.9%2B182) - 02.01.27

### Added

- Search the Ancient Greek Bible (LXX + TR) for possible allusions. Preview the words and weights used for your passage, compare ranked matches, and open Strong's entries from the Greek text or your preferred translation.
- Save named, colored bookmarks in the Bible and move them between verses and translations. Bookmarks are stored on your device.

### Changed

- Reopening the Bible restores each column to its last passage and scroll position. The Strong's dictionary reopens the last full entry at its saved scroll position, including entries opened from a preview. Greek Strong's links open in the manuscript detail panel or in the current dictionary page. Elsewhere, Strong's previews show the entry number and word in the title. Bible links also open a preview. Reading a linked passage preserves your usual places.

- Open the [AI11 website](https://ai11.link) or email support at [ok.ai11.link@gmail.com](mailto:ok.ai11.link@gmail.com) from the About screen.

### Fixed

- On the web, the Bible menu item still works if its icon fails to load, and reading can continue while another tab holds the local database open.
- Returning to a manuscript leaf restores its saved zoom and position as soon as the image is ready.
- Mobile browsers show the reduced-quality notice only on manuscript leaves served at a lower resolution.

- Fixed a crash when closing Revelation on Windows.
- Open a primary source from its image, its title, or the first link in its expanded card. Clickable images show a hand pointer.

## [1.0.8] - 14.11.26

### Added

- Open Bible references with an available translation beside the original, and remember your preferred reading panes.
- Added the Ukrainian Ohienko Bible (1988 edition) with separate verse footnotes; Strong's numbers are not included in this module. Strong's controls are hidden for modules without Strong's numbers.
- Show Bible module versions and update dates with clearer information and expandable source details.
- Open the privacy policy and license directly from shareable links, including standalone English web pages.

### Fixed

- Enabled consistent edge-to-edge display on Android while keeping controls clear of system bars.
- Prevented web database startup errors when several modules open at the same time.
- Fixed verse previews on the first long press in Strong's Dictionary.
- Keep Greek keyboard accessibility controls valid while opening and closing the dictionary.
- Prevent accessibility focus errors when the web app finishes starting.
- Fixed local Bible modules missing updates when the new file has the same size; invalid downloads preserve the installed copy.
- Keep database checks and Bible module updates running when the local manifest cache cannot be saved.
- Show the local folder path when the app cannot open it.
- Retry a failed first Bible module download directly from the reader after the connection recovers.

## [1.0.7] - 18.07.26

### Added

- Analytics and crash reporting support with Sentry
- Expanded the left menu with more study sections.
- Added a Strong's Dictionary page with Greek word lookup, linked dictionary entries.
- Added an in-app Bible reader with local Bible modules, chapter navigation, parallel reading, Bible search, and Strong's number toggling.
- Added KJV and LXX/Textus Receptus Bible modules to the Bible reader.
- Added Bible passage references and usage data to Strong's Dictionary articles.
- Uploaded primary-source images to supabase.com (0207, 0229, P98);
- Added refresh DB, show local folder, cache clearing from the About screen.
- Page 404 for web

### Fixed

- Performance of dialog for compare words
- Improved web database startup during published updates

## [1.0.6] - 02.05.26

### Added

- Implemented image caching for all platforms.
- Markdown Extension (image, youtube, unknown block)
- Toolbar on DescriptionMarkdownView and TopicScreen (pdf download, copy, navigations)
- Dialog for compare words from different primary sources

### Changed

- Improved version display on the “About” page.
- Using Coptic characters

### Fixed

- Fixed UI delay on Windows caused by audio playback.

## [1.0.5] - 28.03.26

### Added

- Verse labels and interactive verse selection overlays on Primary Source pages
- Verse description mode with per-word links that jump to the exact word on the page
- Toggle to show or hide verse numbers in Primary Source toolbar
- Full-screen startup splash screen with loading progress and app version

### Changed

- Content updates are now independent from the app. You no longer need to update the app to get new or improved content.
- Completed a deep architecture refactor: migration to canonical feature-first structure (`app/core/infra/shared/features`), full state-management cutover to `BLoC/Cubit`, and governance hardening

## [1.0.4] - 22.02.26

### Added

- Description area in Primary Source Screen
- Uploaded primary-source images to supabase.com (02, P43);
- Support local DB SQLite
- Tables for Strong Dictionary (common, translations: en, es, ru, uk)
- Layers "Words", "Strong's numbers" and "Word separators" on Primary Source Screen

### Changed

- About screen (Recommended, Bug report);

## [1.0.3] - 04.07.25

### Added

- Support languages: Spanish;
- Support platforms: [Linux](https://snapcraft.io/revelation-x);
- Uploaded primary-source images to supabase.com (P85);
- Color theme, font size and sound in settings;
- Sounds;

### Changed

- The application design has been completely revamped: main icon, color scheme, font "Arimo", UI icons
- About screen (Resources attributes, support us);

## [1.0.2] - 31.05.25

### Added

- Uploaded primary-source images to supabase.com (051);
- Improved the Primary Source screen by adding restore page settings and more image‐editing tools: negative, monochrome, brightness, contrast, color replacement, reset settings;

### Changed

- Improved PrimarySourceToolbar (did it adaptive);
- Improved Download screen;
- Topic screen (description of principles and stages);

## [1.0.1] - 02.05.25

### Added

- Support platforms: [Web](https://www.revelation.website), [Windows](https://apps.microsoft.com/detail/9NXHRR2P4087);
- Primary Source screen (page list, redownload button, scale buttons, toolbar menu, page image area, attributes);
- Download screen (for web);
- Obtain permissions to use images from the organizations that own the manuscripts and their images;
- Upload primary-source images to supabase.com (01, 04, 0163, 0169, 0308, P18, P24, P47, P115);
- Prepared images for mobile browsers (resized to max any side 4096)
- Topic screen (principles);

### Changed

- Primary Sources screen (header, image button);
- Topic screen (support own links);
- About screen (website, GitHub, release, pivacy policy, license, marketplaces, institution list);

### Fixed

- Opening mailto links;
- Opening custom dialog;
- Mobile browser limits (MAX_TEXTURE_SIZE);

## [1.0.0] - 29.03.25

### Added

- Support languages: English, Ukrainian, Russian;
- Support platforms: [Android](https://play.google.com/store/apps/details?id=ai11.link.revelation);
- Main menu (left side);
- Main screen (list of topics);
- Topic screen (markdown content, preface);
- Primary Sources screen (7 papyri and 12 uncials);
- Settings screen (change language);
- About screen (common info, contact links, acknowledgments and 3rd party licenses, changelog);

### Changed

- N/A (first release).

### Fixed

- N/A (first release).

### Removed

- N/A (first release).
