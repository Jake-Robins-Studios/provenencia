package workcount_test

import (
	"testing"

	"github.com/Jake-Robins-Studios/provenencia/core/workcount"
)

func TestDuring(t *testing.T) {
	c := workcount.New("things")
	c.Add(5)
	got := c.During(func() { c.Add(3) })
	c.Add(5)
	if got != 3 {
		t.Errorf("During = %d, want 3", got)
	}
}

func TestPaused(t *testing.T) {
	c := workcount.New("things")
	got := c.During(func() {
		c.Add(1)
		workcount.Paused(func() {
			c.Add(10)
			workcount.Paused(func() { c.Add(100) })
			c.Add(10)
		})
		c.Add(1)
	})
	if got != 2 {
		t.Errorf("During = %d, want 2: Add inside Paused counts nothing", got)
	}
}
