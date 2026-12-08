package perftest

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/workcount"
)

// fakeTB records what a test would log and fail; a Fatalf stops the call.
type fakeTB struct {
	testing.TB
	name   string
	logs   []string
	errors []string
}

type stopped struct{}

func (f *fakeTB) Name() string { return f.name }
func (f *fakeTB) Helper()      {}
func (f *fakeTB) Logf(format string, a ...any) {
	f.logs = append(f.logs, fmt.Sprintf(format, a...))
}
func (f *fakeTB) Errorf(format string, a ...any) {
	f.errors = append(f.errors, fmt.Sprintf(format, a...))
}
func (f *fakeTB) Fatalf(format string, a ...any) {
	f.Errorf(format, a...)
	panic(stopped{})
}

// call runs fn against a fake test named name and returns it.
func call(name string, fn func(f *fakeTB)) *fakeTB {
	f := &fakeTB{name: name}
	func() {
		defer func() {
			if r := recover(); r != nil {
				if _, ok := r.(stopped); !ok {
					panic(r)
				}
			}
		}()
		fn(f)
	}()
	return f
}

// script makes timeRun return the given durations in order, then the last.
func script(t *testing.T, on_ bool, ds ...time.Duration) *int {
	t.Helper()
	oldOn, oldRun := on, timeRun
	t.Cleanup(func() { on, timeRun = oldOn, oldRun })
	on = func() bool { return on_ }
	calls := 0
	timeRun = func(run func()) time.Duration {
		run()
		i := calls
		calls++
		if i >= len(ds) {
			i = len(ds) - 1
		}
		return ds[i]
	}
	return &calls
}

// alternate is a, b, a, b ... for n pairs, the order interleaved pairs time in.
func alternate(a, b time.Duration, n int) []time.Duration {
	var out []time.Duration
	for i := 0; i < n; i++ {
		out = append(out, a, b)
	}
	return out
}

func repeat(d time.Duration, n int) []time.Duration {
	out := make([]time.Duration, n)
	for i := range out {
		out[i] = d
	}
	return out
}

func TestWithinOutsidePerf(t *testing.T) {
	t.Run("a budget no run could meet passes, run once", func(t *testing.T) {
		on = func() bool { return false }
		t.Cleanup(func() { on = func() bool { return os.Getenv(Env) == "1" } })
		runs := 0
		Within(t, "slow", time.Nanosecond, Timed{Run: func() { runs++; time.Sleep(time.Millisecond) }})
		if runs != 1 {
			t.Errorf("Run called %d times, want 1", runs)
		}
	})
	t.Run("Warm adds one run", func(t *testing.T) {
		on = func() bool { return false }
		t.Cleanup(func() { on = func() bool { return os.Getenv(Env) == "1" } })
		runs := 0
		Within(t, "slow", time.Nanosecond, Timed{Run: func() { runs++ }, Warm: true})
		if runs != 2 {
			t.Errorf("Run called %d times, want 2", runs)
		}
	})
	t.Run("the log line says it was not checked", func(t *testing.T) {
		script(t, false, time.Second)
		f := call("TestXPerf", func(f *fakeTB) {
			Within(f, "read", time.Millisecond, Timed{Run: func() {}})
		})
		if len(f.errors) != 0 || len(f.logs) != 1 || !strings.Contains(f.logs[0], "read: 1s (budget 1ms, not checked outside go-perf)") {
			t.Errorf("errors %v, logs %v", f.errors, f.logs)
		}
	})
}

