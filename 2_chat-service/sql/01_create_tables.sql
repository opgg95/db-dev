-- 2단계. Supabase SQL Editor에서 그대로 실행
--
-- 실행하면 "Potential issue detected" 확인 창이 뜬다 (RLS 없이 테이블을 만들기 때문).
-- 어느 버튼을 눌러도 최종 결과는 같다. 바로 뒤에 실행할
-- 04_enable_rls_and_trigger.sql 이 어차피 RLS를 켜기 때문이다.
--
--   Run without RLS      RLS 꺼진 채 생성 -> 04 가 켠다            (권장)
--   Run and enable RLS   RLS 켜지지만 정책이 없다 -> 04 가 정책을 만든다
--
-- 권장이 Run without RLS 인 이유:
--   · RLS를 켜는 지점이 SQL에 남아, 파일만 받아 실행해도 같은 결과가 나온다
--   · 04를 깜빡했을 때 증상이 분명하다.
--     Run and enable RLS + 04 누락 = 정책 없는 RLS 상태가 되어,
--     API로 조회하면 오류 없이 빈 배열만 돌아와 원인을 찾기 어렵다

-- UUID 생성 함수 사용을 위한 확장 (Supabase는 기본 활성화되어 있는 경우가 많음)
create extension if not exists "pgcrypto";

-- 1) profiles: auth.users를 1:1로 확장하는 앱 전용 사용자 정보
create table if not exists profiles (
    id uuid primary key references auth.users(id) on delete cascade,
    username varchar(30) not null,
    created_at timestamptz not null default now()
);

-- 2) conversations: 사용자별 대화 목록
create table if not exists conversations (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references profiles(id) on delete cascade,
    title varchar(100),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

-- 3) messages: 대화별 메시지 이력
create table if not exists messages (
    id uuid primary key default gen_random_uuid(),
    conversation_id uuid not null references conversations(id) on delete cascade,
    role varchar(20) not null check (role in ('user', 'assistant', 'system')),
    content text not null,
    created_at timestamptz not null default now()
);

create index if not exists idx_conversations_user_id on conversations(user_id);
create index if not exists idx_messages_conversation_id on messages(conversation_id);
