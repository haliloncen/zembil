/// <reference types="astro/client" />
declare namespace App {
  interface Locals {
    i18n: import('./i18n/t').Translator;
  }
}