func TestWithinDecides(t *testing.T) {
	t.Run("7 over then 21 under passes and retries", func(t *testing.T) {
		ds := append(repeat(20*time.Millisecond, 7), repeat(5*time.Millisecond, 21)...)
		calls := script(t, true, ds...)
		path := filepath.Join(t.TempDir(), "log.jsonl")
		t.Setenv(LogEnv, path)
		f := call("TestXPerf", func(f *fakeTB) {
			Within(f, "read", 10*time.Millisecond, Timed{Run: func() {}})
		})
		if len(f.errors) != 0 {
			t.Errorf("errors %v", f.errors)
		}
		if *calls != 28 {
			t.Errorf("runs = %d, want 28", *calls)
		}
		b, _ := os.ReadFile(path)
		var got map[string]any
		if err := json.Unmarshal(b, &got); err != nil {
			t.Fatalf("record %q: %v", b, err)
		}
		if got["retried"] != true || got["runs"] != float64(21) || got["ns"] != float64(5*time.Millisecond) {
			t.Errorf("record = %s, want retried, 21 runs, the 5ms median", b)
		}
	})
	t.Run("both over fails with the message", func(t *testing.T) {
		script(t, true, 20*time.Millisecond)
		f := call("TestXPerf", func(f *fakeTB) {
			Within(f, "read", 10*time.Millisecond, Timed{Run: func() {}})
		})
		want := "read took 20ms, over the 10ms budget (median of 21 runs, after a median of 7 of 20ms)"
		if len(f.errors) != 1 || f.errors[0] != want {
			t.Errorf("errors %q, want %q", f.errors, want)
		}
	})
	t.Run("7 under stops at 7 runs", func(t *testing.T) {
		calls := script(t, true, time.Millisecond)
		call("TestXPerf", func(f *fakeTB) {
			Within(f, "read", 10*time.Millisecond, Timed{Run: func() {}})
		})
		if *calls != 7 {
			t.Errorf("runs = %d, want 7", *calls)
		}
	})
	t.Run("a slow first run takes 3 then 7", func(t *testing.T) {
		calls := script(t, true, 6*time.Second)
		f := call("TestXPerf", func(f *fakeTB) {
			Within(f, "read", time.Second, Timed{Run: func() {}})
		})
		if *calls != 3+7 || len(f.errors) != 1 {
			t.Errorf("runs = %d (want 10), errors %v", *calls, f.errors)
		}
	})
	t.Run("the median decides, not the fastest", func(t *testing.T) {
		script(t, true, 20*time.Millisecond, 1, 1, 20*time.Millisecond, 20*time.Millisecond, 20*time.Millisecond, 20*time.Millisecond)
		f := call("TestXPerf", func(f *fakeTB) {
			Within(f, "read", 10*time.Millisecond, Timed{Run: func() {}})
		})
		if len(f.errors) != 1 {
			t.Errorf("errors %v, want the median over budget", f.errors)
		}
	})
	t.Run("setup runs before each timed run, and Warm once more", func(t *testing.T) {
		script(t, true, time.Millisecond)
		var log strings.Builder
		call("TestXPerf", func(f *fakeTB) {
			Within(f, "read", time.Second, Timed{
				Setup: func() { log.WriteString("s") },
				Run:   func() { log.WriteString("r") },
				Warm:  true,
			})
		})
		if want := strings.Repeat("sr", 8); log.String() != want {
			t.Errorf("log = %q, want %q", log.String(), want)
		}
	})
}

func TestWithinNeedsPerfName(t *testing.T) {
	script(t, false, time.Millisecond)
	f := call("TestX", func(f *fakeTB) { Within(f, "read", time.Second, Timed{Run: func() {}}) })
	want := "TestX: a timing test's name ends in Perf, so go-perf runs it"
	if len(f.errors) != 1 || f.errors[0] != want {
		t.Errorf("errors %q, want %q", f.errors, want)
	}
	f = call("TestXPerf/sub", func(f *fakeTB) { Within(f, "read", time.Second, Timed{Run: func() {}}) })
	if len(f.errors) != 0 {
		t.Errorf("a subtest of a Perf test failed: %v", f.errors)
	}
	f = call("TestXPerf", func(f *fakeTB) {
		WithinRatio(f, "r", 1, Timed{Run: func() {}}, Timed{Run: func() {}})
	})
	if len(f.errors) != 0 {
		t.Errorf("WithinRatio in a Perf test failed: %v", f.errors)
	}
	f = call("TestY", func(f *fakeTB) {
		WithinRatio(f, "r", 1, Timed{Run: func() {}}, Timed{Run: func() {}})
	})
	if len(f.errors) != 1 {
		t.Errorf("WithinRatio outside a Perf test: errors %v", f.errors)
	}
}

