# 작업 인수인계 (EEC3610 텀 프로젝트)

cloud 세션에서 진행한 작업의 현재 상태와 남은 일. 로컬 세션은 이 문서부터 읽고 시작한다.

## 브랜치
- 작업 브랜치: `claude/term-project-setup` (모든 작업이 여기 있음, `main`에는 아직 merge하지 않음)
- `origin` = `steam6879/cs-term-project`, 원본 과제 repo는 `thnc-lab/cs-term-project`

## 완료된 것
| 항목 | 상태 |
|---|---|
| `starter_code/task2~7_*.m` 모든 TODO 구현 | 완료. MATLAB R2025b에서 `run_tasks_starter` 전체 실행 통과 |
| `starter_code/my_design_choices.m` | 완료 (아래 설계값) |
| `starter_code/run_tasks_starter.m` 보고서용 그림 절 | 완료. 그림 12장을 `starter_code/figures/`에 저장 (light theme 강제) |
| `report/REPORT_DRAFT.md` | 완료 ("~이다" 체, 학번·이름 기입, AI 활용 내역 부록 포함) |
| `report/12221521_임정빈_CSD_TermProject.pdf` | cloud에서 만든 PDF (채팅에 첨부한 MATLAB 그림 스크린샷 사용) |

### 최종 설계값 (`my_design_choices.m`)
- 모델: 6-state, 극점 $(\omega_n,\zeta) = (31, 0.8), (156, 0.6)$, 실수 극점 −21.5, −800, 영점 −26 (×2), −220 (×2), $g = 0.0385$ mV/mA
  - 2·4·6차 후보는 nested 구조, FRF 오차 $e$ = 0.4915 / 0.6085 / 0.0196, validation fit 85.22 %
- LQR: `rho_grid = logspace(0, 4, 9)`, `rho = 1000` (시험 펄스 $E_y$ 비 0.404)
- 추정기: `observer_factor = 2` (배수 6은 Ackermann 배치 오차 1.34e-10 → 제외)

### MATLAB 실행 시 정상 출력 (요약)
- Task 3(c): det(Wc) = −1.6789e+33, det(Wo) = 7.7641e+31
- Task 5: `Matrix is close to singular (RCOND ≈ 1.5e-16)` 경고가 나오지만 정상 (보고서 Task 5(b)에 설명)
- Task 7: `이식 전 점검 : true`, `controller_submission.mat` 생성

## 남은 일
1. **보고서 최종 검토**: `report/REPORT_DRAFT.md`를 읽고 표현 수정 (특히 Task 1 서술, 부록 AI 활용 내역 문구).
2. **PDF 재생성 (선택)**: 원본 그림으로 다시 만들고 싶으면 아래 "PDF 만들기" 참고.
3. **제출 zip 만들기**: `12221521_임정빈_CSD_TermProject.zip`
   - 보고서 PDF
   - `starter_code/my_design_choices.m`
   - `starter_code/task2_identification.m` ~ `task7_testbed.m` (6개)
   - `starter_code/run_tasks_starter.m`
   - `starter_code/controller_submission.mat` (**로컬 MATLAB으로 만든 파일**. git에는 없음)
   - `starter_code/figures/*.png` (12장)

## PDF 만들기 (`report/tools/`)
Markdown → HTML(KaTeX) → Chromium 인쇄. Node.js가 필요하다.

```bash
cd report/tools
npm install
npx playwright install chromium
node build.js ../REPORT_DRAFT.md report.html
node topdf.js "$PWD/report.html" ../12221521_임정빈_CSD_TermProject.pdf
```

- 그림은 `starter_code/figures/`에서 읽는다. 먼저 MATLAB에서 `run_tasks_starter`를 실행해 그림을 만들어 둘 것.
- 수식 주의: Markdown이 `\` + 문장부호를 escape로 처리하므로 수식 안에서 `\,` `\%` `\{ \}` `\\`를 쓰지 않는다 (대신 공백, 수식 밖 `%`, `\lbrace \rbrace`, `\cr`).
- 굵은 글씨 주의: 닫는 `**` 바로 앞이 `)`·`$` 같은 문장부호이고 바로 뒤가 한글이면 굵게 처리되지 않는다 (`**안정**(stable)하다`처럼 쓸 것).
