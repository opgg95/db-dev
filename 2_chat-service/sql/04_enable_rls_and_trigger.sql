-- 4단계. RLS(Row Level Security) 적용 + auth.users -> profiles 자동 생성 트리거
-- Supabase SQL Editor에서 실행

-- 1) 회원가입 시 auth.users에 새 계정이 생기면 profiles도 자동으로 생성
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
    insert into public.profiles (id, username)
    values (new.id, split_part(new.email, '@', 1));
    return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;

create trigger on_auth_user_created
    after insert on auth.users
    for each row execute function public.handle_new_user();

-- 2) RLS 활성화
alter table profiles enable row level security;
alter table conversations enable row level security;
alter table messages enable row level security;

-- 2-1) 기존 정책 정리
-- create policy 에는 if not exists 가 없어서, 정책이 이미 있으면 아래에서 멈춘다.
--   ERROR: 42710: policy "select own profile" for table "profiles" already exists
-- 이 파일을 여러 번 실행할 수 있도록 먼저 지우고 다시 만든다.
-- (테이블을 drop 하면 정책도 함께 사라지지만, profiles 만 남겨둔 경우에는 정책이 남는다)
drop policy if exists "select own profile" on profiles;
drop policy if exists "update own profile" on profiles;
drop policy if exists "select own conversations" on conversations;
drop policy if exists "insert own conversations" on conversations;
drop policy if exists "update own conversations" on conversations;
drop policy if exists "delete own conversations" on conversations;
drop policy if exists "select own messages" on messages;
drop policy if exists "insert own messages" on messages;

-- 3) profiles: 본인 것만 조회/수정
create policy "select own profile" on profiles
    for select using (auth.uid() = id);

create policy "update own profile" on profiles
    for update using (auth.uid() = id);

-- 4) conversations: 본인 소유 대화만 조회/생성/수정/삭제
create policy "select own conversations" on conversations
    for select using (auth.uid() = user_id);

create policy "insert own conversations" on conversations
    for insert with check (auth.uid() = user_id);

create policy "update own conversations" on conversations
    for update using (auth.uid() = user_id);

create policy "delete own conversations" on conversations
    for delete using (auth.uid() = user_id);

-- 5) messages: 본인 소유 대화에 속한 메시지만 조회/생성
create policy "select own messages" on messages
    for select using (
        exists (
            select 1 from conversations c
            where c.id = messages.conversation_id
              and c.user_id = auth.uid()
        )
    );

create policy "insert own messages" on messages
    for insert with check (
        exists (
            select 1 from conversations c
            where c.id = messages.conversation_id
              and c.user_id = auth.uid()
        )
    );
