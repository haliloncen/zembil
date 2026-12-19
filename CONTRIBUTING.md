# Contributing

Thank you for helping. Zembil is a small project with one maintainer, so a short note first saves everyone time.

- **Bugs**: open an issue with the Zembil version (About Zembil), the macOS version, what you did, what you expected and
  what happened. A screenshot or a short recording helps a lot. Security problems go through
  [SECURITY.md](SECURITY.md), never a public issue.
- **Ideas and larger changes**: open an issue first and describe the change, so that we can agree on it before you
  write the code.
- **Translations**: the app and the website speak 20 languages. Corrections are welcome as pull requests; see
  [docs/v2/i18n.md](docs/v2/i18n.md) for the app and [site/README.md](site/README.md) for the website.

## Pull requests

1. Fork, create a branch, make the change. [docs/development.md](docs/development.md) shows how to build and test.
2. Keep the gates green, the same ones CI runs ([docs/ci.md](docs/ci.md)):
   - `cd preview && swift build --build-tests && swift test --skip-build --skip '^(SmartBenchTests\.(TodayTests|FolderBenchTests|HoverBenchTests|SmartViewTests)/|AccountKitTests\.RealKeychainTests/)'` (the skip list of CI, docs/ci.md)
   - `python3 preview/scripts/l10n-scan.py --summary` reports a total of 0: every string a user sees is localised;
   - for the website: `cd site && npm ci && npm run check:i18n && npm run build && npm test`.
3. Add or update tests with the change. A test is never loosened to make it pass; if one fails only in your setup, say so
   in the pull request.
4. Describe what changed and why, and how you checked it.

## Ground rules

- Public macOS API only, no private frameworks or symbols.
- No GPL-licensed code (for example Ghostty's or kitty's shell integration scripts, or iTerm2's code): the project is
  Apache-2.0. MIT, BSD and Apache-2.0 code may be used with its notice added to [NOTICE](NOTICE).
- No new dependency without talking about it first.
- Zembil never steals focus, posts synthetic events or reads what it does not need; tests use their own windows,
  pasteboards, defaults suites and temporary folders, never the user's.
- The name, the icon and the mascots are not part of the license: see [TRADEMARKS.md](TRADEMARKS.md).

By submitting a pull request you agree that your contribution is licensed under the
[Apache License 2.0](LICENSE), as section 5 of the license says.
