// Package workcount counts units of work, so a test guards an algorithm by how
// much it did and not by how long it took. A counter lives in the package that
// does the work and always counts: one atomic add.
//
// Counters are process-wide, and a package's tests run serially, so During sees
// only its own call. Work on a goroutine the caller does not wait for is not
// seen by During, so count only work a call finishes before it returns.
package workcount

import "sync/atomic"

// paused is how many Paused calls are running; while it is above zero no
// counter counts.
var paused atomic.Int32

// Counter counts one kind of work.
type Counter struct {
	name string
	n    atomic.Int64
}

// New returns a counter. The name is for messages.
func New(name string) *Counter { return &Counter{name: name} }

// Name is what the counter counts, for failure messages.
func (c *Counter) Name() string { return c.name }

// Add counts n units of work, unless a Paused call is running.
func (c *Counter) Add(n int) {
	if paused.Load() > 0 {
		return
	}
	c.n.Add(int64(n))
}

// During returns what Add added while fn ran.
func (c *Counter) During(fn func()) int64 {
	before := c.n.Load()
	fn()
	return c.n.Load() - before
}

// Paused runs fn with every counter off. Verify mode's rebuilds run inside it,
// so a rebuild that only checks the cache counts nothing.
func Paused(fn func()) {
	paused.Add(1)
	defer paused.Add(-1)
	fn()
}
