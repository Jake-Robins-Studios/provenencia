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
	Count func() int // recorded as "count" after the last run; nil: none; WithinRatio ignores it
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

// sample is the median of each side over n runs, or slowN when a side's first
// run takes over five seconds. The sides run in turn, run by run, so a load
// that comes and goes lands on all of them. It returns the runs taken.
func sample(sides []Timed, n, slowN int) ([]time.Duration, int) {
	ds := make([][]time.Duration, len(sides))
	for i, m := range sides {
		d := runOnce(m)
		if d > slowRun {
			n = slowN
		}
		ds[i] = append(make([]time.Duration, 0, n), d)
	}
	for r := 1; r < n; r++ {
		for i, m := range sides {
			ds[i] = append(ds[i], runOnce(m))
		}
	}
	med := make([]time.Duration, len(sides))
	for i := range ds {
		med[i] = median(ds[i])
	}
	return med, n
}

// verdict is what the decision rule found.
type verdict struct {
	med        []time.Duration // the medians that decided
	runs       int             // how many runs they are of
	first      []time.Duration // the first set's medians, when the retry ran
	firstRuns  int
	retried    bool
	overBudget bool
}

// decide is the one rule every budget uses: the median of 7 runs of each side;
// over, the median of 21 decides. A budget-free figure passes over as nil.
func decide(sides []Timed, over func(med []time.Duration) bool) verdict {
	for _, m := range sides {
		warm(m)
	}
	med, n := sample(sides, firstRuns, slowFirst)
	v := verdict{med: med, runs: n}
	if over != nil && over(med) {
		v.first, v.firstRuns, v.retried = med, n, true
		v.med, v.runs = sample(sides, retryRuns, slowRetry)
		v.overBudget = over(v.med)
	}
	return v
}

// once is the figure outside go-perf: each side warmed if it asks, then run once.
func once(sides ...Timed) []time.Duration {
	out := make([]time.Duration, len(sides))
	for _, m := range sides {
		warm(m)
	}
	for i, m := range sides {
		out[i] = runOnce(m)
	}
	return out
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
		d := once(m)[0]
		t.Logf("%s: %v (not checked outside go-perf)", what, d)
		return d
	}
	v := decide([]Timed{m}, nil)
	d := v.med[0]
	t.Logf("%s: %v (median of %d runs)", what, d, v.runs)
	record(t, entry{What: what, NS: d, Runs: v.runs, Count: m.count()})
	return d
}

// Within fails the test when what takes longer than budget: in go-perf, by the
// decision rule; elsewhere it only logs. It returns the figure.
func Within(t testing.TB, what string, budget time.Duration, m Timed) time.Duration {
	t.Helper()
	needPerfName(t)
	if !On() {
		d := once(m)[0]
		t.Logf("%s: %v (budget %v, not checked outside go-perf)", what, d, budget)
		return d
	}
	v := decide([]Timed{m}, func(med []time.Duration) bool { return med[0] > budget })
	d := v.med[0]
	e := entry{What: what, NS: d, BudgetNS: budget, Runs: v.runs, Retried: v.retried, Count: m.count()}
	record(t, e)
	if v.overBudget {
		t.Errorf("%s took %v, over the %v budget (median of %d runs, after a median of %d of %v)",
			what, d, budget, v.runs, v.firstRuns, v.first[0])
		return d
	}
	t.Logf("%s: %v (budget %v)", what, d, budget)
	return d
}

// WithinRatio fails the test when num takes more than ratio times den. The two
// run in interleaved pairs, so a load that comes and goes lands on both. It
// returns the two medians. It records no count: Count is ignored.
func WithinRatio(t testing.TB, what string, ratio float64, num, den Timed) (n, d time.Duration) {
	t.Helper()
	needPerfName(t)
	if !On() {
		m := once(num, den)
		t.Logf("%s: %v against %v (ratio %.2f, not checked outside go-perf)", what, m[0], m[1], ratio)
		return m[0], m[1]
	}
	v := decide([]Timed{num, den}, func(med []time.Duration) bool {
		return float64(med[0]) > ratio*float64(med[1])
	})
	n, d = v.med[0], v.med[1]
	record(t, entry{What: what, NS: n, DenNS: d, Ratio: ratio, Runs: v.runs, Retried: v.retried})
	if v.overBudget {
		t.Errorf("%s took %v against %v, over the %.2f ratio (median of %d pairs, after a median of %d of %v against %v)",
			what, n, d, ratio, v.runs, v.firstRuns, v.first[0], v.first[1])
		return n, d
	}
	t.Logf("%s: %v against %v (ratio %.2f)", what, n, d, ratio)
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

// AtMost guards an algorithm by a count: it fails the test when count is over
// bound (inclusive), and logs both. A bound "fewer than N" is N-1.
func AtMost(t testing.TB, what string, count, bound int64) {
	t.Helper()
	t.Logf("%s: %d (bound %d)", what, count, bound)
	if count > bound {
		t.Errorf("%s: %d, want at most %d", what, count, bound)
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
		Test:     t.Name(),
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
