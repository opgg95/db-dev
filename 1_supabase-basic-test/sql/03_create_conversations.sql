-- Day 1 · 4교시 | conversations / messages 테이블 생성 (FOREIGN KEY)
-- 01, 02를 먼저 실행해둔다 (users 테이블과 데이터가 있어야 한다).
--
-- 3교시에서 미룬 FOREIGN KEY를 여기서 다룬다.
-- FK는 "다른 테이블의 행을 가리키는 값"이므로, 가리킬 대상(users)이 먼저 있어야 만들 수 있다.

-- ══════════════════════════════════════════════════════════════════
-- 1. conversations — 사용자별 대화 목록 (users 1 : N conversations)
-- ══════════════════════════════════════════════════════════════════

create table conversations (
    id uuid primary key default gen_random_uuid(),

    -- FOREIGN KEY: 이 값은 반드시 users.id에 존재하는 값이어야 한다.
    -- ON DELETE CASCADE: 사용자가 삭제되면 그 사용자의 대화도 함께 삭제된다.
    user_id uuid not null references users(id) on delete cascade,

    title varchar(100) not null,
    created_at timestamptz not null default now()
);

-- FK 컬럼에는 인덱스를 만들어준다.
-- "특정 사용자의 대화 목록"을 조회할 때(=WHERE user_id = ...) 훨씬 빨라진다.
create index idx_conversations_user_id on conversations(user_id);


-- ══════════════════════════════════════════════════════════════════
-- 2. messages — 대화별 메시지 (conversations 1 : N messages)
-- ══════════════════════════════════════════════════════════════════

create table messages (
    id uuid primary key default gen_random_uuid(),

    conversation_id uuid not null references conversations(id) on delete cascade,

    -- CHECK로 값의 종류를 제한한다. 오타('users', 'ai' 등)가 DB에 들어가는 것을 막는다.
    role varchar(20) not null check (role in ('user', 'assistant')),

    content text not null,
    created_at timestamptz not null default now()
);

create index idx_messages_conversation_id on messages(conversation_id);


-- ══════════════════════════════════════════════════════════════════
-- 3. FK가 실제로 막아주는지 확인 — 일부러 실패시켜본다
-- ══════════════════════════════════════════════════════════════════

-- 3-1. 존재하지 않는 사용자의 대화를 만들려고 하면?
-- insert into conversations (user_id, title)
-- values ('00000000-0000-0000-0000-000000000000', '유령 사용자의 대화');
--   → insert or update on table "conversations" violates foreign key constraint
--   FK가 없었다면 이 "주인 없는 대화"가 그대로 저장됐을 것이다.

-- 3-2. role에 이상한 값을 넣으면?
-- insert into messages (conversation_id, role, content)
-- values ((select id from conversations limit 1), 'robot', '안녕');
--   → violates check constraint "messages_role_check"


-- ══════════════════════════════════════════════════════════════════
-- 4. ON DELETE CASCADE 동작 확인 (04_sample_data.sql 실행 후에 해보면 좋다)
-- ══════════════════════════════════════════════════════════════════
-- 사용자 한 명을 지우면 → 그 사람의 대화가 지워지고 → 그 대화의 메시지까지 연쇄로 지워진다.
--
-- begin;
--   select count(*) from messages;                      -- 삭제 전 개수
--   delete from users where email = 'lee@example.com';  -- 사용자 1명 삭제
--   select count(*) from messages;                      -- 줄어든 것을 확인
-- rollback;                                             -- 되돌리기
--
-- CASCADE가 없었다면 위 DELETE는 FK 위반 에러가 났을 것이다
-- ("이 사용자를 참조하는 대화가 남아있어서 못 지운다").


-- ── 컬럼 설명을 DB 에 저장한다 ────────────────────────────────────

comment on table  conversations            is '사용자별 대화';
comment on column conversations.id         is '대화 식별자';
comment on column conversations.user_id    is '대화 주인. users.id 참조. 사용자가 지워지면 함께 삭제';
comment on column conversations.title      is '대화 제목';
comment on column conversations.created_at is '대화 시작 시각';

comment on table  messages                 is '대화에 속한 메시지';
comment on column messages.id              is '메시지 식별자';
comment on column messages.conversation_id is '소속 대화. conversations.id 참조';
comment on column messages.role            is '작성 주체. user 또는 assistant';
comment on column messages.content         is '메시지 본문';
comment on column messages.created_at      is '작성 시각. 대화 순서를 이 값으로 정렬';


-- ── 확인 ──────────────────────────────────────────────────────────
-- 만들어진 테이블과 FK 목록.
-- 이 결과가 1교시에 그린 논리 ERD 의 관계와 같은지 대조한다.
-- 손으로 그린 것과 실제가 어긋나는 일이 흔하므로, 만든 뒤에 반드시 확인한다.
select
    tc.table_name    as 테이블,
    kcu.column_name  as 컬럼,
    ccu.table_name   as 참조테이블,
    rc.delete_rule   as 삭제규칙
from information_schema.table_constraints tc
join information_schema.key_column_usage kcu
    on tc.constraint_name = kcu.constraint_name
join information_schema.constraint_column_usage ccu
    on tc.constraint_name = ccu.constraint_name
join information_schema.referential_constraints rc
    on tc.constraint_name = rc.constraint_name
where tc.constraint_type = 'FOREIGN KEY'
  and tc.table_schema = 'public'
  and tc.table_name in ('conversations', 'messages');
