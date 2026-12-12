Glass surfaces and the shapes, groups and visibility animations around them.

Call `Prism.initialize` before `runApp` to preload the shaders. A
`PrismSurface` draws one piece of glass: `PrismGlass` picks its material and
`PrismShape` its contour. Surfaces in a `PrismGroup` merge as they approach,
`PrismUnion` draws glass as one shape with the rest of its union, and
`PrismVisibility` animates glass in and out.

Guide: [Surfaces](https://github.com/rehmatsg/liquid_prism/blob/main/doc/components/surfaces.md).
