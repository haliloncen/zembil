// The docs' search: "/" puts the cursor in it, the index loads, results come with the keyboard, Escape closes them.
const input = $('#dq');
key(document.body, '/');
check('"/" focuses the search', document.activeElement === input, `focus on ${document.activeElement?.tagName}`);
input.value = 'split';
input.dispatchEvent(new Event('input', { bubbles: true }));
const listed = await until(() => document.querySelectorAll('#dq-list [role="option"]').length > 0, 4000);
const options = [...document.querySelectorAll('#dq-list [role="option"]')];
check('typing finds pages', listed && options.some((o) => /\/docs\/splits\//.test(o.getAttribute('href'))),
  options.map((o) => `${o.getAttribute('href')}`).join(', '));
check('the field says the list is open', input.getAttribute('aria-expanded') === 'true' && input.getAttribute('aria-activedescendant') === options[0]?.id,
  `${input.getAttribute('aria-expanded')} ${input.getAttribute('aria-activedescendant')}`);
key(input, 'ArrowDown');
check('↓ chooses the next result', options.length < 2 || input.getAttribute('aria-activedescendant') === options[1].id, input.getAttribute('aria-activedescendant'));
check('results stay in the page language', options.every((o) => o.getAttribute('href').startsWith(document.documentElement.lang === 'en' ? '/docs/' : `/${location.pathname.split('/')[1]}/docs/`)),
  options.map((o) => o.getAttribute('href')).join(', '));
input.value = 'zzqqxx';
input.dispatchEvent(new Event('input', { bubbles: true }));
await until(() => !$('.dsearch-none').hidden, 2000);
check('nothing found says so', !$('.dsearch-none').hidden && $('.dsearch-none').textContent.includes('zzqqxx'), $('.dsearch-none').textContent);
key(input, 'Escape');
check('Escape closes the results', $('.dsearch-pop').hidden && input.getAttribute('aria-expanded') === 'false', `${$('.dsearch-pop').hidden}`);
input.value = 'tab';
input.dispatchEvent(new Event('input', { bubbles: true }));
await until(() => document.querySelectorAll('#dq-list [role="option"]').length > 0, 2000);
const first = document.querySelector('#dq-list [role="option"]');
check('results are links to the page and the part', first && /\/docs\/[a-z-]+\/(#[a-z0-9-]+)?$/.test(first.getAttribute('href')), first?.getAttribute('href'));
