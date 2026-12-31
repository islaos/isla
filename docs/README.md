# Docs

Guides by subject: how to work on Isla, how it is built, and the decisions behind each feature.

## Start here

- [Development](development.md): setup, the sandbox, tests, gates and adding
  a glance.
- [Architecture](architecture.md): how the island, the glances, the services,
  the helpers and the Nix modules fit.
- [Contributing](../.github/CONTRIBUTING.md), [`AGENTS.md`](../AGENTS.md) (the
  rules) and [`INDEX.md`](../INDEX.md) (the module
  pages, from the top).

## Working on Isla

- [Sandbox](sandbox.md): testing, fakes and mock comparisons.
- [Qt stack](qt.md): the pinned Qt, its patches and the binary cache.
- [Terms](terms.md): the glossary of user-facing words.
- [Areas and CI](areas/README.md): core, site and storybook.
- [Plugins](plugins/README.md): writing, installing and configuring one, the
  [helper protocol](plugins/protocol.md) and the [design](plugins/design.md).
- [Translating](i18n/README.md): the text files, adding a language and the text gate.

## Features

- [Calendar](calendar.md) and its [provider contract](calendar-provider.md)
- [Mail](mail/README.md)
- [Google Drive in Files](drive/README.md)
- [Wallpaper](wallpaper/README.md)
- [Themes](themes.md)
- [Slack's restyle](slack/README.md)
- [Demo mode](demo/README.md)

## Website

- [The site](../site/README.md): [sources](site/build/sources.md), [build](site/build/build.md),
  [deploy](site/build/deploy.md), [languages](site/content/languages.md),
  [features](site/content/features.md), [claims](site/content/claims.md),
  [components](site/design/components.md), [motion](site/design/motion.md),
  [Try it](site/content/try-it.md), [device budget](site/design/device-budget.md),
  [analytics](site/visitor-data/analytics.md), [privacy](site/visitor-data/privacy.md) and the
  [waitlist](site/visitor-data/waitlist.md).

## Installing and using

- [Configuration](configuration.md): which apps run, their keys and the island's settings, from Nix.
- [islaOS: ISO, VM and installed system](islaos/islaos.md)
- [Arch Linux](distro/arch.md)
- [If the island freezes](freeze.md)
