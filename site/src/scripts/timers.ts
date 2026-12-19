// Timers that belong to one owner: dropped together, and held together while their owner cannot be seen.
// No DOM here, so that Node can test it (scripts/test.mjs).

type Wait = { fn: () => void; left: number; due: number; id?: ReturnType<typeof setTimeout> };
type Loop = { fn: () => void; ms: number; id?: ReturnType<typeof setInterval> };

export class Timers {
  #waits = new Set<Wait>();
  #loops = new Set<Loop>();
  #held = false;
  #now: () => number;

  constructor(now: () => number = () => performance.now()) {
    this.#now = now;
  }

  /** True between hold() and release(). */
  get held() { return this.#held; }

  /** Pending one-shot timers, for tests. */
  get pending() { return this.#waits.size; }

  after(ms: number, fn: () => void) {
    const w: Wait = { fn, left: Math.max(0, ms), due: 0 };
    this.#waits.add(w);
    if (!this.#held) this.#start(w);
  }

  every(ms: number, fn: () => void) {
    const l: Loop = { fn, ms };
    this.#loops.add(l);
    if (!this.#held) l.id = setInterval(fn, ms);
  }

  /** Stop the clock: every pending timer keeps the time it still had left. */
  hold() {
    if (this.#held) return;
    this.#held = true;
    const now = this.#now();
    for (const w of this.#waits) {
      clearTimeout(w.id);
      w.id = undefined;
      w.left = Math.max(0, w.due - now);
    }
    for (const l of this.#loops) { clearInterval(l.id); l.id = undefined; }
  }

  /** Start the clock again where hold() stopped it. */
  release() {
    if (!this.#held) return;
    this.#held = false;
    for (const w of this.#waits) this.#start(w);
    for (const l of this.#loops) l.id = setInterval(l.fn, l.ms);
  }

  clear() {
    for (const w of this.#waits) clearTimeout(w.id);
    for (const l of this.#loops) clearInterval(l.id);
    this.#waits.clear();
    this.#loops.clear();
  }

  #start(w: Wait) {
    w.due = this.#now() + w.left;
    w.id = setTimeout(() => { this.#waits.delete(w); w.fn(); }, w.left);
  }
}
