package main

import (
	"os/exec"
	"strings"
	"testing"
)

// Opened from Spotlight or the Dock, the app has no locale, unlike in a terminal. Accents have to survive that.
func TestClipboardKeepsAccentsWithoutLocale(t *testing.T) {
	const want = "canción “ñandú” — 日本"

	// A side pasteboard, so the test never touches what the user has copied
	copyCmd := exec.Command("pbcopy", "-pboard", "ruler")
	copyCmd.Env = append(copyCmd.Environ(), "LC_ALL=en_US.UTF-8")
	copyCmd.Stdin = strings.NewReader(want)
	if err := copyCmd.Run(); err != nil {
		t.Skipf("no pasteboard here: %v", err)
	}

	for _, name := range []string{"LANG", "LC_ALL", "LC_CTYPE"} {
		t.Setenv(name, "")
	}
	useUTF8Clipboard()

	got, err := exec.Command("pbpaste", "-pboard", "ruler").Output()
	if err != nil {
		t.Fatal(err)
	}
	if string(got) != want {
		t.Errorf("got %q, want %q", got, want)
	}
}
