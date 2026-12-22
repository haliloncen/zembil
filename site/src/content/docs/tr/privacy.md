---
title: Gizlilik
description: Zembil neyi okur, neyi saklar ve Mac'inizden ne çıkar.
section: help
order: 1
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/agents.md (what is read, the index); docs/v2/accounts.md (storage, keychain, usage
endpoint, sign-in); docs/v2/updates.md (appcast, Sparkle); docs/v2/zembilpanel.md (menubar.log); preview/bundle/Info.plist
(usage descriptions, no SUEnableSystemProfiling); preview/packaging/homebrew/zembil.rb (zap paths);
preview/Sources/TerminalPreview/Log.swift; HotKeyKit/GlobalHotKey.swift; PtyKit/ZshIntegration.swift.
Site: src/components/sections/Privacy.astro.
-->

Zembil bir terminaldir; yazdıklarınızı ve komutlarınızın yazdıklarını görür. Bunlar Mac'inizde kalır. Bu sayfa Zembil'in okuduğu, sakladığı ve gönderdiği her şeyi listeler.

## İzleme yok

Zembil'de analiz, telemetri, çökme raporu yükleme, reklam ve kayıt yoktur. Onu nasıl kullandığınızı saymaz ve terminalinizde olanları hiçbir yere göndermez.

## Özel izin yok

Zembil Erişilebilirlik, Girdi İzleme ya da Ekran Kaydı izni istemez. [Genel kısayol](/tr/docs/global-key/) bunlar olmadan çalışır.

Zembil'de çalıştırdığınız komutlar Zembil'in bir parçası olarak çalışır. Bu yüzden bir komut Masaüstü, Belgeler ya da İndirilenler klasörünüze, bir ağ ya da çıkarılabilir diske, yerel ağınıza, kameraya, mikrofona ya da başka bir uygulamaya erişmek istediğinde macOS Zembil adına sorar, örneğin "Terminalde çalıştırdığın bir komut Masaüstü klasörüne erişmek istiyor." Orada verdiğiniz izin, Zembil'de çalıştırdığınız komutlar için geçerlidir.

## Ağ üzerinden ne gider

Yalnız üç şey; son ikisi de yalnız siz isterseniz.

**Güncellemeler.** Zembil günde bir kez `zembil.halil.works` adresine daha yeni bir sürüm olup olmadığını sorar. İstek sunucuya hangi Zembil sürümüne sahip olduğunuzu söyler; güncelleyicinin (Sparkle) gönderebildiği isteğe bağlı sistem profili kapalıdır. Yeni sürüm Zembil'in GitHub'daki sürümlerinden indirilir ve Zembil onu açmadan önce imzasını denetler. Güncellemeleri kendiniz kurmayı seçebilirsiniz: bkz. [Güncellemeler](/tr/docs/updates/).

**Claude hesapları**, yalnız Ayarlar → **Claude hesapları** bölümünde açtıysanız. Zembil o zaman Anthropic'e, kayıtlı her hesabın kendi girişiyle sorar:

- her hesabın kullanım sınırları ve planı için `api.anthropic.com`,
- kullanılmayan kayıtlı bir hesabın girişini, kullanımı okunurken ya da ona geçtiğinizde yenilemek için `platform.claude.com`.

Zembil, Claude Code'un kullandığı girişi hiçbir zaman yenilemez; bunu Claude Code kendisi yapar. Claude hesapları kapalıyken Zembil hiçbir girişi okumaz ve Anthropic'e hiçbir şey göndermez. Bkz. [Claude hesapları](/tr/docs/claude-accounts/).

**Önizleme kartındaki web sayfaları**, yalnız siz **Yükle**'ye tıkladıktan sonra. [Önizleme kartında](/tr/docs/preview-card/) açtığınız bir HTML dosyası internete kendiliğinden erişemez. Sayfa internetten bir şey istiyorsa kart bunu söyler; **Yükle**, kartı kapatana kadar yalnız bu sayfaya istediklerini indirme izni verir.

Zembil'de gördüğünüz diğer her şey, örneğin çentik, pano ve önizleme kartının geri kalanı, Mac'inizde üretilir.

## Zembil Mac'inizde neyi okur