func TestWithinRatioInterleaves(t *testing.T) {
	var order strings.Builder
	script(t, true, alternate(30*time.Millisecond, 10*time.Millisecond, 60)...)
	n, d := WithinRatio(t0(t), "ratio", 3, Timed{Run: func() { order.WriteString("n") }}, Timed{Run: func() { order.WriteString("d") }})
	if want := strings.Repeat("nd", 7); order.String() != want {
		t.Errorf("order = %q, want %q", order.String(), want)
	}
	if n != 30*time.Millisecond || d != 10*time.Millisecond {
		t.Errorf("medians = %v, %v, want 30ms, 10ms", n, d)
	}
	t.Run("over the ratio, both medians decide", func(t *testing.T) {
		script(t, true, alternate(40*time.Millisecond, 10*time.Millisecond, 60)...)
		f := call("TestXPerf", func(f *fakeTB) {
			WithinRatio(f, "ratio", 3, Timed{Run: func() {}}, Timed{Run: func() {}})
		})
		if len(f.errors) != 1 || !strings.Contains(f.errors[0], "over the 3.00 ratio (median of 21 pairs, after a median of 7") {
			t.Errorf("errors %v", f.errors)
		}
	})
	t.Run("under the ratio passes", func(t *testing.T) {
		script(t, true, alternate(30*time.Millisecond, 10*time.Millisecond, 60)...)
		f := call("TestXPerf", func(f *fakeTB) {
			WithinRatio(f, "ratio", 3, Timed{Run: func() {}}, Timed{Run: func() {}})
		})
		if len(f.errors) != 0 {
			t.Errorf("errors %v", f.errors)
		}
	})
}

// t0 is a test named like a Perf test, for the one call that must reach the
// decision rule from this file's own tests.
func t0(t *testing.T) testing.TB { return &fakeTB{TB: t, name: "TestXPerf"} }

