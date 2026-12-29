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
preview/Sources/TerminalPreview/Log.swift; HotKeyKit/GlobalHotKey.swift; PtyKit/ZshIntegration.swift; docs/v2/tabs.md ("Restoring tabs");
RestoreKit (SessionStore, SavedOutput, SessionKeeper); TerminalPreview/AppController+Restore.swift; AccountKit/Model/Account.swift
(what accounts.json holds); SmartCardKit (FileKind: the first 8 KB; PageBody, MarkdownPage); GhosttyTerminalFixed TerminalFileStaging (dragged pictures);
SmartKit/CopyQuestion.swift and docs/v2/paste.md, "Programs and the clipboard".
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
- kullanılmayan kayıtlı bir hesabın girişini, kullanımı okunurken ya da Zembil ona geçmeden önce yenilemek için `platform.claude.com`.

Zembil, Claude Code'un kullandığı girişi hiçbir zaman yenilemez; bunu Claude Code kendisi yapar. Claude hesapları kapalıyken Zembil hiçbir girişi okumaz ve Anthropic'e hiçbir şey göndermez. Bkz. [Claude hesapları](/tr/docs/claude-accounts/).

**Önizleme kartındaki web sayfaları ve Markdown dosyaları**, yalnız siz **Yükle**'ye tıkladıktan sonra. [Önizleme kartında](/tr/docs/preview-card/) açtığınız bir HTML ya da Markdown dosyası internete kendiliğinden erişemez. Sayfa internetten bir şey istiyorsa kart bunu söyler; **Yükle**, kartı kapatana kadar yalnız bu sayfaya istediklerini indirme izni verir. Bir Markdown dosyası yalnız resimlerini indirir.

Zembil'de gördüğünüz diğer her şey, örneğin çentik, pano ve önizleme kartının geri kalanı, Mac'inizde üretilir.

## Zembil Mac'inizde neyi okur

