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
