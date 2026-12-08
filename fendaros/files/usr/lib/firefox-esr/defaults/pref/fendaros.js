// FendarOS: MacBook-style scrolling and gestures in the web browser.
// These are defaults; change any of them in about:config.
pref("general.smoothScroll", true);
pref("general.smoothScroll.msdPhysics.enabled", true);     // momentum-style smooth scrolling
pref("apz.gtk.kinetic_scroll.enabled", true);               // keeps gliding after a flick on the touchpad
pref("apz.overscroll.enabled", true);                       // gentle bounce at the end of a page
pref("apz.gtk.touchpad_pinch.enabled", true);               // pinch to zoom
pref("widget.disable-swipe-tracker", false);                // two-finger swipe left/right = back/forward
pref("browser.gesture.swipe.left", "Browser:BackOrBackDuplicate");
pref("browser.gesture.swipe.right", "Browser:ForwardOrForwardDuplicate");
pref("widget.gtk.overlay-scrollbars.enabled", true);        // thin scroll bars that appear while scrolling
pref("browser.tabs.inTitlebar", 1);

// Privacy and safety: HTTPS everywhere (asks before an insecure page), strict
// protection from trackers, and no telemetry. People can change these in Settings.
pref("dom.security.https_only_mode", true);
pref("browser.contentblocking.category", "strict");
pref("privacy.globalprivacycontrol.enabled", true);
pref("privacy.donottrackheader.enabled", true);
pref("datareporting.healthreport.uploadEnabled", false);
pref("datareporting.policy.dataSubmissionEnabled", false);
pref("toolkit.telemetry.enabled", false);
pref("browser.newtabpage.activity-stream.feeds.telemetry", false);
pref("browser.newtabpage.activity-stream.telemetry", false);
pref("app.shield.optoutstudies.enabled", false);
// Passwords: KeePassXC (offline) fills them; Firefox's own saving stays available.
pref("extensions.autoDisableScopes", 3);          // add-ons installed with the system (KeePassXC-Browser) start switched on
