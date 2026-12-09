-- ============================================================
-- v20.65 2段階認証の切り替えを元に戻す（緊急用）
-- ============================================================
-- だれもログインできない・データが出ないなど、業務が止まったときに SQL Editor で流す。
-- 流すと、v20.64 以前の画面も v20.65 の画面もデータを読み書きできる状態（切り替え前と同じ）に戻る。
-- ※v20.65 の画面のログイン（メール＋認証アプリ）はそのまま動く。画面も戻すときは main を v20.64 に戻して公開する。
-- ============================================================

begin;

drop policy if exists "lec_state_select" on public.lec_state;
drop policy if exists "lec_state_insert" on public.lec_state;
drop policy if exists "lec_state_update" on public.lec_state;

create policy "lec_state_select" on public.lec_state
  for select using (true);
create policy "lec_state_insert" on public.lec_state
  for insert with check (true);
create policy "lec_state_update" on public.lec_state
  for update using (true) with check (true);

commit;
