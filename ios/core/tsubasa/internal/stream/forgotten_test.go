// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

package stream

import (
	"fmt"
	"testing"
	"testing/synctest"
	"time"
)

func TestForgottenExpiry(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		c := newConn(Config{Client: true, MaxStreams: 1})
		batch := time.Now()
		time.Sleep(time.Second)
		c.peerStream(2)
		if c.peerStream(4) != nil {
			t.Fatal("accepted a stream beyond the limit")
		}
		time.Sleep(time.Second)
		// The reset belongs to the same receive batch as the refused open.
		c.onFrames([]frame{{typ: fReset, id: 6}, {typ: fReset, id: 6}}, batch)
		c.lateData(4, 30)
		c.lateData(4, 20)
		time.Sleep(time.Minute - time.Second)
		c.reap(nil)
		if len(c.goneOrder) != 2 || len(c.forgotten) != 2 || c.forgotten[4].high != 30 || c.connConsumedBase != 30 {
			t.Fatal("duplicate, early expiry or wrong credit")
		}
		time.Sleep(time.Nanosecond)
		c.reap(nil)
		if len(c.goneOrder) != 1 || c.goneOrder[0] != 6 || len(c.forgotten) != 1 {
			t.Fatal("only the refused open should have expired")
		}
		time.Sleep(time.Second)
		c.reap(nil)
		if len(c.goneOrder) != 0 || len(c.forgotten) != 0 {
			t.Fatal("reset did not expire")
		}
	})
}

func TestForgottenThaw(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		cfg := Config{Client: true, Send: func(uint8, []byte, bool) error { return nil }}
		c := newConn(cfg)
		c.givenUp(2)
		c.givenUp(4)
		c.lateData(2, 31)
		f := c.freeze()
		time.Sleep(2 * time.Minute)
		d, _ := Thaw(cfg, f)
		defer d.Drop()
		d.Wake()
		synctest.Wait()
		if len(d.forgotten) != 2 || d.forgotten[2].high != 31 {
			t.Fatal("lost history on thaw")
		}
		time.Sleep(time.Minute + time.Nanosecond)
		d.Wake()
		synctest.Wait()
		if len(d.forgotten) != 0 || len(d.goneOrder) != 0 {
			t.Fatal("restored entries did not expire")
		}
	})
}

func BenchmarkForgotten(b *testing.B) {
	for _, n := range []int{1, 1024, 1025, 8192} {
		b.Run(fmt.Sprint(n), func(b *testing.B) {
			c := newConn(Config{Client: true})
			for i := range n {
				c.givenUp(uint64(2*i + 2))
			}
			c.reap(nil)
			for b.Loop() {
				c.reap(nil)
			}
		})
	}
}

// Keep the table full and expire one entry per turn without waiting a minute.
func BenchmarkForgottenTurnover(b *testing.B) {
	c := newConn(Config{Client: true})
	const n = 2048
	for i := range n {
		c.givenUp(uint64(2*i + 2))
	}
	old := goneStream{at: time.Now().Add(-2 * time.Minute)}
	id := uint64(2)
	for b.Loop() {
		c.forgotten[id] = old
		c.reap(nil)
		c.givenUp(id)
		id = id%(2*n) + 2
	}
	if len(c.forgotten) != n {
		b.Fatal("unexpected history size")
	}
}
