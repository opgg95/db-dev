from fastapi import APIRouter, HTTPException
from app.db import get_anon_client
from app.schemas import LoginRequest, SignupRequest, TokenResponse

# 라우터 생성
router = APIRouter(prefix="/auth", tags=["auth"])

# 라우터에 엔드포인트 추가
#POST /auth/signup
@router.post('/signup', response_model=TokenResponse)
def signup(payload: SignupRequest):
    #수퍼베이스에 회원가입 호출 클라이언트
    client = get_anon_client()

    try:
                #가입 요청
        result = client.auth.sign_up(
            {   'email': payload.email,
                'password': payload.password
            }
        ) #superbase 에 가입 요청
    except Exception as e:    
        #가입실패
        raise HTTPException(status_code=400, detail=str(e))


    #가입성공
    access_token = result.session.access_token  #superbase 가 발급한 토큰
    return TokenResponse(
        access_token=access_token,
        user_id= result.user.id,
        email = result.user.email

    )
        
#POST /auth/login
@router.post('/login',response_model=TokenResponse)
def login(payload: LoginRequest):
    # auth client 생성
    client = get_anon_client()
    # 로그인 요청
    try:
        result = client.auth.sign_in_with_password(
            {"email": payload.email, "password": payload.password}

        )

    # 예외 발생 > HTTPException 처리    
    except Exception as e:
        raise HTTPException(status_code=401, detail=str(e))
       
    return TokenResponse(
        access_token=result.session.access_token,
        user_id = str(result.user.id),
        email=result.user.email,
    )