func TestRecord(t *testing.T) {
	t.Run("one line with the fields", func(t *testing.T) {
		script(t, true, time.Millisecond)
		path := filepath.Join(t.TempDir(), "log.jsonl")
		t.Setenv(LogEnv, path)
		t.Setenv(CommitEnv, "abc123")
		t.Setenv(DirtyEnv, "1")
		f := call("TestXPerf/sub", func(f *fakeTB) {
			Within(f, "read", time.Second, Timed{Run: func() {}, Count: func() int { return 42 }})
		})
		if len(f.errors) != 0 {
			t.Fatalf("errors %v", f.errors)
		}
		b, err := os.ReadFile(path)
		if err != nil {
			t.Fatal(err)
		}
		lines := strings.Split(strings.TrimSpace(string(b)), "\n")
		if len(lines) != 1 {
			t.Fatalf("lines = %d, want 1", len(lines))
		}
		var got map[string]any
		if err := json.Unmarshal([]byte(lines[0]), &got); err != nil {
			t.Fatal(err)
		}
		for k, want := range map[string]any{
			"commit": "abc123", "dirty": true, "test": "TestXPerf/sub", "what": "read",
			"ns": float64(time.Millisecond), "budget_ns": float64(time.Second), "runs": float64(7),
			"retried": false, "count": float64(42),
		} {
			if got[k] != want {
				t.Errorf("%s = %v, want %v", k, got[k], want)
			}
		}
		if _, ok := got["at"]; !ok {
			t.Error("no at")
		}
	})
	t.Run("subtests with one what stay apart", func(t *testing.T) {
		script(t, true, time.Millisecond)
		path := filepath.Join(t.TempDir(), "log.jsonl")
		t.Setenv(LogEnv, path)
		for _, name := range []string{"TestXPerf/a", "TestXPerf/b"} {
			call(name, func(f *fakeTB) { Within(f, "read", time.Second, Timed{Run: func() {}}) })
		}
		b, _ := os.ReadFile(path)
		if !strings.Contains(string(b), `"test":"TestXPerf/a"`) || !strings.Contains(string(b), `"test":"TestXPerf/b"`) {
			t.Errorf("lines = %s, want both subtest names", b)
		}
	})
	t.Run("no count without Count", func(t *testing.T) {
		script(t, true, time.Millisecond)
		path := filepath.Join(t.TempDir(), "log.jsonl")
		t.Setenv(LogEnv, path)
		call("TestXPerf", func(f *fakeTB) { Measure(f, "m", Timed{Run: func() {}}) })
		b, _ := os.ReadFile(path)
		if strings.Contains(string(b), `"count"`) || !strings.Contains(string(b), `"budget_ns":0`) {
			t.Errorf("line = %s", b)
		}
	})
	t.Run("unset writes no file", func(t *testing.T) {
		script(t, true, time.Millisecond)
		t.Setenv(LogEnv, "")
		f := call("TestXPerf", func(f *fakeTB) { Measure(f, "m", Timed{Run: func() {}}) })
		if len(f.errors) != 0 {
			t.Errorf("errors %v", f.errors)
		}
	})
	t.Run("an unopenable path fails the test", func(t *testing.T) {
		script(t, true, time.Millisecond)
		t.Setenv(LogEnv, filepath.Join(t.TempDir(), "no", "such", "dir", "log"))
		f := call("TestXPerf", func(f *fakeTB) { Measure(f, "m", Timed{Run: func() {}}) })
		if len(f.errors) != 1 {
			t.Errorf("errors %v, want one", f.errors)
		}
	})
	t.Run("outside go-perf nothing is recorded", func(t *testing.T) {
		script(t, false, time.Millisecond)
		path := filepath.Join(t.TempDir(), "log.jsonl")
		t.Setenv(LogEnv, path)
		call("TestXPerf", func(f *fakeTB) { Measure(f, "m", Timed{Run: func() {}}) })
		if _, err := os.Stat(path); err == nil {
			t.Error("a figure was recorded outside go-perf")
		}
	})
}

func TestSize(t *testing.T) {
	script(t, true)
	if got := Size(4000, 500); got != 4000 {
		t.Errorf("Size on = %d, want 4000", got)
	}
	on = func() bool { return false }
	if got := Size(4000, 500); got != 500 {
		t.Errorf("Size off = %d, want 500", got)
	}
}

func TestLinear(t *testing.T) {
	c := workcount.New("steps")
	run := func(cost func(n int) int) func(n int) {
		return func(n int) { c.Add(cost(n)) }
	}
	for _, tc := range []struct {
		name string
		cost func(n int) int
		fail bool
	}{
		{"n", func(n int) int { return n }, false},
		{"constant", func(int) int { return 10 }, false},
		{"n squared", func(n int) int { return n * n }, true},
		{"zero", func(int) int { return 0 }, true},
	} {
		f := call("TestXPerf", func(f *fakeTB) { Linear(f, tc.name, c, run(tc.cost), 1000) })
		if failed := len(f.errors) > 0; failed != tc.fail {
			t.Errorf("%s: errors %v, fail = %v", tc.name, f.errors, tc.fail)
		}
	}
}

func TestAtMost(t *testing.T) {
	for _, tc := range []struct {
		count, bound int64
		fail         bool
	}{{5, 5, false}, {4, 5, false}, {6, 5, true}} {
		f := call("TestXPerf", func(f *fakeTB) { AtMost(f, "steps", tc.count, tc.bound) })
		if failed := len(f.errors) > 0; failed != tc.fail {
			t.Errorf("count %d, bound %d: errors %v, fail = %v", tc.count, tc.bound, f.errors, tc.fail)
		}
	}
}
