-- 3교시 | CRUD 실습 (INSERT / SELECT / UPDATE / DELETE)
-- 01_create_users.sql을 먼저 실행해둔다.
--
-- 주의: 이 파일은 통째로 실행하지 않는다. 위에서부터 한 블록씩 실행하며 결과를 확인한다.
--
--   4-1 에 create table 이 있어서, 전체를 한 번에 Run 하면 RLS 확인 창이 뜬다.
--   거기서 Cancel 을 누르면 앞의 INSERT 까지 함께 취소되어
--   "users_backup 이 없다" 같은 에러가 뒤따른다.

-- ══════════════════════════════════════════════════════════════════
-- 1. INSERT — 샘플 사용자 5건
-- ══════════════════════════════════════════════════════════════════
-- id와 created_at은 DEFAULT가 있으므로 적지 않는다. DB가 알아서 채운다.

insert into users (email, username) values
    ('kim@example.com',  '김철수'),
    ('lee@example.com',  '이영희'),
    ('park@example.com', '박민수'),
    ('choi@example.com', '최지은'),
    ('jung@example.com', '정하늘');

select * from users;


-- ══════════════════════════════════════════════════════════════════
-- 2. SELECT — 조회
-- ══════════════════════════════════════════════════════════════════

-- 2-1. 전체 조회 — 실무에서는 컬럼을 명시하는 습관을 들인다(* 는 필요 없는 데이터까지 가져온다)
select id, email, username, created_at from users;

-- 2-2. WHERE — 특정 이메일 사용자 조회
select id, email, username from users
where email = 'kim@example.com';

-- 2-3. WHERE + LIKE — 부분 일치 (이메일에 'e'가 들어간 사용자)
select email, username from users
where email like '%e%';

-- 2-4. ORDER BY — 정렬 (최신 가입 순)
select username, created_at from users
order by created_at desc;

-- 2-5. LIMIT — 개수 제한 (가장 먼저 가입한 3명)
select username, created_at from users
order by created_at asc
limit 3;

-- 2-6. COUNT — 집계
select count(*) as 전체사용자수 from users;


-- ══════════════════════════════════════════════════════════════════
-- 3. UPDATE — 수정
-- ══════════════════════════════════════════════════════════════════

-- 3-1. 특정 사용자의 닉네임만 변경
update users
set username = '김철수리'
where email = 'kim@example.com';

-- 확인 — 한 행만 바뀌었는지 본다
select email, username from users order by email;


-- ══════════════════════════════════════════════════════════════════
-- 4. 주의 — WHERE 없는 UPDATE — 직접 사고를 내본다
-- ══════════════════════════════════════════════════════════════════
-- 실무에서 가장 자주, 가장 크게 터지는 사고다. 말로 듣는 것과 직접 겪는 것은 다르다.

-- 4-1. 사고 치기 전에 백업부터 (이게 오늘의 진짜 교훈이다)
create table users_backup as select * from users;

select count(*) as 백업건수 from users_backup;

-- 4-2. 사고 재현 — WHERE를 빼고 UPDATE 실행
--      "한 명만 바꾸려던" 쿼리가 전원을 덮어쓴다.
update users
set username = '해킹당함';

-- 4-3. 피해 확인 — 5명 전원의 닉네임이 같아졌다
select email, username from users order by email;

--   여기서 잠깐 생각해본다:
--   · Ctrl+Z 가 있는가?  → 없다. 이미 커밋된 상태다.
--   · 원래 닉네임이 뭐였는지 기억하는가?  → 백업이 없었다면 영영 모른다.

-- 4-4. 복구 — 백업 테이블에서 되돌린다
update users u
set username = b.username
from users_backup b
where u.id = b.id;

select email, username from users order by email;   -- 원상복구 확인


-- ══════════════════════════════════════════════════════════════════
-- 5. 예방법 — 트랜잭션으로 미리 확인하기
-- ══════════════════════════════════════════════════════════════════
-- BEGIN으로 시작하면 COMMIT 전까지는 되돌릴 수 있다.
-- 아래 블록을 통째로 선택해서 한 번에 실행한다.

begin;

update users set username = '실수다';

-- 몇 행이 바뀌었는지 여기서 확인한다. 예상과 다르면 ROLLBACK.
select count(*) as 바뀐행수 from users where username = '실수다';

rollback;   -- 되돌리기. (의도한 결과였다면 commit;)

-- 롤백됐는지 확인 — 닉네임이 그대로다
select email, username from users order by email;

--   습관 3가지
--   ① UPDATE/DELETE를 쓰기 전에 같은 WHERE로 SELECT를 먼저 돌려본다
--   ② 영향 행 수가 예상과 맞는지 확인한다
--   ③ 확신이 없으면 BEGIN ... ROLLBACK 으로 감싼다


-- ══════════════════════════════════════════════════════════════════
-- 6. DELETE — 삭제
-- ══════════════════════════════════════════════════════════════════

-- 6-1. 지우기 전에 SELECT로 대상을 먼저 확인한다 (위 습관 ①)
select * from users where email = 'jung@example.com';

-- 6-2. 확인한 그 WHERE 그대로 DELETE
delete from users
where email = 'jung@example.com';

select email, username from users order by email;   -- 4명 남았는지 확인

-- 6-3. 백업 테이블 정리 (실습용이었으므로)
drop table users_backup;
