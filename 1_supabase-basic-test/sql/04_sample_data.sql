-- Day 1 · 4교시 | 대화 / 메시지 샘플 데이터
-- 01~03을 먼저 실행해둔다.
--
-- 5교시 JOIN 실습에서 쓸 데이터를 만든다.
-- 일부러 "대화가 하나도 없는 사용자"를 남겨둔다 — INNER JOIN과 LEFT JOIN의 차이를 보기 위해서다.

-- ══════════════════════════════════════════════════════════════════
-- 1. conversations — 대화 만들기
-- ══════════════════════════════════════════════════════════════════
-- user_id를 직접 쓰지 않고 서브쿼리로 찾아 넣는다.
-- (uuid는 실행할 때마다 달라지므로 값을 하드코딩할 수 없다)

insert into conversations (user_id, title) values
    ((select id from users where email = 'kim@example.com'),  '파이썬 기초 질문'),
    ((select id from users where email = 'kim@example.com'),  '이직 고민 상담'),
    ((select id from users where email = 'lee@example.com'),  'SQL 공부 방법'),
    ((select id from users where email = 'park@example.com'), '여행 계획 짜기');

-- 최지은(choi)에게는 대화를 만들지 않는다 → LEFT JOIN 실습용

select u.username, c.title, c.created_at
from conversations c
join users u on u.id = c.user_id
order by u.username;


-- ══════════════════════════════════════════════════════════════════
-- 2. messages — 메시지 만들기
-- ══════════════════════════════════════════════════════════════════
-- role은 'user'(사람) 와 'assistant'(챗봇) 두 가지다.
-- created_at을 조금씩 다르게 줘서 대화 순서가 보이게 한다.

insert into messages (conversation_id, role, content, created_at) values
    ((select id from conversations where title = '파이썬 기초 질문'), 'user',
     '리스트와 튜플의 차이가 뭔가요?',                        now() - interval '50 minutes'),
    ((select id from conversations where title = '파이썬 기초 질문'), 'assistant',
     '리스트는 수정할 수 있고 튜플은 수정할 수 없습니다.',      now() - interval '49 minutes'),
    ((select id from conversations where title = '파이썬 기초 질문'), 'user',
     '그럼 언제 튜플을 쓰나요?',                              now() - interval '48 minutes'),
    ((select id from conversations where title = '파이썬 기초 질문'), 'assistant',
     '값이 바뀌면 안 되는 좌표나 설정값에 씁니다.',             now() - interval '47 minutes'),

    ((select id from conversations where title = '이직 고민 상담'), 'user',
     '3년차인데 이직하는 게 좋을까요?',                        now() - interval '30 minutes'),
    ((select id from conversations where title = '이직 고민 상담'), 'assistant',
     '현재 직무에서 더 배울 것이 남았는지 먼저 점검해보세요.',   now() - interval '29 minutes'),

    ((select id from conversations where title = 'SQL 공부 방법'), 'user',
     'JOIN이 너무 어려워요.',                                 now() - interval '20 minutes'),
    ((select id from conversations where title = 'SQL 공부 방법'), 'assistant',
     '두 표를 나란히 놓고 어떤 열이 같은지부터 찾아보세요.',      now() - interval '19 minutes'),
    ((select id from conversations where title = 'SQL 공부 방법'), 'user',
     'LEFT JOIN은 언제 쓰나요?',                              now() - interval '18 minutes');

-- '여행 계획 짜기' 대화에는 메시지를 넣지 않는다 → "대화는 있는데 메시지가 없는 경우" 실습용


-- ── 확인 ──────────────────────────────────────────────────────────
select
    (select count(*) from users)         as 사용자수,   -- 4 (3교시에서 1명 삭제했다면)
    (select count(*) from conversations) as 대화수,     -- 4
    (select count(*) from messages)      as 메시지수;   -- 9
