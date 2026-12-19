// Letters without their marks and case, so that "dugme" finds "düğme" and "settings" finds "Settings". The docs' search
// folds the visitor's words and the index with this one function, in the page and when the index is built.
export const fold = (s: string) => s.normalize('NFD').replace(/\p{M}/gu, '').replace(/ı/g, 'i').toLowerCase();
