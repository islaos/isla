# Shell screens

The shell area puts the island's own screens in Storybook under `Shell/<Screen>`: the closed island at rest, the hub it opens into, the app it launches, the launcher, the button layouts with their click effect, the right click menus, and the whole shell in one live story.

Every screen is built from the kit (`src/kit`) and the pill's motion (`src/pill`, `src/motion/spring.js`). Every state is a history of `{at, state}` steps, so any frame can be linked with `&globals=islaTime:<s>`. All people, apps and content are fictional.

`flows/Shell.jsx` is the whole shell in one island. `shell.spec.json` holds the
numbers to compare with the shell.

- [Design](DESIGN.md): stories, spec tables, changes from the shell.
- [Kit](../kit/README.md) and [pill](../pill/README.md): what the screens are built from.

<!-- pages:start -->

## Small folders

- `closed/`: The island at rest.
- `data/`: Fictional content and the base state of every story.
- `flows/`: Every view in one island, with its handlers.
- `hub/`: The sheet the island opens into.
- `launch/`: The island shape, an app inside it and the flight of its icon.
- `launcher/`: The launcher, its modes and results.

<!-- pages:end -->
