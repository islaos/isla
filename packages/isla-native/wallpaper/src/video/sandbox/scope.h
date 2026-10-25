// Scope: whether the player can run in a systemd user scope with its caps, probed off the GUI thread, a failure retried after a backoff.
#pragma once

#include <QtCore/qstring.h>
#include <QtCore/qstringlist.h>

#include <functional>

class QObject;

// The scope (MemoryMax 1G, MemorySwapMax 0, CPUQuota 200%, TasksMax 64)
// is probed by running `true` in one, asynchronously. Until the first
// answer nothing spawns (whenDecided); then each spawn takes the answer
// as it is: with the scope, or in bubblewrap alone (an isla-sandbox, no
// user manager, a failed probe), when the item says so ("Running without
// resource limits"). A failed probe is tried again after 1 minute,
// doubling up to 15 minutes; without a user manager it never is.
namespace Scope {

// Runs `then` (on the GUI thread, with `context` alive) once the first
// probe has answered; at once, returning true, when it already has.
bool whenDecided(QObject *context, const std::function<void()> &then);
// systemd-run and its arguments, ending in "--", or empty: bubblewrap
// alone. A failed probe whose backoff has passed is started again here.
QStringList prefix();

} // namespace Scope
