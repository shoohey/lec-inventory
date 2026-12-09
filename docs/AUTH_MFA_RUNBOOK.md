# 2段階認証（v20.65）の切り替え手順と運用

ログインは「メールアドレス＋パスワード」→「スマホの認証アプリの6桁」の2段階。
データ（lec_state）は、2段階目まで通った人で、`auth-members` の行にメールアドレスがある人だけが読み書きできる。

※メールアドレス・氏名の対応表はこのリポジトリ（公開）に置かない。リポジトリの外のファイルに置く。

---

## A. 前日までにできること（今の画面には影響しない）

Supabase 管理画面（https://supabase.com/dashboard → プロジェクト uslqaiymvxnrdgxynhuo）で:

1. **Authentication → Sign In / Providers**
   - 「Allow new users to sign up」を **OFF**（外の人がアカウントを作れないようにする）
   - Email プロバイダーは ON のまま
2. **Authentication → Multi-Factor**（MFA）
   - TOTP（Authenticator app）が **Enabled** になっていることを確認（無料）
3. **Authentication → Users → Add user → Create new user**
   - 1人ずつ: メールアドレス・最初のパスワード・**Auto Confirm User に チェック**
   - 最初のパスワードは本人に別の方法で伝える（ログイン後に各自で変更）

## B. 切り替え当日（業務の前に。10〜15分）

順番を守る。

1. **画面を出す**: ブランチ `feat/v2065-auth-mfa` を main に入れて push → Pages / Vercel ともに右上が v20.65 になったことを確認
   - この時点では、データの側はまだ「だれでも読み書き可」のまま。v20.65 の画面はメールアドレスの登録が無いので、まだだれも入れない。
2. **SQL Editor** で、次の2つを続けて実行する（間を空けない）
   1. リポジトリ外の `AUTH_MFA_MEMBERS_local.sql`（ユーザー管理へのメールアドレス登録と `auth-members` の行の作成）
   2. `docs/AUTH_MFA_SETUP.sql`（データの側の権限の切り替え）
3. **確かめる**
   - 管理者のアカウントでログイン → 認証アプリを登録 → 案件・在庫が出る
   - ログインしていないブラウザ（シークレットウィンドウ）で v20.64 のときの方法では何も読めない:
     `curl "https://uslqaiymvxnrdgxynhuo.supabase.co/rest/v1/lec_state?select=id" -H "apikey: <anonキー>"` → `[]`
4. 社内案内 `oshirase-20261210.html` の URL を配り、最初のパスワードを各自に伝える

### うまくいかないとき（すぐ元に戻す）

SQL Editor で `docs/AUTH_MFA_ROLLBACK.sql` を実行 → 切り替え前と同じ「だれでも読み書き可」に戻る（画面はどちらの版でも動く）。
画面も戻すときは main を v20.64 のコミットに戻して push。

---

## C. ふだんの運用

| こと | だれが | どうする |
|---|---|---|
| 新しい人を入れる | 管理者＋Supabase の管理画面を使える人 | ① Supabase で Add user（Auto Confirm）② システムの「👥 ユーザー管理 → アカウント発行」で氏名・**メールアドレス**・拠点・権限を登録 |
| 辞めた人 | 同上 | ① システムのユーザー管理で削除（データの側の一覧からも外れる）② Supabase の Users でそのユーザーを削除 |
| パスワードを忘れた | Supabase の管理画面を使える人 | Users → その人 → 「Reset password」でメールを送る、または新しいパスワードを設定 |
| スマホを無くした・買い替えた | Supabase の管理画面を使える人 | SQL Editor で下の SQL → 本人が次にログインすると QR コードが出て登録し直せる |
| パスワードを変える | 本人 | 👥 ユーザー管理 → 🔑 自分のパスワードを変える |

認証アプリの登録を消す SQL（メールアドレスを書き換えて実行）:

```sql
delete from auth.mfa_factors
 where user_id = (select id from auth.users where email = 'name@example.com');
```

### 管理者の予備

認証アプリの登録画面の「🖨 予備を印刷」で、QR コードと登録用の文字を印刷できる。
この紙があれば新しいスマホの認証アプリに入れ直せる（＝だれでも番号を出せるので、金庫など鍵のかかる場所に保管）。

### 手元のスクリプト（pmwrite.ps1・verify.ps1 -ReadCloud）

切り替え後は anon キーではデータを読めない。本番データを読む・書く作業は、
Supabase の **service_role キー**（Settings → API。★リポジトリ・作業メモに書かない、手元の環境変数に置く）を使うように直す。
