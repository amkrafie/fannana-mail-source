# Vendored for Fannana Mail

A copy of `linagora_design_flutter` (git `linagora/linagora-design-flutter`,
commit 38b7be01cdd11e473be6249c4d5ac2f5e8f7cf34: `lib/`, `assets/`, the
pubspec), referenced from the root `pubspec.yaml` by path. The only change is
the type: the design system's font, TwakeInter, is replaced by Fannana's
(HebasBrush `docs/DESIGN.md` §5) — `FannanaSans` (Readex Pro, Latin and
digits) with `FannanaArabic` (Noto Naskh Arabic) as its fallback for Arabic.
Both are SIL Open Font License 1.1 (assets/fonts/OFL.txt). To pick up
upstream changes, copy the new `lib/` and `assets/images/` over and re-apply
the `_fontFamily` / `_fontFamilyFallback` edits.

Its blues are also recoloured to Fannana's (0A84FF → rose-deep #82485D and
the matching tints), so design-system widgets match the app.
