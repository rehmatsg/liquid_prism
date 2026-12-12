Test hooks and fakes from `package:liquid_prism/testing.dart`, for widget
tests only.

Call `PrismTesting.ensureInitialized` before leak tracking starts and
`PrismTesting.reset` between tests. `PrismFakeMenuPlatform` and
`PrismFakeColorPicker` stand in for the native menu and color picker.

Guide: [Testing apps that use Liquid Prism](https://github.com/rehmatsg/liquid_prism/blob/main/doc/testing.md).
