# WhatsApp

WhatsApp's website, restyled to look like the island.

`WhatsApp.qml` is the singleton, built on the web apps base, and lists the partials of `web/` in order. The script reads the page by id, `data-testid`, role and aria attributes, not by WhatsApp's hashed class names, and leaves alone what it cannot find.

- The shared base: [`web/`](../web/README.md)

<!-- pages:start -->

## Small folders

- `web/`: The CSS and JS partials injected into WhatsApp Web.

## Files

- `WhatsApp.qml`: WhatsApp service: WhatsApp Web as the island's web app, its links, unread count and saved state.
- `WhatsAppLinks.qml`: WhatsApp links: the WhatsApp Web page for a whatsapp:// link, wa.me, a send link or a group invite.
- `WhatsAppView.qml`: WhatsApp activity: the island grows into a zoomable window hosting the shared WhatsApp Web page.

<!-- pages:end -->
