// Package perftest is where every Go timing check lives. A budget is checked
// only when PROVENENCIA_PERF=1, which scripts/check-pr.sh sets for its go-perf
// step on the user's Mac, one package at a time. Every other run (CI, go test,
// go-verify) runs the same test on a small fixture, logs the figure and
// checks no time.
//
// A timing test's top-level name ends in Perf, so go-perf finds it with
// -run 'Perf$'; Within and WithinRatio fail a test that does not. A guard on an
// algorithm does not time: it counts work (core/workcount, Linear).
//
// One decision rule serves every budget: the median of 7 runs; over budget,
// the median of 21 decides.
package perftest

import (
	"encoding/json"
	"fmt"
	"os"
	"runtime"
	"slices"
	"strings"
	"testing"
	"time"

	"github.com/Jake-Robins-Studios/provenencia/core/workcount"
)

const (
	// Env is "1" in go-perf.
	Env = "PROVENENCIA_PERF"
	// LogEnv is the history file; unset, no figure is recorded.
	LogEnv = "PROVENENCIA_PERF_LOG"
	// CommitEnv is the sha of the commit the figures belong to.
	CommitEnv = "PROVENENCIA_PERF_COMMIT"
	// DirtyEnv is "1" when the tree had changes the commit does not hold.
	DirtyEnv = "PROVENENCIA_PERF_DIRTY"
)

const (
	firstRuns  = 7
	retryRuns  = 21
	slowRun    = 5 * time.Second
	slowFirst  = 3
	slowRetry  = 7
	linearSlop = 2.5
)

// on and timeRun are what the package's own tests replace.
var (
	on      = func() bool { return os.Getenv(Env) == "1" }
	timeRun = func(run func()) time.Duration {
		start := time.Now()
		run()
		return time.Since(start)
	}
)

// On reports whether budgets are checked: only in go-perf.
func On() bool { return on() }

// Size is full when budgets are checked and small otherwise, so the ordinary
// run builds a fixture that is cheap and go-perf builds the real one.
func Size(full, small int) int {
	if On() {
		return full
	}
	return small
}

// Timed is one thing to time.
type Timed struct {
	Setup func()     // before each run, untimed; nil: none
	Run   func()     // timed
	Warm  bool       // one untimed Run before the first
	Count func() int // recorded as "count" after the last run; nil: none
}

// Since times one call. Benchmarks use it; a test uses Within or Measure.
func Since(call func()) time.Duration { return timeRun(call) }

// runOnce is one run of m: setup, a collection, then the timed Run.
func runOnce(m Timed) time.Duration {
	if m.Setup != nil {
		m.Setup()
	}
	runtime.GC()
	return timeRun(m.Run)
}

// warm runs m once untimed when it asks to.
func warm(m Timed) {
	if !m.Warm {
		return
	}
	if m.Setup != nil {
		m.Setup()
	}
	m.Run()
}

func median(ds []time.Duration) time.Duration {
	s := slices.Clone(ds)
	slices.Sort(s)
	return s[len(s)/2]
}

// runs is n runs of m; the first is the one that decides whether the machine
// is slow, so it returns with how many were asked for.
func runs(m Timed, n int) []time.Duration {
	out := make([]time.Duration, 0, n)
	for i := 0; i < n; i++ {
		out = append(out, runOnce(m))
	}
	return out
}

// measureSet is the median of the runs a Timed gets: 7, or 3 when the first
// run takes over five seconds. The first run's duration is returned so a
// retry knows the machine is slow.
func measureSet(m Timed, n, slowN int) (time.Duration, int) {
	first := runOnce(m)
	if first > slowRun {
		n = slowN
	}
	ds := append([]time.Duration{first}, runs(m, n-1)...)
	return median(ds), n
}

func (m Timed) count() *int {
	if m.Count == nil {
		return nil
	}
	c := m.Count()
	return &c
}

// topLevel is the name of the top-level test t belongs to.
func topLevel(t testing.TB) string {
	name := t.Name()
	if i := strings.IndexByte(name, '/'); i >= 0 {
		name = name[:i]
	}
	return name
}

func needPerfName(t testing.TB) {
	t.Helper()
	if name := topLevel(t); !strings.HasSuffix(name, "Perf") {
		t.Fatalf("%s: a timing test's name ends in Perf, so go-perf runs it", name)
	}
}

// Measure runs m for a figure no budget decides: once outside go-perf, the
// median of 7 in it. It returns the figure.
func Measure(t testing.TB, what string, m Timed) time.Duration {
	t.Helper()
	if !On() {
		warm(m)
		d := runOnce(m)
		t.Logf("%s: %v (not checked outside go-perf)", what, d)
		return d
	}
	warm(m)
	d, n := measureSet(m, firstRuns, slowFirst)
	t.Logf("%s: %v (median of %d runs)", what, d, n)
	record(t, entry{What: what, NS: d, Runs: n, Count: m.count()})
	return d
}

