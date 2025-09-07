# Mini-NBSS Frontend

모바일 상품 가입·변경을 위한 Vue 3 기반 프론트엔드 애플리케이션입니다.

## 기술 스택

- **Vue 3** - Composition API 기반 프레임워크
- **TypeScript** - 타입 안전성
- **Element Plus** - UI 컴포넌트 라이브러리
- **Pinia** - 상태 관리
- **Vue Router** - 라우팅
- **Axios** - HTTP 클라이언트
- **Vite** - 개발 서버 및 빌드 도구

## 프로젝트 구조

```
src/
├── api/                 # API 서비스
│   ├── customerApi.ts   # 고객 관련 API
│   ├── productApi.ts    # 상품 관련 API
│   └── orderApi.ts      # 주문 관련 API
├── components/          # 재사용 가능한 컴포넌트
│   ├── RegistrationFlow.vue      # 신규 가입 플로우
│   ├── ModificationFlow.vue      # 계약 변경 플로우
│   ├── CustomerCreateDialog.vue  # 고객 생성 다이얼로그
│   ├── CustomerSearchDialog.vue  # 고객 검색 결과 다이얼로그
│   ├── PhoneSelectionDialog.vue  # 핸드폰 선택 다이얼로그
│   ├── PlanSelectionDialog.vue   # 요금제 선택 다이얼로그
│   └── AddonSelectionDialog.vue  # 부가서비스 선택 다이얼로그
├── stores/              # Pinia 상태 관리
│   └── customerStore.ts # 고객 상태 관리
├── types/               # TypeScript 타입 정의
│   ├── customer.ts      # 고객 관련 타입
│   ├── product.ts       # 상품 관련 타입
│   ├── order.ts         # 주문 관련 타입
│   └── index.ts         # 타입 내보내기
├── views/               # 페이지 컴포넌트
│   └── MobilePage.vue   # 메인 모바일 페이지
├── App.vue              # 루트 컴포넌트
├── main.ts              # 애플리케이션 진입점
└── router/              # 라우터 설정
    └── index.ts         # 라우트 정의
```

## 주요 기능

### 1. 고객 관리
- 고객명으로 고객 검색 (엔터키 또는 버튼 클릭)
- 신규 고객 생성 (개인정보 동의 → 정보 입력)
- 고객 선택 및 초기화

### 2. 신규 가입 플로우
- 전화번호 입력 및 유효성 검사
- 핸드폰 선택 (필수)
- 요금제 선택 (필수)
- 부가서비스 선택 (0~N개)
- 실시간 가격 계산
- 주문 생성

### 3. 계약 변경 플로우
- 기존 계약 정보 표시 (읽기 전용)
- 요금제 변경 선택
- 부가서비스 변경 선택
- 변경 전후 가격 비교
- 변경 주문 생성

### 4. UI/UX 특징
- Full-screen 모바일 레이아웃
- Element Plus 팝업 다이얼로그
- 반응형 디자인
- 실시간 가격 계산
- 이벤트 버블링 방지

## 설치 및 실행

### 1. 의존성 설치
```bash
npm install
```

### 2. 개발 서버 실행
```bash
npm run dev
```

### 3. 빌드
```bash
npm run build
```

### 4. 미리보기
```bash
npm run preview
```

## API 설정

### 프록시 설정
Vite 프록시를 통해 API Gateway로 라우팅됩니다:

- `/customer` → `http://localhost:8080`
- `/product` → `http://localhost:8080`
- `/order` → `http://localhost:8080`
- `/contract` → `http://localhost:8080`

### 백엔드 서비스
- **API Gateway**: `http://localhost:8080`
- **Customer Backend**: `http://localhost:8081`
- **Product Backend**: `http://localhost:8082`
- **Order Backend**: `http://localhost:8083`
- **Contract Backend**: `http://localhost:8084`

## 개발 가이드

### 컴포넌트 추가
1. `src/components/` 디렉토리에 새 컴포넌트 생성
2. TypeScript 인터페이스 정의
3. Props와 Emits 타입 지정
4. 스타일링 및 반응형 디자인 적용

### API 추가
1. `src/api/` 디렉토리에 새 API 서비스 생성
2. TypeScript 타입 정의
3. 에러 처리 및 로딩 상태 관리

### 상태 관리
1. `src/stores/` 디렉토리에 새 스토어 생성
2. Pinia 패턴에 따라 state, getters, actions 정의
3. 컴포넌트에서 스토어 사용

## 제약사항

- API Gateway와 Backend 수정 금지
- Backend 직접 호출 금지 (반드시 API-GW 경유)
- Frontend에 Mock 데이터 작성 금지
- Happy Path만 구현

## 브라우저 지원

- Chrome (최신 버전)
- Firefox (최신 버전)
- Safari (최신 버전)
- Edge (최신 버전)

## 라이선스

이 프로젝트는 내부 사용을 위한 것입니다.
