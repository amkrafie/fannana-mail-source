# Decisions

Decisions taken on tmail-flutter, oldest first. Append only: a decision that changes gets a new entry that replaces the old one and cites it. Entry format: the `twake-decisions` skill of [linagora/twake-guidelines](https://github.com/linagora/twake-guidelines/blob/main/skills/twake-decisions/SKILL.md).

Categories: UX, UI, Product, Architecture, Infra, Tech.

## 2026-12-02 · Product · Link the source code from the app

**Decision:** the side menu shows «Source code (AGPL-3.0)» on the version's line, after the version, on every platform, opening `AppConfig.sourceCodeUrl` (`https://github.com/amkrafie/fannana-mail`).
**Why:** Fannana Mail is a fork of Twake Mail (AGPL-3.0), so whoever receives the app must be able to get its source (`docs/fannana/ios-release.md` «Licence»), and App Review's 2.1 request of 2026-12-02 asks for licensed third-party material to be documented (`docs/fannana/app-review.md`). The sidebar already carries the version, so the link sits beside the thing it describes, on the same line: a taller footer took room from the folder list and hid the team mailbox root from the web integration test.
**Open:** the repository is private; it, or a mirror of each released version, must be public before the link works.

## 2026-12-02 · Infra · Publish the source as release snapshots in a separate repository

**Decision:** `AppConfig.sourceCodeUrl` opens `https://github.com/amkrafie/fannana-mail-source`, a public repository holding one commit per released version, committed as «Fannana <support@fannana.net>» with no history. Replaces the URL in «Link the source code from the app» above; the link itself stays where it is.
**Why:** making this repository public would publish its history: commit authors' personal addresses, a personal domain in the docs, and test fixtures named after people. A snapshot per release meets AGPL-3.0 (the source of what users run) and keeps the working history private (owner, 2026-12-02). The same change renames the tests' sample address to `store-review@`, so no real first name is used in the tests, and drops the personal domain from `docs/fannana/ios-release.md`.
**How:** `docs/fannana/ios-release.md` «Licence» gives the steps for each release.
