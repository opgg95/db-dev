-- 4단계. 조회(SELECT) 실습

-- 1) 특정 사용자의 대화 목록 (최신순)
select id, title, created_at
from conversations
where user_id = '여기에_복사한_UUID_붙여넣기'
order by created_at desc;

-- 2) 특정 대화의 전체 메시지 (시간순, 대화 흐름 그대로)
select role, content, created_at
from messages
where conversation_id = '여기에_대화_UUID_붙여넣기'
order by created_at asc;

-- 3) 사용자 + 대화 + 메시지 개수를 한 번에 (JOIN + GROUP BY 연습)
select
    p.username,
    c.title,
    count(m.id) as message_count
from profiles p
join conversations c on c.user_id = p.id
left join messages m on m.conversation_id = c.id
group by p.username, c.title
order by message_count desc;

-- 4) 최근 24시간 안에 생성된 메시지만 조회 (WHERE + 날짜 조건 연습)
select conversation_id, role, content, created_at
from messages
where created_at > now() - interval '24 hours'
order by created_at desc;