- **Terminalde çalışanı**, onu göstermek ve bir sekmenin ne yaptığını bilmek için: metni, çalışan komutu, klasörünü ve ne zaman bittiğini. Zembil zsh'i bunları bildiren küçük, kendine ait bir entegrasyonla başlatır; sizin zsh dosyalarınız her zamanki gibi okunur ve değiştirilmez. Bunların hiçbiri günlüğe kaydedilmez. Diske yalnız sekmelerinizi bir sonraki açılışta geri getirmek için yazılır: aşağıdaki “Sekmeleriniz ve gösterdikleri” bölümüne bakın.
- **Ajanların oturum dosyalarını**, [ajan panosu](/tr/docs/agents-dashboard/) için ve yalnız pano ekrandayken: Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions`), OpenCode (`~/.local/share/opencode`), Gemini CLI (`~/.gemini/tmp`) ve Cursor Agent (`~/.cursor/chats`). Zembil bunlardan yalnız sayıları alır: tokenlar, zamanlar, model adları, oturum kimlikleri ve proje klasörleri. Konuşmalarınızın metnini atlar: metin hiçbir zaman çözülmez, saklanmaz ya da gösterilmez.
- **Çalışan süreçlerin listesini**, şu anda hangi ajan oturumlarının çalıştığını ve bir sekmenin komutlarının neyi kullandığını (CPU, bellek) göstermek için.
- **Terminalde görünen dosya ve klasörleri**, imleci üzerlerine getirdiğinizde: var olup olmadıklarını ve ne tür olduklarını, <kbd>⌘</kbd><kbd>Y</kbd> listesi için de en son ne zaman değiştiklerini ve metin olup olmadıklarını anlamak için en çok ilk 8 KB'larını. Bir dosyanın geri kalanı yalnız onu [önizleme kartında](/tr/docs/preview-card/) açtığınızda okunur; web sayfasında ve Markdown dosyasında onun kullandıkları da okunur: sayfanın klasöründeki dosyalar ya da metinde adı geçen resimler. Bkz. [Akıllı yollar ve bağlantılar](/tr/docs/smart-paths/).
- **Claude hesapları açıkken**: hesapları kaydetmek, bir geçişte ya da yeni bir girişte de değiştirmek için anahtar zincirinizdeki Claude Code girişini (ya da Claude Code onu orada tutuyorsa `~/.claude/.credentials.json` dosyasını) ve `~/.claude.json` içinde giriş yapılmış hesabı.

## Panonuz

Metni seçerek ya da <kbd>⌘</kbd><kbd>C</kbd> ile kendiniz kopyaladığınız şey hemen panoya gider. Terminaldeki bir program ise yalnız isteyebilir; vim, tmux ve Claude Code'un yaptığı gibi ssh ile bağlandığınız başka bir bilgisayardaki de: Zembil metni **Bu metin kopyalansın mı?** sorusuyla gösterir ve siz **Kopyala**'ya tıklayana kadar hiçbir şey kopyalanmaz. Hiçbir program panonuzu Zembil üzerinden okuyamaz.

## Zembil neyi saklar

| Ne | Nerede |
|---|---|
| Ayarlarınız | `~/Library/Preferences/works.halil.zembil.plist` |
| **Zembil açılınca sekmeleri geri getir** açıkken (başta açıktır): sekmeleriniz ve Zembil'den çıktığınız andan onu yeniden açana kadar gösterdikleri metin. Ayrıntısı aşağıda | `~/Library/Application Support/Zembil/Session` |
| Panonun dizini: her ajan dosyasının ne kadarının okunduğu ve sayıları, asla metin değil | `~/Library/Application Support/Zembil/agents-index.plist` |
| Claude hesapları açıkken: adlar, e-posta adresleri, Anthropic'in hesaba ve kuruluşuna verdiği kimlikler, kuruluşun adı, planlar, kullanım ölçümleri, her girişin ne zaman biteceği ve hesapların sırası. Yeni bir girişten sonra, Claude Code'da ondan önce bulunan girişin kısa, tek yönlü bir işareti de; ondan bir giriş elde edilemez. Dosyada hiçbir giriş bulunmaz | `~/Library/Application Support/Zembil/accounts.json` |
| Claude hesapları açıkken: hesapların geçmişi (geçişler; saatleri, nedenleri ve yüzdeleriyle), asla bir giriş değil | `~/Library/Application Support/Zembil/accounts-history.json` |
| Claude hesapları açıkken: kayıtlı hesaplarınızın girişleri ve Zembil'in bulduğu, kayıtlı hiçbir hesaba ait olmayan girişlerin kopyaları | Giriş anahtar zinciriniz, her giriş için `works.halil.zembil.accounts` altında bir öğe |
| Menü çubuğu sorunlarını bulmak için menü çubuğu simgelerine yapılan tıklamalar: zamanlar, ekrandaki yerler ve Zembil'in verdiği karar; asla bir sekme başlığı, yol, hesap ya da yazılan metin değil | `~/Library/Logs/Zembil/menubar.log`, en fazla 64 KB ve bir eski dosya |
| Tarayıcı gibi başka bir uygulamadan terminale sürüklediğiniz bir resmin kopyası; terminaldeki program onu açabilsin diye | Geçici klasörünüzdeki `ghostty-paste`; bir günden eski kopyalar, bir daha resim sürüklediğinizde silinir |
| Kurulana kadar indirilmiş güncellemeler | `~/Library/Caches/works.halil.zembil` |
| İkinci bir Zembil kopyasının başlamasını engelleyen boş bir dosya | `~/Library/Application Support/Zembil/running.lock` |

macOS, güncelleme denetimi için `~/Library/HTTPStorages/works.halil.zembil` içinde küçük bir web önbelleği de tutabilir. Zembil macOS sistem günlüğüne kendisiyle ilgili birkaç satır yazar, örneğin ne zaman başladığını ve hangi genel kısayolu aldığını; bir kabukta olanları asla.

### Sekmeleriniz ve gösterdikleri

Ayarlar → **Genel** bölümündeki **Zembil açılınca sekmeleri geri getir** başta açıktır. Açıkken Zembil `~/Library/Application Support/Zembil/Session` içinde şunları saklar:

- **Sekmeleriniz**: sıraları ve bölmeleri, her bölmenin klasörü, sekmelere verdiğiniz adlar ve Claude Code'un hangi bölmelerde çalıştığı. Zembil bunu her değişiklikten kısa bir süre sonra ve kapanırken yazar.
- **Bölmelerinizin gösterdikleri**: Zembil kapanırken her bölmenin metni, renkleriyle ve geriye kaydırıp görebildiğiniz kısmıyla birlikte. Bir bölmeden en çok son 10.000 satır (4 MB), hepsinden toplam en çok 32 MB saklanır. vim gibi tam ekran bir programın ekranı saklanmaz.

Bu metinde komutlarınızın yazdığı her şey bulunabilir, bir parola ya da anahtar da. Dosyalar şifrelenmez, ama onları yalnız sizin kullanıcı hesabınız okuyabilir ve klasör Time Machine yedeklerine girmez.

Zembil bir sonraki açılışında metni yeniden gösterir ve bu dosyaları siler. Sekmelerin listesi, anahtar açık olduğu sürece kalır.

Bunların hiçbiri saklanmasın istiyorsanız anahtarı kapatın: Zembil sekmeleri ve metni hemen siler. Komutlar çalışırken Zembil'den çıkmak istediğinizde sorulan soruda da aynı anahtar vardır.

Zembil'in sakladığı her şeyi kaldırmak için bkz. [Kaldırma](/tr/docs/uninstall/).

## Bu web sitesi

Bu sitede çerez, izleyici ve web yazı tipi yoktur; başka sunuculardan hiçbir şey yüklemez. Sitenin video gösterdiği yerlerde YouTube oynatıcısı `youtube-nocookie.com` adresinden yalnız siz Oynat'a bastığınızda yüklenir.
