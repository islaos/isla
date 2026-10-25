// The player's few stderr lines (Isla reads and bounds them, then closes the pipe) and its monotonic clock.
#pragma once

#include <cstdarg>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <ctime>

namespace player {

// Lines a start may write: Isla keeps 20, then closes the pipe (a write
// then fails with EPIPE, SIGPIPE is ignored). ISLA_PLAYER_MPV_LOG lifts it.
constexpr int kMaxLogLines = 12;

// Whether one more line may go out.
inline bool logBudget()
{
    static const bool verbose = std::getenv("ISLA_PLAYER_MPV_LOG") != nullptr;
    static int lines = 0;
    return verbose || lines++ < kMaxLogLines;
}

// One line, prefixed. Never per frame.
[[gnu::format(printf, 1, 2)]] inline void logLine(const char *format, ...)
{
    if (!logBudget())
        return;
    std::va_list args;
    va_start(args, format);
    std::fputs("isla-wallpaper-player: ", stderr);
    std::vfprintf(stderr, format, args);
    std::fputc('\n', stderr);
    va_end(args);
}

inline int64_t nowUs()
{
    timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return int64_t(t.tv_sec) * 1000000 + t.tv_nsec / 1000;
}

// When the player started (main reads it first thing).
inline int64_t startedUs()
{
    static const int64_t started = nowUs();
    return started;
}

} // namespace player