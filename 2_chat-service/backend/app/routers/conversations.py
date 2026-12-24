"""대화·메시지 API (실습 6·7).

메서드   주소                                  하는 일                성공 코드
POST     /conversations                        대화 생성               201
GET      /conversations?user_id=               사용자별 대화 목록       200
POST     /conversations/{id}/messages          메시지 저장             201
GET      /conversations/{id}/messages          메시지 목록             200
"""

from uuid import UUID

from fastapi import APIRouter, HTTPException

from app.db import supabase

from app.schemas import ConversationsCreate, ConversationOut, MessageCreate, MessageOut, ConversationUpdate
# TODO 0. app.schemas 에서 ConversationCreate, ConversationOut,
#         MessageCreate, MessageOut 을 가져온다

router = APIRouter(prefix="/conversations", tags=["conversations"])


# ── 실습 6 ────────────────────────────────────────────────────────
# TODO 1. POST "" — 대화 생성
#   · insert 전에 users 에 그 user_id 가 있는지 확인한다.
#     DB의 외래키도 막아주지만 그대로 두면 500 이 난다. 먼저 확인해 404 로 알리는 편이 친절하다.
#   · 없으면 404 "사용자를 찾을 수 없습니다"
@router.post("", response_model=ConversationOut, status_code=201)
def create_conversation(payload: ConversationsCreate):
    #입력받은 사용자_id 체크 > 존재하는지?
    user = supabase.table('profiles').select('id').eq('id', str(payload.user_id)).execute()
    # 있으면 - 등록 insert
    if user.data:
        result = supabase.table('conversations').insert({'user_id':str(payload.user_id), 'title':payload.title}).execute()
        return result.data[0] #등록한 사용자 1명

    # 없으면 - 404, '사용자를 찾을 수 없습니다.'
    raise HTTPException(status_code=404, detail='사용자를 찾을 수 없습니다.')
# TODO 2. GET "" — 사용자별 대화 목록
#   · user_id 는 주소 뒤 ?user_id=... 로 온다. 함수 인자에 그냥 적으면 된다.
#   · 기본값을 주지 않으면 필수가 되고, 빠뜨리면 FastAPI 가 422 로 막는다.
#   · 최신순 정렬
@router.get("",response_model=list[ConversationOut])
def list_conversation(user_id: UUID):
    # user_id로 conversations
    result = supabase.table('conversations').select('*').eq('user_id',user_id).execute()
    return result.data #목록조회

# ── 실습 7 ────────────────────────────────────────────────────────
# 주의: 정렬 방향이 대화와 반대다.
#       대화 목록은 최신순(desc=True)이지만,
#       메시지는 오래된 것부터(desc=False)여야 대화 흐름 그대로 읽힌다.

# TODO 3. POST "/{conversation_id}/messages" — 메시지 저장
#   · 대화가 없으면 404 "대화를 찾을 수 없습니다"

@router.post("/{conversation_id/messages}", response_model=MessageOut, status_code=201)
def create_message(conversation_id: UUID, payload:MessageCreate):
    #conv_id 유효성: select conv_id from conversations where conv_id = ''
    conversation = supabase.table('conversations').select('id').eq('id', conversation_id).execute()
    # 없는 ID : return 404
    if not conversation :
        raise HTTPException(status_code=404, detail='대화를 찾을 수 없습니다.')
    
    # 있는 ID : insert into messages

    result = supabase.table('messages').insert(
        {
            "conversation_id": str(conversation_id),
            "role": payload.role,
            "content": payload.content
        }
    ).execute()

    #캐시 무효화
    r.delete(_messages_cache_key(conversation_id))
    return result.data[0]

# TODO 4. GET "/{conversation_id}/messages" — 메시지 목록
#   · 대화가 없으면 404
#   · .order("created_at", desc=False)

import json

from app.redis_client import r
MESSAGES_CACHE_TTL_SECONDS = 300

def _messages_cache_key(conversation_id: UUID) -> str:
    m_cache_key = f"messages:{conversation_id}" #레디스의 메시지키
    return m_cache_key


@router.get("/{conversation_id/messages}", response_model=list[MessageOut])
def list_messages(conversation_id: UUID, limit=20, offset: int=0):
    # 캐시 검색
    cache_key= _messages_cache_key(conversation_id)
    cached = r.get(cache_key) #캐시에서 꺼낸 값은 str

    # 캐시 hit
    if cached:
        return json.loads(cached) # str -> object
    
    # 캐시 miss
    # 메시지 목록 조회    
    conversation = supabase.table('conversations').select('id').eq('id', conversation_id).execute()
    if conversation.data :
        result = (supabase.table('messages')
        .select('*')
        .eq('conversation_id',conversation_id)
        .order('created_at', desc=False)
        .execute())

    #캐시 저장
        r.set(cache_key, json.dumps(result.data), ex=MESSAGES_CACHE_TTL_SECONDS)
        return result.data
    
    # 없으면 
    raise HTTPException(status_code=404, detail= '대화를 찾을 수 없습니다.')
    

# 7.연습문제
# 1. 대화 제목 수정  
# PATCH /conversations/{conversation_id}를 만든다.
# 제목만 바꾼다
# 없는 대화면 404와 대화를 찾을 수 없습니다
# 제목은 1~100자
@router.patch("/{conversation_id}", response_model = ConversationOut)
def update_conversation(conversation_id: UUID, payload: ConversationUpdate):
    result = (
        supabase.table("conversations")
        .update({"title": payload.title})
        .eq("id", str(conversation_id))
        .execute()
    )
    if not result.data:
        raise HTTPException(status_code=404, detail='대화를 찾을 수 없습니다.')
    return result.data[0]

# 대화삭제
@router.delete("/{conversation_id}", status_code=204)
def delete_conversation(conversation_id: UUID):
    result = (
        supabase.table("conversations").delete().eq("id", str(conversation_id)).execute()
    )
    if not result.data:
        raise HTTPException(status_code=404, detail="대화를 찾을 수 없습니다")

    