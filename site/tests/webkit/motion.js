// The live miniatures tick only while seen, in a visible tab, without Reduce Motion: here the turning "hello".
const hello = $('#hello');
hello.scrollIntoView({ block: 'center', behavior: 'instant' });
check('the word is on screen', await until(() => hello.classList.contains('alive'), 5000), 'never alive');
const on = () => [...hello.children].findIndex((s) => s.classList.contains('on'));
let changes = 0, last = on();
const watch = setInterval(() => { const n = on(); if (n !== last) { changes++; last = n; } }, 100);
const count = async (ms) => { changes = 0; await sleep(ms); return changes; };

check('words turn while seen', (await count(4500)) >= 1, 'no change in 4.5 s');
document.documentElement.dataset.motion = 'reduce';
check('they stop when Reduce Motion is turned on', (await count(4500)) === 0, `${changes} changes`);
document.documentElement.dataset.motion = 'full';
check('they turn again when it is turned off', (await count(4500)) >= 1, 'no change in 4.5 s');
window.__hidden = true;
document.dispatchEvent(new Event('visibilitychange'));
check('they stop while the tab is hidden', (await count(4500)) === 0, `${changes} changes`);
clearInterval(watch);
