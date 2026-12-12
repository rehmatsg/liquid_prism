/// Test hooks and fakes for apps built with Liquid Prism.
///
/// Import this library from `test/` files only. Call
/// `PrismTesting.ensureInitialized` in test setup, reset global state with
/// `PrismTesting.reset`, and use `PrismFakeMenuPlatform` or
/// `PrismFakeColorPicker` to drive native menu and color picker interactions
/// in widget tests.
library;

export 'src/testing/prism_testing.dart'
    show PrismFakeColorPicker, PrismFakeMenuPlatform, PrismTesting;
