---
title: Tài khoản Claude
description: Giữ nhiều tài khoản Claude, chuyển giữa chúng, và xem mỗi giới hạn còn lại bao nhiêu.
section: agents
order: 3
---

<!--
Writer notes (not shown on the page).
Sources in the app repository: docs/v2/accounts.md; preview/Sources/AccountKit; preview/Sources/AccountViewKit; preview/Sources/accounts-demo/main.swift.
Pictures: settings-accounts, accounts-list, accounts-history, accounts-menubar (how to make them: site/PICTURES.md).
Note on accounts-settings (feat/acct-settings, 2026-12-19): the account cards moved from the agents dashboard's Claude Code tab to the
settings window's Claude accounts section, right under Account switching; the agents dashboard shows no accounts any more. The old
`accounts-demo cards` picture (accounts-settings) matched no place in the app and is gone; settings-accounts (`settings-demo
--window-pictures`, <code>-dark-7-accounts) shows the section at the window's first size with the cards on top.
Checked against the code: SettingsModel (claudeAccounts off, accountsMenuBar on), AccountSettings (autoSwitch off, readEvery
180 s, choices 180/300/600/900), AutoSwitchRules (90 / 95 in 50-99, gain 10 in 0-30, pause 5 min in 0-30 min, readings 20 min
in 5-60 min, priority, return on), Account.inRotation (on), AccountViewKitStrings (every label), AccountMenu (rows, Auto-switch,
Show accounts…, Rules and order…), AppController+Accounts (Show accounts… and a click on the notch's accounts notice open Settings → Claude accounts),
AccountsSectionView .settingsWindow (Change order… from two accounts, opens the accounts panel), PanelListCard (right-click Rename,
empty name = default), AccountCardView (the settings window's cards: double-click rename, right-click Rename and Remove Account),
accounts.md (switch transaction, immediate even during a turn, sign-in in a scratch folder, claude-swap, accounts.json),
How long a login lasts: AccountViewKit/LoginLine.swift, AccountsLink.islandNotice, AccountMenu.rows; AccountKit Account.loginTime (soon = 3 days), AutoSwitchPolicy, AccountService (sayLoginEnds, finishSignIn);
the 30 days and "using Claude Code does not extend it": code.claude.com/docs/en/authentication and accounts.md, "The end of a login".
-->

Zembil có thể giữ thông tin đăng nhập của nhiều tài khoản Claude và chuyển Claude Code giữa chúng, thủ công hoặc tự động trước khi chạm giới hạn mức dùng. Nó cho biết giới hạn 5 giờ và giới hạn tuần của mỗi tài khoản đã dùng bao nhiêu, trên thanh menu, ở tai thỏ và trong cửa sổ Cài đặt.

## Bật tính năng

Mặc định tính năng này tắt, và khi tắt, Zembil không đọc thông tin đăng nhập nào, không đọc tệp Claude nào và không lấy gì từ mạng cho nó.

Mở Cài đặt (<kbd>⌘</kbd><kbd>,</kbd>) → **Tài khoản Claude** và bật **Chuyển tài khoản**. Xa hơn bên dưới, sau các thẻ tài khoản, công tắc **Hiện trên thanh menu** (mặc định bật) cho các tài khoản một mục riêng trên thanh menu.

Khi đã bật, các tài khoản xuất hiện ở ba nơi:

- **Mục trên thanh menu**: bấm vào để mở bảng tài khoản.
- **Cửa sổ Cài đặt**: trong Cài đặt → **Tài khoản Claude**, ngay dưới **Chuyển tài khoản**, mỗi tài khoản một thẻ, bên dưới là **Lưu đăng nhập hiện tại** và **Đăng nhập tài khoản khác**. **Hiện trên thanh menu** và thẻ **Tự động chuyển** nằm sau các thẻ; hãy cuộn xuống để thấy. **Hiện tài khoản…** trong menu của tai thỏ mở mục này.
- **Tai thỏ**: đặt con trỏ lên đảo và tài khoản đang dùng nằm ở cuối danh sách. Bấm vào dòng đó để mở một menu có mọi tài khoản, **Tự động chuyển**, **Hiện tài khoản…** và **Quy tắc và thứ tự…**.

![Mục Tài khoản Claude trong cửa sổ Cài đặt: Chuyển tài khoản, mỗi tài khoản trong ba tài khoản một thẻ với gói, mức dùng 5 giờ và tuần cùng Dùng khi tự chuyển, rồi Lưu đăng nhập hiện tại, Đăng nhập tài khoản khác, Đổi thứ tự… và Hiện trên thanh menu](/img/docs/en/settings-accounts.webp "Cài đặt → Tài khoản Claude")

## Thêm tài khoản

- **Lưu đăng nhập hiện tại** giữ lại tài khoản mà Claude Code đang đăng nhập ngay lúc này.
- **Đăng nhập tài khoản khác** mở một tab mới chạy phần đăng nhập của Claude Code trong một thư mục tạm riêng, để thông tin đăng nhập hiện tại của bạn không bị đụng đến. Zembil không để trình duyệt tự mở: hãy mở liên kết mà tab in ra trong trình duyệt đang đăng nhập tài khoản bạn muốn. Khi đăng nhập xong, Zembil lưu tài khoản mới và xóa bản sao tạm.

Nếu Claude Code đang đăng nhập một tài khoản bạn chưa lưu, bảng sẽ cho biết và đưa ra nút **Lưu**.

Chỉ có thể chuyển giữa các thông tin đăng nhập Claude. Nếu Claude Code dùng khóa API, Zembil báo cho bạn và không đụng đến nó.

## Chuyển

Bấm **Chuyển** trên thẻ của một tài khoản (trong bảng, hãy mở thẻ trước), hoặc chọn tài khoản trong menu của tai thỏ. Từ đó, Claude Code dùng tài khoản này.

![Bảng tài khoản: tài khoản đang dùng ở trên cùng với mức dùng, rồi bốn tài khoản theo thứ tự ưu tiên, tài khoản đầu tiên đang mở với chi tiết](/img/docs/vi/accounts-list.webp "Bảng tài khoản")

Việc chuyển, thủ công hay tự động, diễn ra ngay, kể cả khi Claude đang trả lời. Claude Code nhận tài khoản mới trong khoảng 30 giây và tiếp tục; bạn không cần khởi động lại.

Việc chuyển làm gì, từng bước:

1. Trước tiên, Zembil kiểm tra xem tài khoản đã chọn còn đăng nhập được không, bằng cách làm mới thông tin đăng nhập của nó với Anthropic. Nếu Anthropic từ chối, không có gì thay đổi và tài khoản hiện **Đăng nhập lại**.
2. Nó lấy cùng các khóa mà Claude Code dùng cho thông tin đăng nhập, để hai bên không bao giờ ghi cùng lúc.
3. Nó lưu thông tin đăng nhập hiện tại vào bản sao của tài khoản đó trong chuỗi khóa. Thông tin đăng nhập không thuộc tài khoản đã lưu nào cũng được giữ lại, không bao giờ bị mất.
4. Nó đặt thông tin đăng nhập của tài khoản đã chọn vào chỗ Claude Code lưu, và chỉ đổi mục tài khoản trong `~/.claude.json`. Mọi byte khác của tệp đó giữ nguyên.
5. Nó đọc lại cả hai. Nếu có gì thất bại, nó đặt lại thông tin đăng nhập cũ.

Zembil không bao giờ làm mới thông tin đăng nhập của tài khoản đang dùng; Claude Code tự làm việc đó, và hai chương trình cùng làm mới một thông tin đăng nhập sẽ triệt tiêu lẫn nhau.

Sau khi chuyển, tai thỏ hiện **Đã chuyển sang …** trong vài giây. Bấm vào để mở Cài đặt → **Tài khoản Claude**.

> [!NOTE]
> Nếu claude-swap đang chạy, Zembil hoàn toàn không chuyển và báo **claude-swap đang quản lý tài khoản**. Hãy thoát claude-swap để Zembil chuyển được.

## Tự chuyển

Bật **Tự động chuyển** trong bảng tài khoản, trên thẻ **Tự động chuyển** trong Cài đặt → **Tài khoản Claude** hoặc trong menu của tai thỏ (mặc định tắt). Khi tài khoản đang dùng chạm ngưỡng của nó, Zembil chuyển sang tài khoản kế tiếp mà:

- đang bật **Dùng khi tự chuyển** (trên các thẻ trong cửa sổ Cài đặt cũng là **Dùng khi tự chuyển**; mọi tài khoản ban đầu đều bật),
- đã đăng nhập, và lần đăng nhập đó chưa hết hạn,
- có số đo mới, và
- còn dư rõ ràng nhiều hơn tài khoản đang dùng.

Các quy tắc nằm trong cửa sổ Cài đặt: Cài đặt → **Tài khoản Claude**, trên thẻ **Tự động chuyển**. **Quy tắc ›** trong bảng tài khoản mở chúng ở đó. **Quy tắc và thứ tự…** trong menu của tai thỏ và **Đổi thứ tự…** dưới các thẻ trong cửa sổ Cài đặt (khi có từ hai tài khoản) mở bảng tài khoản, nơi bạn cũng đặt thứ tự.

| Quy tắc | Mặc định | Tác dụng |
|---|---|---|
| **Ngưỡng 5 giờ** | 90% | Rời một tài khoản khi mức dùng 5 giờ của nó chạm giá trị này (50 đến 99%). |
| **Ngưỡng tuần** | 95% | Rời một tài khoản khi mức dùng trong tuần của nó chạm giá trị này (50 đến 99%). |
| **Tài khoản kế tiếp** | **Theo ưu tiên** | **Theo ưu tiên** dùng tài khoản cao nhất trong danh sách còn dư. **Dư nhiều nhất** dùng tài khoản còn dư nhiều nhất. |
| **Quay về theo ưu tiên** | Bật | Khi một tài khoản cao hơn được đặt lại và còn dư, sẽ quay về tài khoản đó. |

Dưới **Thêm**:

| Quy tắc | Mặc định | Tác dụng |
|---|---|---|
| **Mức chênh tối thiểu** | 10 điểm | Tài khoản kế tiếp phải dư hơn ít nhất chừng này điểm (0 đến 30). |
| **Nghỉ giữa các lần chuyển** | 5 phút | Ít nhất chừng này thời gian giữa hai lần tự chuyển, trừ khi có tài khoản chạm giới hạn (từ không nghỉ đến 30 phút). |
| **Số đo có hiệu lực** | 20 phút | Số đo cũ hơn được coi là chưa biết cho đến khi tài khoản được đo lại (5 đến 60 phút). |

Bảng cũng cho bạn biết điều gì sẽ xảy ra tiếp theo, ví dụ "Sẽ chuyển sang Personal ở mức 95% của tuần". Thẻ **Tự động chuyển** trong Cài đặt cũng cho biết điều tương tự.

Vài điều đáng biết:

- **Ưu tiên là thứ tự của danh sách.** Kéo thẻ tài khoản lên hoặc xuống trong bảng để đổi thứ tự.
- **Ngưỡng chỉ áp dụng cho các giới hạn mà tài khoản có.** Một số tài khoản không có giới hạn 5 giờ hoặc giới hạn tuần; chúng hiện **Không có giới hạn 5 giờ** hoặc **Không có giới hạn tuần** thay cho thanh mức dùng.
- **Việc quay về chỉ theo sau một lần tự chuyển, và chỉ khi chọn Theo ưu tiên.** Sau khi bạn chuyển thủ công, hoặc tự đăng nhập tài khoản khác trong Claude Code, Zembil để bạn ở đó.
- **Khi mọi tài khoản đều chạm giới hạn**, Zembil giữ nguyên và báo ở tai thỏ, kèm thời gian còn lại đến khi tài khoản đầu tiên dùng lại được.

### Khi một tài khoản không dùng được

Trước khi chuyển, Zembil kiểm tra thông tin đăng nhập của tài khoản với Anthropic, nên tính năng tự động chuyển không bao giờ đưa Claude Code sang một thông tin đăng nhập không còn hiệu lực.

- **Thông tin đăng nhập của tài khoản đã hết hạn:** Zembil chuyển luôn sang tài khoản phù hợp kế tiếp và báo cho bạn: "Đã chuyển sang Personal · Work cần đăng nhập lại".
- **Việc kiểm tra thất bại vì lý do khác**, như mất kết nối hoặc máy chủ đang bận: Zembil thử lại chính tài khoản đó một lần nữa sau hai giây, rồi sang tài khoản kế tiếp. Nó sẽ quay lại thử tài khoản đó sau, lúc đầu là sau 30 giây và lâu nhất là 10 phút.
- **Thông tin đăng nhập của tài khoản đang dùng hết hạn hoặc không còn hiệu lực:** Zembil cũng rời tài khoản đó, không đợi đến khi chạm ngưỡng. Khi mọi tài khoản khác đều đã vượt ngưỡng, nó chọn tài khoản còn dư nhiều nhất trong số chưa chạm giới hạn. Nếu bạn tự đăng xuất bằng `/logout`, Zembil không thay đổi gì.
- **Không còn tài khoản nào khác dùng được:** Zembil giữ nguyên và báo **Không dùng được tài khoản nào khác**.

## Một lần đăng nhập dùng được bao lâu

Một lần đăng nhập Claude hết hạn sau khoảng 30 ngày. Dùng Claude Code không kéo dài thời hạn đó; chỉ đăng nhập lại mới kéo dài được ([Anthropic giải thích ở đây, bằng tiếng Anh](https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends)).

Vì vậy thẻ của mọi tài khoản, trong cửa sổ Cài đặt và trong bảng tài khoản, đều cho biết lần đăng nhập còn dùng được bao lâu, ví dụ **Đăng nhập: còn 24 ngày**. Đặt con trỏ lên dòng này để xem ngày hết hạn. Claude có thể kết thúc lần đăng nhập sớm hơn vài ngày. Nếu không biết khi nào lần đăng nhập hết hạn, thẻ ghi **Đăng nhập: chưa rõ hạn**; ngày sẽ hiện sau lần đăng nhập tiếp theo.

- **Trong 3 ngày cuối**, dòng này trở thành cảnh báo kèm nút **Gia hạn đăng nhập…**. (Trong danh sách của bảng, hãy mở thẻ để thấy nút.) Nút này mở một tab mới để đăng nhập tài khoản đó, giống như **Đăng nhập tài khoản khác**. Tai thỏ cũng báo cho bạn một lần: **Đăng nhập: còn 3 ngày**, kèm tên tài khoản. Tai thỏ không báo gì về tài khoản bạn không dùng và đã tắt **Dùng khi tự chuyển**.
- **Bạn cũng có thể đăng nhập lại sớm hơn.** Bấm chuột phải vào thẻ của tài khoản trong cửa sổ Cài đặt và chọn **Gia hạn đăng nhập…**. Nếu đó là tài khoản đang dùng, Zembil đưa ngay thông tin đăng nhập mới cho Claude Code.
- **Khi đã hết hạn**, thẻ ghi **Đăng nhập đã hết hạn** và hiện **Đăng nhập lại**. Bạn không thể chuyển sang tài khoản đó cho đến khi đăng nhập.

Khi đăng nhập của tài khoản đang dùng hết hạn, **Tự động chuyển** sẽ đổi sang một tài khoản có đăng nhập còn hạn. Nếu không có tài khoản nào thay được, tai thỏ báo **Đăng nhập đã hết hạn; không còn tài khoản khác**. Nếu **Tự động chuyển** đang tắt, tai thỏ báo **Đăng nhập đã hết hạn; cần đăng nhập lại**.

## Lịch sử

Bảng tài khoản ghi lại lịch sử những gì đã xảy ra với các tài khoản của bạn: sau một đêm để tác nhân làm việc, bạn xem được tính năng tự động chuyển đã làm gì. Nhấp vào đồng hồ ở cuối dòng **Quy tắc ›** trong bảng tài khoản; **Quay lại** hoặc <kbd>Esc</kbd> đưa bạn về các tài khoản. Khi chưa lưu tài khoản nào, đồng hồ nằm ở đầu bảng.

**Lịch sử** liệt kê, mới nhất trước, dưới **Hôm nay**, **Hôm qua** và các ngày trước đó:

- mỗi lần chuyển, **Thủ công** hoặc **Tự động**, kèm lý do (ví dụ “giới hạn 5 giờ ở mức 95%”) và mức dùng 5 giờ và hằng tuần của các tài khoản lúc đó,
- các lần chuyển không thành, và lý do,
- thông tin đăng nhập thay đổi bên ngoài Zembil, như `/login` trong terminal (**Thay đổi bên ngoài Zembil**),
- tài khoản được thêm hoặc xóa, đăng nhập bị từ chối và những lúc mọi tài khoản đều chạm giới hạn.

![Trang Lịch sử của bảng tài khoản: các lần chuyển thủ công và tự động dưới Hôm nay, Hôm qua và một ngày trước đó, mỗi lần có giờ, hai tài khoản, lý do và mức dùng lúc đó; cuối trang là Lưu trong 30 ngày, tối đa 1000 mục và Xóa…](/img/docs/vi/accounts-history.webp "Lịch sử")

Các mục được lưu trong 30 ngày, tối đa 1000; mục cũ nhất bị xóa trước. 100 mục đầu tiên được hiện, và **Hiện cũ hơn** thêm 100 mục nữa. **Xóa…** ở cuối trang hỏi lại ngay trên trang, rồi xóa toàn bộ lịch sử.

## Mục trên thanh menu

Mục tài khoản hiện hình một người trong một vòng tròn; phần sáng của vòng tròn là mức dùng của tài khoản đang dùng. Dưới **Thanh menu hiển thị** trong bảng, bạn chọn thứ hiện bên cạnh:

| Lựa chọn | Mục hiển thị |
|---|---|
| **Tự động** (mặc định) | Những gì tài khoản có: cả hai con số xếp chồng, hoặc con số của giới hạn duy nhất mà nó có |
| **5 giờ** | Con số 5 giờ |
| **Tuần** | Con số tuần |
| **5 giờ + tuần** | Cả hai con số, xếp chồng |
| **Thanh** | Một thanh nhỏ cho mỗi giới hạn |
| **Biểu tượng** | Chỉ biểu tượng |

**Hiện tên tài khoản** đặt tên tài khoản đang dùng trước các con số; tài khoản bạn chưa từng đổi tên sẽ hiện chữ cái viết tắt ở đó. Mục chuyển sang màu hổ phách khi tài khoản đang dùng chạm ngưỡng, và màu đỏ ở 100% hoặc khi đăng nhập của nó đã hết hạn. Trong bảng, mức dùng chuyển sang màu hổ phách khi còn cách ngưỡng 15 điểm và màu san hô khi chạm ngưỡng.

![Mục tài khoản trên thanh menu ở từng kiểu hiển thị](/img/docs/vi/accounts-menubar.webp "Mục trên thanh menu")

Để ẩn mục này, hãy tắt **Hiện trên thanh menu** trong Cài đặt → **Tài khoản Claude**. Mọi thứ vẫn truy cập được từ tai thỏ và cửa sổ Cài đặt. **Thanh menu hiển thị** và **Hiện tên tài khoản** cũng nằm trong mục đó.

## Tên

Ban đầu, một tài khoản được đặt tên theo địa chỉ e-mail, phần trước dấu @. Để đặt một cái tên dễ nhận ra, bấm chuột phải vào thẻ của nó trong bảng hoặc trong cửa sổ Cài đặt và chọn **Đổi tên** (hoặc bấm vào cây bút cạnh e-mail trong thẻ đang mở trong bảng), hoặc bấm hai lần vào tên của nó trên thẻ trong cửa sổ Cài đặt. Nhập tên và nhấn <kbd>↩</kbd>. Tên để trống sẽ quay về tên mặc định.

Để xóa một tài khoản, bấm chuột phải vào thẻ của nó trong Cài đặt → **Tài khoản Claude** và chọn **Xóa tài khoản**, rồi **Xóa**. Bản sao trong chuỗi khóa cũng bị xóa theo.

## Zembil đọc giới hạn thường xuyên đến đâu

**Khoảng đo** trong bảng đặt tần suất đọc mức dùng của tài khoản đang dùng: 3 (mặc định), 5, 10 hoặc 15 phút. Anthropic chỉ trả lời khoảng 30 yêu cầu mức dùng cho mỗi tài khoản mỗi giờ, nên Zembil không bao giờ đọc thường xuyên hơn mỗi 3 phút. **Làm mới** đọc lại, nhưng không sớm hơn khoảng đó. Các tài khoản bạn không dùng được đọc ít thường xuyên hơn, trừ khi tự động chuyển cần số đo mới của chúng.

Nếu Anthropic trả lời "quá nhiều yêu cầu", Zembil tự chờ lâu hơn trước khi hỏi lại. Tài khoản có phiên đăng nhập đã hết hạn hiện **Đăng nhập lại** và không được đọc cho đến khi bạn đăng nhập lại.

## Dữ liệu nằm ở đâu

- **Thông tin đăng nhập**: Zembil giữ các bản sao trong chuỗi khóa đăng nhập của bạn, mỗi tài khoản đã lưu một mục riêng của nó, và không bao giờ lưu trong tệp riêng nào.
- **Mọi thứ khác** (tên, e-mail, gói, các số đo gần nhất, thời điểm mỗi lần đăng nhập hết hạn, thứ tự và trạng thái của quy tắc) nằm trong `~/Library/Application Support/Zembil/accounts.json`, chỉ mình bạn đọc được. Tệp này không chứa token hay mật khẩu nào.
- **Lịch sử** nằm trong `~/Library/Application Support/Zembil/accounts-history.json`, chỉ mình bạn đọc được: tên tài khoản, thời gian, phần trăm và lý do. Tệp này không chứa token hay mật khẩu nào.
- **Tệp cài đặt** bạn xuất ra mang theo công tắc bật/tắt và các quy tắc, không bao giờ mang theo tài khoản.
- **Mạng**: Zembil hỏi Anthropic mức dùng và gói của từng tài khoản đã lưu, và làm mới thông tin đăng nhập của tài khoản đã lưu khi đọc hoặc chuyển sang nó. Ngoài ra không có gì khác.

Xem thêm ở [Quyền riêng tư](/docs/privacy/).