// Within fails the test when what takes longer than budget: in go-perf, by the
// decision rule; elsewhere it only logs. It returns the figure.
func Within(t testing.TB, what string, budget time.Duration, m Timed) time.Duration {
	t.Helper()
	needPerfName(t)
	if !On() {
		warm(m)
		d := runOnce(m)
		t.Logf("%s: %v (budget %v, not checked outside go-perf)", what, d, budget)
		return d
	}
	warm(m)
	d, n := measureSet(m, firstRuns, slowFirst)
	e := entry{What: what, NS: d, BudgetNS: budget, Runs: n}
	if d > budget {
		m7, first := d, n
		d, n = measureSet(m, retryRuns, slowRetry)
		e.NS, e.Runs, e.Retried = d, n, true
		if d > budget {
			e.Count = m.count()
			record(t, e)
			t.Errorf("%s took %v, over the %v budget (median of %d runs, after a median of %d of %v)",
				what, d, budget, n, first, m7)
			return d
		}
	}
	e.Count = m.count()
	t.Logf("%s: %v (budget %v)", what, d, budget)
	record(t, e)
	return d
}

// WithinRatio fails the test when num takes more than ratio times den. The two
// run in interleaved pairs, so a load that comes and goes lands on both. It
// returns the two medians.
func WithinRatio(t testing.TB, what string, ratio float64, num, den Timed) (n, d time.Duration) {
	t.Helper()
	needPerfName(t)
	if !On() {
		warm(num)
		warm(den)
		n, d = runOnce(num), runOnce(den)
		t.Logf("%s: %v against %v (ratio %.2f, not checked outside go-perf)", what, n, d, ratio)
		return n, d
	}
	warm(num)
	warm(den)
	pairs := func(count, slowCount int) (time.Duration, time.Duration, int) {
		n0, d0 := runOnce(num), runOnce(den)
		if n0 > slowRun || d0 > slowRun {
			count = slowCount
		}
		ns, ds := []time.Duration{n0}, []time.Duration{d0}
		for i := 1; i < count; i++ {
			ns = append(ns, runOnce(num))
			ds = append(ds, runOnce(den))
		}
		return median(ns), median(ds), count
	}
	n, d, runsN := pairs(firstRuns, slowFirst)
	e := entry{What: what, NS: n, DenNS: d, Ratio: ratio, Runs: runsN}
	over := func() bool { return float64(n) > ratio*float64(d) }
	if over() {
		n7, d7, first := n, d, runsN
		n, d, runsN = pairs(retryRuns, slowRetry)
		e.NS, e.DenNS, e.Runs, e.Retried = n, d, runsN, true
		if over() {
			record(t, e)
			t.Errorf("%s took %v against %v, over the %.2f ratio (median of %d pairs, after a median of %d of %v against %v)",
				what, n, d, ratio, runsN, first, n7, d7)
			return n, d
		}
	}
	t.Logf("%s: %v against %v (ratio %.2f)", what, n, d, ratio)
	record(t, e)
	return n, d
}

// Linear guards an algorithm by its work: it runs run at n/2 and at n against
// c and fails when the count at n is 0 or over 2.5 times the count at n/2.
// Quadratic work reads four times at double size; a counter that misses the
// work reads 0.
func Linear(t testing.TB, what string, c *workcount.Counter, run func(n int), n int) {
	t.Helper()
	half := c.During(func() { run(n / 2) })
	full := c.During(func() { run(n) })
	t.Logf("%s: %d %s at n=%d, %d at n=%d", what, half, c.Name(), n/2, full, n)
	if full == 0 {
		t.Errorf("%s: no %s counted at n=%d; the counter misses the work", what, c.Name(), n)
		return
	}
	if float64(full) > linearSlop*float64(half) {
		t.Errorf("%s: %d %s at n=%d is over %.1f x the %d at n=%d; the work is not linear",
			what, full, c.Name(), n, linearSlop, half, n/2)
	}
}

// entry is one line of the history file.
type entry struct {
	What     string
	NS       time.Duration
	BudgetNS time.Duration
	Ratio    float64
	DenNS    time.Duration
	Runs     int
	Retried  bool
	Count    *int
}

type line struct {
	Commit   string  `json:"commit"`
	Dirty    bool    `json:"dirty"`
	At       string  `json:"at"`
	Test     string  `json:"test"`
	What     string  `json:"what"`
	NS       int64   `json:"ns"`
	BudgetNS int64   `json:"budget_ns"`
	Ratio    float64 `json:"ratio,omitempty"`
	DenNS    int64   `json:"den_ns,omitempty"`
	Runs     int     `json:"runs"`
	Retried  bool    `json:"retried"`
	Count    *int    `json:"count,omitempty"`
}

// record appends e to the history file when LogEnv names one. A file that
// cannot be written fails the test: a silent gap would read as no creep.
func record(t testing.TB, e entry) {
	t.Helper()
	path := os.Getenv(LogEnv)
	if path == "" {
		return
	}
	b, err := json.Marshal(line{
		Commit:   os.Getenv(CommitEnv),
		Dirty:    os.Getenv(DirtyEnv) == "1",
		At:       time.Now().UTC().Format(time.RFC3339),
		Test:     topLevel(t),
		What:     e.What,
		NS:       int64(e.NS),
		BudgetNS: int64(e.BudgetNS),
		Ratio:    e.Ratio,
		DenNS:    int64(e.DenNS),
		Runs:     e.Runs,
		Retried:  e.Retried,
		Count:    e.Count,
	})
	if err != nil {
		t.Fatalf("perftest: %v", err)
	}
	f, err := os.OpenFile(path, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0o644)
	if err != nil {
		t.Fatalf("perftest: %s: %v", LogEnv, err)
	}
	defer f.Close()
	if _, err := fmt.Fprintf(f, "%s\n", b); err != nil {
		t.Fatalf("perftest: %s: %v", LogEnv, err)
	}
}
