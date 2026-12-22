
from dataclasses import dataclass

from fastapi import Depends, HTTPException
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from app.db import get_anon_client

bearer_schme = HTTPBearer()

@dataclass
class CurrentUser:
    id: str
    email: str
    token: str

#공통 모듈: 요청에 들어있는 헤더 정보중에서 인증값(토큰)을 추출해서 현재 사용자 정보 객체를 생성
def get_current_user(credentials: HTTPAuthorizationCredentials = Depends(bearer_schme)) -> CurrentUser:
    
    # if not authorization.startswith('Bearer'):
    #     raise HTTPException(status_code=401, detail='Bearer 토큰이 필요한 서비스입니다.')

    
    #있으면 토큰을 꺼내서 수퍼베이스에 확인한다.

    client = get_anon_client()

    #토큰 부분만 잘라낸다.
    # token = authorization.removeprefix('Bearer') # 토큰 부분만 잘라낸다
    token = credentials.credentials
    try:
        result = client.auth.get_user(token)
    except Exception :
        raise HTTPException(status_code=401, detail='유효한 토큰을 입력하세요.')

    return CurrentUser(id=result.user.id, email=result.user.email, token=token)