- **Terminalde çalışanı**, onu göstermek ve bir sekmenin ne yaptığını bilmek için: metni, çalışan komutu, klasörünü ve ne zaman bittiğini. Zembil zsh'i bunları bildiren küçük, kendine ait bir entegrasyonla başlatır; sizin zsh dosyalarınız her zamanki gibi okunur ve değiştirilmez. Bunların hiçbiri diske yazılmaz ya da günlüğe kaydedilmez.
- **Ajanların oturum dosyalarını**, [ajan panosu](/tr/docs/agents-dashboard/) için ve yalnız pano ekrandayken: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) ve Cursor Agent (`~/.cursor/chats`). Zembil bunlardan yalnız sayıları alır: tokenlar, zamanlar, model adları, oturum kimlikleri ve proje klasörleri. Konuşmalarınızın metnini atlar: metin hiçbir zaman çözülmez, saklanmaz ya da gösterilmez.
- **Çalışan süreçlerin listesini**, şu anda hangi ajan oturumlarının çalıştığını ve bir sekmenin komutlarının neyi kullandığını (CPU, bellek) göstermek için.
- **Terminalde görünen dosya ve klasörleri**, imleci üzerlerine getirdiğinizde: var olup olmadıklarını ve ne tür olduklarını, <kbd>⌘</kbd><kbd>Y</kbd> listesi için de en son ne zaman değiştiklerini. Bir dosyanın içeriği yalnız onu [önizleme kartında](/tr/docs/preview-card/) açtığınızda okunur. Bkz. [Akıllı yollar ve bağlantılar](/tr/docs/smart-paths/).
- **Claude hesapları açıkken**: hesapları kaydetmek ve geçiş yaptığınızda değiştirmek için anahtar zincirinizdeki Claude Code girişini (ya da Claude Code onu orada tutuyorsa `~/.claude/.credentials.json` dosyasını) ve `~/.claude.json` içinde giriş yapılmış hesabı.

## Zembil neyi saklar

| Ne | Nerede |
|---|---|
| Ayarlarınız | `~/Library/Preferences/works.halil.zembil.plist` |
| Panonun dizini: her ajan dosyasının ne kadarının okunduğu ve sayıları, asla metin değil | `~/Library/Application Support/Zembil/agents-index.plist` |
| Claude hesapları açıkken: adlar, e-posta adresleri, planlar, kullanım ölçümleri ve hesapların sırası, asla bir giriş değil | `~/Library/Application Support/Zembil/accounts.json` |
| Claude hesapları açıkken: hesapların geçmişi (geçişler; saatleri, nedenleri ve yüzdeleriyle), asla bir giriş değil | `~/Library/Application Support/Zembil/accounts-history.json` |
| Claude hesapları açıkken: kayıtlı hesaplarınızın girişleri | Giriş anahtar zinciriniz, her hesap için `works.halil.zembil.accounts` altında bir öğe |
| Menü çubuğu sorunlarını bulmak için menü çubuğu simgelerine yapılan tıklamalar: zamanlar, ekrandaki yerler ve Zembil'in verdiği karar; asla bir sekme başlığı, yol, hesap ya da yazılan metin değil | `~/Library/Logs/Zembil/menubar.log`, en fazla 64 KB ve bir eski dosya |
| Kurulana kadar indirilmiş güncellemeler | `~/Library/Caches/works.halil.zembil` |
| İkinci bir Zembil kopyasının başlamasını engelleyen boş bir dosya | `~/Library/Application Support/Zembil/running.lock` |

macOS, güncelleme denetimi için `~/Library/HTTPStorages/works.halil.zembil` içinde küçük bir web önbelleği de tutabilir. Zembil macOS sistem günlüğüne kendisiyle ilgili birkaç satır yazar, örneğin ne zaman başladığını ve hangi genel kısayolu aldığını; bir kabukta olanları asla.

Bunların hepsini kaldırmak için bkz. [Kaldırma](/tr/docs/uninstall/).

## Bu web sitesi

Bu sitede çerez, izleyici ve web yazı tipi yoktur; başka sunuculardan hiçbir şey yüklemez. Sitenin video gösterdiği yerlerde YouTube oynatıcısı `youtube-nocookie.com` adresinden yalnız siz Oynat'a bastığınızda yüklenir.
