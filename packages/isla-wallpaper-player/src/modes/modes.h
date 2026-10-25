// The three modes Open names, each run to the end of the conversation (they exit, never return).
#pragma once

namespace player {

class Channel;

// Play: GL on Isla's render node, the dmabuf pool (or a memfd after
// Fallback), looping until Quit.
[[noreturn]] void runPlay(Channel &channel, int videoFd);
// Preview: up to 2 s on the processor into a memfd, then replayed.
[[noreturn]] void runPreview(Channel &channel, int videoFd);
// Still: the first frame into a one-slot memfd, then exit.
[[noreturn]] void runStill(Channel &channel, int videoFd);

} // namespace player
