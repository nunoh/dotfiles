// Firefox reads this file from the profile at each start. Link it with
// scripts/mac/firefox.

// Keep the old layout, not the new "Nova" design.
user_pref("browser.nova.enabled", false);
// Load userChrome.css.
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
// Open .nh addresses (home server) as sites, not searches.
user_pref("browser.fixup.domainsuffixwhitelist.nh", true);
// Trust root CAs from the macOS Keychain, such as the home server CA.
user_pref("security.enterprise_roots.enabled", true);
// Sync the toolbar layout (button order, pinned extensions) through Firefox
// Sync, which skips it by default. Needs Settings turned on in Sync.
user_pref("services.sync.prefs.sync.browser.uiCustomization.state", true);
