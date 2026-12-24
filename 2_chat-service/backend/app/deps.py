
from dataclasses import dataclass

from fastapi import Depends, HTTPException
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from app.db import get_anon_client

from app.redis_client import r
import hashlib
import json
bearer_schme = HTTPBearer()

@dataclass
class CurrentUser:
    id: str
    email: str
    token: str

SESSION_CACHE_TTL_SECONDS = 300    

#공통 모듈: 요청에 들어있는 헤더 정보중에서 인증값(토큰)을 추출해서 현재 사용자 정보 객체를 생성
def get_current_user(credentials: HTTPAuthorizationCredentials = Depends(bearer_schme)) -> CurrentUser:
        #토큰 부분만 잘라낸다.
    # token = authorization.removeprefix('Bearer') # 토큰 부분만 잘라낸다
    token = credentials.credentials

    #토큰을 암호화해서 캐시저장소의 키로 설정한다
    cache_key = f"session:{hashlib.sha256(token.encode()).hexdigest()}"
    cached = r.get(cache_key) #레디스에서 키로 검색
    if cached:
        cached_data = json.loads(cached)
        return CurrentUser(id=cached_data['id'], email=cached_data['email'], token=token)
    # if not authorization.startswith('Bearer'):
    #     raise HTTPException(status_code=401, detail='Bearer 토큰이 필요한 서비스입니다.')

    
    #있으면 토큰을 꺼내서 수퍼베이스에 확인한다.

    client = get_anon_client()


    try:
        result = client.auth.get_user(token)
    except Exception :
        raise HTTPException(status_code=401, detail='유효한 토큰을 입력하세요.')

    cur_user = CurrentUser(id=str(result.user.id), email=result.user.email, token=token)

    #세션에 추가
    r.set(
        cache_key,
        json.dumps({"id": cur_user.id, "email": cur_user.email}), 
        ex=SESSION_CACHE_TTL_SECONDS)
    
    return cur_user