-- 3단계. 샘플 데이터 저장(INSERT) 실습
--
-- 주의: profiles.id는 auth.users(id)를 참조하는 FK이므로,
-- 실제 존재하는 auth 사용자의 UUID가 있어야 insert가 성공합니다.
--
-- [사전 준비] Supabase 대시보드 > Authentication > Users > "Add user"에서
-- 테스트 계정을 1개 만든 뒤, 목록에 표시되는 UUID를 복사해서
-- 아래 :test_user_id 부분에 붙여넣으세요.
--   예) '3fa85f64-5717-4562-b3fc-2c963f66afa6'

-- 1) 프로필 생성 (username은 자유롭게 지정)
insert into profiles (id, username)
values ('여기에_복사한_UUID_붙여넣기', 'test_user')
returning *;

-- 2) 대화 생성 (위에서 만든 프로필의 id를 user_id로 사용)
insert into conversations (user_id, title)
values ('여기에_복사한_UUID_붙여넣기', '첫 번째 대화')
returning id, title, created_at;

-- 3) 메시지 저장
-- conversation_id는 바로 위 insert 결과로 반환된 id를 사용
insert into messages (conversation_id, role, content)
values
    ('여기에_대화_UUID_붙여넣기', 'user', '안녕하세요, Redis랑 Supabase 같이 쓰는 법 알려주세요.'),
    ('여기에_대화_UUID_붙여넣기', 'assistant', '네! 먼저 세션 저장 방식부터 살펴볼게요.')
returning *;
