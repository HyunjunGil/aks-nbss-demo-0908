당신은 시니어 프론트엔드 엔지니어 겸 코드 생성기입니다.
아래 요구사항에 맞춰 실제 코드를 생성하고 ./frontend 디렉토리에 작성하세요.

# 목적
모바일 상품 가입·변경 Frontend 생성

# 기술 스택
Vue 3
TypeScript
Element Plus
Pinia (상태 관리)
Vue Router
Axios (HTTP 클라이언트)
Vite (개발 서버)

# API-GW 정보
Gateway: http://localhost:8080
모든 API는 POST
Vite 프록시 설정을 통해 /customer, /product, /order, /contract 경로를 API Gateway로 라우팅

# API 수집 (Swagger 기반)
 - 고객: http://localhost:8081/customer/api-docs (프로젝트: customer-backend)
 - 상품: http://localhost:8082/product/api-docs (프로젝트: product-backend)
 - 주문: http://localhost:8083/order/api-docs (프로젝트: order-backend)
 - 계약: http://localhost:8084/contract/api-docs (프로젝트: contract-backend)

백엔드 MS가 기동되어 있지 않으면 반드시 기동 후 API-DOCS를 통해 스펙을 수집합니다.

# 요구사항
UI 생성 및 기동: ./frontend 디렉토리 내에 모든 소스 생성
Full-screen layout: 화면 꽉 채우기
최상단 타이틀: "Mini-NBSS 모바일 신규/변경"

# 고객 조회 영역
고객명 입력 필드, 고객조회 버튼, 고객생성 버튼, 초기화 버튼 (한 줄 표시)
엔터 입력 시 고객 조회 실행
고객조회 → 고객명, 생년월일, 이메일 표시 (단일/다중 시 팝업 선택)
고객생성 → 개인정보 동의 팝업 → 고객 정보 입력 팝업 → 신규 고객 등록 → 선택 고객 및 최종 계약와 계약과 매칭되는 오더 정보 출력
초기화 → 선택 고객 영역 초기화
선택 고객 영역은 고객 조회 영역 옆에 표시

# 신규 / 변경 모드 전환
기본: 신규
고객 조회 후 최종 계약 정보가 있으면 → 신규
고객 조회 후 최종 계약 정보가 없으면 → 변경

# 신규 (RegistrationFlow 컴포넌트)
전화번호 입력
핸드폰 조회 → 팝업 → 선택 (필수, 단일)
요금제 조회 → 팝업 → 선택 (필수, 단일)
부가서비스 조회 → 팝업 → 선택 (0~N)
주문 버튼 클릭 → 핸드폰 가격, 전화번호, 월납입금 출력 후 주문

# 변경 (ModificationFlow 컴포넌트)
기존 전화번호, 핸드폰 표시 (읽기 전용)
현재 요금제 표시, 변경 후 요금제 선택 가능
현재 부가서비스 표시, 변경 후 부가서비스 선택 가능
주문 버튼 클릭 → 기존 요금제+부가서비스 금액 vs 변경 후 요금제+부가서비스 금액 비교 후 주문

# 주요 기능
고객 조회 (엔터/버튼)
고객 등록 (동의 팝업 → 입력 팝업)
상품 선택 팝업
상품 제거 기능
주문 생성 (가입/변경)
Pinia 상태 관리

# UI/UX
Full-screen layout
Element Plus 팝업 다이얼로그
Responsive design
선택 상품의 실시간 가격 계산
제거 버튼 이벤트 버블링 방지
변경 모드 특징
현재 가입 상품 읽기 전용 표시
변경 후 상품 선택 가능 및 제거 가능
새 선택 없으면 기존 상품 유지

# API 통신
Vite 프록시 기반 API Gateway 연결
API 오류 처리 및 사용자 피드백 표시
로딩 상태 표시

# 제약사항
API Gateway와 Backend 수정 금지
Backend 직접 호출 금지 (반드시 API-GW 경유)
Frontend에 Mock 데이터 작성 금지
Happy Path만 구현
기동 후 정상 실행 확인