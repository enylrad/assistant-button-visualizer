# Writing code

- Names say what the value is: `center`, never `c`, also for parameters. Only `x`, `y`, `i`, `it` in a short lambda and
  `e` in a `catch`.
- Every number has a name. Colors live once, in the design system, and so do the measures and timings that are shared;
  one that a single file uses is a private constant in it.
- Something used twice is named once; repeated code becomes a helper.
- Comments say why, a constraint or a consequence. They never restate a name or mention who asked for it.
- Use the current, typed API of the platform before a library, and a library before a workaround.
- Logic first, with its tests; then data; then screens. A screen only shows logic, it does not hold it.
- Every screen and reusable component has a preview beside it, one per meaningful state, with made-up data.
- Every text is translated to all the languages of the product. Where there is a keyboard, every action works with it.
