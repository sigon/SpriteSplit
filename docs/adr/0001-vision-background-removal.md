# Background removal via macOS Vision framework

We use `VNGenerateForegroundInstanceMaskRequest` (macOS 14+) for background removal, locking the minimum deployment target to Sonoma. The Vision framework provides on-device foreground detection with no network dependency, no API costs, and good results on AI-generated sprite images. The alternative was integrating a third-party API (remove.bg) or an open-source ML model (u2net) — both add external dependencies and complexity. If Vision's detection fails (e.g., no clear subject), the feature silently disables and the user can toggle it off in the toolbar.

**Considered Options:**
- Vision framework (chosen) — system-level, offline, no external deps
- Third-party API — requires network, ongoing cost, privacy concerns with user images
- Open-source ML model — integration burden, model update maintenance, larger binary size

**Consequences:** Minimum macOS version is 14 (Sonoma). Users on older macOS cannot run the app.
