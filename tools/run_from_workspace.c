// Starts a test bundle that Xcode runs from the repository's root. Bazel makes `#filePath` relative to that
// root, and `bazel test` runs from a copy of it, but Xcode runs tests from elsewhere, so a test that finds
// the repository's files through `#filePath` (SOURCE_READING_TESTS in scripts/modules.py) wouldn't.
//
// C, because a test has nowhere to do this itself: Swift has no code that runs as an image loads, and the
// tests are the README's examples, verbatim. rules_xcodeproj's schemes set the variable.

#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

__attribute__((constructor)) static void run_from_workspace(void) {
    const char *workspace = getenv("BUILD_WORKSPACE_DIRECTORY");
    if (workspace != NULL && chdir(workspace) != 0) {
        perror("tools/run_from_workspace.c: chdir to BUILD_WORKSPACE_DIRECTORY");
    }
}
