# The fuzz check: the libFuzzer harness (clang, ASan, UBSan), its seed corpus and a fixed-seed, fixed-count run as the one test.
set(FUZZ_FLAGS -fsanitize=fuzzer,address,undefined -fno-sanitize-recover=undefined -g -O1)

# The code under test, rebuilt with the sanitizers and coverage.
add_executable(player-fuzz fuzz.cpp fdpass.cpp intakes.cpp headers.cpp memfds.cpp ../proto/wallproto.cpp
    ../proto/intake.cpp ../proto/mediamagic.cpp ../src/core/session.cpp ../src/core/policy.cpp ../src/media/header.cpp)
target_include_directories(player-fuzz PRIVATE ../proto)
target_compile_options(player-fuzz PRIVATE ${FUZZ_FLAGS})
target_link_options(player-fuzz PRIVATE ${FUZZ_FLAGS})

add_executable(player-fuzz-seeds seeds.cpp)
target_link_libraries(player-fuzz-seeds PRIVATE wallproto)

set(ISLA_FUZZ_RUNS 1500000 CACHE STRING "inputs the fuzz test runs (about 70 s: the fd passing and memfd targets make syscalls)")
set(corpus ${CMAKE_CURRENT_BINARY_DIR}/corpus)
add_test(NAME player-fuzz
    COMMAND sh -c "rm -rf '${corpus}' && mkdir -p '${corpus}' && \
'$<TARGET_FILE:player-fuzz-seeds>' '${corpus}' && \
'$<TARGET_FILE:player-fuzz>' -seed=1 -runs=${ISLA_FUZZ_RUNS} -max_len=1480 -print_final_stats=1 '${corpus}'")

# The seccomp filter's metadata rules (seccomp-test.cpp): a read only fd's
# mode, owner, times, xattrs and inode flags stay out of reach, System V
# shared memory too, and what the player's modes need still works.
pkg_check_modules(SECCOMP REQUIRED IMPORTED_TARGET libseccomp)
add_executable(player-seccomp seccomp-test.cpp ../src/sys/seccomp/seccomp.cpp)
target_link_libraries(player-seccomp PRIVATE PkgConfig::SECCOMP)
add_test(NAME player-seccomp COMMAND player-seccomp)
