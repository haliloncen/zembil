# Trademarks and artwork

Zembil's source code is licensed under the [Apache License 2.0](LICENSE). The license covers the code; it does not cover
Zembil's identity. Section 6 of the license already says that it grants no permission to use the licensor's trade names
or marks. To be clear about what that means here:

**Not licensed** (all rights reserved, Halil Öncen):

- the name **Zembil**, used for this app, its website and its packages;
- the **app icon** (`preview/Resources/Zembil.icns`, `preview/Resources/Assets.car`, `preview/Resources/icon/` and the
  icons of the website);
- the **mascot characters and their artwork**: **Yarasa** the bat, **Tekir** the cat, **Alev** the flame and **Zembil**
  the basket, as characters and marks of Zembil, and their pictures and animations as images (the icon, the website's
  pictures of them, recordings and screenshots).

The source code that draws the mascots in the app (`preview/Sources/NotchKit/Mascot/` and the code around it) is part of
the code and licensed under the Apache License 2.0 like the rest of it. That license covers the code, not the characters
as Zembil's marks: what a fork must do with them is below.

## What you may do

- Build Zembil from this repository for yourself, run it, change it and send changes back as pull requests.
- Say that your work is "based on Zembil" or "a fork of Zembil", and link to this repository.
- Write about Zembil, review it, and show screenshots of it.

## What a fork or a redistributed build must do

If you publish a modified version, or distribute builds of your own (as a download, a Homebrew cask, a package or in an
app store):

- give it **another name**, one that is not confusable with Zembil;
- replace the **app icon** with your own;
- replace or remove the **mascots** (the bat, the cat, the flame and the basket) and their pictures;
- use **your own bundle identifier** (not `works.halil.zembil`) and **your own update feed and signing key**, so that
  your builds never offer themselves as updates to Zembil or the other way round;
- not suggest that it is made or endorsed by the Zembil project.

The rest of the Apache License 2.0 applies as written: keep the `LICENSE` and `NOTICE` files and the copyright notices,
and mark the files you changed.

Third-party names and marks mentioned in this repository (Ghostty, Claude, Claude Code, Codex, macOS and others) belong
to their owners.

Questions: open an issue at https://github.com/haliloncen/zembil/issues.
