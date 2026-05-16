/// Single source of truth for the user-facing app name. Change this constant
/// to rebrand the entire UI without touching individual screens.
const String appName = 'VietCalorie';

/// Slightly shorter handle used in tight UI (chat headers, hero pills, etc).
/// Defaults to [appName] but can be overridden if [appName] grows long.
const String appNameShort = appName;

/// Temporary kill-switch for the AI chat feature (every entry point that
/// opens [CoachChatSheet]). The Coach destination itself (Insights tab) stays
/// visible — only the LLM-backed chat box is hidden, since each call costs
/// money. While false, the following are hidden: the floating chat FAB, the
/// tap action on the home "SAYS" tip card, the Chat segmented tab inside the
/// Coach screen, the Coach hero "Show me how" / "Log a meal" CTAs, and the
/// tip action chips ("Plan it" / "Show how" / "Try it"). Flip to true to
/// re-enable.
const bool kAiChatEnabled = false;
