# Security

## Reporting a vulnerability

Please report security problems **privately**, through GitHub's private vulnerability reporting:
[Report a vulnerability](https://github.com/haliloncen/zembil/security/advisories/new) (the repository's **Security**
tab → **Report a vulnerability**). Do not open a public issue for them.

Please include what you found, the version of Zembil (About Zembil shows it) and of macOS, and the steps to reproduce
it. You will get an answer as soon as possible; a fix goes out as a new release, and the advisory
is published with it, with credit to you if you want it.

## Supported versions

Only the latest release gets security fixes. Zembil updates itself, so most copies move to a fix within a day or two of
its release.

## What is in scope

Anything in this repository: the app, the update path (the appcast at `zembil.halil.works`, the EdDSA signatures of the
updates, the release workflows), the Homebrew cask and the website. Of particular interest:

- text from programs in the terminal (titles, notifications, agent messages, file names) that escapes into the notch,
  the menu bar or the settings, or triggers an action without the user;
- the smart paths and links (⌘-click): opening something other than what was shown;
- the Claude accounts feature: the saved logins (kept in the login keychain) and the requests made with them;
- updates: anything that would let an update be installed without a valid signature.

Problems in Ghostty, Sparkle or another dependency itself are best reported to that project as well.
