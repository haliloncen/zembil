// Timers: hold() stops the clock with the time each timer has left, release() goes on from there.
import { test, mock } from 'node:test';
import assert from 'node:assert/strict';
import { Timers } from '../src/scripts/timers.ts';

mock.timers.enable({ apis: ['setTimeout', 'setInterval'] });
let now = 0;
const clock = () => now;
const advance = (ms) => { now += ms; mock.timers.tick(ms); };

test('a held timer keeps the time it had left', () => {
  const t = new Timers(clock);
  let fired = 0;
  t.after(1000, () => fired++);
  advance(600);
  t.hold();
  advance(5000);
  assert.equal(fired, 0, 'nothing fires while held');
  t.release();
  advance(399);
  assert.equal(fired, 0, 'it still had 400 ms to go');
  advance(1);
  assert.equal(fired, 1);
  assert.equal(t.pending, 0);
});

test('timers added while held wait for release', () => {
  const t = new Timers(clock);
  let fired = 0;
  t.hold();
  t.after(100, () => fired++);
  advance(1000);
  assert.equal(fired, 0);
  t.release();
  advance(100);
  assert.equal(fired, 1);
});

test('intervals stop while held and run again after', () => {
  const t = new Timers(clock);
  let ticks = 0;
  t.every(100, () => ticks++);
  advance(350);
  assert.equal(ticks, 3);
  t.hold();
  advance(1000);
  assert.equal(ticks, 3);
  t.release();
  advance(200);
  assert.equal(ticks, 5);
  t.clear();
});

test('clear drops everything, held or not', () => {
  const t = new Timers(clock);
  let fired = 0;
  t.after(100, () => fired++);
  t.every(50, () => fired++);
  t.hold();
  t.clear();
  t.release();
  advance(1000);
  assert.equal(fired, 0);
  assert.equal(t.pending, 0);
});

test('hold and release twice in a row change nothing', () => {
  const t = new Timers(clock);
  let fired = 0;
  t.after(300, () => fired++);
  t.hold(); t.hold();
  advance(100);
  t.release(); t.release();
  advance(299);
  assert.equal(fired, 0);
  advance(1);
  assert.equal(fired, 1);
});
