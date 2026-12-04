package database

import (
	"fmt"
	"runtime/debug"

	"github.com/Jake-Robins-Studios/provenencia/core/database/effects"
)

// CommitListener hears a committed write. OnCommit applies the notice.
// Drop discards the listener's state. writes.Run calls Drop on every
// listener when any OnCommit fails, so a partial notice does not stick.
// The canonical graph registers itself when a catalog opens.
type CommitListener interface {
	OnCommit(c effects.Commit) error
	Drop()
}

// Listen registers a listener. The order of OnCommit is registration order.
func (c *Catalog) Listen(l CommitListener) {
	if c == nil || l == nil {
		return
	}
	c.mu.Lock()
	c.listeners = append(c.listeners, l)
	c.mu.Unlock()
}

// Notify delivers a committed write. The first OnCommit error stops delivery
// and Drop runs for every listener, including ones already notified. A panic
// in OnCommit is that error, with its stack.
func (c *Catalog) Notify(commit effects.Commit) error {
	if c == nil {
		return nil
	}
	for _, l := range c.listenersNow() {
		if err := recovered(func() error { return l.OnCommit(commit) }); err != nil {
			c.DropListeners()
			return err
		}
	}
	return nil
}

// DropListeners calls Drop on every listener. writes.RunChanges calls it when
// an after-commit step fails, so no cache keeps state the commit outdated.
func (c *Catalog) DropListeners() {
	if c == nil {
		return
	}
	for _, l := range c.listenersNow() {
		l.Drop()
	}
}

func (c *Catalog) listenersNow() []CommitListener {
	c.mu.Lock()
	defer c.mu.Unlock()
	return append([]CommitListener(nil), c.listeners...)
}

// recovered runs fn and turns a panic into an error that carries the stack.
// Only work after COMMIT uses it: the write has saved, so nothing may fail
// the call.
func recovered(fn func() error) (err error) {
	defer func() {
		if r := recover(); r != nil {
			err = fmt.Errorf("panic: %v\n%s", r, debug.Stack())
		}
	}()
	return fn()
}
