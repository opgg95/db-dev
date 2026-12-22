-- Day 1 · 정리 | 실습 테이블 삭제
--
-- 주의: 11일차 수업 마무리에는 이 파일을 실행하지 않는다.
--    11일차에서 만든 테이블은 12일차가 그대로 이어서 쓴다.
--    (12일차 시작 조건: users 4건 / conversations 4건 / messages 9건)
--
-- 실행하는 시점은 둘 중 하나다.
--   1) 12일차 마지막 — 13일차로 넘어가기 전 (12일차 배포용 문서가 같은 SQL을 안내한다)
--   2) 11일차 실습을 처음부터 다시 할 때 — 01_create_users.sql 을 재실행하기 직전
--
-- 왜 지워야 하나
--   11~12일차에서 만든 conversations / messages 는 13일차에서 만드는 테이블과 이름이 같다.
--   그런데 참조 대상이 다르다.
--
--       11~12일차 : conversations.user_id → users(id)       (직접 만든 users)
--       13일차     : conversations.user_id → profiles(id)    (auth.users를 확장한 profiles)
--
--   13일차의 01_create_tables.sql은 `create table if not exists` 라서,
--   이전 테이블이 남아 있으면 **에러 없이 조용히 건너뛴다.**
--   그 결과 profiles를 참조해야 할 테이블이 users를 참조한 채로 남고,
--   나중에 회원가입 후 대화를 만들 때 FK 위반이 나는데 원인을 찾기가 매우 어렵다.
--
--   그래서 13일차로 넘어가기 전에 깨끗이 지운다.

-- 삭제 순서: 참조하는 쪽(messages) → 참조당하는 쪽(users)
-- cascade를 쓰면 순서를 신경 쓰지 않아도 되지만, 무엇이 함께 지워지는지 알고 쓴다.

drop table if exists messages;
drop table if exists conversations;
drop table if exists users_backup;   -- 02_crud_practice.sql에서 만든 백업 (남아 있다면)
drop table if exists users;


-- ── 확인 ──────────────────────────────────────────────────────────
-- 아래 쿼리 결과가 0행이어야 한다.
select table_name
from information_schema.tables
where table_schema = 'public'
  and table_name in ('users', 'conversations', 'messages', 'users_backup');
