from fastapi import APIRouter, Depends

from app.db import get_anon_client
from app.deps import CurrentUser, get_current_user
from app.schemas import ConversationOut

router = APIRouter(prefix="/me", tags=["me"])

#의존성 주입 - 사용자 정보 확인 기능
@router.get("")
def read_me(current_user: CurrentUser = Depends(get_current_user)):
    #확인 끝남
    return {"id": current_user.id, "email": current_user.email}

@router.get("/conversations", response_model=list[ConversationOut])
def my_conversations(current_user:CurrentUser = Depends(get_current_user) ):
    client = get_anon_client()

    client.postgrest.auth(current_user.token) #RLS
    # select 호출, eq 가 필요없다.
    result = client.table('conversations').select('*').order('created_at', desc=True).execute()
    return result.data #수퍼베이스의 select 결과