/// Test hooks for apps using Liquid Prism: reset its global state, fake the
/// native menu and color picker, and report system chrome.
///
/// Import it from tests only.
library;

export 'src/testing/prism_testing.dart'
    show PrismFakeColorPicker, PrismFakeMenuPlatform, PrismTesting;
