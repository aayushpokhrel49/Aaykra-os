// Aaykra Firefox ESR preferences
// Telemetry, studies, Pocket, sponsored tiles, nag, blank start page

// Telemetry
pref("toolkit.telemetry.enabled", false);
pref("toolkit.telemetry.archive.enabled", false);
pref("toolkit.telemetry.unified", false);
pref("toolkit.telemetry.unifiedIsOptIn", false);
pref("toolkit.telemetry.prompted", 2);
pref("toolkit.telemetry.newProfilePing.enabled", false);
pref("toolkit.telemetry.shutdownPingSender.enabled", false);
pref("toolkit.telemetry.updatePing.enabled", false);

// Firefox Studies
pref("app.shield.optoutstudies.enabled", false);
pref("app.normandy.enabled", false);
pref("app.normandy.api_url", "");
pref("app.normandy.first_run", false);

// Pocket
pref("extensions.pocket.enabled", false);
pref("extensions.pocket.site", "");
pref("extensions.pocket.oauth.consumer_key", "");
pref("extensions.pocket.api", "");

// Sponsored tiles / Top Sites
pref("browser.newtabpage.activity-stream.feeds.topsites", false);
pref("browser.newtabpage.activity-stream.feeds.snippets", false);
pref("browser.newtabpage.activity-stream.feeds.section.topstories", false);
pref("browser.newtabpage.activity-stream.feeds.section.highlights", false);
pref("browser.newtabpage.activity-stream.default.sites", "");
pref("browser.newtabpage.activity-stream.enabled", false);
pref("browser.newtabpage.enabled", false);

// Default browser prompt
pref("browser.shell.checkDefaultBrowser", false);

// Background experiments
pref("experiments.enabled", false);
pref("experiments.supported", false);
pref("experiments.activeExperiment", false);

// Start page
pref("browser.startup.homepage", "about:blank");
pref("browser.startup.page", 0);
pref("startup.homepage_welcome_url", "");
pref("startup.homepage_welcome_url.additional", "");

// Search
pref("browser.search.defaultenginename", "DuckDuckGo");
pref("browser.search.suggest.enabled", false);

// Privacy
pref("privacy.trackingprotection.enabled", true);
pref("privacy.trackingprotection.pbmode.enabled", true);
pref("privacy.trackingprotection.socialtracking.enabled", true);
pref("privacy.trackingprotection.annotate_channels", true);

// Security
pref("security.tls.version.min", 3);
pref("security.tls.version.max", 4);
pref("network.security.esni.enabled", true);

// Updates
pref("app.update.auto", false);
pref("app.update.background.enabled", false);
pref("app.update.service.enabled", false);