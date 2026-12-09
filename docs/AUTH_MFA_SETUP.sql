-- ============================================================
-- v20.65 2段階認証への切り替え（データの側の権限）
-- ============================================================
-- 実行するのは「切り替えの日」だけ。実行した瞬間から、v20.64 以前の画面は
-- データを読み書きできなくなる（ログイン画面のあとが空になる）。
--
-- 前提（先に済ませる）:
--   1. Supabase の Authentication で「新規登録（Sign up）を許可しない」にしてある
--   2. 全員のログイン用アカウント（メールアドレス＋最初のパスワード）を作ってある
--   3. v20.65 の画面を本番に出してある
--   4. 同じ実行の中で、メールアドレスの登録（AUTH_MFA_MEMBERS_local.sql）も流す
--      ★メールアドレスは公開リポジトリに入れないため、別ファイル（リポジトリ外）にしてある
--
-- 元に戻す: docs/AUTH_MFA_ROLLBACK.sql
-- ============================================================

begin;

-- 1) 「2段階目まで通った人で、auth-members の行にメールアドレスがある人」か
--    security definer: 関数の中では lec_state の権限の制限を受けずに auth-members の行を読む
create or replace function public.lec_is_member()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(auth.jwt() ->> 'aal', '') = 'aal2'
     and exists (
       select 1
         from public.lec_state s,
              jsonb_array_elements_text(coalesce(s.doc -> 'emails', '[]'::jsonb)) as e(v)
        where s.id = 'auth-members'
          and lower(e.v) = lower(coalesce(auth.jwt() ->> 'email', ''))
     );
$$;

revoke all on function public.lec_is_member() from public;
revoke all on function public.lec_is_member() from anon;
grant execute on function public.lec_is_member() to authenticated;

-- 2) 今までの「だれでも読み書きできる」権限を外す
drop policy if exists "lec_state_select" on public.lec_state;
drop policy if exists "lec_state_insert" on public.lec_state;
drop policy if exists "lec_state_update" on public.lec_state;

-- 3) ログインした人（2段階目まで・登録済みのメールアドレス）だけ
--    (select ...) で囲むと、1回の問い合わせで1度だけ計算される
create policy "lec_state_select" on public.lec_state
  for select to authenticated
  using ((select public.lec_is_member()));

create policy "lec_state_insert" on public.lec_state
  for insert to authenticated
  with check ((select public.lec_is_member()));

create policy "lec_state_update" on public.lec_state
  for update to authenticated
  using ((select public.lec_is_member()))
  with check ((select public.lec_is_member()));

-- 削除の権限は今までどおり作らない（だれも行を消せない）

commit;

-- 確かめ方（SQL Editor は管理者権限なので、ここでは全部見える）:
--   select policyname, roles, cmd from pg_policies where tablename = 'lec_state';
--   select doc -> 'emails' from public.lec_state where id = 'auth-members';
