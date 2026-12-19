// The twelve themes the app's gallery opens with (SettingsKit ThemeCatalog.featured): eight dark, four light.
export interface Theme { id: string; name: string; dark: boolean; fg: string; bg: string; cursor: string; ansi: string[] }

const t = (id: string, name: string, dark: boolean, fg: string, bg: string, cursor: string, ansi: string): Theme =>
  ({ id, name, dark, fg, bg, cursor, ansi: ansi.split(' ').map((c) => '#' + c) });

export const themes: Theme[] = [
  t('wombat', 'Wombat', true, '#cacaca', '#171717', '#bbbbbb', '000000 FF615A B1E969 EBD99C 5DA9F6 E86AFF 82FFF7 DEDACF 6B6B6B F58C80 DDF88F EEE5B2 A5C7FF DDAAFF B7FFF9 FFFFFF'),
  t('grafit', 'Grafit', true, '#e3e3e6', '#1c1c1e', '#e3e3e6', '3A3A3C FF6961 67D17A F5C85B 6CB0FF D79BFF 6FD6E0 D1D1D6 8E8E93 FF8A84 8BE39A FFD97D 93C5FF E4B8FF 98E6EE FFFFFF'),
  t('nord', 'Nord', true, '#d8dee9', '#2e3440', '#d8dee9', '3B4252 BF616A A3BE8C EBCB8B 81A1C1 B48EAD 88C0D0 E5E9F0 7B88A1 BF616A A3BE8C EBCB8B 81A1C1 B48EAD 8FBCBB ECEFF4'),
  t('gruvbox', 'Gruvbox Dark', true, '#ebdbb2', '#282828', '#ebdbb2', '282828 FB4934 B8BB26 FABD2F 83A598 D3869B 8EC07C A89984 928374 FB4934 B8BB26 FABD2F 83A598 D3869B 8EC07C EBDBB2'),
  t('tokyo', 'Tokyo Night', true, '#c0caf5', '#1a1b26', '#c0caf5', '15161E F7768E 9ECE6A E0AF68 7AA2F7 BB9AF7 7DCFFF A9B1D6 6B7394 F7768E 9ECE6A E0AF68 7AA2F7 BB9AF7 7DCFFF C0CAF5'),
  t('mocha', 'Catppuccin Mocha', true, '#cdd6f4', '#1e1e2e', '#f5e0dc', '45475A F38BA8 A6E3A1 F9E2AF 89B4FA F5C2E7 94E2D5 BAC2DE 7F849C F38BA8 A6E3A1 F9E2AF 89B4FA F5C2E7 94E2D5 FFFFFF'),
  t('rose', 'Rosé Pine', true, '#e0def4', '#191724', '#e0def4', '26233A EB6F92 8FC1B5 F6C177 9CCFD8 C4A7E7 EBBCBA E0DEF4 6E6A86 EB6F92 8FC1B5 F6C177 9CCFD8 C4A7E7 EBBCBA FFFFFF'),
  t('dracula', 'Dracula', true, '#f8f8f2', '#282a36', '#f8f8f2', '21222C FF5555 50FA7B F1FA8C BD93F9 FF79C6 8BE9FD F8F8F2 6272A4 FF6E6E 69FF94 FFFFA5 D6ACFF FF92DF A4FFFF FFFFFF'),
  t('gun', 'Gün', false, '#1d1d1f', '#fbfbfd', '#1d1d1f', '1D1D1F C4001A 16702F 7D5200 0054BD 9229A6 006A78 6E6E73 86868B C4001A 16702F 7D5200 0054BD 9229A6 006A78 1D1D1F'),
  t('kagit', 'Kâğıt', false, '#322e28', '#f6f1e6', '#322e28', '322E28 A82B25 44701A 845808 255A8A 84386F 22696A 7A7365 8F8778 A82B25 44701A 845808 255A8A 84386F 22696A 322E28'),
  t('gacik', 'Gruvbox Light', false, '#3c3836', '#fbf1c7', '#3c3836', '3C3836 9D0006 686000 8A5200 076678 8F3F71 35684C 7C6F64 928374 9D0006 686000 8A5200 076678 8F3F71 35684C 3C3836'),
  t('buz', 'Buz', false, '#1f2a37', '#eef3f7', '#1f2a37', '1F2A37 B3233A 1F6B45 7C5410 1F5FA8 7D3F9C 0D6A7A 66727F 7E8A97 B3233A 1F6B45 7C5410 1F5FA8 7D3F9C 0D6A7A 1F2A37'),
];

/** CSS custom properties of a theme, for a style attribute. Colour 8 (side notes) is kept readable as the app does. */
export function themeVars(theme: Theme): string {
  const v = [`--t-bg:${theme.bg}`, `--t-fg:${theme.fg}`, `--t-cur:${theme.cursor}`];
  theme.ansi.forEach((c, i) => v.push(`--c${i}:${c}`));
  return v.join(';');
}

export const byId = (id: string) => themes.find((x) => x.id === id) ?? themes[0];
