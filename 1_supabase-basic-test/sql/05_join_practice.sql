-- Day 1 · 5교시 | JOIN + 서브쿼리
-- 01~04를 먼저 실행해둔다.
--
-- JOIN이 필요한 이유부터 확인하고 시작한다.

-- ══════════════════════════════════════════════════════════════════
-- 0. 왜 JOIN이 필요한가
-- ══════════════════════════════════════════════════════════════════

-- conversations만 보면 "누구의 대화인지" 알 수 없다. uuid만 덩그러니 있다.
select id, user_id, title from conversations;

-- 사람 이름을 보려면 users를 같이 봐야 한다 → 이게 JOIN이다.


-- ══════════════════════════════════════════════════════════════════
-- 1. INNER JOIN — 양쪽에 다 있는 것만
-- ══════════════════════════════════════════════════════════════════

-- 1-1. 대화 + 대화 주인의 닉네임
--      users.id 와 conversations.user_id 가 같은 행끼리 이어붙인다.
select
    u.username,
    c.title,
    c.created_at
from conversations c
join users u on u.id = c.user_id      -- join = inner join
order by u.username, c.created_at;

-- 1-2. 특정 사용자의 모든 대화 목록  ← 실습 시나리오 ①
select
    u.username,
    c.title,
    c.created_at
from users u
join conversations c on c.user_id = u.id
where u.email = 'kim@example.com'
order by c.created_at desc;


-- ══════════════════════════════════════════════════════════════════
-- 2. LEFT JOIN — 왼쪽은 다 남기고, 짝이 없으면 NULL
-- ══════════════════════════════════════════════════════════════════
-- 최지은(choi)은 대화가 하나도 없다. 두 쿼리를 나란히 실행해 결과 행 수를 비교한다.

-- 2-1. INNER JOIN — 최지은이 사라진다 (대화가 없으니 짝이 없다)
select u.username, c.title
from users u
join conversations c on c.user_id = u.id
order by u.username;

-- 2-2. LEFT JOIN — 최지은도 남는다. title 자리에 NULL이 찍힌다.
select u.username, c.title
from users u
left join conversations c on c.user_id = u.id
order by u.username;

--   ▶ 판단 기준
--     "대화가 있는 사용자만"  → INNER JOIN
--     "모든 사용자를, 대화가 없으면 없는 대로" → LEFT JOIN
--     통계·집계에서 0을 0으로 세려면 LEFT JOIN이어야 한다. (2-4 참고)

-- 2-3. 대화가 하나도 없는 사용자만 찾기 (LEFT JOIN + IS NULL)
select u.username, u.email
from users u
left join conversations c on c.user_id = u.id
where c.id is null;

-- 2-4. 사용자별 대화 수 — INNER와 LEFT의 차이가 결과를 바꾼다
select
    u.username,
    count(c.id) as 대화수          -- count(*)가 아니라 count(c.id) 인 것에 주의
from users u
left join conversations c on c.user_id = u.id
group by u.username
order by 대화수 desc, u.username;

--   count(*)를 쓰면 대화가 없는 사람도 1로 세어진다 (NULL 행 자체는 1행이므로).
--   count(컬럼)은 그 컬럼이 NULL인 행을 세지 않는다 → 0이 제대로 나온다.
--   아래로 직접 확인해본다.
select
    u.username,
    count(*)     as 잘못된_대화수,
    count(c.id)  as 올바른_대화수
from users u
left join conversations c on c.user_id = u.id
group by u.username
order by u.username;


-- ══════════════════════════════════════════════════════════════════
-- 3. 3개 테이블 JOIN
-- ══════════════════════════════════════════════════════════════════

-- 3-1. 특정 대화의 메시지 전체 조회 (대화 흐름 그대로)  ← 실습 시나리오 ②
select
    m.role,
    m.content,
    m.created_at
from messages m
join conversations c on c.id = m.conversation_id
where c.title = '파이썬 기초 질문'
order by m.created_at;      -- 시간순으로 정렬해야 대화가 이어져 보인다

-- 3-2. 사용자 → 대화 → 메시지를 한 번에
select
    u.username,
    c.title,
    m.role,
    m.content
from users u
join conversations c on c.user_id = u.id
join messages m      on m.conversation_id = c.id
order by u.username, c.title, m.created_at;

-- 3-3. 대화별 메시지 수 (메시지가 0건인 대화도 보이게)
select
    u.username,
    c.title,
    count(m.id) as 메시지수
from users u
join conversations c      on c.user_id = u.id
left join messages m      on m.conversation_id = c.id   -- 여기가 LEFT
group by u.username, c.title
order by 메시지수 desc;

--   '여행 계획 짜기'는 메시지가 0건이다. LEFT JOIN이라 목록에 남는다.


-- ══════════════════════════════════════════════════════════════════
-- 4. 서브쿼리 — SELECT 안의 SELECT
-- ══════════════════════════════════════════════════════════════════

-- 4-1. WHERE 안의 서브쿼리 — 대화를 가진 사용자만
select username, email
from users
where id in (select user_id from conversations);

--   2-3의 LEFT JOIN + IS NULL과 반대되는 결과다. 같은 질문을 두 방법으로 풀 수 있다.

-- 4-2. SELECT 안의 서브쿼리 — 사용자별 대화 수를 한 컬럼으로
select
    username,
    (select count(*) from conversations c where c.user_id = u.id) as 대화수
from users u
order by 대화수 desc;

--   2-4의 GROUP BY 버전과 결과가 같다.
--   읽기는 이쪽이 쉽지만, 행마다 서브쿼리가 돌아 데이터가 많아지면 느려진다.

-- 4-3. 가장 최근 대화가 있는 사용자 목록  ← 실습 시나리오 ③
select
    u.username,
    max(c.created_at) as 최근대화시각
from users u
join conversations c on c.user_id = u.id
group by u.username
order by 최근대화시각 desc;

-- 4-4. 마지막 메시지가 무엇이었는지까지 (서브쿼리 활용)
select
    c.title,
    (select m.content
     from messages m
     where m.conversation_id = c.id
     order by m.created_at desc
     limit 1) as 마지막메시지
from conversations c
order by c.created_at;


-- ══════════════════════════════════════════════════════════════════
-- 5. 연습문제 — 직접 작성해본다
-- ══════════════════════════════════════════════════════════════════

-- 문제 1. 'assistant'가 보낸 메시지만, 대화 제목과 함께 조회하라.

-- 문제 2. 메시지가 3건 이상인 대화만 조회하라. (힌트: GROUP BY + HAVING)

-- 문제 3. 사용자별로 "총 메시지 수"를 구하라. 메시지가 없는 사용자는 0으로 나와야 한다.
--         (힌트: users → conversations → messages 를 LEFT JOIN으로 잇는다)

-- 문제 4. 대화가 가장 많은 사용자 1명만 조회하라.

-- ▶ 답은 docs/guide.md 맨 아래 "연습문제 답안"에 있다.
