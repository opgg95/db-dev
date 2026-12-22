-- Day 1 · 3교시 | users 테이블 생성
-- Supabase SQL Editor에 붙여넣고 Run
--
-- 주의: 두 번째 실행이라면 99_cleanup.sql을 먼저 돌린다.
--    `create table`(if not exists 아님)이라 테이블이 이미 있으면
--    relation "users" already exists 로 첫 줄부터 멈춘다.
--    일부러 이렇게 뒀다 — 실습 중 기존 테이블을 조용히 덮어쓰는 것보다 멈추는 편이 안전하다.
--
-- 이 파일의 목적: CREATE TABLE 하나로 제약조건 5종을 전부 만나본다.
--   PRIMARY KEY / NOT NULL / DEFAULT / UNIQUE / CHECK
--   (FOREIGN KEY는 참조할 테이블이 필요하므로 4교시 03_create_conversations.sql에서 다룬다)

create extension if not exists "pgcrypto";  -- gen_random_uuid() 사용을 위해


-- ── 실행하면 확인 창이 뜬다 → "Run without RLS" 를 누른다 ────────
--
--   Potential issue detected
--   This query creates a table without enabling Row Level Security.
--   Clients using anon or authenticated keys may be able to access `users`.
--   [ Cancel ]  [ Run without RLS ]  [ Run and enable RLS ]
--
-- 오늘은 "Run without RLS" 를 누른다. 이유:
--
--   1) RLS 정책의 핵심은 "auth.uid() = user_id"(로그인한 본인 것만) 형태인데,
--      오늘은 로그인 기능이 없어서 auth.uid()가 항상 null이다.
--      → 켜면 "정책을 쓸 수 없는 RLS"가 되어 설명도 실습도 불가능하다.
--
--   2) 켜도 오늘 실습은 똑같이 동작한다. SQL Editor는 postgres 역할로 실행되어
--      RLS를 우회하기 때문이다. 즉 눈에 보이는 변화가 없다.
--
-- 그래서 접근 제어는 로그인을 붙이는 단계에서 함께 다룬다.
--   → 3_chat-service/sql/04_enable_rls_and_trigger.sql
--
-- 실수로 "Run and enable RLS"를 눌렀어도 오늘 실습은 그대로 진행된다
-- (SQL Editor의 postgres 역할, Python 실습의 service_role 키 모두 RLS를 우회한다).
-- 되돌리려면:  alter table users disable row level security;
--
-- 주의: 다만 RLS가 꺼진 public 테이블은 anon key만 있으면 외부에서 읽고 쓸 수 있다.
--    그래서 오늘 데이터는 전부 가짜(example.com)를 쓰고, 실제 개인정보는 절대 넣지 않는다.
--
-- 주의: 오늘 실습이 끝나도 이 테이블을 지우지 않는다. 12일차가 이 테이블 위에 FastAPI를 얹는다.
--    99_cleanup.sql은 12일차 마지막에, 또는 오늘 실습을 처음부터 다시 할 때만 실행한다.

create table users (
    -- PRIMARY KEY: 행을 유일하게 식별한다. 자동으로 NOT NULL + UNIQUE가 걸린다.
    -- DEFAULT gen_random_uuid(): 값을 안 넣으면 UUID를 자동 생성한다.
    id uuid primary key default gen_random_uuid(),

    -- NOT NULL: 비워둘 수 없다.  UNIQUE: 같은 값이 두 번 들어갈 수 없다.
    email text not null unique,

    -- varchar(30): 최대 30자.  CHECK: 값의 조건을 DB가 직접 검사한다.
    username varchar(30) not null check (length(username) >= 2),

    -- DEFAULT now(): INSERT할 때 값을 안 주면 현재 시각이 들어간다.
    created_at timestamptz not null default now()
);


-- ── 컬럼 설명을 DB 에 저장한다 ────────────────────────────────────
-- 위의 -- 주석은 이 파일에만 있다. 파일을 안 본 사람은 못 본다.
-- comment on 은 설명을 데이터베이스 안에 저장하므로
-- Table Editor 나 조회 쿼리로 누구나 볼 수 있다.

comment on table  users            is '서비스 사용자';
comment on column users.id         is '사용자 식별자. 자동 생성되는 UUID';
comment on column users.email      is '로그인 이메일. 중복 불가';
comment on column users.username   is '화면에 보이는 이름. 로그인 아이디가 아니다';
comment on column users.created_at is '가입 시각. 입력하지 않으면 현재 시각';


-- ── 제약조건이 실제로 동작하는지 확인해보기 ────────────────────────────
-- 아래 4개는 "일부러 실패시키는" 쿼리다. 하나씩 실행해서 에러 메시지를 읽어본다.
-- 에러가 나는 게 정상이며, 어떤 제약조건이 막았는지 메시지에서 확인하는 것이 목적이다.

-- ① NOT NULL 위반 — email 없이 넣으려 하면?
-- insert into users (username) values ('테스터');
--   → null value in column "email" violates not-null constraint

-- ② UNIQUE 위반 — 같은 이메일을 두 번 넣으면? (02_crud_practice.sql 실행 후 시도)
-- insert into users (email, username) values ('kim@example.com', '중복시도');
--   → duplicate key value violates unique constraint "users_email_key"

-- ③ CHECK 위반 — 닉네임이 1글자면?
-- insert into users (email, username) values ('x@example.com', 'A');
--   → new row for relation "users" violates check constraint

-- ④ 길이 초과 — varchar(30)을 넘기면?
-- insert into users (email, username) values ('y@example.com', repeat('가', 31));
--   → value too long for type character varying(30)


-- ── 확인 ──────────────────────────────────────────────────────────
-- 컬럼 정의서. 타입·길이·NULL 허용·기본값·설명을 한 번에 본다.
-- 정의서를 엑셀로 따로 관리하면 DB 와 어긋난다. 여기서 뽑으면 항상 최신이다.
select
    c.column_name              as 컬럼,
    c.data_type                as 타입,
    c.character_maximum_length as 길이,
    c.is_nullable              as null허용,
    c.column_default           as 기본값,
    col_description(('public.' || c.table_name)::regclass, c.ordinal_position) as 설명
from information_schema.columns c
where c.table_schema = 'public' and c.table_name = 'users'
order by c.ordinal_position;

-- 주의: 타입이 varchar 가 아니라 character varying 으로,
--    timestamptz 는 timestamp with time zone 으로 나온다. 표준 이름일 뿐 같은 타입이다.
